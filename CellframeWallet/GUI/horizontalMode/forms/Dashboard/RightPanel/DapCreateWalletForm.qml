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

<<<<<<< HEAD
    contentData:

    ColumnLayout{

        anchors.fill: parent

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                id: itemButtonClose
=======
    contentData: ColumnLayout {

        anchors.fill: parent

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
<<<<<<< HEAD
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
            }

            Text
            {
=======
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
            }

            Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                id: textHeader
                text: logicWallet.restoreWalletMode ? qsTr("Restore wallet") : qsTr("Create new wallet")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

<<<<<<< HEAD
        ScrollView
        {
=======
        ScrollView {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            clip: true

<<<<<<< HEAD
            contentData:
            ColumnLayout
            {
=======
            contentData: ColumnLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                id: column
                width: Math.max(implicitWidth, scrollView.availableWidth)
                spacing: 0

<<<<<<< HEAD
                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameNameWallet
                    color: currTheme.mainBackground
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor
<<<<<<< HEAD
                    Text
                    {
=======
                    Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textNameWallet
                        color: currTheme.white
                        text: qsTr("Name of wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }
<<<<<<< HEAD

                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.fillWidth: true
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 28 * guiApp.scaleFactor
                    height: 69 * guiApp.scaleFactor
                    color: "transparent"

<<<<<<< HEAD
                    DapTextField
                    {
=======
                    DapTextField {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textInputNameWallet
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Input name of wallet")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.topMargin: 20 * guiApp.scaleFactor
                        anchors.bottomMargin: 20 * guiApp.scaleFactor
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 7 * guiApp.scaleFactor

                        selectByMouse: true
<<<<<<< HEAD
                        DapContextMenu{}
                    }
                }

                Rectangle
                {
=======
                        DapContextMenu {}
                    }
                }

                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameChooseSignatureType
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
<<<<<<< HEAD
        //            Layout.topMargin: 20
                    Text
                    {
=======
                    //            Layout.topMargin: 20
                    Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textChooseSignatureType
                        color: currTheme.white
                        text: qsTr("Choose signature type")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

<<<<<<< HEAD
                Rectangle
                {
                    id: frameSignatureType
                    height: 60 * guiApp.scaleFactor
        //            width: 350
                    color: "transparent"
                    Layout.fillWidth: true

                    DapCertificatesComboBox
                    {
=======
                Rectangle {
                    id: frameSignatureType
                    height: 60 * guiApp.scaleFactor
                    //            width: 350
                    color: "transparent"
                    Layout.fillWidth: true

                    DapCertificatesComboBox {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: comboBoxSignatureTypeWallet
                        anchors.fill: parent
                        anchors.margins: 10 * guiApp.scaleFactor
                        anchors.leftMargin: 22 * guiApp.scaleFactor
                        anchors.rightMargin: 18 * guiApp.scaleFactor
                        isRestoreMode: logicWallet.restoreWalletMode
                    }
                }

<<<<<<< HEAD
                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameTypeWallet
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
<<<<<<< HEAD
                    Text
                    {
=======
                    Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textTypeWallet
                        color: currTheme.white
                        text: qsTr("Type of wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }

<<<<<<< HEAD
                    DapToolTipInfo{
=======
                    DapToolTipInfo {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        anchors.right: parent.right
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: qsTr("A protected wallet differs from a standard wallet by having a password to access the wallet.")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                }

<<<<<<< HEAD
                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameChooseTypeWallet
                    height: columnChooseTypeWallet.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.leftMargin: 23 * guiApp.scaleFactor
                    Layout.topMargin: 13 * guiApp.scaleFactor

<<<<<<< HEAD
                    ColumnLayout
                    {
=======
                    ColumnLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: columnChooseTypeWallet
                        spacing: 10 * guiApp.scaleFactor
                        anchors.fill: parent

<<<<<<< HEAD
                        DapRadioButton
                        {
=======
                        DapRadioButton {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                            id: buttonSelectionStandart
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Standard")
                            checked: true
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
<<<<<<< HEAD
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
=======
                            onClicked: {
                                logicWallet.walletType = "Standard";
                                frameWalletPassword.visible = false;
                                textInputPasswordWallet.text = "";
                                textInputPasswordConfirmWallet.text = "";
                            }
                        }

                        DapRadioButton {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                            id: buttonSelectionProtected
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Protected")
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
<<<<<<< HEAD
                            onClicked:{
                                logicWallet.walletType = "Protected"
                                frameWalletPassword.visible = true
=======
                            onClicked: {
                                logicWallet.walletType = "Protected";
                                frameWalletPassword.visible = true;
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                            }
                        }
                    }
                }

<<<<<<< HEAD
                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameWalletPassword
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    visible: false
                    Layout.topMargin: 13 * guiApp.scaleFactor
<<<<<<< HEAD
                    Text
                    {
=======
                    Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textWalletPassword
                        color: currTheme.white
                        text: qsTr("Wallet password")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }

<<<<<<< HEAD
                    DapToolTipInfo{
                        anchors.right: parent.right
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: !logicWallet.restoreWalletMode? qsTr("Remember the password for further activation of the wallet"):
                                    qsTr("If you enter the password incorrectly, a new wallet will be created. To gain access to a protected wallet, you must enter the correct password")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)

                    }
                }

                Rectangle
                {
=======
                    DapToolTipInfo {
                        anchors.right: parent.right
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: !logicWallet.restoreWalletMode ? qsTr("Remember the password for further activation of the wallet") : qsTr("If you enter the password incorrectly, a new wallet will be created. To gain access to a protected wallet, you must enter the correct password")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                }

                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.fillWidth: true
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    height: 55 * guiApp.scaleFactor
                    color: "transparent"
                    visible: frameWalletPassword.visible

<<<<<<< HEAD
                    DapTextField
                    {
=======
                    DapTextField {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textInputPasswordWallet
                        defaultPlaceholderText: qsTr("Password")

                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                        echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                        passwordChar: "•"
                        height: 26 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 17 * guiApp.scaleFactor
                        bottomLineVisible: true
                        bottomLineSpacing: 5 * guiApp.scaleFactor
                        bottomLine.anchors.leftMargin: 8 * guiApp.scaleFactor
                        bottomLine.anchors.rightMargin: 0
                        indicatorTopMargin: 2 * guiApp.scaleFactor
                        indicatorVisible: true
<<<<<<< HEAD
                        indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        DapContextMenu{isActiveCopy: false}
                    }
                }

                Rectangle
                {
=======
                        indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        DapContextMenu {
                            isActiveCopy: false
                        }
                    }
                }

                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    Layout.fillWidth: true
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    height: 64 * guiApp.scaleFactor
                    color: "transparent"
                    visible: frameWalletPassword.visible

<<<<<<< HEAD
                    DapTextField
                    {
=======
                    DapTextField {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textInputPasswordConfirmWallet
                        defaultPlaceholderText: qsTr("Password (Confirmation)")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                        echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                        passwordChar: "•"
                        height: 26 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 11 * guiApp.scaleFactor
                        bottomLineVisible: true
                        bottomLineSpacing: 5 * guiApp.scaleFactor
                        bottomLine.anchors.leftMargin: 8 * guiApp.scaleFactor
                        bottomLine.anchors.rightMargin: 0
                        indicatorTopMargin: 2 * guiApp.scaleFactor
                        indicatorVisible: true
<<<<<<< HEAD
                        indicatorSourceDisabled:      pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled:       pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover:  pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        DapContextMenu{isActiveCopy: false}
                    }
                }

                Rectangle
                {
=======
                        indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                        indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                        indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                        indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
                        selectByMouse: true
                        DapContextMenu {
                            isActiveCopy: false
                        }
                    }
                }

                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameRecoveryMethod
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.topMargin: frameWalletPassword.visible ? 0 : 13 * guiApp.scaleFactor
                    Layout.fillWidth: true
<<<<<<< HEAD
                    Text
                    {
=======

                    Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: textRecoveryMethod
                        color: currTheme.white
                        text: qsTr("Recovery method")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

<<<<<<< HEAD
                Rectangle
                {
=======
                Rectangle {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    id: frameChooseRecoveryMethod
                    height: columnChooseRecoveryMethod.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
<<<<<<< HEAD
        //            Layout.margins: 15
                    Layout.leftMargin: 23 * guiApp.scaleFactor
                    Layout.topMargin: 13 * guiApp.scaleFactor

                    ColumnLayout
                    {
=======
                    //            Layout.margins: 15
                    Layout.leftMargin: 23 * guiApp.scaleFactor
                    Layout.topMargin: 13 * guiApp.scaleFactor

                    ColumnLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                        id: columnChooseRecoveryMethod
                        spacing: 10 * guiApp.scaleFactor
                        anchors.fill: parent

<<<<<<< HEAD
                        DapRadioButton
                        {
=======
                        DapRadioButton {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                            id: buttonSelectionWords
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("24 words")
                            checked: true
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
                            onClicked: logicWallet.walletRecoveryType = "Words"
                        }

                        DapRadioButton {
                            id: buttonSelectionExportToFile
                            Layout.fillWidth: true
                            nameRadioButton: logicWallet.restoreWalletMode ? qsTr("Import from file") : qsTr("Export to file")
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
                            onClicked: logicWallet.walletRecoveryType = "File"
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.topMargin: 13 * guiApp.scaleFactor

                    Text {
                        color: currTheme.white
                        text: qsTr("Wallet Version")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }

                    DapToolTipInfo {
                        anchors.right: parent.right
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: qsTr("V1: SHA256 encryption mechanism\nV2: Enhanced security with SHA3")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                }

                Rectangle {
                    height: columnChooseRecoveryMethod.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
                    //            Layout.margins: 15
                    Layout.leftMargin: 23 * guiApp.scaleFactor
                    Layout.topMargin: 13 * guiApp.scaleFactor

                    ColumnLayout {
                        spacing: 10 * guiApp.scaleFactor
                        anchors.fill: parent

                        DapRadioButton {
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Version 1 (Legacy)")
                            checked: walletHashManager.walletVersion === 1
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
                            onClicked: walletHashManager.walletVersion = 1
                        }

                        DapRadioButton {
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Version 2 (Enhanced Security)")
                            checked: walletHashManager.walletVersion === 2
                            indicatorInnerSize: 46 * guiApp.scaleFactor
                            spaceIndicatorText: 3 * guiApp.scaleFactor
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
                            onClicked: walletHashManager.walletVersion = 2
                        }
                    }
                }

                Rectangle {
                    id: frameStorageLocation
                    Layout.topMargin: 13 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    color: currTheme.mainBackground
                    height: 30
                    visible: app.nodeMode !== 2

                    Text {
                        color: currTheme.white
                        text: qsTr("Wallet storage location")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                    }

                    DapToolTipInfo{
                        anchors.right: parent.right
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        contentText: qsTr("Wallet - the ownership rights of the created wallet\n"+
                                          "belong to the Celframe Wallet application.\n\n"+
                                          "Node - the ownership rights of the created wallet\n"+
                                          "belong to node")
                        sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)
                    }
                }

                Rectangle {
                    id: frameChooseStorageLocation
                    height: columnChooseRecoveryMethod.implicitHeight
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.leftMargin: 23
                    Layout.topMargin: 13
                    visible: app.nodeMode !== 2

                    ColumnLayout
                    {
                        id: columnChooseStorageLocation
                        spacing: 10
                        anchors.fill: parent

                        DapRadioButton {
                            id: buttonSelectionWallet
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Wallet")
                            checked: true
                            indicatorInnerSize: 46
                            spaceIndicatorText: 3
                            fontRadioButton: mainFont.dapFont.regular16
                            implicitHeight: indicatorInnerSize
                            onClicked: logicWallet.walletStorageLocation = "Wallet"
                        }

                        DapRadioButton {
                            id: buttonSelectionExportNode
                            Layout.fillWidth: true
                            nameRadioButton: qsTr("Node")
                            indicatorInnerSize: 46
                            spaceIndicatorText: 3
                            implicitHeight: indicatorInnerSize
                            fontRadioButton: mainFont.dapFont.regular16
                            onClicked: logicWallet.walletStorageLocation = "Node"
                        }
                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.topMargin: 13 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Reminder")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                RowLayout {
                    Layout.topMargin: 23 * guiApp.scaleFactor
                    Layout.maximumWidth: 291 * guiApp.scaleFactor
                    Layout.leftMargin: 23 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    spacing: 3 * guiApp.scaleFactor

                    Image {
                        id: checkBox
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: -10 * guiApp.scaleFactor
                        sourceSize.width: 46 * guiApp.scaleFactor
                        sourceSize.height: 46 * guiApp.scaleFactor
                        property bool isChecked: false
                        source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png"
                                          : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"

                        MouseArea {
                            anchors.fill: parent
                            onClicked: checkBox.isChecked = !checkBox.isChecked
                        }
                    }

                    Text {
                        id: warningText
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: logicWallet.restoreWalletMode ? qsTr("I understand that if I enter my\npassword incorrectly, I will not be\nable to restore my wallet")
                                                            : qsTr("I understand that if I lose my\npassword, I will not be able to restore \nmy wallet")
                        wrapMode: Text.WordWrap
                        MouseArea {
                            anchors.fill: parent
                            onClicked: checkBox.isChecked = !checkBox.isChecked
                        }
                    }
                }

                Item {
                    id: frameBottom
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                Text {
                    id: textWalletNameWarning

                    Layout.minimumHeight: 64 * guiApp.scaleFactor
                    Layout.maximumHeight: 64 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    Layout.bottomMargin: 12 * guiApp.scaleFactor
                    Layout.maximumWidth: 281 * guiApp.scaleFactor
                    color: currTheme.neon
                    text: ""
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    visible: true
                }

                DapButton {
                    id: buttonNext
                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 132 * guiApp.scaleFactor
                    enabled: checkBox.isChecked

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    textButton: qsTr("Next")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                }

                Component.onCompleted: {
                    logicWallet.walletRecoveryType = "Words";
                    logicWallet.walletStorageLocation = "Wallet";
                    logicWallet.walletType = "Standart";
                    textInputPasswordWallet.text = "";
                    textInputPasswordConfirmWallet.text = "";
                    // Reset wallet version to most secure option (Version 2)
                    walletHashManager.walletVersion = 2;
                }
            }
        }
    }
}
