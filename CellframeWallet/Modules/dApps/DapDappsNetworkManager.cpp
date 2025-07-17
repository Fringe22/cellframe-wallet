#include "DapDappsNetworkManager.h"
#include "HttpClient.h"
#include <QUrl>
#include <QEventLoop>
#include <QTimer>
#include <QDebug>
#include <QRegularExpression>
#include <QPointer>
#include <QApplication>
#include <atomic>

DapDappsNetworkManager::DapDappsNetworkManager(QString path, QString pathPlugins, QWidget *parent)
    : QWidget{parent}, m_path(std::move(path)), m_pathPlugins(std::move(pathPlugins)), m_reconnectTimer(new QTimer(this))
{
    connect(m_reconnectTimer, &QTimer::timeout, this, &DapDappsNetworkManager::onReconnect);
    connect(this, &DapDappsNetworkManager::sigReload, this, &DapDappsNetworkManager::onReload);
}

DapDappsNetworkManager::~DapDappsNetworkManager()
{
    delete m_reconnectTimer;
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

    HttpClient cli(host, port);
    cli.setAutoRedirect(false);   // Manual redirect handling

    // Track download completion
    auto downloadCompleted = std::make_shared<bool>(false);

    qDebug() << "Starting HttpClient downloadFile with path:" << dAppUrlName << "localPath:" << path << "shouldResume:" << shouldResume;

    // Use the new downloadFile method with streaming support
    cli.downloadFile(dAppUrlName, path, QMap<QString, QString>(),
        // Progress callback - called for each chunk received
        [this, downloadCompleted, path](size_t downloaded, size_t total) {
            if (m_cancelDownload) {
                qDebug() << "Download cancelled, ignoring progress";
                return;
            }
            
            qDebug() << "Download progress:" << downloaded << "/" << total << "bytes";
            
            // Update progress
            emit sigDownloadProgress(downloaded, total, m_fileName, "Connected");
            
            // Check for completion - when we have total size and received all data
            if (total > 0 && downloaded >= total && !*downloadCompleted) {
                *downloadCompleted = true;
                qDebug() << "Download completed, emitting sigDownloadCompleted for:" << path;
                emit sigDownloadCompleted(path);
                s_wait_http_req = false;
            }
        },
        // Error callback - only for real errors
        [this](int errorCode, const QString &errorMsg) {
            qWarning() << "Download error - errorCode:" << errorCode << "errorMsg:" << errorMsg;
            
            // Release HTTP request lock first to prevent deadlock
            s_wait_http_req = false;
            
            // Handle network connection errors more gracefully
            if (errorCode == 10060 || errorCode == -1 || errorCode == -2 || errorCode == -4) {
                qWarning() << "Network connection error during download, attempting graceful recovery";
                if (!m_cancelDownload) {
                    emit sigDownloadProgress(0, 0, m_fileName, "Connection Error. Retrying...");
                    // Use QTimer to delay retry and avoid immediate reconnection
                    QTimer::singleShot(2000, [this]() {
                        if (!m_cancelDownload) {
                            emit sigReload();
                        }
                    });
                }
            } else {
                // Handle other errors with reload logic
                if (m_reload) {
                    qDebug() << "Reloading after error";
                    emit sigReload();
                } else if (!m_cancelDownload) {
                    qDebug() << "Emitting error progress and reload signal";
                    emit sigDownloadProgress(0, 0, m_fileName, "Error. Reconnecting");
                    emit sigReload();
                }
            }
            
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
    qDebug() << "Fetching plugins list from:" << m_path;
    
    // Create a QPointer to this for safe access in callbacks
    QPointer<DapDappsNetworkManager> self(this);
    
    // Parse URL to extract host and port
    QUrl urlObj(m_path);
    QString host = urlObj.host();
    int port = urlObj.port(80);

    // Check if host is valid before creating objects
    if (host.isEmpty()) {
        qCritical() << "HTTP ERROR: Host is empty!";
        QMetaObject::invokeMethod(qApp, [self]() {
            if (!self.isNull()) {
                emit self->sigPluginsListFetched();
            }
        }, Qt::QueuedConnection);
        return;
    }
    if (port == 0) {
        qCritical() << "HTTP ERROR: Port is 0!";
        QMetaObject::invokeMethod(qApp, [self]() {
            if (!self.isNull()) {
                emit self->sigPluginsListFetched();
            }
        }, Qt::QueuedConnection);
        return;
    }

    // Create HttpClient with QPointer for safe access
    QPointer<HttpClient> cli = new HttpClient(host, port, this);
    cli->setAutoRedirect(true);

    // Add proper headers to avoid server blocking and force non-chunked response
    QMap<QString, QString> headers;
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
    
    // Track if request is completed to prevent double processing
    auto isCompleted = std::make_shared<std::atomic<bool>>(false);
    
    // Timeout timer with QPointer for safe access
    QPointer<QTimer> timeoutTimer = new QTimer(this);
    timeoutTimer->setSingleShot(true);
    timeoutTimer->setInterval(10000);
    
    connect(timeoutTimer, &QTimer::timeout, [self, cli, accumulatedData, timeoutTimer, isCompleted]() {
        qWarning() << "HTTP request timeout, processing accumulated data:" << accumulatedData->size() << "bytes";
        bool expected = false;
        if (isCompleted->compare_exchange_strong(expected, true)) {
            if (!self.isNull()) {
                self->processCompleteResponse(*accumulatedData, cli, timeoutTimer);
            }
        }
    });
    
    timeoutTimer->start();
    
    cli->Get("/wallet/", headers,
        // Success callback - may not be called in streaming mode
        [self, cli, accumulatedData, timeoutTimer, isCompleted](const void *data, size_t dataSize, const QMap<QString, QString> &headers, int statusCode) {
            // Add any direct data to accumulated data
            if (data && dataSize > 0) {
                accumulatedData->append(static_cast<const char*>(data), dataSize);
            }
            
            // Process the complete response only if not already completed
            bool expected = false;
            if (isCompleted->compare_exchange_strong(expected, true)) {
                if (!self.isNull()) {
                    self->processCompleteResponse(*accumulatedData, cli, timeoutTimer);
                }
            }
        },
        // Progress callback - accumulates chunked data
        [self, accumulatedData, progressCallCount, lastProgressTime, timeoutTimer, cli, isCompleted](const void *data, size_t chunkSize, size_t totalSize) {
            (*progressCallCount)++;
            *lastProgressTime = QDateTime::currentDateTime();
            
            // Reset timeout timer on each progress call only if not completed
            if (!isCompleted->load() && !timeoutTimer.isNull()) {
                timeoutTimer->start();
            }
            
            if (data && chunkSize > 0) {
                accumulatedData->append(static_cast<const char*>(data), chunkSize);
            }
            
            // Check if this might be the last chunk
            if (totalSize > 0 && accumulatedData->size() >= totalSize) {
                bool expected = false;
                if (isCompleted->compare_exchange_strong(expected, true)) {
                    QMetaObject::invokeMethod(qApp, [self, accumulatedData, cli, timeoutTimer]() {
                        if (!self.isNull()) {
                            self->processCompleteResponse(*accumulatedData, cli, timeoutTimer);
                        }
                    }, Qt::QueuedConnection);
                }
            } else if (chunkSize == 0) {
                bool expected = false;
                if (isCompleted->compare_exchange_strong(expected, true)) {
                    QMetaObject::invokeMethod(qApp, [self, accumulatedData, cli, timeoutTimer]() {
                        if (!self.isNull()) {
                            self->processCompleteResponse(*accumulatedData, cli, timeoutTimer);
                        }
                    }, Qt::QueuedConnection);
                }
            }
        },
        // Error callback - called on network/connection errors
        [self, cli, accumulatedData, timeoutTimer, isCompleted](int errorCode, const QString &errorMsg) {
            qWarning() << "HTTP request error:" << errorCode << errorMsg;
            
            // Only process if not already completed to prevent double processing
            bool expected = false;
            if (isCompleted->compare_exchange_strong(expected, true)) {
                // For network connection errors (like 10060), don't try to process data
                // Just clean up and emit the signal to prevent UI hanging
                if (errorCode == 10060 || errorCode == -1 || errorCode == -2 || errorCode == -4) {
                    qWarning() << "Network connection error detected, cleaning up without processing data";
                    
                    // Stop and cleanup timers safely
                    if (!timeoutTimer.isNull()) {
                        timeoutTimer->stop();
                        timeoutTimer->deleteLater();
                    }
                    
                    // Cleanup HttpClient safely
                    if (!cli.isNull()) {
                        cli->deleteLater();
                    }
                    
                    // Clear buffer and emit signal safely
                    QMetaObject::invokeMethod(qApp, [self]() {
                        if (!self.isNull()) {
                            self->m_bufferFiles.clear();
                            emit self->sigPluginsListFetched();
                        }
                    }, Qt::QueuedConnection);
                } else {
                    // For other errors, try to process any accumulated data safely
                    QMetaObject::invokeMethod(qApp, [self, accumulatedData, cli, timeoutTimer]() {
                        if (!self.isNull()) {
                            self->processCompleteResponse(*accumulatedData, cli, timeoutTimer);
                        }
                    }, Qt::QueuedConnection);
                }
            }
        });
    // Method returns IMMEDIATELY without waiting for response!
}

void DapDappsNetworkManager::processCompleteResponse(const QByteArray &responseData, QPointer<HttpClient> cli, QPointer<QTimer> timeoutTimer)
{
    qDebug() << "Processing complete response, data size:" << responseData.size();
    
    // Stop and cleanup timers safely
    if (!timeoutTimer.isNull()) {
        if (timeoutTimer->isActive()) {
            timeoutTimer->stop();
        }
        timeoutTimer->deleteLater();
    }
    
    // Cleanup HttpClient safely
    if (!cli.isNull()) {
        cli->deleteLater();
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
        // Clear buffer on empty response
        m_bufferFiles.clear();
    }
    
    // Always emit signal on completion to prevent UI from hanging
    // Use QPointer for safe access to this
    QPointer<DapDappsNetworkManager> self(this);
    QMetaObject::invokeMethod(qApp, [self]() {
        if (!self.isNull()) {
            emit self->sigPluginsListFetched();
        }
    }, Qt::QueuedConnection);
}
