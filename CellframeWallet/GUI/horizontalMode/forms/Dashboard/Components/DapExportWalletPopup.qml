import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import Qt5Compat.GraphicalEffects
import "../../../"
import "../../"
import "../../controls"
import "qrc:/widgets"

Item {
    id: exportWalletPopup

    property string selectedWalletName: ""

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: {}
            onClicked: hide()
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 100
            }
        }
    }

    Rectangle {
        id: popupFrame
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        width: 380 * guiApp.scaleFactor
        height: walletModelList.count > 4 ? 401 * guiApp.scaleFactor : 126 * guiApp.scaleFactor + walletModelList.count * 61 * guiApp.scaleFactor
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea {
            anchors.fill: parent
        }

        HeaderButtonForRightPanels {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 9 * guiApp.scaleFactor
            anchors.rightMargin: 10 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            onClicked: hide()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.bottomMargin: 16 * guiApp.scaleFactor
            spacing: 0

            Item {
                Layout.fillWidth: true
                height: 66 * guiApp.scaleFactor

                Text {
                    width: parent.width
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Export Wallet")
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                }
            }

            Rectangle {
                id: section
                color: currTheme.mainBackground
                Layout.fillWidth: true
                height: 29 * guiApp.scaleFactor

                Text {
                    color: currTheme.white
                    text: qsTr("Select wallet to export")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 24 * guiApp.scaleFactor
                }
            }

            ListView {
                id: walletsListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                ScrollBar.vertical: ScrollBar {
                    active: true
                }
                model: walletModelList

                delegate: Item {
                    height: 61 * guiApp.scaleFactor
                    width: walletsListView.width

                    Rectangle {
                        id: walletItem
                        anchors.fill: parent
                        color: walletMouseArea.containsMouse ? currTheme.rowHover : "transparent"
                        radius: 8 * guiApp.scaleFactor

                        MouseArea {
                            id: walletMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !isNodeWallet // Disable click for node wallets
                            onClicked: {
                                if (isNodeWallet) {
                                    console.log("DapExportWalletPopup: Cannot export node wallet:", walletName);
                                    return;
                                }

                                selectedWalletName = walletName;
                                hide();
                                exportFileDialog.open();
                            }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.bottomMargin: 1 * guiApp.scaleFactor
                        spacing: 0

                        Item {
                            Layout.fillHeight: true
                            Layout.fillWidth: true
                            Layout.leftMargin: 24 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignLeft

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                spacing: 2 * guiApp.scaleFactor

                                DapBigText {
                                    fullText: walletName
                                    textFont: mainFont.dapFont.regular14
                                    textColor: isNodeWallet ? currTheme.gray : isMigrate ? currTheme.orange : currTheme.white
                                    verticalAlign: Text.AlignVCenter
                                    width: 200 * guiApp.scaleFactor
                                    height: 20 * guiApp.scaleFactor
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
                            Layout.rightMargin: 4 * guiApp.scaleFactor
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

                            Image {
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

                        Item {
                            id: protectIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 8 * guiApp.scaleFactor
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            visible: statusProtected !== ""

                            Image {
                                anchors.centerIn: parent
                                source: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                visible: protectArea.containsMouse
                                contentText: statusProtected === "non-Active" ? qsTr("Wallet is locked") : qsTr("Wallet is unlocked")
                            }

                            MouseArea {
                                id: protectArea
                                hoverEnabled: true
                                anchors.fill: parent
                            }
                        }

                        Item {
                            id: nodeWalletIcon
                            Layout.alignment: Qt.AlignRight
                            Layout.rightMargin: 24 * guiApp.scaleFactor
                            width: 18 * guiApp.scaleFactor
                            height: 18 * guiApp.scaleFactor
                            visible: isNodeWallet || isMigrate

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/ic_info.svg"
                                width: 18 * guiApp.scaleFactor
                                height: 18 * guiApp.scaleFactor
                                mipmap: true
                            }

                            DapCustomToolTip {
                                bottomRect.visible: false
                                contentText: isNodeWallet ? qsTr("Node internal wallet cannot be exported") : qsTr("Migrated")
                                visible: nodeWalletArea.containsMouse
                            }
                            MouseArea {
                                id: nodeWalletArea
                                hoverEnabled: true
                                anchors.fill: parent
                            }
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: currTheme.mainBackground
                        visible: index !== walletModelList.count - 1
                    }
                }
            }
        }
    }

    Connections {
        target: walletModelList
        function onCountChanged() {
            // Update the popup when wallet count changes
            if (visible && walletModelList.count === 0) {
                hide();
            }
        }
    }

    Connections {
        target: walletModule
        function onSigWalletRemove(rcvData) {
            // Update wallet list when wallet is removed
            console.log("Wallet removed, updating list");
            if (visible) {
                walletModule.updateWalletList();
            }
        }

        function onListWalletChanged() {
            // Update wallet list when model changes
            console.log("Wallet list changed in export popup");
        }

        function onWalletOperationSuccess(message) {
            console.log("Wallet operation success in export popup:", message);
        }
    }

    InnerShadow {
        anchors.fill: popupFrame
        source: popupFrame
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: popupFrame.opacity
        fast: true
        cached: true
    }

    DropShadow {
        anchors.fill: popupFrame
        source: popupFrame
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: popupFrame.opacity ? 0.42 : 0
        cached: true
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        popupFrame.opacity = 0.0;
        visible = false;
    }

    function show() {
        walletModule.updateWalletList();
        visible = true;
        backgroundFrame.opacity = 0.4;
        popupFrame.opacity = 1;
    }

    function open() {
        show();
    }

    function close() {
        hide();
    }

    // Export file dialog
    FileDialog {
        id: exportFileDialog
        title: qsTr("Export Wallet")
        nameFilters: [qsTr("Wallet files (*.dwallet)")]
        fileMode: FileDialog.SaveFile
        defaultSuffix: "dwallet"
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        selectedFile: StandardPaths.writableLocation(StandardPaths.DocumentsLocation) + "/" + selectedWalletName + ".dwallet"
        onAccepted: {
            // Pass the full URL path directly to C++ code
            walletModule.exportWallet(selectedWalletName, selectedFile);
        }
    }
}
