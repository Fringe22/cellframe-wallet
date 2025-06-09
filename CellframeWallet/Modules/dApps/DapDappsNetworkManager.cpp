#include "DapDappsNetworkManager.h"
#include "HttpClient.h"
#include <QUrl>
#include <QEventLoop>
#include <QTimer>
#include <QDebug>
#include <QRegularExpression>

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
    // Parse URL to extract host and port
    QUrl urlObj(m_path);
    QString host = urlObj.host();
    int port = urlObj.port(80); // Default to 80 if no port specified

    HttpClient cli(host, port);
    cli.setAutoRedirect(true);  // Auto redirect

    QEventLoop eventLoop;
    bool requestCompleted = false;
    bool requestSuccess = false;
    QString responseBody;

    qDebug() << "Fetching plugins list from:" << host << ":" << port << "/wallet/";

    cli.Get("/wallet/", QMap<QString, QString>(),
        [&](const void *data, size_t dataSize, const QMap<QString, QString> &headers, int statusCode) {
            Q_UNUSED(headers)
            
            if (statusCode == 200 && data && dataSize > 0) {
                responseBody = QString::fromUtf8(static_cast<const char*>(data), dataSize);
                requestSuccess = true;
                qDebug() << "Received response body size:" << dataSize << "bytes";
                qDebug() << "Response preview:" << responseBody.left(500); // Show first 500 chars
            } else {
                qWarning() << "Failed to fetch plugin list. Status code:" << statusCode;
            }
            
            requestCompleted = true;
            eventLoop.quit();
        },
        [&](int errorCode, const QString &errorMsg) {
            qWarning() << "Failed to fetch plugin list. Error:" << errorCode << errorMsg;
            requestCompleted = true;
            eventLoop.quit();
        });

    eventLoop.exec();

    if (requestSuccess) {
        // Look for .zip files in HTML content - improved regex pattern
        QRegularExpression zipRegex(R"([a-zA-Z0-9_\-\.]+\.zip)");
        QRegularExpressionMatchIterator iterator = zipRegex.globalMatch(responseBody);
        
        m_bufferFiles.clear();
        while (iterator.hasNext()) {
            QRegularExpressionMatch match = iterator.next();
            QString zipFile = match.captured(0);
            if (!m_bufferFiles.contains(zipFile)) {
                m_bufferFiles.append(zipFile);
                qDebug() << "Found plugin file:" << zipFile;
            }
        }
        
        qDebug() << "Total found plugins:" << m_bufferFiles.size();
        emit sigPluginsListFetched();
    } else {
        qWarning() << "Failed to fetch plugins list - no valid response";
    }
}
