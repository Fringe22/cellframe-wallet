import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.3
import "qrc:/widgets"

Item{

    property string nameWallet:""

    signal deactivatingSignal(var nameWallet, var statusRequest)

    id: popup

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.mainBackground
        opacity: 0.0

        MouseArea{
            anchors.fill: parent
            hoverEnabled: true
            onClicked: hide()
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle{
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: guiApp.scale(328)
        height: guiApp.scale(150)
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea{
            anchors.fill: parent
        }

        HeaderButtonForRightPanels{
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: guiApp.scale(9)
            anchors.rightMargin: guiApp.scale(10)

            height: guiApp.scale(20)
            width: guiApp.scale(20)
            heightImage: guiApp.scale(20)
            widthImage: guiApp.scale(20)

            normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
            hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"

            onClicked: hide()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: guiApp.scale(17)
            anchors.bottomMargin: guiApp.scale(24)
            spacing: 0

            Text{
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(50)
                Layout.rightMargin: guiApp.scale(50)
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Deactivate wallet")
                font: mainFont.dapFont.bold14
                lineHeightMode: Text.FixedHeight
                lineHeight: guiApp.scale(17.5)
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Text{
                Layout.topMargin: guiApp.scale(5)
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Are you sure you want to deactivate your wallet?")
                font: mainFont.dapFont.medium12
                lineHeightMode: Text.FixedHeight
                lineHeight: guiApp.scale(16)
                color: currTheme.white
            }

            DapButton
            {
                id: buttonLock
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(24)
                Layout.rightMargin: guiApp.scale(24)
                Layout.alignment: Qt.AlignBottom
                implicitHeight: guiApp.scale(36)
                textButton: qsTr("Deactivate")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                onClicked:
                {
                    walletModule.activateOrDeactivateWallet(nameWallet, "deactivate")
                    walletModule.updateWalletList()
                    buttonLock.enabled = false
                }
            }

            Connections{
                target: dapServiceController
                function onRcvActivateOrDeactivateReply(jsonData)
                {
                    var rcvData = JSON.parse(jsonData).result
                    if(rcvData.cmd !== "activate")
                    {
                        if(rcvData.success){
                            deactivatingSignal(nameWallet, true)
                            dapMainWindow.infoItem.showInfo(
                                        guiApp.scale(191),0,
                                        dapMainWindow.width*0.5,
                                        guiApp.scale(8),
                                        qsTr("Wallet deactivated"),
                                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/icon_walletLocked.svg")
                            walletModule.updateWalletInfo()
                            hide()
                        }
                        else
                        {
                            console.log("Error deactivating wallet:", JSON.stringify(rcvData.message))
                            deactivatingSignal(nameWallet, false)
                            dapMainWindow.infoItem.showInfo(
                                        guiApp.scale(191),0,
                                        dapMainWindow.width*0.5,
                                        guiApp.scale(8),
                                        qsTr("Error deactivating"),
                                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/no_icon.png")
                            buttonLock.enabled = true
                        }
                    }
                }
            }
        }
    }

    CustomDropShadow {
        anchors.fill: farmeActivate
        source: farmeActivate
        shadowColor: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        opacity: farmeActivate.opacity ? 0.42 : 0
    }

    function hide(){
        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(name_wallet){
        visible = true
        nameWallet = name_wallet
        buttonLock.enabled = true
        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}


