import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtCore
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

DapBottomScreen {
    id: walletSettingsScreen

    property bool isModelAvailable: walletModelList.count > 0

    heightForm: isModelAvailable ? 368 * guiApp.scaleFactor : 280 * guiApp.scaleFactor
    header.text: qsTr("Wallet Controls")

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text {
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.minimumHeight: 15 * guiApp.scaleFactor
            Layout.maximumHeight: 15 * guiApp.scaleFactor
            text: qsTr("Actions")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
        }

        // Create new wallet button
        DapButton {
            id: createButton
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Create new wallet")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked: {
                console.log("Create wallet clicked - vertical mode");
                dapBottomPopup.hide();
                logicMainApp.restoreWalletMode = false;
                dapBottomPopup.show(pathForms + "/Settings/BottomForms/DapCreateWallet.qml");
            }
        }

        // Restore wallet button
        DapButton {
            id: restoreButton
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Restore wallet")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked: {
                console.log("Restore wallet clicked - vertical mode");
                dapBottomPopup.hide();
                logicMainApp.restoreWalletMode = true;
                dapBottomPopup.show(pathForms + "/Settings/BottomForms/DapCreateWallet.qml");
            }
        }

        // Import wallet button
        DapButton {
            id: importButton
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Import wallet")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked: {
                console.log("Import wallet clicked - vertical mode");
                if (Qt.platform.os === "android") {
                    console.log("Using Android Intent for wallet import");
                    walletModule.importWallet("android_intent");
                } else if (Qt.platform.os === "ios") {
                    console.log("Using iOS Document Picker for wallet import");
                    walletModule.importWallet("ios_picker");
                } else {
                    importFileDialog.open();
                }
            }
        }

        // Export wallet button
        DapButton {
            id: exportButton
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Export wallet")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            enabled: isModelAvailable
            visible: isModelAvailable

            onClicked: {
                console.log("Export wallet clicked - vertical mode");
                dapBottomPopup.push(pathForms + "/controls/DapExportWalletBottomScreen.qml");
            }
        }

        // Manage wallets button
        DapButton {
            id: manageButton
            Layout.fillWidth: true
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Manage wallets")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            enabled: isModelAvailable
            visible: isModelAvailable

            onClicked: {
                console.log("Manage wallets clicked - vertical mode");
                dapBottomPopup.push(pathForms + "/controls/DapWalletManagerBottomScreen.qml");
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    // Update model availability when component becomes visible
    onVisibleChanged: {
        if (visible) {
            isModelAvailable = walletModelList.count > 0;
            walletModule.updateWalletList();
        }
    }

    // File dialog for wallet import
    FileDialog {
        id: importFileDialog
        title: qsTr("Import Wallet")
        nameFilters: [qsTr("Wallet files (*.dwallet)")]
        fileMode: FileDialog.OpenFile
        defaultSuffix: "dwallet"
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)

        onAccepted: {
            // Pass the full URL path directly to C++ code
            walletModule.importWallet(selectedFile);
            dapBottomPopup.hide();
        }
    }

    // Connections for wallet list updates
    Connections {
        target: walletModule
        function onListWalletChanged() {
            isModelAvailable = walletModelList.count > 0;
        }

        function onWalletOperationSuccess(message) {
            console.log("Wallet operation success:", message);

            // Close popup after successful wallet operation (import/export)
            if (visible) {
                console.log("Closing wallet settings popup after successful operation");
                dapBottomPopup.hide();
            }

            walletModule.updateWalletList();
        }

        function onWalletOperationError(error) {
            console.log("Wallet operation error:", error);
        // Keep popup open on error so user can try again
        }
    }

    // Connections for wallet model count changes
    Connections {
        target: walletModelList
        function onCountChanged() {
            isModelAvailable = walletModelList.count > 0;
        }
    }
}
