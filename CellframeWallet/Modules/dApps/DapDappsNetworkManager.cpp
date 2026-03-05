#include "DapDappsNetworkManager.h"
#include "HttpClient.h"
#include "DapNotificationController.h"
#include <QUrl>
#include <QEventLoop>
#include <QTimer>
#include <QDebug>
#include <QRegularExpression>
#include <QPointer>
#include <QApplication>

DapDappsNetworkManager::DapDappsNetworkManager(QString path, QString pathPlugins, QWidget *parent)
    : QWidget{parent}, m_path(std::move(path)), m_pathPlugins(std::move(pathPlugins)), m_reconnectTimer(new QTimer(this))
{
    connect(m_reconnectTimer, &QTimer::timeout, this, &DapDappsNetworkManager::onReconnect);
    connect(this, &DapDappsNetworkManager::sigReload, this, &DapDappsNetworkManager::onReload);
    
    // Connect signal for thread-safe response processing
    connect(this, &DapDappsNetworkManager::sigProcessResponse, this, &DapDappsNetworkManager::processCompleteResponse, Qt::QueuedConnection);
}

DapDappsNetworkManager::~DapDappsNetworkManager()
{
    delete m_reconnectTimer;
}

void DapDappsNetworkManager::pauseOperations()
{
    m_paused = true;
    
    // Stop all timers
    if (m_reconnectTimer && m_reconnectTimer->isActive()) {
        m_reconnectTimer->stop();
    }
    
    qDebug() << "DapDappsNetworkManager operations paused";
}

void DapDappsNetworkManager::resumeOperations()
{
    m_paused = false;
    qDebug() << "DapDappsNetworkManager operations resumed";
}

void DapDappsNetworkManager::downloadFile(QString name)
{
    qDebug() << "downloadFile called with name:" << name;
    
    QString url = m_path + name;
    m_fileName = name;
    QString path = m_pathPlugins + m_fileName;
    m_file = nullptr; // Will be managed by HttpClient

    qDebug() << "Download URL:" << url;
    qDebug() << "Local file path:" << path;

    quint64 data = 0;
    m_bytesReceived = 0;
    m_cancelDownload = false;

    // Check if file exists for resume capability
    QFileInfo existingFile(path);
    bool shouldResume = false;
    if (existingFile.exists()) {
        if (m_reload) {
            // Remove file for fresh download
            QFile::remove(path);
            m_reload = false;
            qDebug() << "Removed existing file for fresh download";
        } else {
            // Use existing file size for resume
            data = existingFile.size();
            m_bytesReceived = data;
            shouldResume = true;
            qDebug() << "File exists, resuming download from" << data << "bytes";
        }
    } else {
        qDebug() << "File does not exist, starting fresh download";
    }

    QString dAppUrlName = "/wallet/" + name;
    qDebug() << "HTTP path:" << dAppUrlName;

    if (s_wait_http_req.exchange(true)) {
        qDebug() << "Another HTTP request is in progress, aborting";
        return;
    }

    qDebug() << "HTTP request lock acquired, proceeding with download";

    // Parse URL to extract host and port
    QUrl urlObj(m_path);
    QString host = urlObj.host();
    int port = urlObj.port(80); // Default to 80 if no port specified

    qDebug() << "Connecting to host:" << host << "port:" << port;

    HttpClient cli(host.toStdString(), port);
    cli.setAutoRedirect(false);   // Manual redirect handling

    // Track download completion
    auto downloadCompleted = std::make_shared<bool>(false);

    qDebug() << "Starting HttpClient downloadFile with path:" << dAppUrlName << "localPath:" << path << "shouldResume:" << shouldResume;

    // Use the new downloadFile method with streaming support
    cli.downloadFile(dAppUrlName.toStdString(), path.toStdString(), std::map<std::string, std::string>(),
        // Progress callback - called for each chunk received
        [this, downloadCompleted, path](size_t downloaded, size_t total) {
            if(m_cancelDownload) {
                qDebug() << "Download cancelled, ignoring progress";
                return;
            }
            
            qDebug() << "Download progress:" << downloaded << "/" << total << "bytes";
            
            // Update progress
            emit sigDownloadProgress(downloaded, total, m_fileName, "Connected");
            
            // Check for completion - when we have total size and received all data
            if(total > 0 && downloaded >= total && !*downloadCompleted) {
                *downloadCompleted = true;
                qDebug() << "Download completed, emitting sigDownloadCompleted for:" << path;
                DapNotificationController::instance()->info(
                    tr("dApp downloaded successfully"));
                emit sigDownloadCompleted(path);
                s_wait_http_req = false;
            }
        },
        // Error callback - only for real errors
        [this](int errorCode, const std::string &errorMsg) {
            qWarning() << "Download error - errorCode:" << errorCode << "errorMsg:" << QString::fromStdString(errorMsg);
            
            DapNotificationController::instance()->error(
                tr("dApp download failed: %1").arg(QString::fromStdString(errorMsg)));

            if (m_reload) {
                qDebug() << "Reloading after error";
                emit sigReload();
            } else if (!m_cancelDownload) {
                qDebug() << "Emitting error progress and reload signal";
                emit sigDownloadProgress(0, 0, m_fileName, "Error. Reconnecting");
                emit sigReload();
            }
            
            s_wait_http_req = false;
            qDebug() << "Download error handling completed";
        },
        shouldResume // Resume download if file exists and not reloading
    );
    
    qDebug() << "HttpClient.downloadFile call completed, waiting for callbacks...";
}

void DapDappsNetworkManager::cancelDownload(bool ok, bool reload)
{
    m_reload = reload;
    m_cancelDownload = true;

    if(!m_reload)
    {
        m_reconnectTimer->stop();
        emit sigDownloadProgress(0, 0, m_fileName, "Cancelled");
    }
    else
        emit sigDownloadProgress(0, 0, m_fileName, "Reloading");
}

QString DapDappsNetworkManager::repoAddress() const
{
    return m_path;
}

void DapDappsNetworkManager::onReconnect()
{
    m_reconnectTimer->stop();
    if (!m_cancelDownload) {
        downloadFile(m_fileName);
    }
}

void DapDappsNetworkManager::onReload()
{
    if(m_reload)
        downloadFile(m_fileName);
    else
        QTimer::singleShot(1000, [this]() {downloadFile(m_fileName);});
}

void DapDappsNetworkManager::fetchPluginsList()
{
    if (m_paused.load()) {
        qDebug() << "Operations paused - skipping fetchPluginsList";
        return;
    }
    
    qDebug() << "Fetching plugins list from:" << m_path;
    
    // Parse URL to extract host and port
    QUrl urlObj(m_path);
    QString host = urlObj.host();
    int port = urlObj.port(80);

    // Create HttpClient in heap so it lives until request completes
    auto* cli = new HttpClient(host.toStdString(), port);
    cli->setAutoRedirect(true);

    // Add proper headers to avoid server blocking and force non-chunked response
    std::map<std::string, std::string> headers;
    headers["User-Agent"] = "CellframeWallet/1.0 (Linux; Qt6)";
    headers["Accept"] = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8";
    headers["Accept-Language"] = "en-US,en;q=0.5";
    headers["Connection"] = "close";  // Force connection close to avoid chunked encoding
    headers["Accept-Encoding"] = "identity";  // Disable compression and chunked encoding
    headers["Cache-Control"] = "no-cache";
    headers["Pragma"] = "no-cache";

    // Create shared buffer to accumulate chunked data
    auto accumulatedData = std::make_shared<QByteArray>();
    auto progressCallCount = std::make_shared<int>(0);
    auto startTime = std::make_shared<QDateTime>(QDateTime::currentDateTime());
    auto lastProgressTime = std::make_shared<QDateTime>(QDateTime::currentDateTime());
    
    // Timeout timer - if no progress for 10 seconds, force completion
    auto* timeoutTimer = new QTimer(this);
    timeoutTimer->setSingleShot(true);
    timeoutTimer->setInterval(10000);
    
    connect(timeoutTimer, &QTimer::timeout, [this, cli, accumulatedData, timeoutTimer]() {
        qWarning() << "HTTP request timeout, processing accumulated data:" << accumulatedData->size() << "bytes";
        processCompleteResponse(*accumulatedData, cli, timeoutTimer);
    });
    
    // Start timer in thread-safe manner
    if (timeoutTimer) {
        QMetaObject::invokeMethod(timeoutTimer, "start", Qt::QueuedConnection);
    }
    
    // Check if host is valid
    if (host.isEmpty()) {
        qCritical() << "HTTP ERROR: Host is empty!";
        return;
    }
    if (port == 0) {
        qCritical() << "HTTP ERROR: Port is 0!";
        return;
    }
    
    cli->Get("/wallet/", headers,
        // Success callback - may not be called in streaming mode
        [this, cli, accumulatedData, timeoutTimer](const void *data, size_t dataSize, const std::map<std::string, std::string> &headers, int statusCode) {
            // Add any direct data to accumulated data
            if(data && dataSize > 0) {
                accumulatedData->append(static_cast<const char*>(data), dataSize);
            }
            
            // Process the complete response
            processCompleteResponse(*accumulatedData, cli, timeoutTimer);
        },
        // Progress callback - accumulates chunked data
        [this, accumulatedData, progressCallCount, lastProgressTime, timeoutTimer, cli](const void *data, size_t chunkSize, size_t totalSize) {
            (*progressCallCount)++;
            *lastProgressTime = QDateTime::currentDateTime();
            
            // Reset timeout timer on each progress call - use thread-safe method
            // Note: Removed QMetaObject::invokeMethod to prevent crashes on deleted objects
            // Timer will be managed by the main thread only
            
            if(data && chunkSize > 0) {
                accumulatedData->append(static_cast<const char*>(data), chunkSize);
            }
            
            // Check if this might be the last chunk
            if(totalSize > 0 && accumulatedData->size() >= totalSize) {
                // Process complete data now since success callback won't be called
                processCompleteResponse(*accumulatedData, cli, timeoutTimer);
            } else if(chunkSize == 0) {
                // Process complete data now since success callback won't be called  
                processCompleteResponse(*accumulatedData, cli, timeoutTimer);
            }
        },
        // Error callback - called on network/connection errors
        [this, cli, accumulatedData, timeoutTimer](int errorCode, const std::string &errorMsg) {
            qWarning() << "HTTP request error:" << errorCode << QString::fromStdString(errorMsg);
            
            // Try to process any accumulated data even on error
            processCompleteResponse(*accumulatedData, cli, timeoutTimer);
        });
    // Method returns IMMEDIATELY without waiting for response!
}

void DapDappsNetworkManager::processCompleteResponse(const QByteArray &responseData, HttpClient *cli, QTimer *timeoutTimer)
{
    if(m_paused.load()) {
        qDebug() << "Operations paused - ignoring HTTP response";
        // Still cleanup timer and client
        if(timeoutTimer) {
            QMetaObject::invokeMethod(timeoutTimer, "stop", Qt::QueuedConnection);
            QMetaObject::invokeMethod(timeoutTimer, "deleteLater", Qt::QueuedConnection);
        }
        if(cli) {
            delete cli;
        }
        return;
    }
    
    // Use QMetaObject::invokeMethod for thread-safe timer operations
    if(timeoutTimer) {
        QMetaObject::invokeMethod(timeoutTimer, "stop", Qt::QueuedConnection);
        QMetaObject::invokeMethod(timeoutTimer, "deleteLater", Qt::QueuedConnection);
    }
    
    // Cleanup HttpClient
    if(cli) {
        delete cli;
    }
    
    if (responseData.size() > 0) {
        QString responseBody = QString::fromUtf8(responseData);
        
        // Parse zip files from HTML content
        QRegularExpression zipRegex(R"([a-zA-Z0-9_\-\.]+\.zip)");
        QRegularExpressionMatchIterator iterator = zipRegex.globalMatch(responseBody);
        
        m_bufferFiles.clear();
        while (iterator.hasNext()) {
            QRegularExpressionMatch match = iterator.next();
            QString zipFile = match.captured(0);
            if (!m_bufferFiles.contains(zipFile)) {
                m_bufferFiles.append(zipFile);
                qDebug() << "Found plugin:" << zipFile;
            }
        }
        
        qDebug() << "Found" << m_bufferFiles.size() << "plugins";
    } else {
        qWarning() << "Empty response received";
    }
    
    // Use QMetaObject::invokeMethod for thread-safe signal emission
    QMetaObject::invokeMethod(this, [this]() {
        emit sigPluginsListFetched();
    }, Qt::QueuedConnection);
}
