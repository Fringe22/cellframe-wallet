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
#include <QFile>
#include <QDebug>
#include <qqmlcontext.h>

DapModuleCertificates::DapModuleCertificates(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_certificatesModel(new DapCertificatesModel(this))
{
    m_pathCert = CellframeNodeConfig::instance()->getDefaultCADir() + "/";

    // Register model in QML context
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("certificatesModel", m_certificatesModel);

#if !defined(Q_OS_WIN)
    m_filePrefix = "file://";
#else
    m_filePrefix = "file:///";
#endif

    qDebug() << "[DapModuleCertificates] Module initialized with certificates model";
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
    params["index"] = index;
    DapTaskRunner::run("CopyCertificateCommand", params, this, &DapModuleCertificates::copyCertificateSlot);
}

void DapModuleCertificates::removeCertificate(int index)
{
    QVariantMap params;
    params["index"] = index;
    DapTaskRunner::run("RemoveCertificateCommand", params, this, &DapModuleCertificates::removeCertificateSlot);
}

void DapModuleCertificates::exportCertificate(int index)
{
    QVariantMap params;
    params["index"] = index;
    DapTaskRunner::run("ExportCertificateCommand", params, this, &DapModuleCertificates::exportCertificateSlot);
}

void DapModuleCertificates::getCertificateList()
{
    QVariantMap params;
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
    m_certificatesModel->processCertificateListResult(rcvData);
    
    // qDebug() << "[DapModuleCertificates] After processing, model rowCount:" << m_certificatesModel->rowCount();
    // emit getCertificateListResult(rcvData);
}

void DapModuleCertificates::dumpCertificateSlot(const QVariant &rcvData)
{
    m_certificatesModel->updateCertificateDetails(rcvData);
    // emit dumpCertificateResult(rcvData);
}

void DapModuleCertificates::generateCsrSlot(const QVariant &rcvData)
{
    emit generateCsrResult(rcvData);
}

void DapModuleCertificates::signCsrSlot(const QVariant &rcvData)
{
    emit signCsrResult(rcvData);
}
