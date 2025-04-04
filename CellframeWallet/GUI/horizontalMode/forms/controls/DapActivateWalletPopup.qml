import QtQuick
import QtQml
import QtQuick.Layouts
import "qrc:/widgets"

Item{
    property string ttl:"60"

    property string nameWallet:""

    property bool isOpen: false
    property bool isExpired: false

    signal activatingSignal(var nameWallet, var statusRequest)


    id: popup

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.popup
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

        width: 328
        height: {
            if(isExpired){
                return textError.visible ? guiApp.scale(425) : guiApp.scale(405)
            }
            else{
                return textError.visible ? guiApp.scale(377) : guiApp.scale(357)
            }
        }


        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea{
            anchors.fill: parent
        }

        HeaderButtonForRightPanels{
            id: closeButton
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

        ColumnLayout{
            anchors.fill: parent
            anchors.topMargin: guiApp.scale(24)
            anchors.bottomMargin: guiApp.scale(24)
            spacing: 0

            Text{
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(50)
                Layout.rightMargin: guiApp.scale(50)
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Activate ") + "'" + nameWallet + "'" + qsTr(" wallet")
                font: mainFont.dapFont.bold14
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Text{
                id: textExpired
                visible: isExpired
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: guiApp.scale(12)
                Layout.leftMargin: guiApp.scale(24)
                Layout.rightMargin: guiApp.scale(24)

                color: currTheme.white
                text: qsTr("Secure session time expired. Please enter your password to continue")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
            }

            Rectangle
            {
                color: currTheme.mainBackground
                Layout.fillWidth: true
                Layout.topMargin: isExpired? guiApp.scale(20) : guiApp.scale(16)
                height: guiApp.scale(30)
                Text
                {
                    color: currTheme.white
                    text: qsTr("Wallet password")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: guiApp.scale(24)
                }
            }

            Rectangle
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(18)
                Layout.rightMargin: guiApp.scale(24)
                height: guiApp.scale(70)
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordWallet
                    placeholderText: qsTr("Password")

                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: guiApp.scale(26)
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: guiApp.scale(18)
                    bottomLineVisible: true
                    bottomLineSpacing: guiApp.scale(5)
                    bottomLine.anchors.leftMargin: guiApp.scale(8)
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: guiApp.scale(2)
                    indicatorVisible: true
                    indicatorSourceDisabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}
                }
            }

            Text{
                id: textError
                visible: false
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: guiApp.scale(-12)
                Layout.bottomMargin: guiApp.scale(16)

                color: currTheme.red
                text: qsTr("Invalid password")
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle
            {
                color: currTheme.mainBackground
                Layout.fillWidth: true
//                Layout.topMargin: 16
                height: guiApp.scale(30)
                Text
                {
                    color: currTheme.white
                    text: qsTr("Secure session time")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: guiApp.scale(24)
                }
            }

            RowLayout
            {
                id: layoutPeriod

                Layout.fillWidth: true
                Layout.topMargin: guiApp.scale(16)
                Layout.leftMargin: guiApp.scale(24)
                Layout.rightMargin: guiApp.scale(24)

                DapButton
                {
                    id: button10Min
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(26)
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
                    implicitHeight: guiApp.scale(26)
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
                    implicitHeight: guiApp.scale(26)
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
                    implicitHeight: guiApp.scale(26)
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
                Layout.topMargin: guiApp.scale(16)
                Layout.leftMargin: guiApp.scale(24)
                Layout.rightMargin: guiApp.scale(24)
                height: guiApp.scale(32)
                spacing: guiApp.scale(6)
                Image{
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    mipmap: true
                    source: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/ic_infoGray.svg"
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

            DapButton
            {
                id: buttonUnlock
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(24)
                Layout.rightMargin: guiApp.scale(24)
                Layout.topMargin: guiApp.scale(20)
                implicitHeight: guiApp.scale(36)
                textButton: qsTr("Activate")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: textInputPasswordWallet.text.length
                onClicked:
                {
                    walletModule.activateOrDeactivateWallet(nameWallet,"activate", textInputPasswordWallet.text, ttl)
                    walletModule.updateWalletList()
                }
            }

            Connections{
                target: dapServiceController
                function onRcvActivateOrDeactivateReply(jsonData)
                {
                    var rcvData = JSON.parse(jsonData).result
                    if(rcvData.cmd !== "deactivate")
                    {
                        if(rcvData.success){
                            textInputPasswordWallet.bottomLine.color = currTheme.input
                            textError.visible = false
                            activatingSignal(nameWallet, true)

                            dapMainWindow.infoItem.showInfo(
                                        guiApp.scale(174),0,
                                        dapMainWindow.width*0.5,
                                        guiApp.scale(8),
                                        qsTr("Wallet activated"),
                                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/icon_walletUnlocked.svg")
                            walletModule.updateWalletInfo()
                            hide()
                        }
                        else
                        {
                            textInputPasswordWallet.bottomLine.color = currTheme.red
                            textError.visible = true
                            activatingSignal(nameWallet, false)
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
        isOpen = false
        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(name_wallet, expired){
        isExpired = expired
        isOpen = true
        textInputPasswordWallet.bottomLine.color = currTheme.input
        textError.visible = false
        visible = true
        nameWallet = name_wallet
        textInputPasswordWallet.text = ""
        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}


