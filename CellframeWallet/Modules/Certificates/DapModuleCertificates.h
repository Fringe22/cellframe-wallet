#ifndef DAPMODULECERTIFICATES_H
#define DAPMODULECERTIFICATES_H

#include "../../Models/Certificates/DapCertificatesModel.h"
#include "Modules/DapAbstractModule.h"

class DapModuleCertificates : public DapAbstractModule
{
    Q_OBJECT

public:
    explicit DapModuleCertificates(DapModulesController *parent);

    Q_INVOKABLE void generateCertificate();
    Q_INVOKABLE void importCertificate();
    Q_INVOKABLE void copyCertificate(int index);
    Q_INVOKABLE void removeCertificate(int index);
    Q_INVOKABLE void exportCertificate(int index);
    Q_INVOKABLE void getCertificateList();

    Q_INVOKABLE void dumpCertificate(const QVariantMap& params);

    Q_INVOKABLE void generateCsr();
    Q_INVOKABLE void signCsr();

    DapCertificatesModel* certificatesModel() const { return m_certificatesModel; }

signals:
    void generateCertificateResult(const QVariant &rcvData);
    void importCertificateResult(const QVariant &rcvData);
    void copyCertificateResult(const QVariant &rcvData);
    void removeCertificateResult(const QVariant &rcvData);
    void exportCertificateResult(const QVariant &rcvData);
    void getCertificateListResult(const QVariant &rcvData);

    void dumpCertificateResult(const QVariant &rcvData);

    void generateCsrResult(const QVariant &rcvData);
    void signCsrResult(const QVariant &rcvData);

private slots:
    void generateCertificateSlot(const QVariant &rcvData);
    void importCertificateSlot(const QVariant &rcvData);
    void copyCertificateSlot(const QVariant &rcvData);
    void removeCertificateSlot(const QVariant &rcvData);
    void exportCertificateSlot(const QVariant &rcvData);
    void getCertificateListSlot(const QVariant &rcvData);

    void dumpCertificateSlot(const QVariant &rcvData);

    void generateCsrSlot(const QVariant &rcvData);
    void signCsrSlot(const QVariant &rcvData);

private:
    DapCertificatesModel* m_certificatesModel;
    QString m_pathCert;
    QString m_filePrefix;
};

#endif // DAPMODULECERTIFICATES_H
