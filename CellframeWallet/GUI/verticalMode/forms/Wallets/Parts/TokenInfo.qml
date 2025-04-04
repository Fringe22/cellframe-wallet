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

    heightForm: 372 * guiApp.scaleFactor
    header.text: tokenData.tokenName

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text
        {
            Layout.topMargin: 4 * guiApp.scaleFactor
            text: qsTr("Balance")
            font: mainFont.dapFont.medium14
            color: currTheme.gray
        }
        DapBigText
        {
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.fillWidth: true
            height: 20 * guiApp.scaleFactor
            textColor: currTheme.white
            horizontalAlign: Qt.AlignLeft
            verticalAlign: Qt.AlignVCenter
            fullText: tokenData.value + " " + tokenData.tokenName
            textFont: mainFont.dapFont.medium16
            width: 343 * guiApp.scaleFactor
        }

        Text
        {
            Layout.topMargin: 20 * guiApp.scaleFactor
            text: qsTr("Wallet address")
            font: mainFont.dapFont.medium14
            color: currTheme.gray
        }
        Text
        {
            id: addressWallet
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.minimumHeight: 95 * guiApp.scaleFactor
//            width: 343
//            height: 20
            text:  walletModule.getCurrentAddressWallet()
            font: mainFont.dapFont.medium16
            color: currTheme.white
            wrapMode: Text.WrapAnywhere
        }

        RowLayout{
            Layout.topMargin: 40 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 47 * guiApp.scaleFactor
            Layout.rightMargin: 47 * guiApp.scaleFactor
            spacing: 17 * guiApp.scaleFactor

            DapButton{
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Copy address")

                implicitHeight: 36 * guiApp.scaleFactor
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
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Send")

                implicitHeight: 36 * guiApp.scaleFactor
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
