import QtQuick
import QtQml
import QtQuick.Controls

import "qrc:/"
import "../../"
import "../"
import "../controls"
import "RightPanel"
import "MenuBlocks"

DapPage {
    id: settingsTab
    ///@detalis Path to the right panel of node settings.
    readonly property string nodeSettingsPanel: pathForms + "/Settings/NodeSettings/NodeBlock.qml"
    ///@detalis Path to the right panel of requests.
    readonly property string requestsPanel: pathForms + "/Settings/RightPanel/DapRequestsRightPanel.qml"
    //    property int dapIndexCurrentWallet: -1
    property alias dapSettingsScreen: settingsScreen

    Timer {
        id: timer
    }

    MouseArea {
        anchors.fill: parent
        onPressed: function(mouse) {
            settingsScreen.control.forceActiveFocus()
            mouse.accepted = false
        }
        propagateComposedEvents: true
    }

    QtObject {
        id: navigator

        function openNodeSettings() {
            dapRightPanelFrame.frame.visible = true;
            dapRightPanel.push(nodeSettingsPanel);
        }

        function openRequests() {
            dapRightPanelFrame.frame.visible = true;
            dapRightPanel.push(requestsPanel);
        }

        function popPage() {
            dapRightPanel.clear();
            dapRightPanel.push(dapExtensionsBlock);
            dapRightPanelFrame.frame.visible = false;
        }
    }

    dapHeader.initialItem: DapSettingsTopPanel {
        id: topPanel

        MouseArea {
            anchors.fill: parent
            onClicked: function(mouse) {
                topPanel.forceActiveFocus()
                mouse.accepted = false
            }
            propagateComposedEvents: true
        }
    }

    dapScreen.initialItem: DapSettingsScreen {
        id: settingsScreen

        onNodeSettingsSignal: {
            dapRightPanel.pop();
            navigator.openNodeSettings();
        }

        onSwitchMenuTab: {
            for (var i = 0; i < modelMenuTab.count; ++i)
                if (modelMenuTab.get(i).tag === tag) {
                    modelMenuTab.setProperty(i, "showTab", state);
                    break;
                }
            menuTabChanged();
        }

        onSwitchAppsTab: {
            for (var i = 0; i < modelMenuTab.count; ++i)
                if (modelMenuTab.get(i).tag === tag && modelMenuTab.get(i).name === name) {
                    modelMenuTab.setProperty(i, "showTab", state);
                    break;
                }

            menuTabChanged();
        }
    }

    dapRightPanel.initialItem: DapExtensionsBlock {
        id: dapExtensionsBlock
    }
    dapRightPanelFrame.visible: true
    dapRightPanelFrame.frame.visible: false

    DapMessagePopup {
        id: clearMessagePopup
        dapButtonCancel.visible: true
        onSignalAccept: function (accept) {
            if (accept)
                settingsModule.clearNodeData();
        }
    }

    Connections {
        target: settingsModule

        function onSigVersionInfo(versionResult) {
            var jsonDocument = JSON.parse(versionResult);

            if (settingsModule.guiRequest) {
                // Only show popups for manual checks or when there's an actual update
                var shouldShowPopup = (jsonDocument.isManualCheck || jsonDocument.hasUpdate);

                if (jsonDocument.message === "Service not found" && shouldShowPopup && settingsModule.showWalletUpdatePopup) {
                    messagePopupVersion.smartOpenVersion(qsTr("Wallet update"), "", "", qsTr("Service not found"));
                } else if (!jsonDocument.hasUpdate && jsonDocument.message === "Reply version") {
                    if (jsonDocument.isManualCheck) {
                        logicMainApp.rcvReplyVersion();
                    }
                } else if (jsonDocument.message !== "" && jsonDocument.hasUpdate && settingsModule.showWalletUpdatePopup) {
                    messagePopupVersion.smartOpenVersion(qsTr("Wallet update"), settingsModule.walletVersion, jsonDocument.lastVersion, "");
                } else if (jsonDocument.message !== "" && shouldShowPopup && settingsModule.showWalletUpdatePopup)
                    messagePopupVersion.smartOpenVersion(qsTr("Wallet update"), "", "", jsonDocument.message);
            }
        }
        function onSigNodeDataRemoved() {
            mainWindow.infoItem.showInfo(guiApp.scaleFactor * 200, 0, mainWindow.width * 0.5, guiApp.scaleFactor * 8, qsTr("Node data cleared"), pathResources + pathTheme + "/icons/other/check_icon.png");
        }
    }
}
