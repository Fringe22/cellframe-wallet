import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

DapBottomScreen {
    id: exportWalletScreen

    heightForm: walletModelList.count > 4 ? 450 * guiApp.scaleFactor : 150 * guiApp.scaleFactor + walletModelList.count * 68 * guiApp.scaleFactor
    header.text: qsTr("Export Wallet")
    backButton.visible: true

    property string selectedWalletName: ""

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text {
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.minimumHeight: 15 * guiApp.scaleFactor
            Layout.maximumHeight: 15 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            text: qsTr("Select wallet to export")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
        }

        // Wallets list
        ListView {
            id: walletsListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.bottomMargin: 16 * guiApp.scaleFactor

            clip: true
            model: walletModelList
            spacing: 4 * guiApp.scaleFactor

            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate: Item {
                height: 64 * guiApp.scaleFactor
                width: walletsListView.width

                Rectangle {
                    id: background
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.topMargin: 6 * guiApp.scaleFactor
                    anchors.bottomMargin: 6 * guiApp.scaleFactor
                    color: isNodeWallet ? currTheme.secondaryBackground : walletMouseArea.containsMouse || nameWallet.isHover ? currTheme.rowHover : currTheme.secondaryBackground
                    radius: 8 * guiApp.scaleFactor
                    border.width: 1
                    border.color: currTheme.border

                    MouseArea {
                        id: walletMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (isNodeWallet) {
                                console.log("DapExportWalletBottomScreen: Cannot export node wallet:", walletName);
                                return;
                            }

                            selectedWalletName = walletName;

                            // Use platform-specific export method
                            if (Qt.platform.os === "android") {
                                walletModule.exportWallet(selectedWalletName, "android_intent");
                                dapBottomPopup.hide();
                            } else if (Qt.platform.os === "ios") {
                                walletModule.exportWallet(selectedWalletName, "ios_picker");
                                dapBottomPopup.hide();
                            } else {
                                exportFileDialog.selectedFile = exportFileDialog.currentFolder + "/" + selectedWalletName + ".dwallet";
                                exportFileDialog.open();
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8 * guiApp.scaleFactor
                        anchors.rightMargin: 8 * guiApp.scaleFactor
                        anchors.topMargin: 8 * guiApp.scaleFactor
                        anchors.bottomMargin: 8 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        // Wallet info
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: 8 * guiApp.scaleFactor
                            Layout.rightMargin: 16 * guiApp.scaleFactor

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 2

                                // Wallet name
                                DapBigText {
                                    id: nameWallet
                                    Layout.fillWidth: true
                                    fullText: walletName
                                    textFont: mainFont.dapFont.regular14
                                    textColor: isNodeWallet ? currTheme.gray : isMigrate ? currTheme.orange : currTheme.white
                                    horizontalAlign: Text.AlignLeft
                                    verticalAlign: Text.AlignVCenter
                                    Layout.preferredHeight: 20 * guiApp.scaleFactor
                                }

                                Text {
                                    text: isNodeWallet ? qsTr("Node internal") : isMigrate ? qsTr("Migrated") : qsTr("Cellframe-wallet internal")
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.gray
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }

                        // Wallet origin icon (Node/Migrated/App)
                        Item {
                            id: originIconContainer
                            Layout.alignment: Qt.AlignRight
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            visible: true

                            property string originIconSource: isNodeWallet 
                                ? pathResources + pathTheme + "/icons/other/node_circle.svg"
                                : (isMigrate 
                                    ? pathResources + pathTheme + "/icons/other/migrate_circle.svg"
                                    : pathResources + pathTheme + "/icons/other/wallet_circle.svg")

                            property string originTooltipText: isNodeWallet 
                                ? qsTr("Node internal")
                                : (isMigrate 
                                    ? qsTr("Migrated")
                                    : qsTr("Cellframe-wallet internal"))

                            DapImageRender {
                                id: originIcon
                                anchors.fill: parent
                                source: originIconContainer.originIconSource
                                sourceSize.width: 18 * guiApp.scaleFactor
                                sourceSize.height: 18 * guiApp.scaleFactor
                            }

                            MouseArea {
                                id: originMouseArea
                                anchors.fill: parent
                                hoverEnabled: true

                                DapCustomToolTip {
                                    visible: originMouseArea.containsMouse
                                    contentText: originIconContainer.originTooltipText
                                    bottomRect.visible: false
                                }
                            }
                        }

                        // Lock status icon
                        Item {
                            id: protectIcon
                            Layout.alignment: Qt.AlignRight
                            width: 28 * guiApp.scaleFactor
                            height: 28 * guiApp.scaleFactor
                            visible: statusProtected !== ""

                            DapImageRender {
                                anchors.centerIn: parent
                                source: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                                sourceSize.width: 20 * guiApp.scaleFactor
                                sourceSize.height: 20 * guiApp.scaleFactor
                            }
                        }

                        // Info icon for node wallets
                        Item {
                            id: infoIcon
                            Layout.alignment: Qt.AlignRight
                            width: 24 * guiApp.scaleFactor
                            height: 24 * guiApp.scaleFactor
                            visible: isMigrate || isNodeWallet

                            DapImageRender {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                                sourceSize.width: 16 * guiApp.scaleFactor
                                sourceSize.height: 16 * guiApp.scaleFactor
                            }

                                DapCustomToolTip {
                                id: infoToolTip
                                bottomRect.visible: false
                                contentText: isMigrate ? qsTr("Migrated") : qsTr("Node internal")
                                visible: infoArea.containsMouse
                            }

                            MouseArea {
                                id: infoArea
                                hoverEnabled: true
                                anchors.fill: parent
                            }
                        }
                    }
                }
            }
        }
    }

    // File dialog for wallet export
    FileDialog {
        id: exportFileDialog
        title: qsTr("Export Wallet")
        nameFilters: [qsTr("Wallet files (*.dwallet)")]
        fileMode: FileDialog.SaveFile
        defaultSuffix: "dwallet"
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)

        onAccepted: {
            console.log("DapExportWalletBottomScreen: FileDialog accepted");
            console.log("DapExportWalletBottomScreen: selectedWalletName =", selectedWalletName);
            console.log("DapExportWalletBottomScreen: selectedFile =", selectedFile);
            console.log("DapExportWalletBottomScreen: currentFolder =", currentFolder);

            walletModule.exportWallet(selectedWalletName, selectedFile);
            dapBottomPopup.hide();
        }

        onRejected: {
            console.log("DapExportWalletBottomScreen: FileDialog - onRejected");
        }
    }

    // Update wallet list when screen becomes visible
    onVisibleChanged: {
        if (visible) {
            walletModule.updateWalletList();
        }
    }

    // Connections for wallet export result
    Connections {
        target: walletModule
        function onWalletOperationSuccess(message) {
            console.log("DapExportWalletBottomScreen: Wallet export success:", message);
        // Show success notification to user
        // TODO: Add notification system call here
        }

        function onWalletOperationError(error) {
            console.log("DapExportWalletBottomScreen: Wallet export error:", error);
        // Show error notification to user
        // TODO: Add notification system call here
        }
    }
}
