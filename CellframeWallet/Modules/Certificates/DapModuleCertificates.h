#ifndef DAPMODULECERTIFICATES_H
#define DAPMODULECERTIFICATES_H

#include "Models/Certificates/DapCertificatesProxyModel.h"
#include "Models/Certificates/DapCertificateItem.h"
#include "generic/DapGenericModel.h"
#include "Helpers/DapPathDefines.h"
#include "DapWalletPathDefines.h"
#include "Modules/DapAbstractModule.h"
#include <QFileSystemWatcher>
#include "Workers/HashManager/DapHashManager.h"

class DapModulesController;

// Forward declaration for session support
namespace CommandExecution {
    class IExecutionSession;
}

class DapModuleCertificates : public DapAbstractModule
{
    Q_OBJECT

public:
    explicit DapModuleCertificates(DapModulesController *parent);
    ~DapModuleCertificates();

    // ==================== QML API (uses UI session) ====================
    Q_INVOKABLE void createCertificate(const QVariantMap& data);
    Q_INVOKABLE void copyCertificate(const QString& path, const QString& distPath);
    Q_INVOKABLE void removeCertificate(const QString& path);
    Q_INVOKABLE void exportCertificate(const QString& path);
    Q_INVOKABLE void exportCertificateToDirectory(const QString& certFilePath, const QString& destinationDir);
    Q_INVOKABLE void getCertificateList();

    Q_INVOKABLE void dumpCertificate(const QVariantMap& params);

    Q_INVOKABLE void generateCsr();
    Q_INVOKABLE void signCsr();

    Q_INVOKABLE bool dataCheck(const QVariantMap& params);

    // ==================== Programmatic API (explicit session) ====================
    // For Web3, background tasks, or other modules that need to specify session
    void createCertificate(const QVariantMap& data, CommandExecution::IExecutionSession* session);
    void copyCertificate(const QString& path, const QString& distPath, CommandExecution::IExecutionSession* session);
    void removeCertificate(const QString& path, CommandExecution::IExecutionSession* session);
    void exportCertificate(const QString& path, CommandExecution::IExecutionSession* session);
    void getCertificateList(CommandExecution::IExecutionSession* session);
    void dumpCertificate(const QVariantMap& params, CommandExecution::IExecutionSession* session);

    DapGenericModel<DapCertificateItem>* certificatesModel() const { return m_certificatesModel; }
    DapCertificatesProxyModel* certificatesProxyModel() const { return m_certificatesProxyModel; }
    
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

    void onWatchedDirectoryChanged(const QString& path);
    void onTimerCheckCertList();

    void clearData();
private:
    // ==================== Internal implementation (with session) ====================
    void executeCreateCertificate(const QVariantMap& data, CommandExecution::IExecutionSession* session);
    void executeCopyCertificate(const QString& path, const QString& distPath, CommandExecution::IExecutionSession* session);
    void executeRemoveCertificate(const QString& path, CommandExecution::IExecutionSession* session);
    void executeExportCertificate(const QString& path, CommandExecution::IExecutionSession* session);
    void executeGetCertificateList(CommandExecution::IExecutionSession* session);
    void executeDumpCertificate(const QVariantMap& params, CommandExecution::IExecutionSession* session);
    void executeGenerateCsr(CommandExecution::IExecutionSession* session);
    void executeSignCsr(CommandExecution::IExecutionSession* session);

    void processCertificateListResult(const QVariant& result);
    void updateCertificateDetails(const QVariant& result);
    QString determinePrivacy(const int accessKeyType) const;
    QString determineOwnership(const QString& directory) const;
    bool arePathsEqual(const QString& path1, const QString& path2) const;
    DapCertificateItem createCertificateItem(const QVariantMap& data) const;
    void updateCertificateItemWithDetails(DapCertificateItem& item, const QVariantMap& detailData) const;

    QStringList certificateDirectories() const;

    void startCertificateWatcher();
    void stopCertificateWatcher();

    QPair<QString, QString> parsePath(const QString& filePath);

private:
    DapGenericModel<DapCertificateItem>* m_certificatesModel;
    DapCertificatesProxyModel* m_certificatesProxyModel;
    DapHashManager* m_hashManager = nullptr;
    QString m_pathCert;
    QString m_filePrefix;
    
    QFileSystemWatcher* m_certificateWatcher = nullptr;
    QTimer *m_certListTimer = nullptr;
    QDateTime m_lastChange;

    const int TIMEOUT_CHECK_CERT_LIST = 5000;
};

#endif // DAPMODULECERTIFICATES_H
