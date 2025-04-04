import QtQuick
import QtQml
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"

Item
{
    property string nameWallet:""

    id: popup

    Rectangle 
    {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.popup
        opacity: 0.0

        MouseArea
        {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: hide()
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle
    {
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: guiApp.scale(298)
        height: guiApp.scale(324)

        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.topMargin: guiApp.scale(33)
            anchors.bottomMargin: guiApp.scale(32)
            spacing: 0

            Text
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(32)
                Layout.rightMargin: guiApp.scale(32)
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Create password")
                font: mainFont.dapFont.medium16
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Rectangle
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(26)
                Layout.rightMargin: guiApp.scale(32)
                height: guiApp.scale(32)
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordWallet
                    placeholderText: qsTr("Password")

                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    validator: RegularExpressionValidator { regularExpression: /[^а-яёъьА-ЯЁЪЬ\s]+/}
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: guiApp.scale(24)
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: guiApp.scale(21)
                    bottomLineVisible: true
                    bottomLineSpacing: guiApp.scale(6)
                    bottomLine.anchors.leftMargin: guiApp.scale(6)
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: guiApp.scale(2)
                    indicatorVisible: true
                    indicatorSourceDisabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}

                    onTextChanged:
                    {
                        if(textInputPasswordConfirmWallet.text == textInputPasswordWallet.text)
                            text.length < 4 ? continueBtn.enabled = false : continueBtn.enabled = true
                        else
                            continueBtn.enabled = false
                    }
                }
            }

            Rectangle
            {
                Layout.fillWidth: true
                Layout.leftMargin: guiApp.scale(26)
                Layout.rightMargin: guiApp.scale(32)
                height: guiApp.scale(60)
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordConfirmWallet
                    placeholderText: qsTr("Password (Confirmation)")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: guiApp.scale(24)
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: guiApp.scale(33)
                    bottomLineVisible: true
                    bottomLineSpacing: guiApp.scale(6)
                    bottomLine.anchors.leftMargin: guiApp.scale(6)
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: guiApp.scale(2)
                    indicatorVisible: true

                    indicatorSourceDisabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover: "qrc:/horizontalMode/Resources/BlackTheme/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}

                    onTextChanged:
                    {
                        if(textInputPasswordConfirmWallet.text == textInputPasswordWallet.text)
                            text.length < 4 ? continueBtn.enabled = false : continueBtn.enabled = true
                        else
                            continueBtn.enabled = false
                    }
                }
            }

            Text
            {
                id: textExpired
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: guiApp.scale(25)
                Layout.leftMargin: guiApp.scale(32)
                Layout.rightMargin: guiApp.scale(32)
                color: currTheme.white
                text: qsTr("After confirmation, you will be required to enter your password every time you use the wallet")
                font: mainFont.dapFont.regular14
                horizontalAlignment: Text.AlignLeft
                verticalAlignment: Text.AlignTop
                wrapMode: Text.WordWrap
            }

            RowLayout
            {
                id: layoutPeriod

                Layout.fillWidth: true
                Layout.topMargin: guiApp.scale(24)
                Layout.leftMargin: guiApp.scale(32)
                Layout.rightMargin: guiApp.scale(32)
                DapButton
                {
                    id: cancelBtn
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(40)
                    textButton: qsTr("Cancel")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: false
                    onClicked:
                    {
                        hide()
                    }
                }

                DapButton
                {
                    id: continueBtn
                    Layout.fillWidth: true
                    implicitHeight: guiApp.scale(40)
                    textButton: qsTr("Confirm")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: true
                    onClicked:
                    {
                        walletModule.createPassword([nameWallet, textInputPasswordWallet.text])
                    }
                }
            }

             Connections
             {
                 target: walletModule
                 function onPasswordCreated(rcvData)
                 {
                     if(rcvData === "Success")
                     {
                         dapMainWindow.infoItem.showInfo(
                                     guiApp.scale(180),0,
                                     dapMainWindow.width*0.5,
                                     guiApp.scale(8),
                                     qsTr("Password created"),
                                     "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")


                     }
                     else
                     {
                         dapMainWindow.infoItem.showInfo(
                                     guiApp.scale(210),0,
                                     dapMainWindow.width*0.5,
                                     guiApp.scale(8),
                                     qsTr("Error wallet convert"),
                                     "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/no_icon.png")
                     }
                     hide()
                 }
             }
        }
    }

    CustomDropShadow
    {
        anchors.fill: farmeActivate
        source: farmeActivate
        shadowColor: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        opacity: farmeActivate.opacity ? 0.42 : 0
    }

    function hide()
    {

        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(name_wallet)
    {
        if(textInputPasswordConfirmWallet.indicator.isActive)
            textInputPasswordConfirmWallet.indicator.programClick()
        if(textInputPasswordWallet.indicator.isActive)
            textInputPasswordWallet.indicator.programClick()

        continueBtn.enabled = false
        textInputPasswordWallet.bottomLine.color = currTheme.input
        visible = true
        nameWallet = name_wallet
        textInputPasswordWallet.text = ""
        textInputPasswordConfirmWallet.text = ""
        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}
