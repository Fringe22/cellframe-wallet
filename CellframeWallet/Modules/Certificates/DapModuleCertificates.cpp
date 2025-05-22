#include "DapModuleCertificates.h"
#include "handlers/Factory/DapTaskRunner.h"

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

void DapModuleCertificates::requestCommand(const QVariantMap& args)
{
    QVariantMap request = args;
    request.insert(Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl());
    DapTaskRunner::run("DapCertificateManagerCommands", request, [this](const QVariant& rcvData)
                       {
        emit certificateManagerOperationResult(rcvData);
    });
    // s_serviceCtrl->requestToService("DapCertificateManagerCommands", request);
}
