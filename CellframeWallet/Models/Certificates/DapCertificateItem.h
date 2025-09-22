#ifndef DAPCERTIFICATEITEM_H
#define DAPCERTIFICATEITEM_H

#include <QString>
#include <QVariant>
#include <QMetaType>
#include <QVariantList>
#include <tuple>

// Simple certificate item structure for DapGenericModel
struct DapCertificateItem
{
    // Basic fields from GetCertificateListCommand
    QString fileName;
    QString completeBaseName;
    QString filePath;
    QString directory;
    qint64 accessKeyType = 0;
    
    QString signature;
    qint64 privateKeySize = 0;
    qint64 publicKeySize = 0;
    qint64 metaSectionCount = 0;
    qint64 signatureChainSize = 0;
    QVariantList metadata;  // Array of metadata objects
    
    // Status field
    bool isDetailed = false;  // Whether detailed data from DumpCertificateCommand is loaded
    
    // New fields for privacy and ownership classification
    QString privacy;    // "private" or "public"
    QString ownership;  // "node" or "wallet"

    QString publicKey;
    
    // Define field mappings for DapGenericModel
    static constexpr auto fields()
    {
        return std::make_tuple(
            // Basic fields
            std::make_pair("fileName", &DapCertificateItem::fileName),
            std::make_pair("completeBaseName", &DapCertificateItem::completeBaseName),
            std::make_pair("filePath", &DapCertificateItem::filePath),
            std::make_pair("directory", &DapCertificateItem::directory),
            std::make_pair("accessKeyType", &DapCertificateItem::accessKeyType),
            
            // Extended fields from DumpCertificateCommand
            std::make_pair("signature", &DapCertificateItem::signature),
            std::make_pair("privateKeySize", &DapCertificateItem::privateKeySize),
            std::make_pair("publicKeySize", &DapCertificateItem::publicKeySize),
            std::make_pair("metaSectionCount", &DapCertificateItem::metaSectionCount),
            std::make_pair("signatureChainSize", &DapCertificateItem::signatureChainSize),
            std::make_pair("metadata", &DapCertificateItem::metadata),
            
            // Status and classification fields
            std::make_pair("isDetailed", &DapCertificateItem::isDetailed),
            std::make_pair("privacy", &DapCertificateItem::privacy),
            std::make_pair("ownership", &DapCertificateItem::ownership),
            std::make_pair("publicKey", &DapCertificateItem::publicKey)
        );
    }
    
    // Methods required by DapGenericModel
    QVariant getFieldValue(const QString& fieldName) const
    {
        if(fieldName == "fileName") return fileName;
        else if(fieldName == "completeBaseName") return completeBaseName;
        else if(fieldName == "filePath") return filePath;
        else if(fieldName == "directory") return directory;
        else if(fieldName == "accessKeyType") return accessKeyType;
        else if(fieldName == "signature") return signature;
        else if(fieldName == "privateKeySize") return privateKeySize;
        else if(fieldName == "publicKeySize") return publicKeySize;
        else if(fieldName == "metaSectionCount") return metaSectionCount;
        else if(fieldName == "signatureChainSize") return signatureChainSize;
        else if(fieldName == "metadata") return QVariant::fromValue(metadata);
        else if(fieldName == "isDetailed") return isDetailed;
        else if(fieldName == "privacy") return privacy;
        else if(fieldName == "ownership") return ownership;
        else if(fieldName == "publicKey") return publicKey;
        return QVariant();
    }
    
    bool setFieldValue(const QString& fieldName, const QVariant& value)
    {
        if(fieldName == "fileName") { fileName = value.toString(); return true; }
        else if(fieldName == "completeBaseName") { completeBaseName = value.toString(); return true; }
        else if(fieldName == "filePath") { filePath = value.toString(); return true; }
        else if(fieldName == "directory") { directory = value.toString(); return true; }
        else if(fieldName == "accessKeyType") { accessKeyType = value.toLongLong(); return true; }
        else if(fieldName == "signature") { signature = value.toString(); return true; }
        else if(fieldName == "privateKeySize") { privateKeySize = value.toLongLong(); return true; }
        else if(fieldName == "publicKeySize") { publicKeySize = value.toLongLong(); return true; }
        else if(fieldName == "metaSectionCount") { metaSectionCount = value.toLongLong(); return true; }
        else if(fieldName == "signatureChainSize") { signatureChainSize = value.toLongLong(); return true; }
        else if(fieldName == "metadata") { metadata = value.toList(); return true; }
        else if(fieldName == "isDetailed") { isDetailed = value.toBool(); return true; }
        else if(fieldName == "privacy") { privacy = value.toString(); return true; }
        else if(fieldName == "ownership") { ownership = value.toString(); return true; }
        else if(fieldName == "publicKey") { publicKey = value.toString(); return true; }
        return false;
    }
    
    // Equality operator for duplicate checking (by name and directory)
    bool operator==(const DapCertificateItem& other) const
    {
        return (completeBaseName == other.completeBaseName) && 
               (directory == other.directory);
    }
};

// Register with Qt's meta-object system
Q_DECLARE_METATYPE(DapCertificateItem)

#endif // DAPCERTIFICATEITEM_H 
