#include "TransactionRequestQueue.h"

#include <QDateTime>
#include <QDebug>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>
#include <algorithm>

// Paths relative to cellframe-ui-sdk/wallet (added via include_directories in CMake)
#include "handlers/Factory/DapTaskRunner.h"
#include "Helpers/CommandKeys.h"

// Path relative to cpp-cellframe/NodeInterface (added via include_directories in CMake)
#include "node_globals/NodeGlobals.h"

TransactionRequestQueue::TransactionRequestQueue(QObject *parent)
    : QObject(parent)
{
    qRegisterMetaType<TransactionRequestQueue::RequestParams>("TransactionRequestQueue::RequestParams");
}

TransactionRequestQueue::~TransactionRequestQueue()
{
    stop();
}

// ==================== Queue Management ====================

void TransactionRequestQueue::enqueue(const RequestParams &params, Priority priority)
{
    if (!params.isValid())
    {
        qWarning() << "[TransactionRequestQueue] Invalid request params";
        return;
    }

    QueueItem item;
    item.params = params;
    item.priority = priority;
    item.timestamp = QDateTime::currentMSecsSinceEpoch();

    m_queue.enqueue(item);
    m_totalCount++;
    
    // Optimization: Lazy sorting - mark that sorting needed
    // instead of sorting after each enqueue
    m_needsSort = true;

    qDebug() << QString("[TransactionRequestQueue] Enqueued request for %1/%2 (limit: %3, offset: %4)")
                    .arg(params.walletName, params.networkName)
                    .arg(params.limit)
                    .arg(params.offset);

    emit queueChanged();

    // Auto-start if queue not running
    if (!m_running)
    {
        start();
    }
}

void TransactionRequestQueue::enqueueBatch(const QString &walletName,
                                           const QString &walletAddress,
                                           const QStringList &networks,
                                           int limitPerNetwork,
                                           Priority priority)
{
    if (walletName.isEmpty() || networks.isEmpty())
    {
        qWarning() << "[TransactionRequestQueue] Invalid batch params";
        return;
    }

    m_currentBatchWallet = walletName;
    m_batchSuccessCount = 0;
    m_batchFailCount = 0;

    for (const QString &network : networks)
    {
        RequestParams params;
        params.walletName = walletName;
        params.walletAddress = walletAddress;
        params.networkName = network;
        params.limit = limitPerNetwork;
        params.offset = 0;

        enqueue(params, priority);
    }

    qDebug() << QString("[TransactionRequestQueue] Enqueued batch for %1: %2 networks, limit %3")
                    .arg(walletName)
                    .arg(networks.size())
                    .arg(limitPerNetwork);
}

void TransactionRequestQueue::start()
{
    if (m_running)
    {
        return;
    }

    m_running = true;
    m_completedCount = 0;
    m_totalCount = m_queue.size();

    qDebug() << QString("[TransactionRequestQueue] Started processing %1 requests")
                    .arg(m_totalCount);

    emit runningChanged(true);
    processNextRequest();
}

void TransactionRequestQueue::stop()
{
    if (!m_running)
    {
        return;
    }

    m_running = false;
    qDebug() << "[TransactionRequestQueue] Stopped";
    emit runningChanged(false);
}

void TransactionRequestQueue::clear()
{
    m_queue.clear();
    m_totalCount = m_completedCount;
    qDebug() << "[TransactionRequestQueue] Queue cleared";
    emit queueChanged();
}

void TransactionRequestQueue::clearForWallet(const QString &walletName)
{
    QQueue<QueueItem> filtered;
    while (!m_queue.isEmpty())
    {
        auto item = m_queue.dequeue();
        if (item.params.walletName != walletName)
        {
            filtered.enqueue(item);
        }
    }
    m_queue = filtered;
    m_totalCount = m_completedCount + m_queue.size();

    qDebug() << QString("[TransactionRequestQueue] Cleared requests for wallet: %1")
                    .arg(walletName);
    emit queueChanged();
}

bool TransactionRequestQueue::hasRequestsForWallet(const QString &walletName) const
{
    // Check pending requests in queue
    for (const auto &item : m_queue)
    {
        if (item.params.walletName == walletName)
        {
            return true;
        }
    }
    
    // Check current running request
    // only if queue is running AND m_currentRequest is valid
    if (m_running && !m_currentRequest.walletName.isEmpty() && 
        m_currentRequest.walletName == walletName)
    {
        return true;
    }
    
    return false;
}

// ==================== Private Methods ====================

void TransactionRequestQueue::processNextRequest()
{
    if (!m_running || m_queue.isEmpty())
    {
        if (m_running)
        {
            m_running = false;
            qDebug() << QString("[TransactionRequestQueue] All requests completed (%1/%2)")
                            .arg(m_completedCount)
                            .arg(m_totalCount);
            emit runningChanged(false);
            emit allRequestsCompleted();

            // Emit batch completion if applicable
            if (!m_currentBatchWallet.isEmpty())
            {
                emit batchCompleted(m_currentBatchWallet, m_batchSuccessCount, m_batchFailCount);
                m_currentBatchWallet.clear();
            }
        }
        return;
    }

    // Optimization: Lazy sorting - execute only before extraction
    // and only if new elements were added
    if (m_needsSort)
    {
        sortQueue();
        m_needsSort = false;
    }

    auto item = m_queue.dequeue();
    m_currentRequest = item.params;

    qDebug() << QString("[TransactionRequestQueue] Processing request %1/%2: %3/%4")
                    .arg(m_completedCount + 1)
                    .arg(m_totalCount)
                    .arg(m_currentRequest.walletName, m_currentRequest.networkName);

    emit queueChanged();
    executeRequest(m_currentRequest);
}

void TransactionRequestQueue::executeRequest(const RequestParams &params)
{
    qDebug() << "[TxOpt] executeRequest for" << params.walletName << "/" << params.networkName;
    qDebug() << "[TxOpt] executeRequest limit:" << params.limit << "offset:" << params.offset;
    
    QVariantMap request;
    request[Dap::KeysParam::NETWORK_NAME] = params.networkName;
    request[Dap::KeysParam::WALLET_ADDRESS] = params.walletAddress;
    request[Dap::KeysParam::WALLET_NAME] = params.walletName;
    request[Dap::KeysParam::NODE_URL] = DapNodeMode::getNodeUrl();

    // Determine node mode
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;
    request[Dap::KeysParam::NODE_MODE_KEY] = nodeMode;

    // Add pagination parameters
    if (params.limit > 0)
    {
        request[Dap::KeysParam::LIMIT] = params.limit;
    }
    if (params.offset > 0)
    {
        request[Dap::KeysParam::OFFSET] = params.offset;
    }

    for (auto it = params.extraParams.begin(); it != params.extraParams.end(); ++it)
    for (auto it = params.extraParams.begin(); it != params.extraParams.end(); ++it)
    {
        request[it.key()] = it.value();
    }

    DapTaskRunner::run("DapGetWalletHistoryCommand", request, this,
                       &TransactionRequestQueue::onRequestFinished);
}

void TransactionRequestQueue::onRequestFinished(const QVariant &data)
{
    m_completedCount++;

    QByteArray byteData = data.toByteArray();
    bool hasError = false;
    QString errorMessage;
    
    QJsonDocument doc = QJsonDocument::fromJson(byteData);
    if (doc.isNull() || !doc.isObject())
    {
        // Failed to parse JSON - check for text error
        QString responseText = QString::fromUtf8(byteData).trimmed();
        if (responseText.startsWith("error", Qt::CaseInsensitive) || 
            responseText.contains("\"error\":", Qt::CaseInsensitive))
        {
            hasError = true;
            errorMessage = responseText;
        }
    }
    else
    {
        QJsonObject obj = doc.object();
        // Check for "error" field as top-level key
        if (obj.contains("error") && !obj.value("error").isNull())
        {
            QJsonValue errorVal = obj.value("error");
            // If error is non-empty string, or object/number (error code)
            if (errorVal.isString() && !errorVal.toString().isEmpty())
            {
                hasError = true;
                errorMessage = errorVal.toString();
            }
            else if (errorVal.isObject() || errorVal.isDouble())
            {
                hasError = true;
                errorMessage = QString::fromUtf8(QJsonDocument(obj).toJson(QJsonDocument::Compact));
            }
        }
    }

    if (hasError)
    {
        qWarning() << "[TxOpt] Request failed:" << errorMessage;

        if (m_currentRequest.walletName == m_currentBatchWallet)
        {
            m_batchFailCount++;
        }

        emit requestFailed(m_currentRequest, errorMessage);
    }
    else
    {
        qDebug() << "[TxOpt] Request completed successfully";

        if (m_currentRequest.walletName == m_currentBatchWallet)
        {
            m_batchSuccessCount++;
        }

        emit requestCompleted(m_currentRequest, data);
    }

    emit progressChanged(m_completedCount, m_totalCount);

    // Clear current request BEFORE processNextRequest
    // to prevent hasRequestsForWallet false positive
    RequestParams completedRequest = m_currentRequest;
    m_currentRequest = RequestParams{};  // Clear
    
    // Next request (STRICTLY SEQUENTIAL)
    processNextRequest();
}

void TransactionRequestQueue::sortQueue()
{
    // Sort by priority (high first), then by time (older first)
    QList<QueueItem> items;
    while (!m_queue.isEmpty())
    {
        items.append(m_queue.dequeue());
    }

    std::sort(items.begin(), items.end(), [](const QueueItem &a, const QueueItem &b) {
        if (static_cast<int>(a.priority) != static_cast<int>(b.priority))
        {
            return static_cast<int>(a.priority) > static_cast<int>(b.priority);
        }
        return a.timestamp < b.timestamp;
    });

    for (const auto &item : items)
    {
        m_queue.enqueue(item);
    }
}

