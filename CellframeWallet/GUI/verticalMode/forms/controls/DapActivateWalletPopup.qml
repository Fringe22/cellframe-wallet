import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

DapBottomScreen{
    property string ttl:"60"

    property string nameWallet:""

    property bool isOpen: false
    property bool isExpired: false

    heightForm:  isExpired? 439 * guiApp.scaleFactor : 397 * guiApp.scaleFactor
    header.text: qsTr("Activate ") + "'" + nameWallet + "'" + qsTr(" wallet")
    header.elide: Text.ElideMiddle

    id: popup

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text{
            Layout.topMargin: 10 * guiApp.scaleFactor
            id: textExpired
            visible: isExpired
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignCenter
            Layout.leftMargin: 48 * guiApp.scaleFactor
            Layout.rightMargin: 48 * guiApp.scaleFactor

            color: currTheme.white
            text: qsTr("Secure session time expired. Please enter your password to continue")
            font: mainFont.dapFont.medium12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
        }

        Rectangle
        {
            Layout.topMargin: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 15 * guiApp.scaleFactor
            Text
            {
                color: currTheme.gray
                text: qsTr("Wallet password")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
            }
        }

        Rectangle
        {
            id: framePass
            Layout.topMargin: 6 * guiApp.scaleFactor
            Layout.fillWidth: true
            height: 40 * guiApp.scaleFactor
            color: currTheme.secondaryBackground

            DapTextField
            {
                id: textInputPasswordWallet

                echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password



                defaultPlaceholderText: qsTr("Password")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                anchors.fill: parent
                anchors.rightMargin: 16 * guiApp.scaleFactor + indicator.width + 5 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 1 * guiApp.scaleFactor

                regExpValidator: /[0-9A-Za-z\_\:\(\)\?\@\{\}\%\<\>\,\.\*\;\:\'\"\[\]\/\?\"\|\\\^\&\*]+/

                indicator.anchors.rightMargin: -(16 * guiApp.scaleFactor + indicator.width/2 + 2 * guiApp.scaleFactor)

                indicatorVisible: true
                indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                selectByMouse: true
                isActiveCopy: false
                contextMenuEnabled: true

                // onUpdateFeild:
                //     {
                //         if(textInputPasswordWallet.activeFocus)
                //         {
                //             var delta = textInputPasswordWallet.getDelta()
                //             if(delta)
                //             {
                //                 form.y = popup.parent.height - (heightForm + delta)
                //             }
                //         }
                //         else
                //         {
                //             form.y = popup.parent.height - heightForm
                //         }
                //     }
            }
        }

        Text{
            id: textError
            visible: false
            Layout.alignment: Qt.AlignLeft
            Layout.topMargin: 4 * guiApp.scaleFactor

            color: currTheme.red
            text: qsTr("Invalid password")
            font: mainFont.dapFont.regular12
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
        }

        Rectangle
        {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            height: 15 * guiApp.scaleFactor
            Text
            {
                color: currTheme.gray
                text: qsTr("Secure session time")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
            }
        }

        RowLayout
        {
            id: layoutPeriod

            Layout.fillWidth: true
            Layout.topMargin: 15 * guiApp.scaleFactor

            DapButton
            {
                id: button10Min
                Layout.fillWidth: true
                implicitHeight: 26 * guiApp.scaleFactor
                textButton: qsTr("10m")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular12
                selected: false
                onClicked:
                {
                    button10Min.selected = true
                    button30Min.selected = false
                    button1Hour.selected = false
                    button2Hour.selected = false
                    ttl = "10"

                }
            }

            DapButton
            {
                id: button30Min
                Layout.fillWidth: true
                implicitHeight: 26 * guiApp.scaleFactor
                textButton: qsTr("30m")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular12
                selected: false
                onClicked:
                {
                    button10Min.selected = false
                    button30Min.selected = true
                    button1Hour.selected = false
                    button2Hour.selected = false
                    ttl = "30"

                }
            }

            DapButton
            {
                id: button1Hour
                Layout.fillWidth: true
                implicitHeight: 26 * guiApp.scaleFactor
                textButton: qsTr("1h")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular12
                selected: true
                onClicked:
                {
                    button10Min.selected = false
                    button30Min.selected = false
                    button1Hour.selected = true
                    button2Hour.selected = false
                    ttl = "60"
                }
            }

            DapButton
            {
                id: button2Hour
                Layout.fillWidth: true
                implicitHeight: 26 * guiApp.scaleFactor
                textButton: qsTr("2h")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular12
                selected: false
                onClicked:
                {
                    button10Min.selected = false
                    button30Min.selected = false
                    button1Hour.selected = false
                    button2Hour.selected = true
                    ttl = "120"
                }
            }
        }

        RowLayout{
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            spacing: 6 * guiApp.scaleFactor
            DapImageRender{
                Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                source: pathResources + pathTheme + "/icons/other/ic_infoGray.svg"
                sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
            }

            Text{
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: qsTr("The session may end earlier if the node service detects inactivity")
                font: mainFont.dapFont.medium12
                color: currTheme.gray
                wrapMode: Text.WordWrap
            }
        }

        Item{Layout.fillHeight: true}

        DapButton
        {
            id: buttonUnlock
            Layout.fillWidth: true
            Layout.leftMargin: 118 * guiApp.scaleFactor
            Layout.rightMargin: 118 * guiApp.scaleFactor
            Layout.bottomMargin: 48 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Activate")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            enabled: textInputPasswordWallet.text.length
            onClicked:
            {
                walletModule.activateOrDeactivateWallet(nameWallet, "activate", textInputPasswordWallet.text, ttl)
                walletModule.updateWalletList()
            }
        }
    }

    function hide(){
        isOpen = false
        visible = false
        dapBottomPopup.hide()
    }
    function pop(){
        isOpen = false
        visible = false
        dapBottomPopup.pop()
    }

    function show(name_wallet, expired){
        isExpired = expired
        isOpen = true
        textError.visible = false
        visible = true
        nameWallet = name_wallet
        textInputPasswordWallet.text = ""
    }

    Component.onCompleted:
        show(nameWall, expiresWallet)

    Connections{
        target: walletModule
        function onRcvActivateOrDeactivateReply(rcvData){
            var jsonDoc = JSON.parse(rcvData)
            if(jsonDoc && jsonDoc.result.cmd === "activate" && jsonDoc.result.success)
            {
                framePass.border.width = 0
                textError.visible = false
                activatingSignal(nameWallet, true)

                mainWindow.infoItem.showInfo(
                            171 * guiApp.scaleFactor,0,
                            qsTr("Wallet activated"),
                            pathResources + pathTheme + "/icons/other/icon_walletUnlocked.svg")

                // hide()
                pop()
            }
            else
            {
                textError.visible = true

                framePass.border.width = 1 * guiApp.scaleFactor
                framePass.border.color = currTheme.red
                framePass.radius = 4

                activatingSignal(nameWallet, false)
            }
        }
    }
}


