/**
  * @file DapModuleCertificates.cpp
  * @author Mikhail Shilenko
  * @date 2023-06-30
  * @brief Implementation of certificates module
  */

#include "DapModuleCertificates.h"
#include "DapWalletPathDefines.h"
#include "Modules/DapModulesController.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "CellframeNodeConfig.h"
#include "../../../cellframe-ui-sdk/wallet/Helpers/CommandKeys.h"
#include <QFile>
#include <QDebug>
#include <QSet>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <algorithm>
#include <qqmlcontext.h>

DapModuleCertificates::DapModuleCertificates(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_certificatesModel(new DapGenericModel<DapCertificateItem>(this))
    , m_certificatesProxyModel(new DapCertificatesProxyModel(this))
{
    m_pathCert = CellframeNodeConfig::instance()->getDefaultCADir() + "/";

    // Connect proxy model to source model
    m_certificatesProxyModel->setSourceModel(m_certificatesModel);
    
    // Register models in QML context
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("certificatesModel", m_certificatesProxyModel);

#if !defined(Q_OS_WIN)
    m_filePrefix = "file://";
#else
    m_filePrefix = "file:///";
#endif

    qDebug() << "[DapModuleCertificates] Module initialized with generic certificates model";
}

void DapModuleCertificates::generateCertificate()
{
    QVariantMap params;
    DapTaskRunner::run("CreateCertificateCommand", params, this, &DapModuleCertificates::generateCertificateSlot);
}

void DapModuleCertificates::importCertificate()
{
    QVariantMap params;
    DapTaskRunner::run("ImportCertificateCommand", params, this, &DapModuleCertificates::importCertificateSlot);
}

void DapModuleCertificates::copyCertificate(int index)
{
    QVariantMap params;
    // params["index"] = index;
    DapTaskRunner::run("CopyCertificateCommand", params, this, &DapModuleCertificates::copyCertificateSlot);
}

void DapModuleCertificates::removeCertificate(int index)
{
    QVariantMap params;
    // params["index"] = index;
    DapTaskRunner::run("RemoveCertificateCommand", params, this, &DapModuleCertificates::removeCertificateSlot);
}

void DapModuleCertificates::exportCertificate(int index)
{
    QVariantMap params;
    // params["index"] = index;
    DapTaskRunner::run("ExportCertificateCommand", params, this, &DapModuleCertificates::exportCertificateSlot);
}

void DapModuleCertificates::getCertificateList()
{
    QVariantMap params;
    params.insert(Dap::KeysParam::CUSTOM_PATHS, QStringList{
                                                    Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR,
                                                    Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR,
                                                    Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR,
                                                    Dap::WalletDefines::WalletStorage::SHARE_CA_DIR
                                                });
    DapTaskRunner::run("GetCertificateListCommand", params, this, &DapModuleCertificates::getCertificateListSlot);
}

void DapModuleCertificates::dumpCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("DumpCertificateCommand", params, this, &DapModuleCertificates::dumpCertificateSlot);
}

void DapModuleCertificates::generateCsr()
{
    QVariantMap params;
    DapTaskRunner::run("GenerateCsrCommand", params, this, &DapModuleCertificates::generateCsrSlot);
}

void DapModuleCertificates::signCsr()
{
    QVariantMap params;
    DapTaskRunner::run("SignCsrCommand", params, this, &DapModuleCertificates::signCsrSlot);
}

// Slots implementation
void DapModuleCertificates::generateCertificateSlot(const QVariant &rcvData)
{
    emit generateCertificateResult(rcvData);
}

void DapModuleCertificates::importCertificateSlot(const QVariant &rcvData)
{
    emit importCertificateResult(rcvData);
}

void DapModuleCertificates::copyCertificateSlot(const QVariant &rcvData)
{
    emit copyCertificateResult(rcvData);
}

void DapModuleCertificates::removeCertificateSlot(const QVariant &rcvData)
{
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
    emit dumpCertificateResult(rcvData);
}

void DapModuleCertificates::generateCsrSlot(const QVariant &rcvData)
{
    emit generateCsrResult(rcvData);
}

void DapModuleCertificates::signCsrSlot(const QVariant &rcvData)
{
    emit signCsrResult(rcvData);
}

// ==================== Methods transferred from DapCertificatesModel ====================

QString DapModuleCertificates::determinePrivacy(const QString& directory) const
{
    if(directory == Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR ||
       directory == Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR)
    {
        return "private";
    }
    else if(directory == Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR ||
            directory == Dap::WalletDefines::WalletStorage::SHARE_CA_DIR)
    {
        return "public";
    }

    return "unknown";
}

QString DapModuleCertificates::determineOwnership(const QString& directory) const
{
    if(directory == Dap::UiSdkDefines::CellframeNode::DEFAULT_CA_DIR ||
       directory == Dap::UiSdkDefines::CellframeNode::SHARE_CA_DIR)
    {
        return "node";
    }
    else if(directory == Dap::WalletDefines::WalletStorage::DEFAULT_CA_DIR ||
            directory == Dap::WalletDefines::WalletStorage::SHARE_CA_DIR)
    {
        return "wallet";
    }
    
    return "unknown";
}

DapCertificateItem DapModuleCertificates::createCertificateItem(const QVariantMap& data) const
{
    DapCertificateItem item;
    item.fileName = data.value(Dap::CertKeys::FILE_NAME).toString();
    item.completeBaseName = data.value(Dap::CertKeys::COMPLETE_BASE_NAME).toString();
    item.filePath = data.value(Dap::CertKeys::FILE_PATH).toString();
    item.directory = data.value(Dap::CertKeys::DIRECTORY).toString();
    item.accessKeyType = data.value(Dap::CertKeys::ACCESS_KEY_TYPE).toLongLong();
    item.isDetailed = false; // This is basic data from GetCertificateListCommand
    
    // Set privacy and ownership based on directory
    item.privacy = determinePrivacy(item.directory);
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
        if(!error.isEmpty()) {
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
            qDebug() << "[DapModuleCertificates] Inserted certificate at index" << insertIndex << ":" 
                     << newItem.completeBaseName << "from" << newItem.directory 
                     << "privacy:" << newItem.privacy << "ownership:" << newItem.ownership;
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
        if(!error.isEmpty()) {
            qWarning() << "[DapModuleCertificates] Error:" << error;
            emit errorMessageSignal(error);
            return;
        }
    }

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
    if(!dataValue.isObject())
    {
        qWarning() << "[DapModuleCertificates] 'data' field is not an object";
        return;
    }
    
    QVariantMap detailData = dataValue.toObject().toVariantMap();
    
    QString filePath = detailData.value("filePath").toString();
    if(filePath.isEmpty())
    {
        qWarning() << "[DapModuleCertificates] No filePath found in detail data";
        return;
    }

    qDebug() << "[DapModuleCertificates] Looking for certificate with filePath:" << filePath;

    int foundIndex = -1;
    for(int i = 0; i < m_certificatesModel->rowCount(); ++i)
    {
        const DapCertificateItem& item = m_certificatesModel->getItem(i);
        if(item.filePath == filePath)
        {
            foundIndex = i;
            break;
        }
    }

    if(foundIndex == -1)
    {
        qWarning() << "[DapModuleCertificates] Certificate not found in model with filePath:" << filePath;
        return;
    }

    qDebug() << "[DapModuleCertificates] Found certificate at index:" << foundIndex;

    m_certificatesModel->modifyItem(foundIndex, [this, &detailData](DapCertificateItem& item) {
        updateCertificateItemWithDetails(item, detailData);
        emit dumUpdated(item.filePath);
    });

    qDebug() << "[DapModuleCertificates] Updated certificate details for filePath:" << filePath;
}
