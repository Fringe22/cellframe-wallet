#pragma once

#include <QObject>
#include <memory>
#include <functional>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include "DapMasterNodeDataManager.h"
#include "Modules/MasterNode/DapMasterNodeKeys.h"
#include "DapCoin.h"
#include "handlers/Factory/DapTaskRunner.h"
#include "DataManager/DapDataManager.h"
#include "Modules/MasterNode/MasterNodeRegistration/MasterNodeTypes.h"

// Forward declarations
class DapSrvStakeInvalidateStage;
class DapWaitingPermission;
class DapUpdateConfigStage;
class DapNodeDelStage;
class DapStakeDelegate;
class DapNodeStopStage;
class DapNodeStartStage;
class DapModulesController;

class DapMasterNodeRegistration : public QObject
{
    Q_OBJECT

public:
    explicit DapMasterNodeRegistration(QObject *parent = nullptr);
    ~DapMasterNodeRegistration();
    
    // Set data manager pointer
    void setDataManager(DapMasterNodeDataManager* dataManager);

    void setModulesController(DapModulesController* modulesController);
    
    // Main registration methods
    int startMasterNode(const QVariantMap& value, const QString& currentNetwork, const QString& certPath = "");
    void createMasterNode();
    
    // Registration control methods
    void cenceledRegistration();
    void cencelRegistration();
    void finishRegistration();
    
    // Stage management methods
    void stageComplated();
    void tryStopCreationMasterNode(int code, const QString& message = "");
    
    // Callback setters
    void setUpdateModelCallback(std::function<void(const QString&)> callback);
    void setFinishRegistrationCallback(std::function<void(const QString&)> callback);
    void setCenceledRegistrationCallback(std::function<void()> callback);
    void setErrorCreationCallback(std::function<void(int)> callback);
    void setCreationStageChangedCallback(std::function<void()> callback);
    void setStatusProcessingCallback(std::function<bool()> callback);
    void setSignatureUpdatedCallback(std::function<void(const QString&)> callback);


    void createStakeOrderForMasterNode(const QString& fee, const QString& certName);
    
    // Certificate info methods for module integration
    bool tryGetInfoCertificateFromModule(const QString& filePath, const QString& type = Dap::CategoryCert::USER_CERT);
signals:
    void stageCompleted();
    void certMovedSignal(int status);
    void walletMovedSignal(int status);
    void createdStakeOrder(bool result);

private slots:
    void addedNode(const QVariant &rcvData);
    void respondCreatedStakeOrder(const QVariant &rcvData);
    void respondMoveWalletCommand(const QVariant &rcvData);
    void respondNetworkStatus(const QVariant &rcvData);
    void respondNodeListCommand(const QVariant &rcvData);
    void workNodeChanged();

    void respondGetCertificateList(const QVariant &rcvData);
    void respondCreateCertificate(const QVariant &rcvData);
    void respondDumpCertificate(const QVariant &rcvData);
    void respondPkeyShow(const QVariant &rcvData);
    void respondMoveCertificate(const QVariant &rcvData);
private:
    // Certificate and wallet management methods
    void createCertificate();
    void getInfoCertificate();
    void dumpCertificate(const QString &type);
    void getHashCertificate(const QString& certName);
    void moveCertificate(const QString& path = "");
    void moveWallet(const QString& path = "");
    bool tryGetInfoCertificate(const QString& filePath, const QString& type = Dap::CategoryCert::USER_CERT);
    
    // Node management methods
    void addNode();
    void getInfoNode();
    void getNodeLIst();
    void tryRestartNode();
    
    // Stake management methods
    void createStakeOrder();
    
    // Utility methods
    QPair<QString, QString> parsePath(const QString& filePath, bool isCert = true);
    QString launchStageString(MasterNodeTypes::LaunchStage value);
    
    DapMasterNodeDataManager* m_dataMasterNode = nullptr;
    DapModulesController* m_modulesController = nullptr;
    
    // Stage command objects
    DapSrvStakeInvalidateStage* m_srvStakeInvalidate = nullptr;
    DapWaitingPermission* m_waitingPermission = nullptr;
    DapUpdateConfigStage* m_updateConfig = nullptr;
    DapNodeDelStage* m_nodeDelStage = nullptr;
    DapStakeDelegate* m_stakeDelegate = nullptr;
    DapNodeStopStage* m_nodeStopStage = nullptr;
    DapNodeStartStage* m_nodeStartStage = nullptr;
    
    // Callbacks to DapModuleMasterNode
    std::function<void(const QString&)> m_updateModelCallback;
    std::function<void(const QString&)> m_finishRegistrationCallback;
    std::function<void()> m_cenceledRegistrationCallback;
    std::function<void(int)> m_errorCreationCallback;
    std::function<void()> m_creationStageChangedCallback;
    std::function<bool()> m_statusProcessingCallback;
    std::function<void(const QString&)> m_signatureUpdatedCallback;
    
    // Private member variables
    QString m_certPath;
    QString m_certName;
    QString m_signature;
    bool m_certMovedKeyRequest = false;
    bool m_walletMovedKeyRequest = false;
    bool m_isNetworkStatusRequest = false;
    bool m_isNodeListRequest = false;
    bool m_isModuleCertificateRequest = false;

    const QList<QPair<MasterNodeTypes::LaunchStage, int>> PATTERN_STAGE = {{MasterNodeTypes::CHECK_PUBLIC_KEY, 0},
                                                                           {MasterNodeTypes::UPDATE_CONFIG, 1},
                                                                           {MasterNodeTypes::STOP_NODE, 2},
                                                                           {MasterNodeTypes::START_NODE, 3},
                                                                           {MasterNodeTypes::ADDINNG_NODE_DATA, 4},
                                                                           {MasterNodeTypes::SENDING_STAKE, 5},
                                                                           {MasterNodeTypes::SEND_FORM, 6},
                                                                           {MasterNodeTypes::ORDER_VALIDATOR, 7},
                                                                           {MasterNodeTypes::STOP_NODE, 8},
                                                                           {MasterNodeTypes::START_NODE, 9}};
};
