import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../../../"

DapRectangleLitAndShaded {

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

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
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"

                onClicked:
                {
                    navigator.openDefaultSharedFundsPanel()
                }
            }

            Text {
                text: qsTr("New shared funds")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            id: scrollView

            Layout.fillHeight: true
            Layout.fillWidth: true

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOn
            clip: true

            contentData: ColumnLayout {
                id: column
                width: Math.max(implicitWidth, scrollView.availableWidth)
                spacing: 0

                Rectangle {
                    id: frameName
                    color: currTheme.mainBackground
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor

                    Text {
                        id: textNameWallet
                        color: currTheme.white
                        text: qsTr("Name of shared funds")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    height: 74 * guiApp.scaleFactor

                    spacing: 16

                    DapTextField {
                        id: inputName
                        Layout.fillWidth: true
                        defaultPlaceholderText: qsTr("Input name of shared funds")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 2 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }

                    DapTextField {
                        id: inputTag
                        Layout.fillWidth: true
                        defaultPlaceholderText: qsTr("Add description")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        regExpValidator: /[0-9A-Za-z\_\-]+/
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 2 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.topMargin: 10 * guiApp.scaleFactor

                    Text {
                        color: currTheme.white
                        text: qsTr("Select network")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    height: 42 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.margins: 10 * guiApp.scaleFactor
                    Layout.leftMargin: 16 * guiApp.scaleFactor

                    DapCustomComboBox {
                        id: comboboxNetwork

                        anchors.centerIn: parent
                        anchors.fill: parent
                        anchors.leftMargin: 5 * guiApp.scaleFactor
                        anchors.rightMargin: 5 * guiApp.scaleFactor
                        backgroundColorShow: currTheme.secondaryBackground
                        mainTextRole: "networkName"
                        font: mainFont.dapFont.regular16
                        model: networkModel
                        defaultText: qsTr("Networks")

                        onCurrentDisplayTextChanged: {

                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Select wallet")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    height: 42 * guiApp.scaleFactor
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.margins: 20 * guiApp.scaleFactor
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor

                    RowLayout
                    {
                        anchors.fill: parent
                        spacing: 18

                        DapCustomComboBox {
                            id: comboboxWallet

                            Layout.fillWidth: true
                            backgroundColorShow: currTheme.mainBackground
                            model: walletModelList
                            mainTextRole: "walletName"
                            font: mainFont.dapFont.regular16
                            defaultText: qsTr("Wallets")

                            onCurrentDisplayTextChanged: {

                            }
                        }

                        Rectangle {

                            property string statusProtected: walletModelList.get(comboboxWallet.currentIndex).statusProtected

                            id: buttonActivate
                            Layout.leftMargin: 8 * guiApp.scaleFactor
                            enabled: statusProtected === "non-Active" && comboboxWallet.currentIndex !== -1
                            visible: enabled
                            width: 32 * guiApp.scaleFactor
                            height: 32 * guiApp.scaleFactor
                            radius: 4
                            color: area.containsMouse ? currTheme.disabledClickableObjects : currTheme.rowHover

                            Connections {
                                target: walletModule
                                function onWalletsModelChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected
                                }
                                function onCurrentWalletChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected
                                }
                                function onListWalletChanged() {
                                    buttonActivate.statusProtected = walletModelList.get(comboboxWallet.currentIndex).statusProtected
                                }
                            }

                            Image {
                                anchors.centerIn: parent
                                source: pathResources + pathTheme + "/icons/other/icon_deactivate.svg"
                                mipmap: true
                            }

                            DapCustomToolTip {
                                visible: area.containsMouse
                                contentText: buttonActivate.statusProtected === "non-Active" ? qsTr("Unlock wallet") : qsTr("Wallet is activated")
                                onVisibleChanged: {
                                    updatePos();
                                }
                            }

                            MouseArea {
                                id: area
                                hoverEnabled: true
                                anchors.fill: parent

                                onClicked: {
                                    if (buttonActivate.statusProtected === "non-Active" && comboboxWallet.currentIndex !== -1) {
                                        walletActivatePopup.show(comboboxWallet.displayText, false);
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Add funds")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor

                    DapTextField {
                        id: inputAmount
                        property string realAmount: "0.00"
                        property string abtAmount: "0.00"
                        Layout.fillWidth: true
                        // width: 171 * guiApp.scaleFactor
                        Layout.minimumHeight: 40 * guiApp.scaleFactor
                        Layout.maximumHeight: 40 * guiApp.scaleFactor
                        defaultPlaceholderText: "0.0"
                        regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                        inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignRight
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        onTextChanged: {

                        }

                        DapContextMenu {}
                    }

                    Rectangle {
                        color: "transparent"
                        height: 42 * guiApp.scaleFactor
                        width: 125 * guiApp.scaleFactor
                        Layout.leftMargin: 5 * guiApp.scaleFactor
                        Layout.rightMargin: 0
                        DapCustomComboBox {
                            id: comboboxToken
                            anchors.fill: parent

                            defaultText: qsTr("Tokens")
                            backgroundColorShow: currTheme.secondaryBackground
                            mainTextRole: "tokenName"
                            model: walletTokensModel //todo: change model
                            font: mainFont.dapFont.regular16

                            onCurrentTextChanged: {

                            }
                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Verificator")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 16 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Add public key hash")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        regExpValidator: /^0x[0-9A-Fa-f]{64}$/
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        DapContextMenu {}
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    spacing: 8 * guiApp.scaleFactor

                    DapButton {
                        id: buttonAddMe
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42 * guiApp.scaleFactor
                        textButton: qsTr("Add me as verificator")
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        defaultColorNormal0: currTheme.inputActive
                        defaultColorNormal1: currTheme.inputActive
                        defaultColorHovered0: currTheme.gray
                        defaultColorHovered1: currTheme.gray
                        colorButtonTextNormal: currTheme.white
                        colorButtonTextHover: currTheme.white
                        borderWidthButton: 0
                        hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        widthImageButton: 24 * guiApp.scaleFactor
                        heightImageButton: 24 * guiApp.scaleFactor
                        indentImageLeftButton: 42 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        onClicked: {

                        }
                    }

                    DapButton {
                        id: buttonAddAnother
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42 * guiApp.scaleFactor
                        textButton: qsTr("Add another key hash")
                        horizontalAligmentText: Text.AlignHCenter
                        fontButton: mainFont.dapFont.medium14
                        defaultColorNormal0: currTheme.inputActive
                        defaultColorNormal1: currTheme.inputActive
                        defaultColorHovered0: currTheme.gray
                        defaultColorHovered1: currTheme.gray
                        colorButtonTextNormal: currTheme.white
                        colorButtonTextHover: currTheme.white
                        borderWidthButton: 0
                        hoverImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        normalImageButton: "qrc:/otherQrc/otherQrc/gui_icons/plus-circle.svg"
                        widthImageButton: 24 * guiApp.scaleFactor
                        heightImageButton: 24 * guiApp.scaleFactor
                        indentImageLeftButton: 40 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor

                        onClicked: {

                        }
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

                    Text {
                        color: currTheme.white
                        text: qsTr("Signature treshhold")
                        font: mainFont.dapFont.medium12
                        horizontalAlignment: Text.AlignLeft
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36 * guiApp.scaleFactor
                    Layout.rightMargin: 36 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Minimum required signatures")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        regExpValidator: /[0-9]+/
                        borderWidth: 1 * guiApp.scaleFactor
                        borderRadius: 4 * guiApp.scaleFactor
                        selectByMouse: true

                        Keys.onReturnPressed: focus = false
                        Keys.onEnterPressed: focus = false

                        DapContextMenu {}
                    }
                }

                DapButton {
                    id: buttonCreate
                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 208 * guiApp.scaleFactor

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    textButton: qsTr("Create shared fund")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    onClicked:
                    {
                        //todo
                        navigator.openDoneCreateSharedFunds()
                    }
                }

                Component.onCompleted: {

                }
            }
        }
    }
}
