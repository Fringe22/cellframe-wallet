#ifndef DAPMODULECERTIFICATES_H
#define DAPMODULECERTIFICATES_H

#include "Models/Certificates/DapCertificatesProxyModel.h"
#include "Models/Certificates/DapCertificateItem.h"
#include "generic/DapGenericModel.h"
#include "Helpers/DapPathDefines.h"
#include "DapWalletPathDefines.h"
#include "Modules/DapAbstractModule.h"
#include <QFileSystemWatcher>

class DapModulesController;

class DapModuleCertificates : public DapAbstractModule
{
    Q_OBJECT

public:
    explicit DapModuleCertificates(DapModulesController *parent);

    Q_INVOKABLE void createCertificate(const QVariantMap& data);
    Q_INVOKABLE void copyCertificate(const QString& path, const QString& distPath);
    Q_INVOKABLE void removeCertificate(const QString& path);
    Q_INVOKABLE void exportCertificate(const QString& path);
    Q_INVOKABLE void getCertificateList();

    Q_INVOKABLE void dumpCertificate(const QVariantMap& params);

    Q_INVOKABLE void generateCsr();
    Q_INVOKABLE void signCsr();

    DapGenericModel<DapCertificateItem>* certificatesModel() const { return m_certificatesModel; }
    DapCertificatesProxyModel* certificatesProxyModel() const { return m_certificatesProxyModel; }
    
    // Override virtual function from DapAbstractModule
    void setStatusProcessing(bool status) override;

signals:
    void createCertificateResult(const QVariant &rcvData);
    void copyCertificateResult(const QVariant &rcvData);
    void removeCertificateResult(const QVariant &rcvData);
    void exportCertificateResult(const QVariant &rcvData);
    void getCertificateListResult(const QVariant &rcvData);

    void dumpCertificateResult(const QVariant &rcvData);

    void generateCsrResult(const QVariant &rcvData);
    void signCsrResult(const QVariant &rcvData);
    
    // Error handling signal from transferred methods
    void errorMessageSignal(const QString& message);
    void dumUpdated(const QString& filePath);

private slots:
    void createCertificateSlot(const QVariant &rcvData);
    void copyCertificateSlot(const QVariant &rcvData);
    void removeCertificateSlot(const QVariant &rcvData);
    void exportCertificateSlot(const QVariant &rcvData);
    void getCertificateListSlot(const QVariant &rcvData);

    void dumpCertificateSlot(const QVariant &rcvData);

    void generateCsrSlot(const QVariant &rcvData);
    void signCsrSlot(const QVariant &rcvData);

    // Slot for filesystem watcher
    void onWatchedDirectoryChanged(const QString& path);

private:
    DapGenericModel<DapCertificateItem>* m_certificatesModel;
    DapCertificatesProxyModel* m_certificatesProxyModel;
    QString m_pathCert;
    QString m_filePrefix;
    
    // Methods transferred from DapCertificatesModel
    void processCertificateListResult(const QVariant& result);
    void updateCertificateDetails(const QVariant& result);
    QString determinePrivacy(const int accessKeyType) const;
    QString determineOwnership(const QString& directory) const;
    DapCertificateItem createCertificateItem(const QVariantMap& data) const;
    void updateCertificateItemWithDetails(DapCertificateItem& item, const QVariantMap& detailData) const;

    // Directories provider used by certificate list and watcher
    QStringList certificateDirectories() const;

    // Filesystem watcher helpers
    void startCertificateWatcher();
    void stopCertificateWatcher();

    QFileSystemWatcher* m_certificateWatcher{nullptr};

    // Helper to parse certificate path and extract name
    QPair<QString, QString> parsePath(const QString& filePath);
};

#endif // DAPMODULECERTIFICATES_H
