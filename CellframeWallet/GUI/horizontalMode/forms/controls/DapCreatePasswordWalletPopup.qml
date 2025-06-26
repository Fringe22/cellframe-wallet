<<<<<<< HEAD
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

        width: 298 * guiApp.scaleFactor
        height: 324 * guiApp.scaleFactor

        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.topMargin: 33 * guiApp.scaleFactor
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 0

            Text
            {
                Layout.fillWidth: true
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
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
                Layout.leftMargin: 26 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordWallet
                    defaultPlaceholderText: qsTr("Password")

                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    validator: RegularExpressionValidator { regularExpression: /[^а-яёъьА-ЯЁЪЬ\s]+/}
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: 24 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 21 * guiApp.scaleFactor
                    bottomLineVisible: true
                    bottomLineSpacing: 6 * guiApp.scaleFactor
                    bottomLine.anchors.leftMargin: 6 * guiApp.scaleFactor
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

                    onTextChanged:
                    {
                        if(textInputPasswordConfirmWallet.text === textInputPasswordWallet.text)
                            text.length < 4 ? continueBtn.enabled = false : continueBtn.enabled = true
                        else
                            continueBtn.enabled = false
                    }
                }
            }

            Rectangle
            {
                Layout.fillWidth: true
                Layout.leftMargin: 26 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                height: 60 * guiApp.scaleFactor
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordConfirmWallet
                    defaultPlaceholderText: qsTr("Password (Confirmation)")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: 24 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 33 * guiApp.scaleFactor
                    backgroundColor: currTheme.popup
                    bottomLineVisible: true
                    bottomLineSpacing: 6 * guiApp.scaleFactor
                    bottomLine.anchors.leftMargin: 6 * guiApp.scaleFactor
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: 2 * guiApp.scaleFactor
                    indicatorVisible: true

                    indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}

                    onTextChanged:
                    {
                        if(textInputPasswordConfirmWallet.text === textInputPasswordWallet.text)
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
                Layout.topMargin: 25 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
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
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                DapButton
                {
                    id: cancelBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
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
                    implicitHeight: 40 * guiApp.scaleFactor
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
                         mainWindow.infoItem.showInfo(
                                     180 * guiApp.scaleFactor,0,
                                     mainWindow.width*0.5,
                                     8 * guiApp.scaleFactor,
                                     qsTr("Password created"),
                                     pathResources + pathTheme + "/icons/other/check_icon.png")


                     }
                     else
                     {
                         mainWindow.infoItem.showInfo(
                                     210 * guiApp.scaleFactor,0,
                                     mainWindow.width*0.5,
                                     8 * guiApp.scaleFactor,
                                     qsTr("Error wallet convert"),
                                     pathResources + pathTheme + "/icons/other/no_icon.png")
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
=======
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

        width: 298 * guiApp.scaleFactor
        height: 324 * guiApp.scaleFactor

        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.topMargin: 33 * guiApp.scaleFactor
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 0

            Text
            {
                Layout.fillWidth: true
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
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
                Layout.leftMargin: 26 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordWallet
                    defaultPlaceholderText: qsTr("Password")

                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    validator: RegularExpressionValidator { regularExpression: /[^а-яёъьА-ЯЁЪЬ\s]+/}
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: 24 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 21 * guiApp.scaleFactor
                    bottomLineVisible: true
                    bottomLineSpacing: 6 * guiApp.scaleFactor
                    bottomLine.anchors.leftMargin: 6 * guiApp.scaleFactor
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: 2 * guiApp.scaleFactor
                    indicatorVisible: true
                    indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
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
                Layout.leftMargin: 26 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                height: 60 * guiApp.scaleFactor
                color: "transparent"

                DapTextField
                {
                    id: textInputPasswordConfirmWallet
                    defaultPlaceholderText: qsTr("Password (Confirmation)")
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                    echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                    passwordChar: "•"
                    height: 24 * guiApp.scaleFactor
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 33 * guiApp.scaleFactor
                    bottomLineVisible: true
                    bottomLineSpacing: 6 * guiApp.scaleFactor
                    bottomLine.anchors.leftMargin: 6 * guiApp.scaleFactor
                    bottomLine.anchors.rightMargin: 0
                    indicatorTopMargin: 2 * guiApp.scaleFactor
                    indicatorVisible: true

                    indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                    indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                    indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                    indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                    selectByMouse: true
                    DapContextMenu{isActiveCopy: false}

                    onTextChanged:
                    {
                        if(textInputPasswordConfirmWallet.text === textInputPasswordWallet.text)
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
                Layout.topMargin: 25 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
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
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                DapButton
                {
                    id: cancelBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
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
                    implicitHeight: 40 * guiApp.scaleFactor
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
                         mainWindow.infoItem.showInfo(
                                     180 * guiApp.scaleFactor,0,
                                     mainWindow.width*0.5,
                                     8 * guiApp.scaleFactor,
                                     qsTr("Password created"),
                                     pathResources + pathTheme + "/icons/other/check_icon.png")


                     }
                     else
                     {
                         mainWindow.infoItem.showInfo(
                                     210 * guiApp.scaleFactor,0,
                                     mainWindow.width*0.5,
                                     8 * guiApp.scaleFactor,
                                     qsTr("Error wallet convert"),
                                     pathResources + pathTheme + "/icons/other/no_icon.png")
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
>>>>>>> 9014f9ca8960c2587f00e8542890c622fb8c895a
