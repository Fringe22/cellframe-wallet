import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.3
import "qrc:/widgets"

Item{

    property string nameWallet:""

    property bool hasBeenCanceled: false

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
            onClicked: {
                hasBeenCanceled = true;
                hide();
            }
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle{
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 328 * guiApp.scaleFactor
        height: 150 * guiApp.scaleFactor
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea{
            anchors.fill: parent
        }

        HeaderButtonForRightPanels{
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 9 * guiApp.scaleFactor
            anchors.rightMargin: 10 * guiApp.scaleFactor

            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor

            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"

            onClicked: {
                hasBeenCanceled = true;
                hide();
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 17 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            spacing: 0

            Text{
                Layout.fillWidth: true
                Layout.leftMargin: 50 * guiApp.scaleFactor
                Layout.rightMargin: 50 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Deactivate wallet")
                font: mainFont.dapFont.bold14
                lineHeightMode: Text.FixedHeight
                lineHeight: 17.5 * guiApp.scaleFactor
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Text{
                Layout.topMargin: 5 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Are you sure you want to deactivate your wallet?")
                font: mainFont.dapFont.medium12
                lineHeightMode: Text.FixedHeight
                lineHeight: 16 * guiApp.scaleFactor
                color: currTheme.white
            }

            DapButton
            {
                id: buttonLock
                Layout.fillWidth: true
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignBottom
                implicitHeight: 36 * guiApp.scaleFactor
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
                target: walletModule
                function onRcvActivateOrDeactivateReply(jsonData)
                {
                    var rcvData = JSON.parse(jsonData).result
                    if(rcvData.cmd !== "activate")
                    {
                        if(rcvData.success){
                            deactivatingSignal(nameWallet, true)
                            mainWindow.infoItem.showInfo(
                                        191 * guiApp.scaleFactor,0,
                                        mainWindow.width*0.5,
                                        8 * guiApp.scaleFactor,
                                        qsTr("Wallet deactivated"),
                                        pathResources + pathTheme + "/icons/other/icon_walletLocked.svg")
                            walletModule.updateWalletInfo()
                            hide()
                        }
                        else
                        {
                            console.log("Error deactivating wallet:", JSON.stringify(rcvData.message))
                            deactivatingSignal(nameWallet, false)
                            mainWindow.infoItem.showInfo(
                                        191 * guiApp.scaleFactor,0,
                                        mainWindow.width*0.5,
                                        8 * guiApp.scaleFactor,
                                        qsTr("Error deactivating"),
                                        pathResources + pathTheme + "/icons/other/no_icon.png")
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


