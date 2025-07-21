#pragma once

#include <QObject>
#include <QStack>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapExtendedNetworkInfo.h"

class DapStakeListInfo;
class DapWalletUpdateInfo;
class DapTxHistoryInfo;
class DapSrvStakeCheckInfo;
class DapNodeIPInfo;
class DapBlockCountListInfo;
class DapBlockListSignedListInfo;
class DapSrvStakeRewardInfo;

class DapCheckInfoNode : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
    
    Q_PROPERTY(bool isUpdating READ isUpdating NOTIFY isUpdatingChanged)
    Q_PROPERTY(int currentStage READ currentStage NOTIFY currentStageChanged)
    Q_PROPERTY(int totalStages READ totalStages NOTIFY totalStagesChanged)
    Q_PROPERTY(int currentCommandType READ currentCommandType NOTIFY currentCommandTypeChanged)
    
public:
    enum class CommandType
    {
        StakeList,
        WalletUpdate,
        TxHistory,
        SrvStakeCheck,
        NodeIP,
        BlockCount,
        BlockListSigned,
        SrvStakeReward
    };
    Q_ENUM(CommandType)

    enum class StackType
    {
        FullData,
        Once
    };
    Q_ENUM(StackType)
    DapCheckInfoNode(DapServiceController *serviceController);
    ~DapCheckInfoNode();

    void checkInfo(const QList<NetworkInfo>& netInfo, StackType stackType = StackType::FullData);
    void checkNodeInfo(const QString& network, const QString& nodeAddr, StackType stackType = StackType::FullData);
    
    // Property getters
    bool isUpdating() const { return m_isUpdating; }
    int currentStage() const { return m_currentStage; }
    int totalStages() const { return m_totalStages; }
    int currentCommandType() const { return static_cast<int>(m_currentCommandType); }
    
    // Methods to control updating state
    Q_INVOKABLE void startDataUpdate();
    Q_INVOKABLE void stopDataUpdate();
    
    static const QMap<StackType, QList<CommandType>>& getCommandStacks() { return COMMAND_STACKS; }
    static QString commandTypeToString(CommandType type);
    static QString stackTypeToString(StackType type);
    const QList<DapExtendedNetworkInfo>& getNetInfo() const { return m_resultList; }
signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);
    void isUpdatingChanged();
    void currentStageChanged();
    void totalStagesChanged();
    void currentCommandTypeChanged();

private slots:
    void onCommandErrorReceived(int errorNumber, const QString& message);
    void onCommandProcessingFinished();

private:
    void addWalletName();
    void startNextCommand();
    void createCommand(CommandType type);
    void deleteCurrentCommand();
    void processCommandResults(CommandType type);
    void initializeCommandStack(StackType stackType);
    void moveUnusableNetworksToResult(CommandType type);

private:
    QPointer<DapServiceController> m_serviceController = nullptr;
    
    static const QMap<StackType, QList<CommandType>> COMMAND_STACKS;
    QStack<CommandType> m_commandStack;
    CommandType m_currentCommandType;
    QObject* m_currentCommand = nullptr;

    QList<DapExtendedNetworkInfo> m_netInfo;
    QList<DapExtendedNetworkInfo> m_resultList;
    
    // Property variables
    bool m_isUpdating = false;
    int m_currentStage = 0;
    int m_totalStages = 0;
    // CommandType m_currentCommandType = CommandType::Info;
}; 
