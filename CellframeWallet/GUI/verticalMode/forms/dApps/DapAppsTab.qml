import QtQuick 2.12
import QtQml 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12

import "qrc:/mode/vertical/verticalMode/"
import "../../"
import "../controls"
import "logic"

Page {
    // NOTE: WebView has been moved to DapBrowserOverlay at MainWindow level
    // This is because StackView.clear() destroys pages on tab switch,
    // which would destroy the WebView and lose its state.
    // The overlay survives tab switches and properly manages WebView lifecycle.

    id: dapAppsTab

    title: qsTr("dApps")
    background: Rectangle {
        color: currTheme.mainBackground
    }
    hoverEnabled: true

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

    DapAppsScreen {
        id: dAppsScreen
        onUpdateFiltr: dAppsLogic.updateFiltrApps(status)

        //        dapDownloadPanel.reloadButton.onClicked:
        //        {
        //            pluginsManager.reloadDownload();
        //        }

        //        dapDownloadPanel.canceledButton.onClicked:
        //        {
        //            pluginsManager.cancelDownload();
        //        }
        //        dapDownloadPanel.closeButton.onClicked:
        //        {
        //            pluginsManager.cancelDownload();
        //        }
    }

    Connections {
        target: mainWindow
        function onModelPluginsUpdated() {
            dAppsLogic.updateFiltrApps(dAppsScreen.currentFiltr);
        }
    }

    Connections {
        target: dAppsModule
        function onRcvProgressDownload(completed, error, progress, name, download, total, time, speed) {
        //            dAppsLogic.rcvProgressDownload(completed, error, progress, name, download, total, time, speed)
        }
        function onRcvAbort() {
        //            dAppsLogic.rcvAbort()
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
