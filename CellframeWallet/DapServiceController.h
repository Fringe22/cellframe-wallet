#ifndef DAPSERVICECONTROLLER_H
#define DAPSERVICECONTROLLER_H

#include <QObject>
#include <QGenericArgument>
#include <QQmlEngine>
#include <QJSEngine>
#include <QVector>
#include <algorithm>
#include <QDataStream>
#include <QJsonDocument>
#include <QThread>
#include <QtConcurrent/QtConcurrent>
#include "NotifyController/DapNotifyController.h"

#include "Processors/DapTxCreateProcessor.h"


#include "dapconfigreader.h"
#include "json.h"

#include "TransactionQueue/DapTransactionQueueController.h"

#include "serviceClient/DapServiceClient.h"
#include "DapAbstractCommand.h"
// DapWebControllerForService removed - HTTP API now handled by Web3::HttpProtocol
#include "DapDictionaryCommand.h"

#include "DapServiceControllerBase.h"
#include "CellframeNodeConfig.h"
#include "Helpers/DapPathDefines.h"
#include "DapWalletPathDefines.h"

class DapServiceController : public DapServiceControllerBase
{
    Q_OBJECT
public:
    void run();
    explicit DapServiceController(QObject *apParent = nullptr);
    ~DapServiceController();

    Q_INVOKABLE void disconnectAll();

    void requestToService(const QString& asServiceName, const QVariant &args = QVariant()) override;

    DapDataManager* getDataManager() const override {return m_managerController; }
    DapNotifyController* getNotifyController() const override {return m_dapNotifyController; }

    void updateModulesData();

    void configureService();
    
    /// Force stop all background operations in all commands immediately (called during shutdown)
    void forceStopAllCommands();

private slots:
    void registerCommand();

private:
    void addService(const QString& name, const QString& signalName, DapAbstractCommand* commandService);

    template <typename ServiceType, typename... TArgs>
    void addServiceGeneric(const QString& name, const QString& signalName, TArgs... ctr_args);
    // getWeb3CommandFilter moved to Web3::HttpProtocol
    
    // Certificate helper methods for callbacks
    void createCertificateHelper(const QString& storage, QVariantMap& params, QStringList& commands) const;
    QStringList getCertificateDirectories() const;
    
private:
    DapNotifyController      *m_dapNotifyController  = nullptr;
    DapDataManager* m_managerController = nullptr;
    // m_web3Controll removed - HTTP API now handled by Web3::HttpProtocol

    QMap<QString, DapAbstractCommand*> m_transceivers;

signals:
    void webConnectRespond(bool accept, int index);
    void rcvWebConenctRequest(QString site, int index);

    void onServiceStarted();

    void sigUpdateData();
    void nodeParamChanged();

    void webTransactionSuccessSignal(bool isSuccess);
    void web3ServerStartError(QString errorMessage);

///------RCV HANDLERS SIGNALS------///

    void dapWebConnectRequest(const QVariant& rcvData);
    void rcvDictionary(const QVariant& rcvData);
    void rcvRemoveResult(const QVariant& rcvData);
    void exportLogs(const QVariant& rcvData);
    void queueUpdated();
    void rcvWebBlockList(const QVariant& rcvData);

};

#endif // DAPSERVICECONTROLLER_H
