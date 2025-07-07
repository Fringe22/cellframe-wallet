#pragma once

#include <QObject>
#include <QStack>
#include "DapAbstractMasterNodeCommand.h"
#include "DapServiceController.h"
#include "CheckNodeInfo/DapExtendedNetworkInfo.h"

class DapStakeListInfo;
class DapTxHistoryInfo;
class DapSrvStakeCheckInfo;
class DapNodeIPInfo;
class DapBlockCountListInfo;
class DapBlockListSignedListInfo;
class DapSrvStakeRewardInfo;

class DapCheckInfoNode : public DapAbstractMasterNodeCommand
{
    Q_OBJECT
    
public:
    enum class CommandType
    {
        StakeList,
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
        FullData
    };
    Q_ENUM(StackType)
    DapCheckInfoNode(DapServiceController *serviceController);
    ~DapCheckInfoNode();

    void checkInfo(const QList<NetworkInfo>& netInfo, StackType stackType = StackType::FullData);
    void checkNodeInfo(const QString& network, const QString& nodeAddr, StackType stackType = StackType::FullData);
    
    static const QMap<StackType, QList<CommandType>>& getCommandStacks() { return COMMAND_STACKS; }
    static QString commandTypeToString(CommandType type);
    static QString stackTypeToString(StackType type);
    const QList<DapExtendedNetworkInfo>& getNetInfo() const { return m_resultList; }
signals:
    void nodeInfoReceived(const QJsonObject& nodeInfo);
    void nodeInfoError(int errorNumber, const QString& message);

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
}; 
