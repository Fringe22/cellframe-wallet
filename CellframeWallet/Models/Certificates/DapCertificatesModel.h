#ifndef DAPCERTIFICATESMODEL_H
#define DAPCERTIFICATESMODEL_H

#include "generic/DapGenericModel.h"
#include "DapCertificateItem.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QVariantMap>

class DapCertificatesModel : public DapGenericModel<DapCertificateItem>
{
    Q_OBJECT

public:
    explicit DapCertificatesModel(QObject* parent = nullptr);
    ~DapCertificatesModel() = default;

    // Certificate query methods
    Q_INVOKABLE bool hasCertificate(const QString& name, const QString& directory) const;
    Q_INVOKABLE int findCertificateIndex(const QString& name, const QString& directory) const;
    Q_INVOKABLE QVariantMap getCertificate(const QString& name, const QString& directory) const;
    
    // Model size and info for QML
    // Q_INVOKABLE int size() const { return rowCount(); }
    // Q_INVOKABLE int count() const { return rowCount(); }
    
    // Data processing methods
    void processCertificateListResult(const QVariant& result);
    void updateCertificateDetails(const QVariant& result);
signals:
    void errorMessageSignal(const QString& message);
private:
    DapCertificateItem createCertificateItem(const QVariantMap& data) const;
    void updateCertificateItemWithDetails(DapCertificateItem& item, const QVariantMap& detailData) const;
};

#endif // DAPCERTIFICATESMODEL_H 
