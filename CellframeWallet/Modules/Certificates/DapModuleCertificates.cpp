#include "DapModuleCertificates.h"
#include "DapWalletPathDefines.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "CellframeNodeConfig.h"
#include <QFile>

DapModuleCertificates::DapModuleCertificates(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_pathCert(CellframeNodeConfig::instance()->getDefaultCADir() + "/")
{

#if !defined(Q_OS_WIN)
    m_filePrefix = "file://";
#else
    m_filePrefix = "file:///";
#endif

}

void DapModuleCertificates::import(QString path)
{
    QString name = path.split("/").last();
    path.remove(m_filePrefix);
    bool status = QFile::copy(path,m_pathCert+name);
    emit signalImportFinished(status ? "OK" : "FAIL");
}

void DapModuleCertificates::getCertificateList(const QVariantMap& params)
{
    DapTaskRunner::run("GetCertificateListCommand", params, this, &DapModuleCertificates::getCertificateListSlot);
}

void DapModuleCertificates::createCertificate(const QVariantMap& params)
{
    QVariantMap request = params;
    request.insert(Dap::KeysParam::PATH_CERT, Dap::WalletDefines::WalletStorage::CA_PATH);
    DapTaskRunner::run("CreateCertificateDirectCommand", request, this, &DapModuleCertificates::createCertificateSlot);
}

void DapModuleCertificates::dumpCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("DumpCertificateCommand", params, this, &DapModuleCertificates::dumpCertificateSlot);
}

void DapModuleCertificates::importCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("ImportCertificateCommand", params, this, &DapModuleCertificates::importCertificateSlot);
}

void DapModuleCertificates::exportPublicCertificateToFile(const QVariantMap& params)
{
    DapTaskRunner::run("ExportPublicCertificateToFileCommand", params, this, &DapModuleCertificates::exportPublicCertificateToFileSlot);
}

void DapModuleCertificates::exportPublicCertificateToMempool(const QVariantMap& params)
{
    DapTaskRunner::run("ExportPublicCertificateToMempoolCommand", params, this, &DapModuleCertificates::exportPublicCertificateToMempoolSlot);
}

void DapModuleCertificates::addSignatureToCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("AddSignatureToCertificateCommand", params, this, &DapModuleCertificates::addSignatureToCertificateSlot);
}

void DapModuleCertificates::deleteCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("DeleteCertificateCommand", params, this, &DapModuleCertificates::deleteCertificateSlot);
}

void DapModuleCertificates::updateCertificateList(const QVariantMap& params)
{
    DapTaskRunner::run("UpdateCertificateListCommand", params, this, &DapModuleCertificates::updateCertificateListSlot);
}

void DapModuleCertificates::pkeyShow(const QVariantMap& params)
{
    DapTaskRunner::run("PkeyShowCommand", params, this, &DapModuleCertificates::pkeyShowSlot);
}

void DapModuleCertificates::moveCertificate(const QVariantMap& params)
{
    DapTaskRunner::run("MoveCertificateCommand", params, this, &DapModuleCertificates::moveCertificateSlot);
}

void DapModuleCertificates::getCertificateListSlot(const QVariant& result)
{
    emit getCertificateListResult(result);
}

void DapModuleCertificates::createCertificateSlot(const QVariant& result)
{
    emit createCertificateResult(result);
}

void DapModuleCertificates::dumpCertificateSlot(const QVariant& result)
{
    emit dumpCertificateResult(result);
}

void DapModuleCertificates::importCertificateSlot(const QVariant& result)
{
    emit importCertificateResult(result);
}

void DapModuleCertificates::exportPublicCertificateToFileSlot(const QVariant& result)
{
    emit exportPublicCertificateToFileResult(result);
}

void DapModuleCertificates::exportPublicCertificateToMempoolSlot(const QVariant& result)
{
    emit exportPublicCertificateToMempoolResult(result);
}

void DapModuleCertificates::addSignatureToCertificateSlot(const QVariant& result)
{
    emit addSignatureToCertificateResult(result);
}

void DapModuleCertificates::deleteCertificateSlot(const QVariant& result)
{
    emit deleteCertificateResult(result);
}

void DapModuleCertificates::updateCertificateListSlot(const QVariant& result)
{
    emit updateCertificateListResult(result);
}

void DapModuleCertificates::pkeyShowSlot(const QVariant& result)
{
    emit pkeyShowResult(result);
}

void DapModuleCertificates::moveCertificateSlot(const QVariant& result)
{
    emit moveCertificateResult(result);
}
