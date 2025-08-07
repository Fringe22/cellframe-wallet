#include "DapCertificatesModel.h"
#include "../../../cellframe-ui-sdk/wallet/Helpers/CommandKeys.h"
#include <QDebug>
#include <algorithm>

DapCertificatesModel::DapCertificatesModel(QObject* parent)
    : DapGenericModel<DapCertificateItem>(parent)
{
    qDebug() << "[DapCertificatesModel] Certificates model initialized";
    
    // Debug role names
    QHash<int, QByteArray> roles = roleNames();
    qDebug() << "[DapCertificatesModel] Available roles:";
    for (auto it = roles.begin(); it != roles.end(); ++it) {
        qDebug() << "  Role" << it.key() << ":" << it.value();
    }
}

bool DapCertificatesModel::hasCertificate(const QString& name, const QString& directory) const
{
    return findCertificateIndex(name, directory) >= 0;
}

int DapCertificatesModel::findCertificateIndex(const QString& name, const QString& directory) const
{
    for(int i = 0; i < size(); ++i)
    {
        const DapCertificateItem& item = getItem(i);
        if(item.completeBaseName == name && item.directory == directory)
        {
            return i;
        }
    }
    return -1;
}

QVariantMap DapCertificatesModel::getCertificate(const QString& name, const QString& directory) const
{
    int index = findCertificateIndex(name, directory);
    if(index >= 0)
    {
        return getObject(index);
    }
    return QVariantMap();
}

void DapCertificatesModel::processCertificateListResult(const QVariant& result)
{   
    if(!result.isValid())
        return ;

    QJsonDocument replyDoc = QJsonDocument::fromJson(result.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj.contains("errorMessage"))
    {
        QString error = replyObj.value("errorMessage").toString();
        if(!error.isEmpty()) emit errorMessageSignal(error);
        return;
    }

    QJsonArray certArray;
    QJsonValue resultValue = replyObj.value("result");
    if(!resultValue.isObject())
    {
        qWarning() << "[DapCertificatesModel] 'result' field is not an object";
        return;
    }
    
    QJsonObject resultDataObj = resultValue.toObject();
    if(!resultDataObj.contains("data"))
    {
        qWarning() << "[DapCertificatesModel] No 'data' field found in result";
        return;
    }
    
    QJsonValue dataValue = resultDataObj.value("data");
    if(!dataValue.isArray())
    {
        qWarning() << "[DapCertificatesModel] 'data' field is not an array";
        return;
    }
    
    certArray = dataValue.toArray();
    qDebug() << "[DapCertificatesModel] Found certificate array with" << certArray.size() << "items";
    
    if(certArray.isEmpty())
    {
        qDebug() << "[DapCertificatesModel] No certificates found in result";
        return;
    }
    
    QList<QVariantMap> certificateData;
    for(const QJsonValue& certValue : certArray)
    {
        if(certValue.isObject())
        {
            certificateData.append(certValue.toObject().toVariantMap());
        }
    }

    std::sort(certificateData.begin(), certificateData.end(), 
              [](const QVariantMap& a, const QVariantMap& b) {
                  return a.value("completeBaseName").toString() < b.value("completeBaseName").toString();
              });

    int addedCount = 0;
    for(const QVariantMap& certData : certificateData)
    {
        DapCertificateItem newItem = createCertificateItem(certData);
        
        // Check if certificate with same name AND same directory already exists
        bool alreadyExists = false;
        for(int i = 0; i < rowCount(); ++i)
        {
            const DapCertificateItem& existingItem = getItem(i);
            if(existingItem.completeBaseName == newItem.completeBaseName && 
               existingItem.directory == newItem.directory)
            {
                alreadyExists = true;
                qDebug() << "[DapCertificatesModel] Certificate already exists:" 
                         << newItem.completeBaseName << "in" << newItem.directory;
                break;
            }
        }
        
        // Add only if not exists with same name AND directory
        if(!alreadyExists)
        {
            // Find correct insertion position to maintain sorting
            int insertIndex = 0;
            bool insertIndexFound = false;
            
            for(int i = 0; i < rowCount(); ++i)
            {
                const DapCertificateItem& existingItem = getItem(i);
                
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
                insertIndex = rowCount();
            }
            
            insert(insertIndex, newItem);
            addedCount++;
            qDebug() << "[DapCertificatesModel] Inserted certificate at index" << insertIndex << ":" 
                     << newItem.completeBaseName << "from" << newItem.directory;
        }
    }
    
    qDebug() << "[DapCertificatesModel] Processing complete! Added" << addedCount << "new certificates, total rowCount:" << rowCount();
}

void DapCertificatesModel::updateCertificateDetails(const QVariant& result)
{
    qDebug() << "[DapCertificatesModel] updateCertificateDetails called";
    
    if(!result.isValid())
        return;

    QJsonDocument replyDoc = QJsonDocument::fromJson(result.toByteArray());
    QJsonObject replyObj = replyDoc.object();

    if(replyObj.contains("errorMessage"))
    {
        QString error = replyObj.value("errorMessage").toString();
        if(!error.isEmpty()) emit errorMessageSignal(error);
        return;
    }

    QJsonValue resultValue = replyObj.value("result");
    if(!resultValue.isObject())
    {
        qWarning() << "[DapCertificatesModel] 'result' field is not an object";
        return;
    }
    
    QJsonObject resultDataObj = resultValue.toObject();
    if(!resultDataObj.contains("data"))
    {
        qWarning() << "[DapCertificatesModel] No 'data' field found in result";
        return;
    }

    QJsonValue dataValue = resultDataObj.value("data");
    if(!dataValue.isObject())
    {
        qWarning() << "[DapCertificatesModel] 'data' field is not an object";
        return;
    }
    
    QVariantMap detailData = dataValue.toObject().toVariantMap();
    
    QString filePath = detailData.value("filePath").toString();
    if(filePath.isEmpty())
    {
        qWarning() << "[DapCertificatesModel] No filePath found in detail data";
        return;
    }

    qDebug() << "[DapCertificatesModel] Looking for certificate with filePath:" << filePath;

    int foundIndex = -1;
    for(int i = 0; i < rowCount(); ++i)
    {
        const DapCertificateItem& item = getItem(i);
        if(item.filePath == filePath)
        {
            foundIndex = i;
            break;
        }
    }

    if(foundIndex == -1)
    {
        qWarning() << "[DapCertificatesModel] Certificate not found in model with filePath:" << filePath;
        return;
    }

    qDebug() << "[DapCertificatesModel] Found certificate at index:" << foundIndex;

    modifyItem(foundIndex, [this, &detailData](DapCertificateItem& item) {
        updateCertificateItemWithDetails(item, detailData);
    });

    qDebug() << "[DapCertificatesModel] Updated certificate details for filePath:" << filePath;
    
    emit dataChanged(index(foundIndex, 0), index(foundIndex, 0));
}

DapCertificateItem DapCertificatesModel::createCertificateItem(const QVariantMap& data) const
{
    DapCertificateItem item;
    item.fileName = data.value(Dap::CertKeys::FILE_NAME).toString();
    item.completeBaseName = data.value(Dap::CertKeys::COMPLETE_BASE_NAME).toString();
    item.filePath = data.value(Dap::CertKeys::FILE_PATH).toString();
    item.directory = data.value(Dap::CertKeys::DIRECTORY).toString();
    item.accessKeyType = data.value(Dap::CertKeys::ACCESS_KEY_TYPE).toLongLong();
    item.isDetailed = false; // This is basic data from GetCertificateListCommand
    return item;
}

void DapCertificatesModel::updateCertificateItemWithDetails(DapCertificateItem& item, const QVariantMap& detailData) const
{
    // Update item with detailed data from DumpCertificateCommand (excluding duplicate 'name')
    item.signature = detailData.value(Dap::CertKeys::SIGNATURE).toString();
    item.privateKeySize = detailData.value(Dap::CertKeys::PRIVATE_KEY_SIZE).toLongLong();
    item.publicKeySize = detailData.value(Dap::CertKeys::PUBLIC_KEY_SIZE).toLongLong();
    item.metaSectionCount = detailData.value(Dap::CertKeys::META_SECTION_COUNT).toLongLong();
    item.signatureChainSize = detailData.value(Dap::CertKeys::SIGNATURE_CHAIN_SIZE).toLongLong();
    item.metadata = detailData.value(Dap::CertKeys::METADATA).toList();
    item.isDetailed = true; // Mark as having detailed data
    
    qDebug() << "[DapCertificatesModel] Updated certificate item with details:"
             << "signature:" << item.signature
             << "privateKeySize:" << item.privateKeySize
             << "publicKeySize:" << item.publicKeySize
             << "metaSectionCount:" << item.metaSectionCount;
} 
