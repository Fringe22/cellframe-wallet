import QtQuick 2.4
import QtQuick.Controls
import "qrc:/"
import "../../"
import "../controls"
import "logic"

DapPage {
    id: dapAppsTab

    property alias dapAppsModel: listModelApps
    property alias webDappsModel: listModelWebApps
    signal updateButtons

    AppsLogic {
        id: dAppsLogic
    }

    ListModel {
        id: listModelApps
    }

    ListModel {
        id: temporaryModel
    }

    // Web dApps list from C++ module
    ListModel {
        id: listModelWebApps
        
        Component.onCompleted: {
            // Load from C++ DapModuledApps
            var webDapps = dAppsModule.webDapps;
            for (var i = 0; i < webDapps.length; i++) {
                append(webDapps[i]);
            }
        }
    }

    // Function to open web dApp - uses centralized browserModule.openDAppUrl
    function openWebDapp(url) {
        browserModule.openDAppUrl(url)
    }

    dapHeader.initialItem: DapSearchTopPanel {
        isVisibleSearch: dAppsModule.dataIsLoad
        onFindHandler: dAppsLogic.searchElement(text)
    }

    dapScreen.initialItem: DapAppsScreen {
        id: dAppsScreen
        onUpdateFiltr: function (status) {
            dAppsLogic.updateFiltrApps(status);
        }

        dapDownloadPanel.reloadButton.onClicked: {
            dAppsModule.reloadDownload();
            dAppsLogic.clearData();
        }

        dapDownloadPanel.canceledButton.onClicked: {
            dAppsModule.cancelDownload();
            dAppsLogic.clearData();
        }
        dapDownloadPanel.closeButton.onClicked: {
            dAppsModule.cancelDownload();
            dAppsLogic.clearData();
        }
    }
    onRightPanel: false

    Connections {
        target: mainWindow
        function onModelPluginsUpdated() {
            dAppsLogic.updateFiltrApps(dAppsScreen.currentFiltr);
        }
    }

    Connections {
        target: dAppsModule
        function onRcvProgressDownload(completed, error, progress, name, download, total, time, speed) {
            dAppsLogic.rcvProgressDownload(completed, error, progress, name, download, total, time, speed);
        }
        function onRcvAbort() {
            dAppsLogic.rcvAbort();
        }
    }

    Component.onCompleted: {
        dAppsModule.statusProcessing = true;
        dAppsLogic.updateFiltrApps(dAppsScreen.currentFiltr);
    }

    Component.onDestruction: {
        dAppsModule.statusProcessing = false;
    }
}
