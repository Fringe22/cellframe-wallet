import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets/"

Page {
    title: qsTr("Wallet")
    background: Rectangle {color: currTheme.mainBackground }
    hoverEnabled: true

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        DapImageRender {
            Layout.topMargin: guiApp.scale(80)
            Layout.alignment: Qt.AlignHCenter
            sourceSize.width: guiApp.scale(134)
            sourceSize.height: guiApp.scale(214)
//            mipmap: true
            source: "qrc:/verticalMode/Resources/" + pathTheme + "/Illustratons/Wallet.svg"
        }
        Text {
            Layout.topMargin: guiApp.scale(47)
            Layout.leftMargin: guiApp.scale(27)
            Layout.rightMargin: guiApp.scale(27)
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter

            text: qsTr("You don’t have any wallets. Create a new wallet or import an existing one.")
            font: mainFont.dapFont.medium16
            color: currTheme.gray
            wrapMode: Text.WordWrap
        }

        DapButton
        {
            Layout.topMargin: guiApp.scale(32)
            Layout.alignment: Qt.AlignHCenter

            implicitWidth: guiApp.scale(165)
            implicitHeight: guiApp.scale(36)
            radius: currTheme.radiusButton

            textButton: qsTr("Get started")

            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            colorTextButton: currTheme.white
            onClicked:
            {
                logicMainApp.restoreWalletMode = false
                dapBottomPopup.show("qrc:/verticalMode/forms/Settings/BottomForms/DapCreateWallet.qml")
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
