#include "SrvDexPairsWorker.h"
#include <QDebug>
#include <QSet>

SrvDexPairsWorker::SrvDexPairsWorker(QQmlContext *context, QObject *parent)
    : QObject(parent)
    , m_context(context)
    , m_pairsModel(new SrvDexPairModel(this))
    , m_currentPairIndex(0)
{
    if (m_context)
    {
        m_context->setContextProperty("srvDexPairsModel", m_pairsModel);
    }
}

SrvDexPairsWorker::~SrvDexPairsWorker()
{
}

void SrvDexPairsWorker::updateFromJson(const QByteArray &json)
{
    QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isNull())
    {
        qWarning() << "[SrvDexPairsWorker] Invalid JSON";
        return;
    }

    QJsonObject rootObj = doc.object();
    QJsonObject resultObj = rootObj.value("result").toObject();

    if (resultObj.isEmpty())
    {
        qWarning() << "[SrvDexPairsWorker] Empty result";
        return;
    }

    // Save current pair for restoration after update
    QString savedBase = m_currentPair.baseToken;
    QString savedQuote = m_currentPair.quoteToken;
    QString savedNetwork = m_currentPair.network;

    // Clear and rebuild model
    QList<SrvDexPairItem> newPairs;

    // Iterate over networks in result
    for (auto it = resultObj.begin(); it != resultObj.end(); ++it)
    {
        QString networkName = it.key();
        QJsonObject networkData = it.value().toObject();

        QJsonArray pairsArray = networkData.value("pairs").toArray();
        
        for (const QJsonValue &pairValue : pairsArray)
        {
            QJsonObject pairObj = pairValue.toObject();
            
            SrvDexPairItem item;
            item.baseToken = pairObj.value("base_token").toString();
            item.quoteToken = pairObj.value("quote_token").toString();
            item.network = networkName;
            item.displayText = QString("%1/%2").arg(item.baseToken, item.quoteToken);
            
            // Parse fee object
            QJsonObject feeObj = pairObj.value("fee").toObject();
            item.feeAmount = feeObj.value("amount").toString();
            item.feeTicker = feeObj.value("ticker").toString();
            item.feeType = feeObj.value("type").toString();
            
            // Network IDs
            item.netIdBase = pairObj.value("net_id_base").toInteger();
            item.netIdQuote = pairObj.value("net_id_quote").toInteger();

            newPairs.append(item);
        }
    }

    // Update model
    m_pairsModel->updateModel(newPairs);

    qDebug() << "[SrvDexPairsWorker] Updated pairs count:" << m_pairsModel->size();

    // Restore current pair or set first
    if (!savedBase.isEmpty() && !savedQuote.isEmpty() && !savedNetwork.isEmpty())
    {
        int idx = findPairIndex(savedBase, savedQuote, savedNetwork);
        if (idx >= 0)
        {
            m_currentPairIndex = idx;
        }
        else if (m_pairsModel->size() > 0)
        {
            m_currentPairIndex = 0;
        }
    }
    else if (m_pairsModel->size() > 0)
    {
        m_currentPairIndex = 0;
    }

    updateCurrentPairFromIndex();

    emit pairsCountChanged();
    emit pairsUpdated();
}

void SrvDexPairsWorker::setCurrentPair(const QString &baseToken, 
                                        const QString &quoteToken, 
                                        const QString &network)
{
    // Try direct order first
    int idx = findPairIndex(baseToken, quoteToken, network);
    if (idx >= 0)
    {
        qDebug() << "[SrvDexPairsWorker] setCurrentPair found (direct):" << baseToken << "/" << quoteToken;
        setCurrentPairIndex(idx);
        return;
    }
    
    // Try reverse order
    idx = findPairIndex(quoteToken, baseToken, network);
    if (idx >= 0)
    {
        qDebug() << "[SrvDexPairsWorker] setCurrentPair found (reverse):" << quoteToken << "/" << baseToken;
        setCurrentPairIndex(idx);
        return;
    }
    
    qDebug() << "[SrvDexPairsWorker] setCurrentPair not found:" << baseToken << "/" << quoteToken << "network:" << network;
}

QStringList SrvDexPairsWorker::getAllTokens() const
{
    QSet<QString> tokens;
    
    for (int i = 0; i < m_pairsModel->size(); ++i)
    {
        const SrvDexPairItem &item = m_pairsModel->at(i);
        tokens.insert(item.baseToken);
        tokens.insert(item.quoteToken);
    }
    
    QStringList result = tokens.values();
    result.sort();
    qDebug() << "[SrvDexPairsWorker] getAllTokens: model size=" << m_pairsModel->size() 
             << "tokens=" << result;
    return result;
}

QStringList SrvDexPairsWorker::getCompatibleTokens(const QString &token) const
{
    QSet<QString> compatibleTokens;
    
    for (int i = 0; i < m_pairsModel->size(); ++i)
    {
        const SrvDexPairItem &item = m_pairsModel->at(i);
        
        if (item.baseToken == token)
        {
            compatibleTokens.insert(item.quoteToken);
        }
        else if (item.quoteToken == token)
        {
            compatibleTokens.insert(item.baseToken);
        }
    }
    
    QStringList result = compatibleTokens.values();
    result.sort();
    return result;
}

void SrvDexPairsWorker::setCurrentPairIndex(int index)
{
    if (index < 0 || index >= m_pairsModel->size())
    {
        return;
    }

    if (m_currentPairIndex == index)
    {
        return;
    }

    m_currentPairIndex = index;
    updateCurrentPairFromIndex();

    emit currentPairIndexChanged(m_currentPairIndex);
}

void SrvDexPairsWorker::clear()
{
    m_pairsModel->clear();
    m_currentPair = SrvDexPairItem();
    m_currentPairIndex = 0;

    emit pairsCountChanged();
    emit currentPairChanged();
}

void SrvDexPairsWorker::clearCurrentPair()
{
    m_currentPair = SrvDexPairItem();
    m_currentPairIndex = -1;
    
    emit currentPairChanged();
}

void SrvDexPairsWorker::updateCurrentPairFromIndex()
{
    SrvDexPairItem oldPair = m_currentPair;

    if (m_currentPairIndex >= 0 && m_currentPairIndex < m_pairsModel->size())
    {
        m_currentPair = m_pairsModel->at(m_currentPairIndex);
        
        qDebug() << "[SrvDexPairsWorker] Current pair:" 
                 << m_currentPair.displayText 
                 << "network:" << m_currentPair.network;
    }
    else
    {
        m_currentPair = SrvDexPairItem();
    }

    // Only emit if pair actually changed (compare by key fields)
    if (oldPair.baseToken != m_currentPair.baseToken ||
        oldPair.quoteToken != m_currentPair.quoteToken ||
        oldPair.network != m_currentPair.network)
    {
    emit currentPairChanged();
    }
}

int SrvDexPairsWorker::findPairIndex(const QString &baseToken, 
                                      const QString &quoteToken, 
                                      const QString &network) const
{
    for (int i = 0; i < m_pairsModel->size(); ++i)
    {
        const SrvDexPairItem &item = m_pairsModel->at(i);
        if (item.baseToken == baseToken && 
            item.quoteToken == quoteToken && 
            item.network == network)
        {
            return i;
        }
    }
    return -1;
}












