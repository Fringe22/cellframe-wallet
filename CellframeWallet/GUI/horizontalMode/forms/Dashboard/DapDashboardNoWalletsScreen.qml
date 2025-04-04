import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "../controls"
import "qrc:/widgets"

Page
{
    id: dapDiagnosticScreen

    background: Rectangle { color: currTheme.mainBackground}

    DapRectangleLitAndShaded
    {
        id: mainFrame
        anchors.fill: parent
        color: currTheme.secondaryBackground
        radius: currTheme.frameRadius
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData:
        Item
        {
            anchors.fill: parent

            ColumnLayout
            {
                anchors.fill: parent
                anchors.bottomMargin: guiApp.scale(67)
                spacing: 0
                visible: walletModule.currentWalletIndex < 0 ? true : walletModelList.get(walletModule.currentWalletIndex).isLoad

                Item{Layout.fillHeight: true}

                Image
                {
                    Layout.alignment: Qt.AlignHCenter
                    source: "qrc:/horizontalMode/Resources/" + pathTheme + "/Illustratons/wallet_illustration.png"
                    mipmap: true
                    fillMode: Image.PreserveAspectFit
                }

                DapButton
                {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: guiApp.scale(48)

                    id: addWalletButton

                    enabled: modulesController.isNodeWorking

                    implicitWidth: guiApp.scale(184)
                    implicitHeight: guiApp.scale(36)
                    textButton: qsTr("Create wallet")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText:Qt.AlignCenter
                    onClicked: navigator.createWallet()
                }

                RowLayout{
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: guiApp.scale(24)
                    spacing: guiApp.scale(4)

                    Text
                    {
                        font: mainFont.dapFont.medium14
                        color: currTheme.white
                        text: qsTr("Already have a wallet?")
                    }
                    Text
                    {
                        font: mainFont.dapFont.medium14
                        color: !modulesController.isNodeWorking ? currTheme.gray
                                                  : area.containsMouse ? currTheme.orange
                                                  : currTheme.lime
                        text: qsTr("Import")

                        MouseArea{
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: modulesController.isNodeWorking
                            onClicked: navigator.restoreWalletFunc()
                        }
                    }
                }
                Item{Layout.fillHeight: true}
            }

            ColumnLayout{
                anchors.fill: parent
                spacing: guiApp.scale(16)
                visible: walletModule.currentWalletIndex < 0 ? false : !walletModelList.get(walletModule.currentWalletIndex).isLoad

                Item{Layout.fillHeight: true}

                DapLoadIndicator {
                    Layout.alignment: Qt.AlignHCenter

                    indicatorSize: guiApp.scale(64)
                    countElements: 8
                    elementSize: guiApp.scale(10)

                    running: !walletModule.statusInit
                }


                Text
                {
                    Layout.alignment: Qt.AlignHCenter

                    font: mainFont.dapFont.medium18
                    color: currTheme.white
                    text: (walletModelList.count && !networkModel.count) ? qsTr("Connecting to a node...") : qsTr("Wallet data loading...")
                }
                Item{Layout.fillHeight: true}
            }
        }
    }
}
