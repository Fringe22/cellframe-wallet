import QtQuick 2.4
import QtQuick.Controls
import "qrc:/"
import "../../"
import "../controls"
import "logic"

DapPage {

    property alias dapAppsModel: listModelApps
//    property alias dapAppsScreen: dAppsScreen

    id: dapAppsTab
    signal updateButtons();

    AppsLogic{id: dAppsLogic}

    ListModel{id: listModelApps}

    ListModel{id: temporaryModel}

    dapHeader.initialItem: DapSearchTopPanel{
        isVisibleSearch: dAppsModule.dataIsLoad
        onFindHandler: dAppsLogic.searchElement(text)
    }

    dapScreen.initialItem: DapAppsScreen{
        id: dAppsScreen
        onUpdateFiltr: function(status){
            dAppsLogic.updateFiltrApps(status)
        }

        dapDownloadPanel.reloadButton.onClicked:
        {
            dAppsModule.reloadDownload();
            dAppsLogic.clearData()
        }

        dapDownloadPanel.canceledButton.onClicked:
        {
            dAppsModule.cancelDownload();
            dAppsLogic.clearData()
        }
        dapDownloadPanel.closeButton.onClicked:
        {
            dAppsModule.cancelDownload();
            dAppsLogic.clearData()
        }
    }
    onRightPanel: false

    Connections{
        target: dapMainWindow
        function onModelPluginsUpdated()
        {
            dAppsLogic.updateFiltrApps(dAppsScreen.currentFiltr)
        }
    }

    Connections{
        target: dAppsModule
        function onRcvProgressDownload(completed, error, progress, name, download, total, time, speed)
        {
            dAppsLogic.rcvProgressDownload(completed, error, progress, name, download, total, time, speed)
        }
        function onRcvAbort()
        {
            dAppsLogic.rcvAbort()
        }
    }

    Component.onCompleted:{
        dAppsModule.statusProcessing = true
        dAppsLogic.updateFiltrApps(dAppsScreen.currentFiltr)
    }

    Component.onDestruction:
    {
        dAppsModule.statusProcessing = false
    }
}
