#pragma once

#include <QObject>
#include <QWidget>
#include <QDebug>
#include <QMap>
#include <QList>
#include <QVariantMap>
#include <QMetaEnum>

#include "DapServiceController.h"
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "MasterNodeCommand/DapUpdateStakeData.h"
#include "MasterNodeCommand/DapCheckInfoNode.h"
#include "DapMasterNodeKeys.h"
#include "models/generic/DapGenericModel.h"
#include "models/masterNode/MasterNodeItemStruct.h"
#include "MasterNodeRegistration/DapMasterNodeDataManager.h"
#include "MasterNodeRegistration/DapMasterNodeRegistration.h"

class DapModuleMasterNode : public DapAbstractModule
{
    Q_OBJECT
public:
    explicit DapModuleMasterNode(DapModulesController *parent);
    ~DapModuleMasterNode();

    Q_PROPERTY(QString stakeTokenName READ stakeTokenName NOTIFY currentNetworkChanged)
    QString stakeTokenName() const;

    Q_PROPERTY(QString mainTokenName READ mainTokenName NOTIFY currentNetworkChanged)
    QString mainTokenName() const;

    Q_PROPERTY(QString currentNetwork READ currentNetwork WRITE setCurrentNetwork NOTIFY currentNetworkChanged)
    QString currentNetwork() const { return m_currentNetwork;}
    void setCurrentNetwork(const QString& networkName);

    Q_PROPERTY(int currentIndexModel READ currentIndexModel WRITE setCurrentIndexModel NOTIFY currentIndexModelChanged)
    int currentIndexModel() {return m_currentIndexModel; }
    void setCurrentIndexModel(int index) { m_currentIndexModel = index; emit currentIndexModelChanged();}

    Q_PROPERTY(QString currentWalletName READ currentWalletName NOTIFY currentWalletNameChanged)
    QString currentWalletName() const;

    Q_PROPERTY(int creationStage READ creationStage NOTIFY creationStageChanged)
    int creationStage() const;

    Q_PROPERTY(QString certNameFromStartMasterNode READ certNameFromStartMasterNode NOTIFY certNameFromStartMasterNodeChanged)
    QString certNameFromStartMasterNode() const { return m_dataMasterNode->getCurrentStartMaster().isEmpty() ? QString() : m_dataMasterNode->getCurrentStartMasterValue(MasterNode::NETWORK_KEY).toString();}

    Q_INVOKABLE int startMasterNode(const QVariantMap& value);

    Q_INVOKABLE void clearCertificate();

    Q_INVOKABLE QString getMasterNodeCertName();

    Q_PROPERTY(QString certName READ getCertName NOTIFY certNameChanged)
    QString getCertName() const {return m_certName;}
    void setCertName(const QString& name);

    Q_PROPERTY(QString signature READ getSignature NOTIFY signatureChanged)
    QString getSignature() const {return m_signature;}
    void setSignature(const QString& signature);

    Q_INVOKABLE QVariant getDataRegistration(const QString& nameData) const;

    Q_PROPERTY(bool isRegistrationNode READ getIsRegistrationNode NOTIFY registrationNodeChanged)
    bool getIsRegistrationNode() const {return !m_dataMasterNode->isStartStageEmpty();}

    Q_PROPERTY(bool isSandingDataStage READ isSandingDataStage NOTIFY creationStageChanged)
    bool isSandingDataStage() const;

    Q_PROPERTY(bool isMasterNode READ isMasterNode NOTIFY masterNodeChanged)
    bool isMasterNode() const;

    Q_PROPERTY(bool isStartRegistration READ isStartRegistration NOTIFY isStartRegistrationChanged)
    bool isStartRegistration() const { return !m_dataMasterNode->hasCurrentStartMasterKey(MasterNode::MASTER_NODE_TO_CENCEL_KEY); }

    Q_INVOKABLE QString getMasterNodeData(const QString& key);
    Q_INVOKABLE QString getMasterNodeDataByNetwork(const QString& network, const QString& key);

    Q_INVOKABLE void createStakeOrderForMasterNode(const QString& fee, const QString& certName);
    Q_INVOKABLE bool isUploadCertificate();
    Q_INVOKABLE QList<int> getFullStepsLoader() const;
    Q_INVOKABLE void cencelRegistration();
    Q_INVOKABLE void continueRegistrationNode();

    Q_INVOKABLE void updateCurrentNetworkInfo();

    Q_PROPERTY(int currentStage READ getCurrentStage NOTIFY creationStageChanged)
    Q_INVOKABLE int getCurrentStage();

    Q_PROPERTY(int errorStage READ getErrorStage NOTIFY errorCreation)
    Q_INVOKABLE int getErrorStage(){return m_dataMasterNode->getErrorStage();}

    Q_PROPERTY(int errorMessage READ getErrorMessage NOTIFY errorCreation)
    Q_INVOKABLE int getErrorMessage(){return m_dataMasterNode->getErrorCode();}

    Q_INVOKABLE void cleareMasterNodeData();

    void setStatusProcessing(bool status) override;
signals:
    void currentNetworkChanged();
    void certNameFromStartMasterNodeChanged();
    void currentWalletNameChanged();
    void creationStageChanged();
    void masterNodeCreated();
    void networksListChanged();
    void masterNodeDataChanged();
    void validatorDataChanged();
    void certNameChanged();
    void signatureChanged();
    void errorCreation(int numMessage = -1);

    void registrationNodeChanged();
    void masterNodeChanged();

    void certMovedSignal(const int numMessage);
    void walletMovedSignal(const int numMessage);

    void createdStakeOrder(const bool& result);
    void fullStageListUpdate();
    void isStartRegistrationChanged();
    void registrationCenceled();

    void currentIndexModelChanged();
    void masterNodeModelDataChanged(); // New signal for model data changes
private slots:
    void networkListUpdateSlot();

    void workNodeChanged();
    void checkInfoDataSlot();
private:
    void dataNodeUpdate(const DapExtendedNetworkInfo& info);
    void createMasterNode();
    void stageComplated();

    bool checkTokenName() const;

    void finishRegistration();
    void cenceledRegistration();

    void setFullStageList(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages);

    void createDemoNode();
    //    name     path
    QPair<QString, QString> parsePath(const QString& filePath, bool isCert = true);

    QString getStageString(MasterNodeTypes::LaunchStage stage) const;
    QString launchStageString(MasterNodeTypes::LaunchStage value);

    void updateStakeNode();
    void setStageCallback(DapAbstractMasterNodeCommand* stage);

    void updateModel();
    void updateModelByNetwork(const QString& network);
    void updateItemCurrentModel(const QString& item, const QString& value);

    MasterNodeItem getNewItem(const QString& network);
    int getIndexByNetwork(const QString& network);
    QString getNetworkByIndex(int index);

    void updateCurrentWallet();
private:
    DapModulesController  *m_modulesCtrl;
    DapUpdateStakeData* m_updateStakeData = nullptr;
    DapCheckInfoNode* m_checkNetworkInfo = nullptr;

    DapGenericModel<MasterNodeItem>* m_masterNodeModel = nullptr;

    QString m_currentNetwork = "";
    int m_currentIndexModel = 0;

    DapMasterNodeDataManager* m_dataMasterNode = nullptr;
    DapMasterNodeRegistration* m_registrationMasterNode = nullptr;

    QString m_certName = "-";
    QString m_signature = "-";
    QString m_certPath;
    bool m_isNetworkStatusRequest = false;
    bool m_isNodeListRequest = false;

    bool m_certMovedKeyRequest = false;
    bool m_walletMovedKeyRequest = false;

    bool m_isNeedStartRegistration = false;
    bool m_isFirstShow = false;

    const QMap<QString, QPair<QString, QString>> m_tokens = {{"Backbone", qMakePair(QString("mCELL"), QString("CELL"))},
                                                             {"KelVPN", qMakePair(QString("mKEL"), QString("KEL"))},
                                                             {"raiden", qMakePair(QString("mtCELL"), QString("tCELL"))},
                                                             {"riemann", qMakePair(QString("mtKEL"), QString("tKEL"))},
                                                             {"mileena", qMakePair(QString("mtMIL"), QString("tMIL"))},
                                                             {"subzero", qMakePair(QString("mtCELL"), QString("tCELL"))}};



};
