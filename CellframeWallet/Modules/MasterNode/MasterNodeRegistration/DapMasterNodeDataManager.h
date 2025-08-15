#pragma once

#include <QObject>
#include <QVariantMap>
#include <QList>
#include <QPair>
#include "MasterNodeTypes.h"

class DapMasterNodeDataManager : public QObject
{
    Q_OBJECT

public:
    explicit DapMasterNodeDataManager(QObject *parent = nullptr);
    ~DapMasterNodeDataManager();

    // ========================================
    // m_startStage management
    // ========================================
    
    // Get methods
    QList<QPair<MasterNodeTypes::LaunchStage, int>> getStartStage() const;
    bool isStartStageEmpty() const;
    int getStartStageSize() const;
    QPair<MasterNodeTypes::LaunchStage, int> getFirstStage() const;
    
    // Set methods
    void setStartStage(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages);
    void addStage(const QPair<MasterNodeTypes::LaunchStage, int>& stage);
    void addStages(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages);
    void clearStartStage();
    
    // Remove methods
    void removeFirstStage();
    
    // ========================================
    // m_masterNodes management
    // ========================================
    
    // Get methods
    QMap<QString, QVariantMap> getMasterNodes() const;
    QVariantMap getMasterNode(const QString& network) const;
    QStringList getMasterNodeNetworks() const;
    bool hasMasterNode(const QString& network) const;
    int getMasterNodesCount() const;
    
    // Set methods
    void setMasterNodes(const QMap<QString, QVariantMap>& masterNodes);
    void setMasterNode(const QString& network, const QVariantMap& data);
    void addMasterNode(const QString& network, const QVariantMap& data);
    void updateMasterNode(const QString& network, const QVariantMap& data);
    void removeMasterNode(const QString& network);
    void clearMasterNodes();
    
    // ========================================
    // m_currentStartMaster management
    // ========================================
    
    // Get methods
    QVariantMap getCurrentStartMaster() const;
    QVariant getCurrentStartMasterValue(const QString& key) const;
    bool hasCurrentStartMasterKey(const QString& key) const;
    QStringList getCurrentStartMasterKeys() const;
    
    // Set methods
    void setCurrentStartMaster(const QVariantMap& data);
    void setCurrentStartMasterValue(const QString& key, const QVariant& value);
    void removeCurrentStartMasterValue(const QString& key);
    void addCurrentStartMasterData(const QVariantMap& data);
    void clearCurrentStartMaster();
    
    // ========================================
    // Error state management
    // ========================================
    
    // Get methods
    int getErrorStage() const;
    int getErrorCode() const;
    
    // Set methods
    void setErrorStage(int stage);
    void setErrorCode(int code);
    void clearErrors();
    
    // ========================================
    // Save/Load methods
    // ========================================
    
    void saveStageList();
    void loadStageList();
    void clearStageList();
    
    void saveMasterNodeBase();
    void loadMasterNodeBase();
    void clearMasterNodeBase();
    void removeNetworkFromStorage(const QString& network);
    
    void saveCurrentRegistration();
    void loadCurrentRegistration();
    void clearCurrentRegistration();
    
    // ========================================
    // Full stages list management
    // ========================================
    
    // Get methods
    QList<QPair<MasterNodeTypes::LaunchStage, int>> getFullStageList() const;
    
    // Set methods
    void setFullStageList(const QList<QPair<MasterNodeTypes::LaunchStage, int>>& stages);
    
    // Save/Load methods
    void saveFullStagesList();
    void loadFullStagesList();
    void clearFullStagesList();
    
    // Save/Load all data at once
    void saveAllData();
    void loadAllData();
    void clearAllData();

signals:
    void startStageChanged();
    void masterNodesChanged();
    void currentStartMasterChanged();
    void fullStageListChanged();
    void errorStateChanged();

private:
    QList<QPair<MasterNodeTypes::LaunchStage, int>> m_startStage;
    QMap<QString, QVariantMap> m_masterNodes;
    QVariantMap m_currentStartMaster;
    QList<QPair<MasterNodeTypes::LaunchStage, int>> m_currentFullStages;
    
    int m_errorStage = -1;
    int m_errorCode = -1;
}; 
