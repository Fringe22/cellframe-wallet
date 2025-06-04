#include "DapDappsNetworkManager.h"
#include "HttpClient.h"
#include <QUrl>
#include <QEventLoop>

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
    QString url = m_path + name;
    m_fileName = name;
    QString path = m_pathPlugins + m_fileName;
    m_file = new QFile(path);

    quint64 data = 0;
    m_bytesReceived = 0;
    m_cancelDownload = false;

    if (m_file->exists()) {
        if (m_reload) {
            m_file->remove();
            delete m_file;
            m_file = new QFile(path);
            m_reload = false;
        } else {
            QFileInfo fileInfo(*m_file);
            data = fileInfo.size();
            m_bytesReceived = data;
        }
    }

    QString dAppUrlName = "/wallet/"+name;

    (void)QtConcurrent::run([this, dAppUrlName, path]()
    {
        if (s_wait_http_req.exchange(true))
            return;

        // Parse URL to extract host and port
        QUrl urlObj(m_path);
        QString host = urlObj.host();
        int port = urlObj.port(80); // Default to 80 if no port specified

        HttpClient cli(host, port);
        cli.setAutoRedirect(false);   // Manual redirect handling

        m_file->open(QIODevice::ReadWrite | QIODevice::Append);

        auto last_activity = std::chrono::steady_clock::now();

        quint64 _load = m_bytesReceived;
        quint64 _total = 0;

        // First get Content-Length with HEAD request
        QEventLoop headLoop;
        bool headCompleted = false;
        
        cli.Get(dAppUrlName, QMap<QString, QString>(), 
            [&](const void *data, size_t dataSize, const QMap<QString, QString> &headers, int statusCode) {
                Q_UNUSED(data)
                Q_UNUSED(dataSize)
                
                if (statusCode == 200) {
                    auto it = headers.find("Content-Length");
                    if (it != headers.end()) {
                        _total = it.value().toULongLong();
                    }
                }
                headCompleted = true;
                headLoop.quit();
            },
            [&](int errorCode, const QString &errorMsg) {
                Q_UNUSED(errorCode)
                Q_UNUSED(errorMsg)
                headCompleted = true;
                headLoop.quit();
            });
        
        headLoop.exec();

        // Now get the actual file with progress tracking
        QEventLoop downloadLoop;
        bool downloadCompleted = false;
        bool downloadSuccess = false;

        cli.Get(dAppUrlName, QMap<QString, QString>(),
            [&](const void *data, size_t dataSize, const QMap<QString, QString> &headers, int statusCode) {
                Q_UNUSED(headers)
                
                if (statusCode == 200 && data && dataSize > 0) {
                    if (m_cancelDownload) {
                        downloadCompleted = true;
                        downloadLoop.quit();
                        return;
                    }

                    auto now = std::chrono::steady_clock::now();
                    auto elapsed = std::chrono::duration_cast<std::chrono::seconds>(now - last_activity).count();

                    if (elapsed > 5) {
                        qWarning() << "Connection timeout: No data received for 5 seconds";
                        downloadCompleted = true;
                        downloadLoop.quit();
                        return;
                    }

                    last_activity = now;

                    if (m_file->isOpen()) {
                        m_file->write(static_cast<const char*>(data), dataSize);
                    }

                    _load += dataSize;
                    emit sigDownloadProgress(_load, _total, m_fileName, "Connected");

                    downloadSuccess = true;
                } else if (statusCode != 200) {
                    qWarning() << "dApp download failed with status:" << statusCode;
                }
                
                downloadCompleted = true;
                downloadLoop.quit();
            },
            [&](size_t downloaded, size_t total) {
                // Progress callback - can be used for additional progress tracking
                Q_UNUSED(downloaded)
                Q_UNUSED(total)
                // Already handled in response callback for streaming data
            },
            [&](int errorCode, const QString &errorMsg) {
                qWarning() << "dApp download error:" << errorCode << errorMsg;
                downloadCompleted = true;
                downloadLoop.quit();
            });

        downloadLoop.exec();

        if (downloadSuccess && !m_cancelDownload) {
            m_file->flush();
            m_file->close();
            emit sigDownloadCompleted(path);
        } else {
            if(m_reload) {
                emit sigReload();
            } else if(!m_cancelDownload) {
                emit sigDownloadProgress(_load, _total, m_fileName, "Error. Reconnecting");
                emit sigReload();
            }
        }
        
        mtx.lock();
        if(m_file) delete m_file;
        mtx.unlock();

        s_wait_http_req = false;
    });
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

    cli.Get("/wallet/", QMap<QString, QString>(),
        [&](const void *data, size_t dataSize, const QMap<QString, QString> &headers, int statusCode) {
            Q_UNUSED(headers)
            
            if (statusCode == 200 && data && dataSize > 0) {
                responseBody = QString::fromUtf8(static_cast<const char*>(data), dataSize);
                requestSuccess = true;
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
        QRegularExpression rw("[\\w+|\\s+]{,}.zip");
        int lastPos = 0;

        while (true) {
            QRegularExpressionMatch match = rw.match(responseBody, lastPos);
            if (!match.hasMatch()) break;

            lastPos = match.capturedEnd();
            m_bufferFiles.append(match.captured(0));
        }
        m_bufferFiles.removeDuplicates();
        emit sigPluginsListFetched();
    }
}
