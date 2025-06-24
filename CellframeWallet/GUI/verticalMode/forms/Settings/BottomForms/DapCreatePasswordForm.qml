import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"

DapBottomScreen {
    id: root

    property string walletName: dapBottomPopup.nameWall

    heightForm: 420 * guiApp.scaleFactor
    header.text: qsTr("Create a password")
    backButton.visible: true

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text {
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 15 * guiApp.scaleFactor
            Layout.maximumHeight: 15 * guiApp.scaleFactor
            text: qsTr("Wallet password")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
        }

        Rectangle {
            Layout.topMargin: 6 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            radius: 4 * guiApp.scaleFactor

            DapTextField {
                id: textInputPasswordWallet
                anchors.fill: parent
                anchors.rightMargin: 48 * guiApp.scaleFactor

                echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                passwordChar: "•"
                defaultPlaceholderText: qsTr("Password")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                selectByMouse: true
                contextMenuEnabled: true

                indicator.sourceSize: Qt.size(24, 24)
                indicator.anchors.rightMargin: -(16 * guiApp.scaleFactor + indicator.width / 2 + 2 * guiApp.scaleFactor)
                indicatorVisible: true
                indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
            }
        }

        Text {
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 15 * guiApp.scaleFactor
            Layout.maximumHeight: 15 * guiApp.scaleFactor
            text: qsTr("Password confirmation")
            font: mainFont.dapFont.regular12
            color: currTheme.gray
        }

        Rectangle {
            Layout.topMargin: 6 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            radius: 4 * guiApp.scaleFactor

            DapTextField {
                id: textInputPasswordConfirm
                anchors.fill: parent
                anchors.rightMargin: 48 * guiApp.scaleFactor

                echoMode: indicator.isActive ? TextInput.Normal : TextInput.Password
                passwordChar: "•"
                defaultPlaceholderText: qsTr("Password confirmation")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                regExpValidator: /[^а-яёъьА-ЯЁЪЬ\s]+/
                selectByMouse: true
                contextMenuEnabled: true

                indicator.sourceSize: Qt.size(24, 24)
                indicator.anchors.rightMargin: -(16 * guiApp.scaleFactor + indicator.width / 2 + 2 * guiApp.scaleFactor)
                indicatorVisible: true
                indicatorSourceDisabled: pathResources + pathTheme + "/icons/other/icon_eyeHide.svg"
                indicatorSourceEnabled: pathResources + pathTheme + "/icons/other/icon_eyeShow.svg"
                indicatorSourceDisabledHover: pathResources + pathTheme + "/icons/other/icon_eyeHideHover.svg"
                indicatorSourceEnabledHover: pathResources + pathTheme + "/icons/other/icon_eyeShowHover.svg"
            }

            Rectangle {
                anchors.fill: parent
                color: currTheme.red
                radius: parent.radius
                opacity: passwordsMatch ? 0 : 0.12
                visible: !passwordsMatch
            }
            Rectangle {
                anchors.fill: parent
                border.width: 1 * guiApp.scaleFactor
                border.color: currTheme.red
                color: "transparent"
                radius: parent.radius
                visible: !passwordsMatch
            }
        }

        Text {
            id: errorText
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.fillWidth: true

            text: qsTr("Passwords don't match")
            font: mainFont.dapFont.regular12
            color: currTheme.red
            visible: !passwordsMatch && textInputPasswordConfirm.text.length > 0
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor

            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignTop
            wrapMode: Text.WordWrap

            text: qsTr("After confirmation, you will be required to enter your password every time you use the wallet")
            font: mainFont.dapFont.regular14
            color: currTheme.gray
        }

        Item {
            Layout.fillHeight: true
        }

        DapButton {
            id: continueBtn
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter | Qt.AlignBottom
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            Layout.minimumWidth: 132 * guiApp.scaleFactor
            Layout.maximumWidth: 132 * guiApp.scaleFactor
            Layout.bottomMargin: 48  * guiApp.scaleFactor
            Layout.topMargin:    49  * guiApp.scaleFactor

            textButton: qsTr("Continue")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.regular14
            selected: true
            enabled: isFormValid

            onClicked: {
                console.log("Creating password for wallet:", root.walletName);
                walletModule.createPassword([root.walletName, textInputPasswordWallet.text]);
            }
        }
    }

    property bool passwordsMatch: textInputPasswordWallet.text === textInputPasswordConfirm.text
    property bool isFormValid: passwordsMatch && textInputPasswordWallet.text.length >= 4

    Connections {
        target: walletModule
        function onPasswordCreated(rcvData) {
            if (rcvData === "Success") {
                mainWindow.showInfoNotification(qsTr("Password created"), "check_icon.png");
            } else {
                mainWindow.showInfoNotification(qsTr("Error creating password"), "no_icon.png");
            }
            dapBottomPopup.hide();
        }
    }
}
