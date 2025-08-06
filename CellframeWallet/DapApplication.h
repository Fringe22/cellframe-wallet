#ifndef DAPAPPLICATION_H
#define DAPAPPLICATION_H

#include <iostream>

#include <QQmlApplicationEngine>

#include "DapGuiApplication.h"
#include "quickcontrols/qrcodequickitem.h"
#include "dapvpnorderscontroller.h"

#include "Modules/DapModulesController.h"
#include "DapServiceController.h"
#include "Autocomplete/CommandHelperController.h"

#include "CellframeNodeQmlWrapper.h"
#include "node_globals/NodeGlobals.h"
#include "ShutdownManager.h"
#include "CellframeNodeHttpClient.h"
#include "IPAddressHistoryManager.h"

#ifdef Q_OS_ANDROID
#include <QtCore>
#endif

class DapApplication : public QObject
{
    Q_OBJECT

public:
    DapApplication(QObject *parent = nullptr);
    ~DapApplication();

    QQmlApplicationEngine *qmlEngine();

    CellframeNodeQmlWrapper *nodeWrapper() const { return m_nodeWrapper; }

    Q_INVOKABLE void setClipboardText(const QString &text);

    Q_PROPERTY(int nodeMode READ nodeMode WRITE setNodeMode NOTIFY nodeModeChanged)
    int nodeMode(){return (int)DapNodeMode::getNodeMode();}
    void setNodeMode(const int &value);

    Q_PROPERTY(QString nodeURL READ getRPCAddress NOTIFY nodeModeChanged)

    Q_INVOKABLE void setRPCAddress(const QString &address);
    Q_INVOKABLE QString getRPCAddress(){return QString::fromStdString(DapNodeMode::getRPCAddress());}
    Q_INVOKABLE void resetRPCAddress();
    Q_INVOKABLE void setDontShowNodeModeFlag(bool isDontShow);
    Q_INVOKABLE bool getDontShowNodeModeFlag(){return m_dontShowNodeModeFlag;}

    void setGuiApp(DapGuiApplication *guiApp);
    void stopServices(); // Stop all background services before shutdown
    void clearData();
    void setCountRestart(int count) { m_countRestart = count; }
private:
    void initMigrateWallets();

    void setContextProperties();
    void registerQmlTypes();

    void createPaths();
private:
    bool m_dontShowNodeModeFlag{false};

    DapModulesController     *m_modulesController    = nullptr;
    CommandHelperController  *m_commandHelper        = nullptr;

    QQmlApplicationEngine    *m_engine               = nullptr;
    DapServiceController     *m_serviceController    = nullptr;
    CellframeNodeQmlWrapper  *m_nodeWrapper          = nullptr;
    DateWorker               *dateWorker             = nullptr;
    IPAddressHistoryManager  *m_ipHistoryManager     = nullptr;

    DapGuiApplication *m_guiApp = nullptr;

    int m_countRestart = 0;

signals:
    void nodeModeChanged();
};

#endif // DAPAPPLICATION_H
