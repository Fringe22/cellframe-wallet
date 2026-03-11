#include "NodeGlobals.h"
#include "DapModuleCertificates.h"
#include "DapWalletPathDefines.h"
#include "Modules/DapModulesController.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#include "CellframeNodeConfig.h"
#include "Helpers/CommandKeys.h"
#include "handlers/Core/SessionRegistry.h"
#include <QFile>
#include <QDebug>
#include <QSet>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <algorithm>
#include "DapPlatformNotifier.h"
#include <qqmlcontext.h>
#include <QFileSystemWatcher>
#include <QDir>
#include <QRegularExpression>
#include <QUrl>
DapModuleCertificates::DapModuleCertificates(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_certificatesModel(new DapGenericModel<DapCertificateItem>(this))
    , m_certificatesProxyModel(new DapCertificatesProxyModel(this))
    , m_hashManager(new DapHashManager())
    , m_certListTimer(new QTimer())
{
    m_pathCert = CellframeNodeConfig::instance()->getDefaultCADir() + "/";

    m_certificatesProxyModel->setSourceModel(m_certificatesModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("certificatesModel", m_certificatesProxyModel);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("certSeedManager", m_hashManager);

    connect(m_certListTimer, &QTimer::timeout, this, &DapModuleCertificates::onTimerCheckCertList);

    connect(m_modulesCtrl, &DapModulesController::sigNodeModeChagned, this, &DapModuleCertificates::clearData);

#if !defined(Q_OS_WIN)
    m_filePrefix = "file://";
#else
    m_filePrefix = "file:///";
#endif

    // Ensure wallet CA directories exist at startup
    for(const QString& dir : {Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR,
                               Dap::WalletDefines::WalletStorage::SHARE_CA_DIR})
    {
        QDir d(dir);
        if(!d.exists())
        {
            if(d.mkpath("."))
            {
                qDebug() << "[DapModuleCertificates] Created certificate directory:" << dir;
            }
            else
            {
                qWarning() << "[DapModuleCertificates] Failed to create certificate directory:" << dir
                           << "- certificate operations may fail. Check permissions.";
            }
        }
    }

    qDebug() << "[DapModuleCertificates] Module initialized with original model, getCertificateList and dumpCertificate delegated to Certificate Manager";
}

DapModuleCertificates::~DapModuleCertificates()
{
    delete m_certListTimer;
}

void DapModuleCertificates::setStatusProcessing(bool status)
{
    bool wasProcessing = statusProcessing();
    DapAbstractModule::setStatusProcessing(status);

    if(status)
    {
        startCertificateWatcher();
        if(!wasProcessing)
        {
            qDebug() << "[DapModuleCertificates] Trigger initial getCertificateList on start";
            // Startup initialization - use System session (not user-initiated)
            executeGetCertificateList(CommandExecution::SessionRegistry::instance()->systemSession());
        }
        m_certListTimer->start(TIMEOUT_CHECK_CERT_LIST);
    }
    else
    {
        qDebug() << "[DapModuleCertificates] Stopping processing - disabling certificate watcher";
        m_certListTimer->stop();
        stopCertificateWatcher();
    }
}

// ==================== QML API (UI Session) ====================

void DapModuleCertificates::createCertificate(const QVariantMap& data)
{
    executeCreateCertificate(data, CommandExecution::SessionRegistry::instance()->uiSession());
}

// ==================== Programmatic API (Explicit Session) ====================

void DapModuleCertificates::createCertificate(const QVariantMap& data, CommandExecution::IExecutionSession* session)
{
    executeCreateCertificate(data, session);
}

// ==================== Internal Implementation ====================

void DapModuleCertificates::executeCreateCertificate(const QVariantMap& data, CommandExecution::IExecutionSession* session)
{
    QVariantMap params = data;
    QString storage = params.value("storage").toString();
    params.remove("storage");
    if(storage == "Node")
    {
        AppCommandRunner::runWithSession("CreateCertificateCommand", params, session, this, &DapModuleCertificates::createCertificateSlot);
    }
    else
    {
        params.insert(Dap::KeysParam::PATH_CERT, Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR);
        AppCommandRunner::runWithSession("CreateCertificateDirectCommand", params, session, this, &DapModuleCertificates::createCertificateSlot);
    }
}

void DapModuleCertificates::copyCertificate(const QString& path, const QString& distPath)
{
    executeCopyCertificate(path, distPath, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::copyCertificate(const QString& path, const QString& distPath, CommandExecution::IExecutionSession* session)
{
    executeCopyCertificate(path, distPath, session);
}

void DapModuleCertificates::executeCopyCertificate(const QString& path, const QString& distPath, CommandExecution::IExecutionSession* session)
{
    auto cert = parsePath(path);
    if(!cert.first.isEmpty() && !cert.second.isEmpty())
    {
        QString destinationPath;
        if(distPath == "Node")
        {
            destinationPath = QString::fromStdString(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR);
        }
        else
        {
            destinationPath = Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR;
        }
        // Check if a certificate with the same name already exists in ANY directory (not just destination)
        QVariantMap checkParams;
        checkParams.insert(Dap::KeysParam::CERT_NAME, cert.first);
        if(!dataCheck(checkParams))
        {
            return; // dataCheck already emitted errorMessageSignal
        }

        qDebug() << "[DapModuleCertificates][copy] Copy certificate request";
        QVariantMap request = {{Dap::KeysParam::CERT_NAME, cert.first}
                               ,{Dap::KeysParam::PATH_CERT, cert.second}
                               ,{Dap::KeysParam::PATH_CERT_DIST, destinationPath}};
        AppCommandRunner::runWithSession("CopyCertificateCommand", request, session, this, &DapModuleCertificates::copyCertificateSlot);
    }
    else
    {
        qDebug() << "[DapModuleCertificates][copy] Incorrect certificate path specified";
        emit errorMessageSignal(tr("Incorrect certificate path"));
    }
}

void DapModuleCertificates::exportCertificateToDirectory(const QString& certFilePath, const QString& destinationDir)
{
    if(certFilePath.isEmpty() || destinationDir.isEmpty())
    {
        emit errorMessageSignal(tr("Invalid source or destination path"));
        return;
    }

    QString src = certFilePath;
    if (src.startsWith("file:"))
        src = QUrl(src).toLocalFile();

    QString destDir = destinationDir;
    if (destDir.startsWith("file:"))
        destDir = QUrl(destDir).toLocalFile();

    QFileInfo srcInfo(src);
    if(!srcInfo.exists() || !srcInfo.isFile())
    {
        emit errorMessageSignal(tr("Source certificate file does not exist"));
        return;
    }

    QDir dir(destDir);
    if(!dir.exists())
    {
        if(!dir.mkpath("."))
        {
            emit errorMessageSignal(tr("Cannot create destination directory"));
            return;
        }
    }

    QString destPath = dir.filePath(srcInfo.fileName());
    qDebug() << "[DapModuleCertificates][exportToDir] Copy" << src << "->" << destPath;
    if(QFile::exists(destPath))
    {
        emit errorMessageSignal(tr("Destination file already exists"));
        return;
    }
    bool ok = QFile::copy(src, destPath);
    if(!ok)
    {
        emit errorMessageSignal(tr("Failed to copy certificate"));
        return;
    }

    // Build success result JSON matching createSuccessResult format
    QJsonObject data;
    data.insert("filePath", destPath);
    data.insert("fileName", srcInfo.fileName());
    
    QJsonObject resultData;
    resultData.insert("status", "OK");
    resultData.insert("errorMessage", QString());
    resultData.insert("data", data);
    
    QJsonObject resultObj;
    resultObj.insert("result", resultData);
    QJsonDocument doc(resultObj);
    emit exportCertificateResult(QVariant(doc.toJson()));
}


void DapModuleCertificates::removeCertificate(const QString& path)
{
    executeRemoveCertificate(path, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::removeCertificate(const QString& path, CommandExecution::IExecutionSession* session)
{
    executeRemoveCertificate(path, session);
}

void DapModuleCertificates::executeRemoveCertificate(const QString& path, CommandExecution::IExecutionSession* session)
{
    auto cert = parsePath(path);
    if(!cert.first.isEmpty() && !cert.second.isEmpty())
    {
        qDebug() << "[DapModuleCertificates][remove] Remove certificate request";
        QVariantMap params;
        params.insert(Dap::KeysParam::CERT_NAME, cert.first);
        params.insert(Dap::KeysParam::PATH_CERT, cert.second);
        AppCommandRunner::runWithSession("DeleteCertificateCommand", params, session, this, &DapModuleCertificates::removeCertificateSlot);
    }
    else
    {
        qDebug() << "[DapModuleCertificates][remove] Incorrect certificate path specified";
        emit errorMessageSignal(tr("Incorrect certificate path"));
    }
}

void DapModuleCertificates::exportCertificate(const QString& path)
{
    executeExportCertificate(path, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::exportCertificate(const QString& path, CommandExecution::IExecutionSession* session)
{
    executeExportCertificate(path, session);
}

void DapModuleCertificates::executeExportCertificate(const QString& path, CommandExecution::IExecutionSession* session)
{
    auto cert = parsePath(path);
    if(!cert.first.isEmpty() && !cert.second.isEmpty())
    {
        QVariantMap params;
        params.insert(Dap::KeysParam::CERT_NAME, cert.first);
        params.insert(Dap::KeysParam::PATH_CERT, cert.second);        
        QString destinationPath;
        QString nodeDir = QDir::cleanPath(QString::fromStdString(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR));
        QString clearPath = QDir::cleanPath(path);

        if (!nodeDir.endsWith('/'))
            nodeDir.append('/');

        bool inside = clearPath.startsWith(nodeDir);

        if(inside)
        {
            AppCommandRunner::runWithSession("ExportPublicCertificateToFileCommand", params, session, this, &DapModuleCertificates::exportCertificateSlot);
        }
        else
        {
            params.insert(Dap::KeysParam::PATH_CERT_DIST, Dap::WalletDefines::WalletStorage::SHARE_CA_DIR);
            AppCommandRunner::runWithSession("ExportPublicCertificateToFileDirectCommand", params, session, this, &DapModuleCertificates::exportCertificateSlot);
        }
    }
    else
    {
        qDebug() << "[DapModuleCertificates][remove] Incorrect certificate path specified";
        emit errorMessageSignal(tr("Incorrect certificate path"));
    }
}

void DapModuleCertificates::getCertificateList()
{
    executeGetCertificateList(CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::getCertificateList(CommandExecution::IExecutionSession* session)
{
    executeGetCertificateList(session);
}

void DapModuleCertificates::executeGetCertificateList(CommandExecution::IExecutionSession* session)
{
    QVariantMap params;
    params.insert(Dap::KeysParam::CUSTOM_PATHS, certificateDirectories());
    AppCommandRunner::runWithSession("GetCertificateListCommand", params, session, this, &DapModuleCertificates::getCertificateListSlot);
}

void DapModuleCertificates::dumpCertificate(const QVariantMap& params)
{
    executeDumpCertificate(params, CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::dumpCertificate(const QVariantMap& params, CommandExecution::IExecutionSession* session)
{
    executeDumpCertificate(params, session);
}

void DapModuleCertificates::executeDumpCertificate(const QVariantMap& params, CommandExecution::IExecutionSession* session)
{
    AppCommandRunner::runWithSession("DumpCertificateCommand", params, session, this, &DapModuleCertificates::dumpCertificateSlot);
}

void DapModuleCertificates::generateCsr()
{
    executeGenerateCsr(CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::executeGenerateCsr(CommandExecution::IExecutionSession* session)
{
    QVariantMap params;
    AppCommandRunner::runWithSession("GenerateCsrCommand", params, session, this, &DapModuleCertificates::generateCsrSlot);
}

void DapModuleCertificates::signCsr()
{
    executeSignCsr(CommandExecution::SessionRegistry::instance()->uiSession());
}

void DapModuleCertificates::executeSignCsr(CommandExecution::IExecutionSession* session)
{
    QVariantMap params;
    AppCommandRunner::runWithSession("SignCsrCommand", params, session, this, &DapModuleCertificates::signCsrSlot);
}

bool DapModuleCertificates::dataCheck(const QVariantMap &params)
{
    QString certName = params.value(Dap::KeysParam::CERT_NAME).toString();
    if(certName.isEmpty())
    {
        emit errorMessageSignal(tr("The certificate name is not specified."));
        return false;
    }
    if(!m_certificatesModel)
    {
        qWarning() << "[DapModuleCertificates] [dataCheck] The model is not initialized.";
        return false;
    }
    auto& items = m_certificatesModel->getItems();

    if(items.isEmpty())
    {
        return true;
    }
    auto found = std::find_if(items.begin(), items.end(), [&certName](const DapCertificateItem& item)
        {
        return item.completeBaseName == certName;
    });
    if(found != items.end())
    {
        emit errorMessageSignal(tr("Certificate name already exists"));
        return false;
    }
    return true;
}

// Slots implementation
void DapModuleCertificates::createCertificateSlot(const QVariant &rcvData)
{
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    if (json.contains("error"))
        dapNotifyError(
            tr("Certificate creation failed: %1").arg(json["error"].toObject()["errorMessage"].toString()));
    else
        dapNotifyInfo(tr("Certificate created successfully"));

    emit createCertificateResult(rcvData);
}

void DapModuleCertificates::copyCertificateSlot(const QVariant &rcvData)
{
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    if (json.contains("error"))
        dapNotifyError(
            tr("Certificate copy failed: %1").arg(json["error"].toObject()["errorMessage"].toString()));
    else
        dapNotifyInfo(tr("Certificate copied successfully"));

    emit copyCertificateResult(rcvData);
}

void DapModuleCertificates::removeCertificateSlot(const QVariant &rcvData)
{
    QJsonObject json = QJsonDocument::fromJson(rcvData.toByteArray()).object();
    if (json.contains("error"))
        dapNotifyError(
            tr("Certificate removal failed: %1").arg(json["error"].toObject()["errorMessage"].toString()));
    else
        dapNotifyInfo(tr("Certificate removed successfully"));

    emit removeCertificateResult(rcvData);
}

void DapModuleCertificates::exportCertificateSlot(const QVariant &rcvData)
{
    emit exportCertificateResult(rcvData);
}

void DapModuleCertificates::getCertificateListSlot(const QVariant &rcvData)
{   
    processCertificateListResult(rcvData);
    
    qDebug() << "[DapModuleCertificates] After processing, model rowCount:" << m_certificatesModel->rowCount();
    emit getCertificateListResult(rcvData);
}

void DapModuleCertificates::dumpCertificateSlot(const QVariant &rcvData)
{
    updateCertificateDetails(rcvData);
}

void DapModuleCertificates::generateCsrSlot(const QVariant &rcvData)
{
    emit generateCsrResult(rcvData);
}

void DapModuleCertificates::signCsrSlot(const QVariant &rcvData)
{
    emit signCsrResult(rcvData);
}

QStringList DapModuleCertificates::certificateDirectories() const
{
    QStringList result;

    if(DapNodeMode::getNodeMode()==DapNodeMode::LOCAL)
    {
        result.append(QString::fromStdString(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR));
        result.append(QString::fromStdString(Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR));
    }
    
    result.append(Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR);
    result.append(Dap::WalletDefines::WalletStorage::SHARE_CA_DIR);

    return result;
}

void DapModuleCertificates::startCertificateWatcher()
{
    if(m_certificateWatcher == nullptr)
    {
        m_certificateWatcher = new QFileSystemWatcher(this);
        connect(m_certificateWatcher, &QFileSystemWatcher::directoryChanged,
                this, &DapModuleCertificates::onWatchedDirectoryChanged);
        connect(m_certificateWatcher, &QFileSystemWatcher::fileChanged,
                this, &DapModuleCertificates::onWatchedDirectoryChanged);
    }

    if(!m_certificateWatcher->directories().isEmpty())
    {
        m_certificateWatcher->removePaths(m_certificateWatcher->directories());
    }

    QStringList dirs = certificateDirectories();
    QStringList added;
    for(const QString& d : dirs)
    {
        QDir dir(d);
        if(dir.exists())
        {
            m_certificateWatcher->addPath(d);
            added << d;
        }
    }

    qDebug() << "[DapModuleCertificates] Watcher started for directories:" << added;
}

void DapModuleCertificates::stopCertificateWatcher()
{
    if(m_certificateWatcher)
    {
        if(!m_certificateWatcher->directories().isEmpty())
        {
            m_certificateWatcher->removePaths(m_certificateWatcher->directories());
        }
        m_certificateWatcher->deleteLater();
        m_certificateWatcher = nullptr;
        qDebug() << "[DapModuleCertificates] Watcher stopped";
    }
}

void DapModuleCertificates::onWatchedDirectoryChanged(const QString& path)
{
    Q_UNUSED(path)
    m_lastChange = QDateTime::currentDateTime();
    qDebug() << "[DapModuleCertificates] Filesystem change detected, refreshing certificates";
    // System event - use System session (not user-initiated)
    executeGetCertificateList(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleCertificates::onTimerCheckCertList()
{
    if (m_lastChange.msecsTo(QDateTime::currentDateTime()) < TIMEOUT_CHECK_CERT_LIST)
        return;

    qDebug() << "[DapModuleCertificates] [onTimerCheckCertList] refreshing certificates";
    // Timer event - use System session (background task)
    executeGetCertificateList(CommandExecution::SessionRegistry::instance()->systemSession());
}

void DapModuleCertificates::clearData()
{
    if(m_certificatesModel)
    {
        m_certificatesModel->clear();
    }
}

QString DapModuleCertificates::determinePrivacy(const int accessKeyType) const
{
    if(accessKeyType)
    {
        return "private";
    }
    else
    {
        return "public";
    }

    return "unknown";
}

QString DapModuleCertificates::determineOwnership(const QString& directory) const
{
    if(arePathsEqual(directory, QString::fromStdString(Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR)) ||
        arePathsEqual(directory, QString::fromStdString(Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR)))
    {
        return "node";
    }
    else if(arePathsEqual(directory, Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR) ||
               arePathsEqual(directory, Dap::WalletDefines::WalletStorage::SHARE_CA_DIR))
    {
        return "wallet";
    }
    
    return "unknown";
}

bool DapModuleCertificates::arePathsEqual(const QString &path1, const QString &path2) const
{
    QString norm1 = QDir::cleanPath(path1);
    QString norm2 = QDir::cleanPath(path2);

#ifdef Q_OS_WIN
    return norm1.compare(norm2, Qt::CaseInsensitive) == 0;
#else
    return norm1 == norm2;
#endif
}

DapCertificateItem DapModuleCertificates::createCertificateItem(const QVariantMap& data) const
{
    DapCertificateItem item;
    item.fileName = data.value(Dap::CertKeys::FILE_NAME).toString();
    item.completeBaseName = data.value(Dap::CertKeys::COMPLETE_BASE_NAME).toString();
    item.filePath = data.value(Dap::CertKeys::FILE_PATH).toString();
    item.directory = data.value(Dap::CertKeys::DIRECTORY).toString();
    item.accessKeyType = data.value(Dap::CertKeys::ACCESS_KEY_TYPE).toLongLong();
    item.publicKey = data.value(Dap::CertKeys::PUBLIC_KEY).toString();
    item.isDetailed = false; // This is basic data from GetCertificateListCommand
    
    // Set privacy and ownership based on directory
    item.privacy = determinePrivacy(item.accessKeyType);
    item.ownership = determineOwnership(item.directory);
    
    return item;
}

void DapModuleCertificates::updateCertificateItemWithDetails(DapCertificateItem& item, const QVariantMap& detailData) const
{
    // Update item with detailed data from DumpCertificateCommand (excluding duplicate 'name')
    item.signature = detailData.value(Dap::CertKeys::SIGNATURE).toString();
    item.privateKeySize = detailData.value(Dap::CertKeys::PRIVATE_KEY_SIZE).toLongLong();
    item.publicKeySize = detailData.value(Dap::CertKeys::PUBLIC_KEY_SIZE).toLongLong();
    item.metaSectionCount = detailData.value(Dap::CertKeys::META_SECTION_COUNT).toLongLong();
    item.signatureChainSize = detailData.value(Dap::CertKeys::SIGNATURE_CHAIN_SIZE).toLongLong();
    item.metadata = detailData.value(Dap::CertKeys::METADATA).toList();
    item.publicKey = detailData.value(Dap::CertKeys::PUBLIC_KEY).toString();

    item.isDetailed = true; // Mark as having detailed data
    
    qDebug() << "[DapModuleCertificates] Updated certificate item with details:"
             << "signature:" << item.signature
             << "privateKeySize:" << item.privateKeySize
             << "publicKeySize:" << item.publicKeySize
             << "metaSectionCount:" << item.metaSectionCount;
}

void DapModuleCertificates::processCertificateListResult(const QVariant& result)
{   
    if(!result.isValid())
        return ;

    QJsonDocument replyDoc = QJsonDocument::fromJson(result.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj.contains("errorMessage"))
    {
        QString error = replyObj.value("errorMessage").toString();
        if(!error.isEmpty())
        {
            qWarning() << "[DapModuleCertificates] Error:" << error;
            emit errorMessageSignal(error);
            return;
        }
    }

    QJsonArray certArray;
    QJsonValue resultValue = replyObj.value("result");
    if(!resultValue.isObject())
    {
        qWarning() << "[DapModuleCertificates] 'result' field is not an object";
        return;
    }
    
    QJsonObject resultDataObj = resultValue.toObject();
    if(!resultDataObj.contains("data"))
    {
        qWarning() << "[DapModuleCertificates] No 'data' field found in result";
        return;
    }
    
    QJsonValue dataValue = resultDataObj.value("data");
    if(!dataValue.isArray())
    {
        qWarning() << "[DapModuleCertificates] 'data' field is not an array";
        return;
    }
    
    certArray = dataValue.toArray();
    qDebug() << "[DapModuleCertificates] Found certificate array with" << certArray.size() << "items";
    
    // Create a set of certificate identifiers from the new data for quick lookup
    QSet<QString> newCertificateIds;
    QList<QVariantMap> certificateData;
    
    for(const QJsonValue& certValue : certArray)
    {
        if(certValue.isObject())
        {
            QVariantMap certMap = certValue.toObject().toVariantMap();
            certificateData.append(certMap);
            
            // Create unique identifier: "completeBaseName@directory"
            QString certId = certMap.value("completeBaseName").toString() + "@" + 
                           certMap.value("directory").toString();
            newCertificateIds.insert(certId);
        }
    }

    // Remove certificates from model that are not in the new list
    int removedCount = 0;
    for(int i = m_certificatesModel->rowCount() - 1; i >= 0; --i)  // Iterate backwards to avoid index issues
    {
        const DapCertificateItem& existingItem = m_certificatesModel->getItem(i);
        QString existingId = existingItem.completeBaseName + "@" + existingItem.directory;
        
        if(!newCertificateIds.contains(existingId))
        {
            qDebug() << "[DapModuleCertificates] Removing certificate not in new list:" 
                     << existingItem.completeBaseName << "from" << existingItem.directory;
            m_certificatesModel->remove(i);
            removedCount++;
        }
    }

    // Sort new certificate data alphabetically
    std::sort(certificateData.begin(), certificateData.end(), 
              [](const QVariantMap& a, const QVariantMap& b) {
                  return a.value("completeBaseName").toString() < b.value("completeBaseName").toString();
              });

    // Add or update certificates from the new list
    int addedCount = 0;
    for(const QVariantMap& certData : certificateData)
    {
        DapCertificateItem newItem = createCertificateItem(certData);
        
        bool alreadyExists = false;
        for(int i = 0; i < m_certificatesModel->rowCount(); ++i)
        {
            const DapCertificateItem& existingItem = m_certificatesModel->getItem(i);
            if(existingItem.completeBaseName == newItem.completeBaseName && 
               existingItem.directory == newItem.directory)
            {
                alreadyExists = true;
                qDebug() << "[DapModuleCertificates] Certificate already exists:" 
                         << newItem.completeBaseName << "in" << newItem.directory;
                break;
            }
        }
        
        if(!alreadyExists)
        {
            int insertIndex = 0;
            bool insertIndexFound = false;
            
            for(int i = 0; i < m_certificatesModel->rowCount(); ++i)
            {
                const DapCertificateItem& existingItem = m_certificatesModel->getItem(i);
                
                if(existingItem.completeBaseName > newItem.completeBaseName)
                {
                    insertIndex = i;
                    insertIndexFound = true;
                    break;
                }
                else if(existingItem.completeBaseName == newItem.completeBaseName)
                {
                    insertIndex = i + 1;
                    insertIndexFound = true;
                }
            }
            
            if(!insertIndexFound)
            {
                insertIndex = m_certificatesModel->rowCount();
            }
            
            m_certificatesModel->insert(insertIndex, newItem);
            addedCount++;
        }
    }
    
    qDebug() << "[DapModuleCertificates] Processing complete! Removed" << removedCount 
             << "old certificates, added" << addedCount << "new certificates, total rowCount:" << m_certificatesModel->rowCount();
}

void DapModuleCertificates::updateCertificateDetails(const QVariant& result)
{
    qDebug() << "[DapModuleCertificates] updateCertificateDetails called";
    
    if(!result.isValid())
        return;

    QJsonDocument replyDoc = QJsonDocument::fromJson(result.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj.contains("errorMessage"))
    {
        QString error = replyObj.value("errorMessage").toString();
        if(!error.isEmpty())
        {
            qWarning() << "[DapModuleCertificates] Error:" << error;
            emit errorMessageSignal(error);
            return;
        }
    }

    QJsonValue resultValue = replyObj.value("result");
    if(!resultValue.isObject())
        return;

    QJsonObject resultDataObj = resultValue.toObject();

    if(!resultDataObj.contains("data"))
        return;

    QJsonValue detailsValue = resultDataObj.value("data");
    if(!detailsValue.isObject())
        return;

    QJsonObject detailsObj = detailsValue.toObject();

    QString filePath = detailsObj.value("filePath").toString();
    if(filePath.isEmpty())
        return;

    for(int i = 0; i < m_certificatesModel->rowCount(); ++i)
    {
        DapCertificateItem item = m_certificatesModel->getItem(i);
        if(item.filePath == filePath)
        {
            updateCertificateItemWithDetails(item, detailsObj.toVariantMap());
            m_certificatesModel->set(i, item);
            emit dumUpdated(filePath);
            break;
        }
    }
}

QPair<QString, QString> DapModuleCertificates::parsePath(const QString& filePath)   
{
    // Log selected file path
    qDebug() << "[DapModuleCertificates] Selected file:" << filePath;

    QString tmpFilePath = filePath;
#if defined(Q_OS_WIN)
    tmpFilePath.remove("file:///");
#else
    tmpFilePath.remove("file://");
#endif

    QRegularExpression regular = QRegularExpression(R"(\/([a-zA-Z0-9._-]+)\.dcert)");

    QRegularExpressionMatch match = regular.match(tmpFilePath);
    if(!match.hasMatch())
    {
        qDebug() << "[DapModuleCertificates] unidentified file path";
        return {};
    }

    QString name = match.captured(1);
    return {name, tmpFilePath};
}
