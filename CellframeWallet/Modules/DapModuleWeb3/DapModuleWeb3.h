#ifndef DAPMODULEWEB3_H
#define DAPMODULEWEB3_H

#include <QObject>
#include <QDebug>

#include "DapServiceController.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "DapWebControllerForService.h"

class DapModuleWeb3 : public DapAbstractModule
{
    Q_OBJECT
public:
    explicit DapModuleWeb3(DapModulesController *parent);
    ~DapModuleWeb3();

    Q_INVOKABLE void userHandshake(bool isOk, const QString &id);

signals:
    void webConnectRespond(bool accept, int index);
    void rcvWebConenctRequest(QString site, int index);
    void webTransactionSuccessSignal(bool isSuccess);
    void web3ServerStartError(QString errorMessage);
    void quotaRequestReceived(const QJsonObject& requestData);

private slots:

private:
    void initModule();
    QSet<DapWebControllerForService::Commands> getWeb3CommandFilter(const QString& nodeMode);

    // Certificate helper methods for callbacks
    void createCertificateHelper(const QString& storage, QVariantMap& params, QStringList& commands) const;
    QStringList getCertificateDirectories() const;
private:
    DapWebControllerForService *m_web3Controll = nullptr;
};

#endif // DAPMODULEWEB3_H
