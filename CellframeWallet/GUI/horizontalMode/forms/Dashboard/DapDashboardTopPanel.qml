import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import Demlabs 1.0
import qmlclipboard 1.0
import "../../"
import "../"
import "../controls" as Controls
import "qrc:/widgets" as Widgets
import "qrc:/widgets"
import "Components"


Controls.DapTopPanel {
    property alias layout: layout

    property bool isModel: false
    property string statusProtected: ""
    property alias comboBoxCurrentWallet: comboBoxCurrentWallet

    // References to wallet popups
    property var walletSettingsPopup: null
    property var exportWalletPopup: null
    property string currentWalletPkeyHash: walletModule.getCurrentPkeyWallet()

    // Enable loading progress display for this panel
    isShowLoadProgress: true

    QMLClipboard {
        id: clipboard
    }

    // Reserve space on right when "No connection" indicator is visible (in DapTopPanel)
    property bool connectionIndicatorVisible: !isNodeWorking && walletModelList.count > 0 && !walletModule.isCachedData

    RowLayout {
        id: layout
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.rightMargin: connectionIndicatorVisible ? 320 * guiApp.scaleFactor : 0
        spacing: 0

        Text {
            text: qsTr("Wallet:")
            font: mainFont.dapFont.regular14
            color: currTheme.gray
            Layout.leftMargin: 24 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignVCenter
            Layout.bottomMargin: 1 * guiApp.scaleFactor
            visible: isNodeWorking || walletModelList.count > 0
        }

        DapWalletComboBox {
            id: comboBoxCurrentWallet

            Layout.fillHeight: true
            Layout.topMargin: 9 * guiApp.scaleFactor
            Layout.bottomMargin: 10 * guiApp.scaleFactor
            Layout.leftMargin: 6 * guiApp.scaleFactor
            width: 220 * guiApp.scaleFactor
            displayText: walletModule.currentWalletName
            font: mainFont.dapFont.regular14
            enabled: isNodeWorking || walletModelList.count > 0
            visible: isNodeWorking || walletModelList.count > 0

            model: walletModelList

            enabledIcon: pathResources + pathTheme + "/icons/other/icon_activate.svg"
            disabledIcon: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
            enabledIconBlack: pathResources + pathTheme + "/icons/other/unlock_black.svg"
            disabledIconBlack: pathResources + pathTheme + "/icons/other/lock_black.svg"

            Component.onCompleted: {
                console.log("DapDashboardTopPanel onCompleted", "logicMainApp.currentWalletIndex", walletModule.currentWalletIndex);
                setCurrentIndex(walletModule.currentWalletIndex);
            }

            defaultText: qsTr("Wallets")
        }

        Rectangle {
            id: buttonActivate
            Layout.leftMargin: 8 * guiApp.scaleFactor
            width: 32 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            radius: 4
            visible: (isNodeWorking || walletModelList.count > 0) && isModel
            enabled: isNodeWorking
            color: area.containsMouse ? currTheme.rowHover : currTheme.secondaryBackground

            Image {
                anchors.centerIn: parent
                source: {
                    if (statusProtected === "") {
                        return pathResources + pathTheme + "/icons/other/icon_activate_pass.svg";
                    }
                    return statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg";
                }
                mipmap: true
            }

            Widgets.DapCustomToolTip {
                visible: area.containsMouse
                contentText: logicWallet.walletStatus === "" ? qsTr("Create password for this wallet") : (logicWallet.walletStatus === "non-Active" ? qsTr("Unlock wallet") : qsTr("Deactivate wallet"))
                onVisibleChanged: {
                    updatePos();
                }
            }

            MouseArea {
                id: area
                hoverEnabled: true
                anchors.fill: parent

                onClicked: {
                    if (walletModelList.get(walletModule.currentWalletIndex).statusProtected === "") {
                        tryCreatePasswordWalletPopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName, createPasswordWalletPopup, false);
                    } else if (walletModelList.get(walletModule.currentWalletIndex).statusProtected === "non-Active") {
                        walletActivatePopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName, false);
                    } else {
                        walletDeactivatePopup.show(walletModelList.get(walletModule.currentWalletIndex).walletName);
                    }
                }
            }
        }

        Rectangle {
            id: buttonSettings
            Layout.leftMargin: 8 * guiApp.scaleFactor
            width: 32 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            radius: 4
            color: enabled ? settingsArea.containsMouse ? currTheme.rowHover : currTheme.secondaryBackground : currTheme.input
            enabled: isNodeWorking
            visible: isNodeWorking || walletModelList.count > 0


            Image {
                anchors.centerIn: parent
                source: pathResources + pathTheme + "/icons/navigation/icon_settings.svg"
                mipmap: true
            }

            Widgets.DapCustomToolTip {
                visible: settingsArea.containsMouse
                contentText: qsTr("Wallet settings")
                onVisibleChanged: {
                    updatePos();
                }
            }

            MouseArea {
                id: settingsArea
                hoverEnabled: true
                anchors.fill: parent

                onClicked: {
                    if (walletSettingsPopup) {
                        walletSettingsPopup.show(isModel, statusProtected !== "");
                    }
                }
            }
        }

        // WalletConnect button
        Rectangle {
            id: buttonWalletConnect
            Layout.leftMargin: 8 * guiApp.scaleFactor
            width: 32 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            radius: 4
            color: wcArea.containsMouse ? currTheme.rowHover : currTheme.secondaryBackground
            visible: isNodeWorking && typeof web3Module !== "undefined"

            // WalletConnect status indicator
            // Unified API properties for WC status
            property var wcStatus: (typeof web3Module !== "undefined" && web3Module) ? web3Module.protocolsStatus["walletconnect"] : null
            property bool wcConnected: wcStatus ? wcStatus.connected : false
            property bool hasActiveSessions: (typeof web3Module !== "undefined" && web3Module) ? web3Module.activeSessions.length > 0 : false

            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 2 * guiApp.scaleFactor
                anchors.rightMargin: 2 * guiApp.scaleFactor
                width: 8 * guiApp.scaleFactor
                height: 8 * guiApp.scaleFactor
                radius: 4 * guiApp.scaleFactor
                color: parent.hasActiveSessions ? "#22c55e" : (parent.wcConnected ? "#f59e0b" : "#6b7280")
                visible: parent.wcConnected || parent.hasActiveSessions
            }

            DapImageRender {
                anchors.centerIn: parent
                width: 18 * guiApp.scaleFactor
                height: 18 * guiApp.scaleFactor
                source: pathResources + pathTheme + "/icons/web3/icon_link.svg"
                sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
            }

            Widgets.DapCustomToolTip {
                visible: wcArea.containsMouse
                contentText: {
                    if (typeof web3Module === "undefined") return qsTr("Web3 Connect");
                    if (parent.parent.hasActiveSessions) {
                        return qsTr("Web3: %1 active session(s)").arg(web3Module.activeSessions.length);
                    }
                    return parent.parent.wcConnected ? 
                        qsTr("Web3: Ready") : qsTr("Web3: Connect to dApp");
                }
                onVisibleChanged: {
                    updatePos();
                }
            }

            MouseArea {
                id: wcArea
                hoverEnabled: true
                anchors.fill: parent

                onClicked: {
                    if (mainWindow.walletConnectPopup) {
                        mainWindow.walletConnectPopup.open()
                    }
                }
            }
        }

        Text {
            text: qsTr("Wallet pkey hash: ")
            font: mainFont.dapFont.regular14
            color: currTheme.gray
            Layout.leftMargin: 32 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignLeft
            visible: !isLoading && statusProtected !== "non-Active"
        }

        Text {
            id: walletPkey
            text: currentWalletPkeyHash
            font: mainFont.dapFont.regular14
            color: addrArea.containsMouse || addrImgArea.containsMouse ? currTheme.lime : currTheme.white
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: 4 * guiApp.scaleFactor
            Layout.maximumWidth: connectionIndicatorVisible ? 150 * guiApp.scaleFactor : 300 * guiApp.scaleFactor
            elide: Qt.ElideMiddle
            visible: !isLoading && statusProtected !== "non-Active"

            Widgets.DapCustomToolTip{
                visible: addrArea.containsMouse || addrImgArea.containsMouse
                contentText: currentWalletPkeyHash
                onVisibleChanged: updatePos()
            }
            MouseArea{
                id: addrArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    showInfoNotification("Hash copied", "check_icon.png")
                    clipboard.setText(currentWalletPkeyHash)
                }
            }
        }

        Image
        {
            visible: walletPkey.visible
            Layout.alignment: Qt.AlignVCenter | Qt.AlignLeft
            width: 16 * guiApp.scaleFactor
            height: 16 * guiApp.scaleFactor
            mipmap: true
            source: addrArea.containsMouse ||
                    addrImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg":
                                                pathResources + pathTheme + "/icons/other/copy_small.svg"

            MouseArea{
                id: addrImgArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    showInfoNotification("Hash copied", "check_icon.png")
                    clipboard.setText(currentWalletPkeyHash)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        // Cached data indicator — shown only on Wallet page when offline
        Rectangle {
            id: cachedIndicatorRect
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignVCenter
            height: 24 * guiApp.scaleFactor
            width: cachedDataText.width + 16 * guiApp.scaleFactor
            radius: 4
            color: "transparent"
            border.color: currTheme.orange
            border.width: 1
            visible: walletModule.isCachedData && walletModelList.count > 0

            Text {
                id: cachedDataText
                anchors.centerIn: parent
                font: mainFont.dapFont.regular12
                color: currTheme.orange
                text: qsTr("Offline — cached data")
            }
        }

        // Payment button
        Widgets.DapButton {
            id: newPaymentButton
            Layout.rightMargin: 24 * guiApp.scaleFactor
            enabled: statusProtected !== "non-Active" && !isLoading
            visible: isNodeWorking

            textButton: qsTr("Send")

            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 164 * guiApp.scaleFactor
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked: {
                walletInfo.name = walletModule.currentWalletName;
                dapRightPanel.pop();
                navigator.newPayment();
            }

            Widgets.DapCustomToolTip {
                contentText: qsTr("Sending tokens between your accounts")
            }
        }
    }

    function updateStatusWalletInfo() {
        isModel = !walletModelList.count ? false : true;
        statusProtected = walletModelList.get(walletModule.currentWalletIndex).statusProtected;
        comboBoxCurrentWallet.displayText = walletModule.getCurrentWalletName();
        currentWalletPkeyHash = walletModule.getCurrentPkeyWallet()
    }

    Connections {
        target: walletModule

        function onCurrentWalletChanged() {
            updateStatusWalletInfo();
        }

        function onWalletsModelChanged() {
            updateStatusWalletInfo();
        }

        function onListWalletChanged() {
            console.log("DapDashboardTopPanel onModelWalletsUpdated", "currentWalletName", walletModule.currentWalletName, "currentWalletIndex", walletModule.currentWalletIndex);

            if (walletModule.currentWalletIndex >= 0) {
                comboBoxCurrentWallet.displayText = walletModule.currentWalletName;
                updateStatusWalletInfo();
            }
        }

        function onWalletOperationSuccess(message) {
            mainWindow.showInfoNotification(message, "check_icon.png");
        }

        function onWalletOperationError(error) {
            mainWindow.showInfoNotification(error, "no_icon.png");
        }
    }

    Component.onCompleted: {
        updateStatusWalletInfo();
    }
}
