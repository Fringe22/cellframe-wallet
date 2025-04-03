import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import Qt.labs.settings 1.0
import QtQuick.Layouts 1.3
import qmlclipboard 1.0
import "qrc:/widgets"
import "../../controls"

DapBottomScreen{
    property var tokenData: selectedToken.get(0)

    heightForm: guiApp.scale(372)
    header.text: tokenData.tokenName

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: guiApp.scale(16)
        anchors.bottomMargin: 0
        spacing: 0

        Text
        {
            Layout.topMargin: guiApp.scale(4)
            text: qsTr("Balance")
            font: mainFont.dapFont.medium14
            color: currTheme.gray
        }
        DapBigText
        {
            Layout.topMargin: guiApp.scale(8)
            Layout.fillWidth: true
            height: guiApp.scale(20)
            textColor: currTheme.white
            horizontalAlign: Qt.AlignLeft
            verticalAlign: Qt.AlignVCenter
            fullText: tokenData.value + " " + tokenData.tokenName
            textFont: mainFont.dapFont.medium16
            width: guiApp.scale(343)
        }

        Text
        {
            Layout.topMargin: guiApp.scale(20)
            text: qsTr("Wallet address")
            font: mainFont.dapFont.medium14
            color: currTheme.gray
        }
        Text
        {
            id: addressWallet
            Layout.topMargin: guiApp.scale(8)
            Layout.fillWidth: true
            Layout.minimumHeight: guiApp.scale(95)
//            width: 343
//            height: 20
            text:  walletModule.getCurrentAddressWallet()
            font: mainFont.dapFont.medium16
            color: currTheme.white
            wrapMode: Text.WrapAnywhere
        }

        RowLayout{
            Layout.topMargin: guiApp.scale(40)
            Layout.fillWidth: true
            Layout.leftMargin: guiApp.scale(47)
            Layout.rightMargin: guiApp.scale(47)
            spacing: guiApp.scale(17)

            DapButton{
                Layout.fillWidth: true
                Layout.minimumHeight: guiApp.scale(36)
                Layout.maximumHeight: guiApp.scale(36)

                textButton: qsTr("Copy address")

                implicitHeight: guiApp.scale(36)
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    clipboard.setText(addressWallet.text)
                    dapMainWindow.infoItem.showInfo(
                                0,0,
                                qsTr("Address copied"),
                                "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")
//                    dialog.close()
//                    signalAccept(true)
                }

            }

            DapButton{
                Layout.fillWidth: true
                Layout.minimumHeight: guiApp.scale(36)
                Layout.maximumHeight: guiApp.scale(36)

                textButton: qsTr("Send")

                implicitHeight: guiApp.scale(36)
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    dapBottomPopup.push("qrc:/verticalMode/forms/Wallets/Parts/TokenSend.qml")
//                    dialog.close()
//                    signalAccept(true)
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
