#ifndef DAPMODULESETTINGS_H
#define DAPMODULESETTINGS_H

#include <QObject>
#include <QDebug>
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "DapConfigManager/DapNodeInstallManager.h"
#include "DapVersionController.h"

class DapModuleSettings : public DapAbstractModule
{
    Q_OBJECT

    enum nodeUpdateType
    {
        NONE = 0,
        EQUAL,
        LESS,
        MORE,
        UPDATE,
        DOWNLOAD
    };
public:
    explicit DapModuleSettings(DapModulesController * modulesCtrl);
    ~DapModuleSettings();

    Q_PROPERTY(QString nodeVersion READ nodeVersion NOTIFY nodeVersionChanged)
    Q_INVOKABLE QString nodeVersion(){return m_nodeVersion;}

    Q_PROPERTY(QString walletVersion READ walletVersion NOTIFY walletVersionChanged)
    Q_INVOKABLE QString walletVersion(){return m_walletVersion;}

    Q_PROPERTY(bool guiRequest READ guiRequest NOTIFY guiRequestChanged)
    Q_INVOKABLE bool guiRequest(){return m_guiVersionRequest;}

    Q_PROPERTY(bool clearDataProcessing READ clearDataProcessing NOTIFY clearDataProcessingChanged)
    Q_INVOKABLE bool clearDataProcessing(){return m_isNodeAutoRun;}

    Q_PROPERTY(bool isNodeStarted READ isNodeStarted NOTIFY isNodeStartedChanged)
    Q_INVOKABLE bool isNodeStarted(){return m_isNodeStarted;}

    Q_PROPERTY(bool isNodeAutorun READ isNodeAutorun NOTIFY isNodeAutorunChanged)
    Q_INVOKABLE bool isNodeAutorun(){return m_isNodeStarted;}

    Q_PROPERTY(bool isNodeUrlUpdated READ getNodeUrlUpdated NOTIFY nodeUrlUpdated)
    Q_INVOKABLE bool getNodeUrlUpdated(){return m_isNodeUrlUpdated;}

    Q_PROPERTY(int nodeUpdateType READ getNodeUpdateType WRITE setNodeUpdateType NOTIFY nodeUpdateTypeChanged)
    int getNodeUpdateType(){return static_cast<int>(m_nodeUpdateType);}
    void setNodeUpdateType(int type);

    // Popup notification settings
    Q_PROPERTY(bool showWalletUpdatePopup READ showWalletUpdatePopup WRITE setShowWalletUpdatePopup NOTIFY showWalletUpdatePopupChanged)
    bool showWalletUpdatePopup() const { return m_showWalletUpdatePopup; }
    void setShowWalletUpdatePopup(bool show);

    Q_PROPERTY(bool showNodeUpdatePopup READ showNodeUpdatePopup WRITE setShowNodeUpdatePopup NOTIFY showNodeUpdatePopupChanged)
    bool showNodeUpdatePopup() const { return m_showNodeUpdatePopup; }
    void setShowNodeUpdatePopup(bool show);

    Q_INVOKABLE void checkNodeVersion(bool isManual = false);
    Q_INVOKABLE void checkGuiVersion(bool isManual = false);

    Q_INVOKABLE void clearNodeData();

    Q_INVOKABLE void setNeedDownloadNode();
    Q_INVOKABLE QString getMaxNodeVersion() {return QString(MAX_NODE_VERSION);}
    Q_INVOKABLE QString getUrlUpload();
    Q_INVOKABLE void restartNode();
    Q_INVOKABLE void checkNeedDownload();
    Q_INVOKABLE void resetNodeVersion();
public:
    QString m_nodeVersion{""};
    QString m_walletVersion{DAP_VERSION};
    bool m_guiVersionRequest{false};
    bool m_clearDataProcessing{false};

signals:
    void sigVersionInfo(const QVariant& result);

    void sigNodeDataRemoved();

    void nodeVersionChanged();
    void walletVersionChanged();
    void guiRequestChanged();
    void clearDataProcessingChanged();
    void isNodeStartedChanged();
    void isNodeAutorunChanged();
    void nodeUpdateTypeChanged();
    void showWalletUpdatePopupChanged();
    void showNodeUpdatePopupChanged();

    void resultNodeRequest(QString);
    void errorNodeRequest(QString);

    void needNodeUpdateSignal(bool isManual = false);

    void nodeUrlUpdated();

    void checkedUrlSignal(bool check);
    void signalIsNeedInstallNode(bool isNeed, QString url);
private slots:
    void rcvVersionInfo(const QVariant& result);
    void timeoutVersionInfo();
    void resultCrearData(const QVariant& result);

    void nodeInfoRcv(const QVariant& rcvData);
    void guiVersionRespond(const QVariant& rcvData);

    void slotUpdateData() override;
private:
    void setNodeVersion(const QString& ver);
    void initConnect();

    void setNodeStatus(bool isStart);
    void setNodeAutorun(bool isEnable);

    void updateUrlUpdateNode();

    QString getNodeUrl(const QString& ver = "");
    QString getUrlForNodeDownload();
    void tryCheckUrl(const QString& url);

    void checkGuiUpdate();
private:
    QTimer *m_timerVersionCheck;
    QTimer *m_timerTimeoutService;

    DapNodeInstallManager *m_instMngr = nullptr;
    DapVersionController *m_guiVersionController = nullptr;

    bool m_isNodeStarted = true;
    bool m_isNodeAutoRun = true;

    bool m_isNodeUrlUpdated = false;

    nodeUpdateType m_nodeUpdateType = nodeUpdateType::NONE;

    QString m_urlUpdateNode;

    const QString SETTINGS_NODE_ENABLE_KEY = "nodeEnable";
    const QString SETTINGS_SHOW_WALLET_UPDATE_POPUP_KEY = "showWalletUpdatePopup";
    const QString SETTINGS_SHOW_NODE_UPDATE_POPUP_KEY = "showNodeUpdatePopup";

    bool m_isManualCheck{false};
    bool m_isManualNodeCheck{false};
    bool m_guiVersionAutoChecked{false};
    
    bool m_showWalletUpdatePopup{true};
    bool m_showNodeUpdatePopup{true};
    bool m_checkedUrlSignalConnected{false};
};

#endif // DAPMODULESETTINGS_H
