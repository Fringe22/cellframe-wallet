import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets/"

Page {
    title: qsTr("Wallet")
    background: Rectangle {
        color: currTheme.mainBackground
    }
    hoverEnabled: true

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        DapImageRender {
            Layout.topMargin: 80 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            sourceSize.width: 134 * guiApp.scaleFactor
            sourceSize.height: 214 * guiApp.scaleFactor
            //            mipmap: true
            source: pathResources + pathTheme + "/Illustratons/Wallet.svg"
        }
        Text {
            Layout.topMargin: 47 * guiApp.scaleFactor
            Layout.leftMargin: 27 * guiApp.scaleFactor
            Layout.rightMargin: 27 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter

            text: qsTr("You don’t have any wallets. Create a new wallet or import an existing one.")
            font: mainFont.dapFont.medium16
            color: currTheme.gray
            wrapMode: Text.WordWrap
        }

        DapButton {
            id: addWalletButton
            Layout.topMargin: 32 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter

            implicitWidth: 165 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            radius: currTheme.radiusButton
            enabled: modulesController.nodeIsConnected
            textButton: qsTr("Get started")

            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            colorTextButton: currTheme.white
            onClicked: {
                console.log("Get started clicked - vertical mode");
                dapBottomPopup.show(pathForms + "/controls/DapWalletSettingsBottomScreen.qml");
            }
        }

        // Hint text shown when the button is disabled
        Text {
            id: disabledHintText
            Layout.topMargin: 12 * guiApp.scaleFactor
            Layout.leftMargin: 27 * guiApp.scaleFactor
            Layout.rightMargin: 27 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true

            visible: !addWalletButton.enabled
            color: currTheme.gray
            font: mainFont.dapFont.regular12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: {
                if (app.nodeMode === 1 && app.nodeURL === "") {
                    return qsTr("To get started, enter the node address in Settings → General → Remote node address");
                } else if (app.nodeMode === 0) {
                    return qsTr("Waiting for local node connection...");
                } else {
                    return qsTr("Waiting for node connection...");
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
