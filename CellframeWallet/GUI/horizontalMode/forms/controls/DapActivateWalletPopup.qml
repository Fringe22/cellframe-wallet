import QtQuick
import QtQml
import QtQuick.Layouts
import "qrc:/widgets"

Item{
    property string ttl:"60"

    property string nameWallet:""

    property bool isOpen: false
    property bool isExpired: false
    property bool hasBeenCanceled: false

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

        width: 328
        height: {
            if(isExpired){
                return textError.visible ? 425 * guiApp.scaleFactor : 405 * guiApp.scaleFactor
            }
            else{
                return textError.visible ? 377 * guiApp.scaleFactor : 357 * guiApp.scaleFactor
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

        ColumnLayout{
            anchors.fill: parent
            anchors.topMargin: 24 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            spacing: 0

            Text{
                Layout.fillWidth: true
                Layout.leftMargin: 50 * guiApp.scaleFactor
                Layout.rightMargin: 50 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                textFormat: Text.RichText
                text: qsTr("Activate ") + "<span style='color:" + currTheme.orange + "'>" + nameWallet + "</span>" + qsTr(" wallet")
                font: mainFont.dapFont.bold14
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Text{
                id: textExpired
                visible: isExpired
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: 12 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor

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
                Layout.topMargin: isExpired? 20 * guiApp.scaleFactor : 16 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: qsTr("Wallet password")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 24 * guiApp.scaleFactor
                }
            }

            Rectangle
            {
                Layout.fillWidth: true
                Layout.leftMargin: 18 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                height: 70 * guiApp.scaleFactor
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordWallet
                    defaultPlaceholderText: qsTr("Password")

                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /^[!-~]+$/
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: 26 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 18 * guiApp.scaleFactor
                    bottomLineVisible: true
                    bottomLineSpacing: 5 * guiApp.scaleFactor
                    bottomLine.anchors.leftMargin: 8 * guiApp.scaleFactor
                    bottomLine.anchors.rightMargin: 0
                    backgroundColor: currTheme.popup
                    indicatorTopMargin: 2 * guiApp.scaleFactor
                    indicatorVisible: true
                    indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}
                }
            }

            Text{
                id: textError
                visible: false
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: -12 * guiApp.scaleFactor
                Layout.bottomMargin: 16 * guiApp.scaleFactor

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
                height: 30 * guiApp.scaleFactor
                Text
                {
                    color: currTheme.white
                    text: qsTr("Secure session time")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 24 * guiApp.scaleFactor
                }
            }

            RowLayout
            {
                id: layoutPeriod

                Layout.fillWidth: true
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor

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
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor
                spacing: 6 * guiApp.scaleFactor
                Image{
                    Layout.alignment: Qt.AlignTop | Qt.AlignLeft
                    mipmap: true
                    source: pathResources + pathTheme + "/icons/other/ic_infoGray.svg"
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
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                Layout.topMargin: 20 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor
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
                target: walletModule
                function onRcvActivateOrDeactivateReply(jsonData)
                {
                    var rcvData = JSON.parse(jsonData).result
                    if(rcvData.cmd !== "deactivate")
                    {
                        if(rcvData.success){
                            textInputPasswordWallet.bottomLine.color = currTheme.input
                            textError.visible = false
                            activatingSignal(nameWallet, true)

                            mainWindow.infoItem.showInfo(
                                        174 * guiApp.scaleFactor,0,
                                        mainWindow.width*0.5,
                                        8 * guiApp.scaleFactor,
                                        qsTr("Wallet activated"),
                                        pathResources + pathTheme + "/icons/other/icon_walletUnlocked.svg")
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


