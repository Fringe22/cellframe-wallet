import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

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
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Input name of shared funds")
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

                        DapContextMenu {}
                    }

                    DapTextField {
                        id: inputTag
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Add description")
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

                        DapContextMenu {}
                    }
                }

                Rectangle {
                    color: currTheme.mainBackground
                    height: 30 * guiApp.scaleFactor
                    Layout.fillWidth: true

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

                    DapCustomComboBox {
                        id: comboboxNetwork

                        anchors.centerIn: parent
                        anchors.fill: parent
                        anchors.leftMargin: 5 * guiApp.scaleFactor
                        anchors.rightMargin: 5 * guiApp.scaleFactor
                        backgroundColorShow: currTheme.secondaryBackground
                        mainTextRole: "networkName"
                        font: mainFont.dapFont.regular16
                        model: walletModelInfo //todo: set actual net model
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

                    RowLayout
                    {
                        anchors.fill: parent
                        spacing: 26

                        DapCustomComboBox {
                            id: comboboxWallet

                            anchors.centerIn: parent
                            anchors.fill: parent
                            anchors.leftMargin: 5 * guiApp.scaleFactor
                            anchors.rightMargin: 5 * guiApp.scaleFactor
                            backgroundColorShow: currTheme.secondaryBackground
                            mainTextRole: "networkName" //todo
                            font: mainFont.dapFont.regular16
                            model: walletModelInfo //todo: set actual net model
                            defaultText: qsTr("Wallet")

                            onCurrentDisplayTextChanged: {

                            }
                        }

                        Rectangle
                        {
                            width: 32
                            height: 32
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
                    Layout.margins: 0

                    DapTextField {
                        id: inputAmount
                        property string realAmount: "0.00"
                        property string abtAmount: "0.00"
                        Layout.fillWidth: true
                        width: 171 * guiApp.scaleFactor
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
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 28 * guiApp.scaleFactor
                    height: 69 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Add public key hash")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.topMargin: 20 * guiApp.scaleFactor
                        anchors.bottomMargin: 20 * guiApp.scaleFactor
                        regExpValidator: /[0-9A-Za-z\_\-]+/ //TODO: change regexp
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 7 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 36
                    Layout.rightMargin: 36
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
                        indentImageLeftButton: 54 * guiApp.scaleFactor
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
                        indentImageLeftButton: 67 * guiApp.scaleFactor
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
                    Layout.leftMargin: 28 * guiApp.scaleFactor
                    Layout.rightMargin: 28 * guiApp.scaleFactor
                    height: 69 * guiApp.scaleFactor
                    color: "transparent"

                    DapTextField {
                        anchors.verticalCenter: parent.verticalCenter
                        defaultPlaceholderText: qsTr("Minimum required signatures")
                        font: mainFont.dapFont.regular16
                        horizontalAlignment: Text.AlignLeft
                        anchors.fill: parent
                        anchors.topMargin: 20 * guiApp.scaleFactor
                        anchors.bottomMargin: 20 * guiApp.scaleFactor
                        regExpValidator: /[0-9A-Za-z\_\-]+/ //TODO: change regexp
                        bottomLineVisible: true
                        bottomLineSpacing: 6 * guiApp.scaleFactor
                        bottomLineLeftRightMargins: 7 * guiApp.scaleFactor

                        selectByMouse: true

                        DapContextMenu {}
                    }
                }

                DapButton {
                    id: buttonCreate
                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 132 * guiApp.scaleFactor

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                    textButton: qsTr("Create shared fund")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14
                }

                Component.onCompleted: {

                }
            }
        }
    }
}
