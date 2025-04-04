import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../../"
import "../../controls"

DapRectangleLitAndShaded
{
    property alias dapTextHeader: textHeader
    property alias dapButtonClose: itemButtonClose
    property alias dapTextInputNameWallet: textInputNameWallet
    property alias dapComboBoxSignatureTypeWallet: comboBoxSignatureTypeWallet
    property alias dapButtonNext: buttonNext
    property alias dapWalletNameWarning: textWalletNameWarning
    property alias dapSignatureTypeWalletModel: comboBoxSignatureTypeWallet.filteredModel
    property alias dapTextInputPassword: textInputPasswordWallet
    property alias dapTextInputPasswordConfirmWallet: textInputPasswordConfirmWallet

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:

    ColumnLayout{

        anchors.fill: parent

        Item
        {
            Layout.fillWidth: true
            height: guiApp.scale(42)

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(16)

                id: itemButtonClose
                height: guiApp.scale(20)
                width: guiApp.scale(20)
                heightImage: guiApp.scale(20)
                widthImage: guiApp.scale(20)

                normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
                hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
            }

            Text
            {
                id: textHeader
                text: logicWallet.restoreWalletMode ? qsTr("Restore wallet") : qsTr("Create new wallet")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: guiApp.scale(10)

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView
        {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            clip: true

            contentData:
            ColumnLayout
            {
                id: column
                width: Math.max(implicitWidth, scrollView.availableWidth)
                spacing: 0

                Rectangle
                {
                    id: frameNameWallet
                    color: currTheme.mainBackground
                    Layout.fillWidth: true
                    height: guiApp.scale(30)
                    Text
                    {
                        id: textNameWallet
                        color: currTheme.white
                        text: qsTr("Name of wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }
                }

                Rectangle
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: guiApp.scale(28)
                    Layout.rightMargin: guiApp.scale(28)
                    height: guiApp.scale(69)
                    color: "transparent"

                    DapTextField
                    {
                        id: textInputNameWallet
                        anchors.verticalCenter: parent.verticalCenter
                        placeholderText: qsTr("Input name of wallet")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.topMargin: guiApp.scale(20)
                        anchors.bottomMargin: guiApp.scale(20)
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: guiApp.scale(6)
                        bottomLineLeftRightMargins: guiApp.scale(7)

                        selectByMouse: true
                        DapContextMenu{}
                    }
                }

                Rectangle
                {
                    id: frameChooseSignatureType
                    color: currTheme.mainBackground
                    height: guiApp.scale(30)
                    Layout.fillWidth: true
        //            Layout.topMargin: 20
                    Text
                    {
                        id: textChooseSignatureType
                        color: currTheme.white
                        text: qsTr("Choose signature type")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }
                }

                Rectangle
                {
                    id: frameSignatureType
                    height: guiApp.scale(60)
        //            width: 350
                    color: "transparent"
                    Layout.fillWidth: true

                    DapCertificatesComboBox
                    {
                        id: comboBoxSignatureTypeWallet
                        anchors.fill: parent
                        anchors.margins: guiApp.scale(10)
                        anchors.leftMargin: guiApp.scale(22)
                        anchors.rightMargin: guiApp.scale(18)
                        isRestoreMode: logicWallet.restoreWalletMode
                    }
                }

                Rectangle
                {
                    id: frameTypeWallet
                    color: currTheme.mainBackground
                    height: guiApp.scale(30)
                    Layout.fillWidth: true
                    Text
                    {
                        id: textTypeWallet
                        color: currTheme.white
                        text: qsTr("Type of wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }

                    DapToolTipInfo{
                        anchors.right: parent.right
                        anchors.rightMargin: guiApp.scale(16)
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: qsTr("A protected wallet differs from a standard wallet by having a password to access the wallet.")
                    }
                }

                Rectangle
                {
                    id: frameChooseTypeWallet
                    height: columnChooseTypeWallet.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.leftMargin: guiApp.scale(23)
                    Layout.topMargin: guiApp.scale(13)

                    ColumnLayout
                    {
                        id: columnChooseTypeWallet
                        spacing: guiApp.scale(10)
                        anchors.fill: parent

                        DapRadioButton
                        {
                            id: buttonSelectionStandart
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Standard")
                            checked: true
                            indicatorInnerSize: guiApp.scale(46)
                            spaceIndicatorText: guiApp.scale(3)
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
                            onClicked:
                            {
                                logicWallet.walletType = "Standard"
                                frameWalletPassword.visible = false
                                textInputPasswordWallet.text = ""
                                textInputPasswordConfirmWallet.text = ""
                            }
                        }

                        DapRadioButton
                        {
                            id: buttonSelectionProtected
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Protected")
                            indicatorInnerSize: guiApp.scale(46)
                            spaceIndicatorText: guiApp.scale(3)
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
                            onClicked:{
                                logicWallet.walletType = "Protected"
                                frameWalletPassword.visible = true
                            }
                        }
                    }
                }

                Rectangle
                {
                    id: frameWalletPassword
                    color: currTheme.mainBackground
                    height: guiApp.scale(30)
                    Layout.fillWidth: true
                    visible: false
                    Layout.topMargin: guiApp.scale(13)
                    Text
                    {
                        id: textWalletPassword
                        color: currTheme.white
                        text: qsTr("Wallet password")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }

                    DapToolTipInfo{
                        anchors.right: parent.right
                        anchors.rightMargin: guiApp.scale(16)
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: !logicWallet.restoreWalletMode? qsTr("Remember the password for further activation of the wallet"):
                                    qsTr("If you enter the password incorrectly, a new wallet will be created. To gain access to a protected wallet, you must enter the correct password")

                    }
                }

                Rectangle
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: guiApp.scale(28)
                    Layout.rightMargin: guiApp.scale(36)
                    height: guiApp.scale(55)
                    color: "transparent"
                    visible: frameWalletPassword.visible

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
                        anchors.topMargin: guiApp.scale(17)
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

                Rectangle
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: guiApp.scale(28)
                    Layout.rightMargin: guiApp.scale(36)
                    height: guiApp.scale(64)
                    color: "transparent"
                    visible: frameWalletPassword.visible

                    DapTextField
                    {
                        id: textInputPasswordConfirmWallet
                        placeholderText: qsTr("Password (Confirmation)")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                        echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                        passwordChar: "•"
                        height: guiApp.scale(26)
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: guiApp.scale(11)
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

                Rectangle
                {
                    id: frameRecoveryMethod
                    color: currTheme.mainBackground
                    height: guiApp.scale(30)
                    Layout.topMargin: frameWalletPassword.visible ? 0 : guiApp.scale(13)
                    Layout.fillWidth: true
                    Text
                    {
                        id: textRecoveryMethod
                        color: currTheme.white
                        text: qsTr("Recovery method")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }
                }

                Rectangle
                {
                    id: frameChooseRecoveryMethod
                    height: columnChooseRecoveryMethod.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
        //            Layout.margins: 15
                    Layout.leftMargin: guiApp.scale(23)
                    Layout.topMargin: guiApp.scale(13)

                    ColumnLayout
                    {
                        id: columnChooseRecoveryMethod
                        spacing: guiApp.scale(10)
                        anchors.fill: parent

                        DapRadioButton
                        {
                            id: buttonSelectionWords
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("24 words")
                            checked: true
                            indicatorInnerSize: guiApp.scale(46)
                            spaceIndicatorText: guiApp.scale(3)
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
                            onClicked: logicWallet.walletRecoveryType = "Words"
                        }

                        DapRadioButton
                        {
                            id: buttonSelectionExportToFile
                            Layout.fillWidth: true
                            nameRadioButton: logicWallet.restoreWalletMode ? qsTr("Import from file") : qsTr("Export to file")
                            indicatorInnerSize: guiApp.scale(46)
                            spaceIndicatorText: guiApp.scale(3)
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
                            onClicked: logicWallet.walletRecoveryType = "File"
                        }
                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }

                Rectangle
                {
                    color: currTheme.mainBackground
                    height: guiApp.scale(30)
                    Layout.topMargin: guiApp.scale(13)
                    Layout.fillWidth: true
                    Text
                    {
                        color: currTheme.white
                        text: qsTr("Reminder")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: guiApp.scale(16)
                    }
                }

                RowLayout{
                    Layout.topMargin: guiApp.scale(23)
                    Layout.maximumWidth: guiApp.scale(291)
                    Layout.leftMargin: guiApp.scale(23)
                    Layout.rightMargin: guiApp.scale(36)
                    spacing: guiApp.scale(3)

                    Image
                    {
                        id: checkBox
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: guiApp.scale(-10)
                        sourceSize.width: guiApp.scale(46)
                        sourceSize.height: guiApp.scale(46)
                        property bool isChecked: false
                        source: isChecked ? "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/ic_checkbox_on.png"
                                          : "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/ic_checkbox_off.png"

                        MouseArea{
                            anchors.fill: parent
                            onClicked: checkBox.isChecked = !checkBox.isChecked
                        }
                    }

                    Text
                    {
                        id: warningText
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: logicWallet.restoreWalletMode ? qsTr("I understand that if I enter my\npassword incorrectly, I will not be\nable to restore my wallet")
                                                            : qsTr("I understand that if I lose my\npassword, I will not be able to restore \nmy wallet")
                        wrapMode: Text.WordWrap
                        MouseArea{
                            anchors.fill: parent
                            onClicked: checkBox.isChecked = !checkBox.isChecked
                        }
                    }
                }

                Item
                {
                    id: frameBottom
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                Text
                {
                    id: textWalletNameWarning

                    Layout.minimumHeight: guiApp.scale(64)
                    Layout.maximumHeight:guiApp.scale(64)
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    Layout.bottomMargin: guiApp.scale(12)
                    Layout.maximumWidth: guiApp.scale(281)
                    color: currTheme.neon
                    text: ""
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    visible: true
                }

                DapButton
                {
                    id: buttonNext
                    implicitHeight: guiApp.scale(36)
                    implicitWidth: guiApp.scale(132)
                    enabled: checkBox.isChecked

                    Layout.bottomMargin: guiApp.scale(40)
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    textButton: qsTr("Next")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                }

                Component.onCompleted:{
                    logicWallet.walletRecoveryType = "Words"
                    logicWallet.walletType = "Standart"
                    textInputPasswordWallet.text = ""
                    textInputPasswordConfirmWallet.text = ""
                }
            }
        }
    }
}
