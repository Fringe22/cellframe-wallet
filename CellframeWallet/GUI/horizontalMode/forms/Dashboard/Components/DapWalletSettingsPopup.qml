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
    id: walletSettingsPopup

    property bool isModelAvailable: false
    property bool isWalletProtected: true
    property var exportWalletPopup: null
    property var walletsControllerPopup: null

    signal createWalletRequested
    signal restoreWalletRequested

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

        width: 328 * guiApp.scaleFactor
        height: isModelAvailable ? 368 * guiApp.scaleFactor : 280 * guiApp.scaleFactor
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
                    text: qsTr("Wallet controls")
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
                    text: qsTr("Actions")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 24 * guiApp.scaleFactor
                }
            }

            Column {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.topMargin: 16 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor

                DapButton {
                    id: createButton
                    width: parent.width
                    textButton: qsTr("Create new wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    DapCustomToolTip {
                        visible: createButton.hovered
                        contentText: qsTr("Create a new wallet")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        checkCurrentPageAndChange()
                        hide();
                        createWalletRequested();
                    }
                }

                DapButton {
                    id: restoreButton
                    width: parent.width
                    textButton: qsTr("Restore wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    DapCustomToolTip {
                        visible: restoreButton.hovered
                        contentText: qsTr("Restore wallet from seed phrase or backup file")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        checkCurrentPageAndChange()
                        hide();
                        restoreWalletRequested();
                    }
                }

                DapButton {
                    id: importButton
                    width: parent.width
                    textButton: qsTr("Import wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    DapCustomToolTip {
                        id: importTooltip
                        visible: importButton.hovered
                        contentText: qsTr("Import existing .dwallet file")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        hide();
                        console.log("Import wallet clicked");
                        importFileDialog.open();
                    }
                }

                DapButton {
                    id: exportButton
                    width: parent.width
                    textButton: qsTr("Export wallet")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    enabled: isModelAvailable
                    visible: isModelAvailable

                    DapCustomToolTip {
                        id: exportTooltip
                        visible: exportButton.hovered
                        contentText: qsTr("Export wallet to .dwallet file")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        hide();
                        console.log("Export wallet clicked, popup available:", exportWalletPopup !== null);
                        if (exportWalletPopup) {
                            exportWalletPopup.show();
                        }
                    }
                }

                DapButton {
                    id: manageButton
                    width: parent.width
                    textButton: qsTr("Manage wallets")
                    implicitHeight: 36 * guiApp.scaleFactor
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    enabled: isModelAvailable
                    visible: isModelAvailable

                    DapCustomToolTip {
                        id: manageTooltip
                        visible: manageButton.hovered
                        contentText: qsTr("Open wallet manager")
                        onVisibleChanged: {
                            updatePos();
                        }
                    }

                    onClicked: {
                        hide();
                        console.log("Manage wallets clicked, popup available:", walletsControllerPopup !== null);
                        if (walletsControllerPopup) {
                            walletsControllerPopup.show();
                        }
                    }
                }
            }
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

    function checkCurrentPageAndChange()
    {
        if(mainWindow.currentActivePage !== dashboardScreenPath)
        {
            mainWindow.openOtherPage(dashboardScreenPath)
        }
    }

    function hide() {
        backgroundFrame.opacity = 0.0;
        popupFrame.opacity = 0.0;
        visible = false;
    }

    function show(modelAvailable, walletProtected) {
        isModelAvailable = modelAvailable || false;
        isWalletProtected = walletProtected || false;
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

    // Connections for updating wallet list after import
    Connections {
        target: walletModule
        function onWalletOperationSuccess(message) {
            console.log("Wallet operation success:", message);
            walletModule.updateWalletList();
        }

        function onListWalletChanged() {
            console.log("Wallet list changed");
        }
    }

    // Import file dialog
    FileDialog {
        id: importFileDialog
        title: qsTr("Import Wallet")
        nameFilters: [qsTr("Wallet files (*.dwallet)")]
        fileMode: FileDialog.OpenFile
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        onAccepted: {
            // Pass the full URL path directly to C++ code
            walletModule.importWallet(selectedFile);
        }
    }
}
