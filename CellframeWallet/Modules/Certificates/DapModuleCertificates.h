#ifndef DAPMODULECERTIFICATES_H
#define DAPMODULECERTIFICATES_H

#include <QObject>
#include <QWidget>
#include <QDebug>

#include "DapServiceController.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"

class DapModuleCertificates : public DapAbstractModule
{
    Q_OBJECT
public:
    enum Commands{
        UnknownCommand = 0,
        GetCertificateList,        // ✅ Fixed typo
        CreateCertificate,
        DumpCertificate,           // ✅ Fixed typo
        ImportCertificate,
        ExportPublicCertificateToFile,
        ExportPublicCertificateToMempool,
        AddSignatureToCertificate,
        DeleteCertificate,
        UpdateCertificateList,
        PkeyShow,
        MoveCertificate
    };
    Q_ENUM(Commands);

    explicit DapModuleCertificates(DapModulesController *parent);
    Q_INVOKABLE void import(QString); // Existing method

    // Individual command methods for QML (unified params)
    Q_INVOKABLE void getCertificateList(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void createCertificate(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void dumpCertificate(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void importCertificate(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void exportPublicCertificateToFile(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void exportPublicCertificateToMempool(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void addSignatureToCertificate(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void deleteCertificate(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void updateCertificateList(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void pkeyShow(const QVariantMap& params = QVariantMap());
    Q_INVOKABLE void moveCertificate(const QVariantMap& params = QVariantMap());

signals:
    // Individual signals for each certificate command
    void getCertificateListResult(const QVariant& result);
    void createCertificateResult(const QVariant& result);
    void dumpCertificateResult(const QVariant& result);
    void importCertificateResult(const QVariant& result);
    void exportPublicCertificateToFileResult(const QVariant& result);
    void exportPublicCertificateToMempoolResult(const QVariant& result);
    void addSignatureToCertificateResult(const QVariant& result);
    void deleteCertificateResult(const QVariant& result);
    void updateCertificateListResult(const QVariant& result);
    void pkeyShowResult(const QVariant& result);
    void moveCertificateResult(const QVariant& result);

    // Existing import signal (keep for compatibility)
    void signalImportFinished(QVariant status);

private slots:
    // Individual slots for each certificate command
    void getCertificateListSlot(const QVariant& result);
    void createCertificateSlot(const QVariant& result);
    void dumpCertificateSlot(const QVariant& result);
    void importCertificateSlot(const QVariant& result);
    void exportPublicCertificateToFileSlot(const QVariant& result);
    void exportPublicCertificateToMempoolSlot(const QVariant& result);
    void addSignatureToCertificateSlot(const QVariant& result);
    void deleteCertificateSlot(const QVariant& result);
    void updateCertificateListSlot(const QVariant& result);
    void pkeyShowSlot(const QVariant& result);
    void moveCertificateSlot(const QVariant& result);

private:
    QString m_pathCert;
    QString m_filePrefix;
};

#endif // DAPMODULECERTIFICATES_H
