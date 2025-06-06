import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

DapBottomScreen {
    id: removeWalletScreen

    property string walletNameToDelete: ""

    heightForm: 250 * guiApp.scaleFactor
    header.text: qsTr("Delete Wallet")
    backButton.visible: true

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 16 * guiApp.scaleFactor
        spacing: 0

        Item {
            Layout.fillHeight: true
            Layout.minimumHeight: 20 * guiApp.scaleFactor
        }

        // Wallet name
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            text: "'" + walletNameToDelete + "'"
            font: mainFont.dapFont.regular16
            color: currTheme.white
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
        }

        // Warning message
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.topMargin: 12 * guiApp.scaleFactor
            text: qsTr("This action cannot be undone.\nMake sure you have backed up your wallet.")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            lineHeight: 1.3
        }

        Item {
            Layout.fillHeight: true
            Layout.minimumHeight: 20 * guiApp.scaleFactor
        }

        // Buttons row
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            // Cancel button
            DapButton {
                Layout.fillWidth: true
                Layout.minimumHeight: 44 * guiApp.scaleFactor
                Layout.maximumHeight: 44 * guiApp.scaleFactor
                textButton: qsTr("Cancel")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter
                defaultColorNormal0: currTheme.secondaryBackground
                defaultColorNormal1: currTheme.secondaryBackground
                defaultColorHovered0: currTheme.rowHover
                defaultColorHovered1: currTheme.rowHover

                onClicked: {
                    console.log("Cancel wallet deletion");
                    dapBottomPopup.pop();
                }
            }

            // Delete button
            DapButton {
                Layout.fillWidth: true
                Layout.minimumHeight: 44 * guiApp.scaleFactor
                Layout.maximumHeight: 44 * guiApp.scaleFactor
                textButton: qsTr("Delete")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter
                defaultColorNormal0: currTheme.red
                defaultColorNormal1: currTheme.red
                defaultColorHovered0: currTheme.redHover
                defaultColorHovered1: currTheme.redHover

                onClicked: {
                    console.log("Confirm delete wallet:", walletNameToDelete);
                    walletModule.removeWallet(walletNameToDelete);
                    dapBottomPopup.hide();
                }
            }
        }
    }

    // Connections for wallet removal result
    Connections {
        target: walletModule
        function onSigWalletRemove(walletName) {
            console.log("Wallet removed successfully:", walletName);
            walletModule.updateWalletList();
        }

        function onWalletOperationError(error) {
            console.log("Wallet removal error:", error);
        }
    }
}
