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
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.topMargin: 6 * guiApp.scaleFactor
                    anchors.bottomMargin: 6 * guiApp.scaleFactor
                    color: walletMouseArea.containsMouse ? currTheme.rowHover : currTheme.secondaryBackground
                    radius: 8 * guiApp.scaleFactor
                    border.width: 1
                    border.color: currTheme.border

                    MouseArea {
                        id: walletMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            selectedWalletName = walletName;
                            console.log("DapExportWalletBottomScreen: ПЕРЕД открытием диалога, выбран кошелек:", selectedWalletName);

                            try {
                                console.log("DapExportWalletBottomScreen: ПОПЫТКА открыть диалог");
                                exportFileDialog.open();
                                console.log("DapExportWalletBottomScreen: ПОСЛЕ открытия диалога");
                            } catch (e) {
                                console.log("DapExportWalletBottomScreen: ОШИБКА при открытии диалога:", e);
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

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                spacing: 2 * guiApp.scaleFactor

                                Text {
                                    text: walletName
                                    font: mainFont.dapFont.regular14
                                    color: isMigrate || isNodeWallet ? currTheme.gray : currTheme.white
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    text: isMigrate || isNodeWallet ? qsTr("Node wallet") : qsTr("App wallet")
                                    font: mainFont.dapFont.regular10
                                    color: currTheme.gray
                                    verticalAlignment: Text.AlignVCenter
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
                                contentText: qsTr("The wallet belongs to the node")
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
        selectedFile: StandardPaths.writableLocation(StandardPaths.DocumentsLocation) + "/" + selectedWalletName + ".dwallet"

        onAccepted: {
            console.log("DapExportWalletBottomScreen: FileDialog - onAccepted, selectedFile:", selectedFile);

            // Convert file URL to local path
            var localPath = selectedFile.toString();
            if (localPath.startsWith("file://")) {
                localPath = localPath.substring(7); // Remove "file://" prefix
            }

            console.log("DapExportWalletBottomScreen: FileDialog - экспорт кошелька", selectedWalletName, "в:", localPath);
            walletModule.exportWallet(selectedWalletName, localPath);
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
            console.log("Wallet export success:", message);
        }

        function onWalletOperationError(error) {
            console.log("Wallet export error:", error);
        }
    }
}
