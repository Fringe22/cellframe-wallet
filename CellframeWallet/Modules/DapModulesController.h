#ifndef DAPMODULESCONTROLLER_H
#define DAPMODULESCONTROLLER_H

#include <QObject>
#include <QQmlApplicationEngine>
#include <QJsonArray>

#include "DapOperationUIManager.h"
#include "Workers/dateworker.h"
#include "Workers/stringworker.h"
#include "Workers/mathworker.h"

#include "DapAbstractModule.h"
#include "../DapServiceController.h"
#include "Models/DapStringListModel.h"
#include "../ConfigWorker/configworker.h"

#include "ConfigData/ConfigDataManger.h"

class DapApplication;

class DapModulesController : public QObject
{
    Q_OBJECT
public:
    DapModulesController(QQmlApplicationEngine *appEngine, DapServiceController* serviceController, DapApplication* dapApplication, int countRestart, QObject *parent = nullptr);
    ~DapModulesController();

    DapServiceController* getServiceController() const {return s_serviceCtrl;}
    DapApplication* getDapApplication() const {return m_dapApplication;}
    void setConfigWorker(ConfigWorker* worker) {m_configWorker = worker;}
    ConfigWorker* getConfigWorker() {return m_configWorker;}

    void setWalletList(const QStringList& walletList);
    void setNodeIsConnected(const bool &isConnected);

    void initModules();
    void initWorkers();

    void addModule(const QString &key, DapAbstractModule *p_module);
    DapAbstractModule* getModule(const QString &key);

    void addWorker(const QString &key, QObject *p_worker);
    QObject* getWorker(const QString &key);
    QQmlApplicationEngine* getAppEngine() {return s_appEngine;}
    QQmlContext* getQmlContext() {return s_appEngine ? s_appEngine->rootContext() : nullptr;}

    DapServiceController *s_serviceCtrl;


    Q_PROPERTY(bool isNodeWorking READ isNodeWorking NOTIFY nodeWorkingChanged)
    bool isNodeWorking(){return m_isNodeWorking;}

    Q_PROPERTY(int nodeLoadProgress READ nodeLoadProgress NOTIFY nodeLoadProgressChanged)
    int nodeLoadProgress(){return m_nodeLoadProgress;}

    Q_PROPERTY(bool nodeIsConnected READ nodeIsConnected NOTIFY nodeIsConnectedChanged)
    int nodeIsConnected(){return m_nodeIsConnected;}

    Q_INVOKABLE bool isFirstLaunch() { return m_lastProgress == 0; }
    
    Q_INVOKABLE QString getCurrentNetwork() const {return m_currentNetworkName;}
    void setCurrentNetwork(const QString& name);

    void updateModulesData() {emit sigUpdateData();}

    int getCountRestart() const { return m_countRestart; }

    Q_INVOKABLE void userOperationApproved(bool isApprove);

    Q_PROPERTY(bool isNodeInstalled READ getIsNodeInstalled NOTIFY isNodeInstalledChanged)
public slots:
    void setNodeLoadProgress(int progress);
    void setIsNodeWorking(bool);
    void slotNodeModeChange();

signals:
    void initDone();
    void modulesReady();  // Emitted after all modules are initialized
    void sigUpdateData();
    void currentNetworkChanged(QString netName);

    void nodeWorkingChanged();
    void nodeLoadProgressChanged();
    void nodeIsConnectedChanged();

    void sigNodeModeChagned();

    void sendOperationDataToUI(const QVariantMap& operationData);
    void operationApproved(bool isApprove);

    void isNodeInstalledChanged();
private slots:
    void readyReceiveData();
    void notifyTimeOutSlot();
private:
    void cleareProgressInfo();

    void isNodeInastalledUpdate();
    bool getIsNodeInstalled() { return m_isNodeInstalled; }
private:

    //Other

    QQmlApplicationEngine *s_appEngine;
    QPointer<DapOperationUIManager> m_operationManager;
    //Modules
    QMap<QString, DapAbstractModule*> m_listModules;
    QMap<QString, QObject*> m_listWorkers;

    //workers
    DateWorker * m_dateWorker;
    StringWorker * m_stringWorker;
    MathWorker * m_mathWorker;
    DapApplication *m_dapApplication = nullptr;

    QMap<QString, QMap<int, int>> m_networksLoadProgress;
    QJsonArray nodeLoadProgressJson;
    int m_nodeLoadProgress = 0;
    bool m_nodeIsConnected{false};
    // Need to know it was first launch or restore after reboot node
    int m_lastProgress = 0;
    int m_countRestart = 0;

    QString m_currentNetworkName = "";

    ConfigWorker *m_configWorker = nullptr;

    bool m_firstDataLoad = false;
    bool m_isNodeWorking = false;
    bool m_isNodeInstalled = false;
};

#endif // DAPMODULESCONTROLLER_H
