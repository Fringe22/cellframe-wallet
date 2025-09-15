import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout {
    id: area
    property alias walletView: walletListView
    spacing: 0

    QMLClipboard {
        id: clipboard
    }

    HeaderSection {
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        text: qsTr("Choose a wallet")
    }

    ButtonGroup {
        id: buttonGroup
    }

    ListView {
        id: walletListView
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 10 * guiApp.scaleFactor
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor

        model: walletModelList
        interactive: false
        clip: true
        spacing: 0

        Behavior on Layout.preferredHeight {
            NumberAnimation {
                duration: 200
            }
        }

        delegate: walletComponent
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.alignment: Qt.AlignBottom
        height: 1 * guiApp.scaleFactor
        color: currTheme.secondaryBackground
    }

    Component {
        id: walletComponent
        Item {
            width: walletListView.width
            height: 64 * guiApp.scaleFactor

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    radioBut.clicked();
                    comboBoxCurrentNetwork.popupVisible = false;
                    comboBoxCurrentNetwork.popup.visible = false;
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14 * guiApp.scaleFactor
                anchors.rightMargin: 4 * guiApp.scaleFactor
                spacing: 0

                ColumnLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    spacing: 8 * guiApp.scaleFactor

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        DapSmartText {
                            id: nameText
                            Layout.alignment: Qt.AlignLeft
                            Layout.maximumWidth: 150 * guiApp.scaleFactor
                            font: mainFont.dapFont.regular13
                            fullText: walletName
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.alignment: Qt.AlignLeft
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                            text: statusProtected === "" ? qsTr(" (Standard)") : qsTr(" (Protected)")
                        }
                    }

                    RowLayout {
                        id: addrLayout
                        Layout.maximumWidth: 107 * guiApp.scaleFactor
                        spacing: 10 * guiApp.scaleFactor

                        visible: statusProtected === "Active" || statusProtected === ""

                        Text {
                            id: textMetworkAddress
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignLeft
                            font: mainFont.dapFont.regular14
                            color: currTheme.gray
                            elide: Text.ElideMiddle
                            horizontalAlignment: Qt.AlignLeft
                            verticalAlignment: Qt.AlignVCenter

                            MouseArea {
                                id: addrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    networkAddressCopyButton.copyClicked();
                                }
                            }

                            Component.onCompleted: updateAddress()

                            Connections {
                                target: walletModule
                                function onCurrentNetworkChanged() {
                                    textMetworkAddress.updateAddress();
                                }
                                function onWalletsModelChanged() {
                                    textMetworkAddress.updateAddress();
                                }
                            }

                            function updateAddress() {
                                var addr = "";
                                addr = walletModule.getAddressWallet(walletModule.currentNetworkName, walletName);
                                textMetworkAddress.text = addr;
                            }
                        }

                        CopyButton {
                            id: networkAddressCopyButton
                            Layout.alignment: Qt.AlignLeft
                            popupText: qsTr("Address copied")
                            onCopyClicked: clipboard.setText(textMetworkAddress.text)
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                RowLayout {
                    Layout.fillHeight: true
                    Layout.rightMargin: 4 * guiApp.scaleFactor
                    spacing: 3 * guiApp.scaleFactor

                    // Create password icon for standard wallets
                    Rectangle {
                        id: createPasswordIcon
                        Layout.alignment: Qt.AlignRight
                        Layout.rightMargin: 8 * guiApp.scaleFactor
                        width: 24 * guiApp.scaleFactor
                        height: 24 * guiApp.scaleFactor
                        radius: 4
                        color: createPasswordArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                        visible: statusProtected === ""

                        Image {
                            anchors.centerIn: parent
                            source: createPasswordArea.containsMouse ? pathResources + pathTheme + "/icons/other/add_pass_hover.svg" : pathResources + pathTheme + "/icons/other/add_pass.svg"
                            sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                            mipmap: true
                        }

                        DapCustomToolTip {
                            bottomRect.visible: false
                            visible: createPasswordArea.containsMouse
                            contentText: qsTr("Add password")
                        }

                        MouseArea {
                            id: createPasswordArea
                            hoverEnabled: true
                            anchors.fill: parent

                            onClicked: {
                                console.log("Create password clicked for wallet:", walletName);
                                dapBottomPopup.showCreatePassword(walletName);
                            }
                        }
                    }

                    Rectangle {
                        id: protectIcon
                        Layout.alignment: Qt.AlignRight
                        Layout.rightMargin: 8 * guiApp.scaleFactor
                        width: 24 * guiApp.scaleFactor
                        height: 24 * guiApp.scaleFactor
                        radius: 4
                        color: protectArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
                        visible: statusProtected !== ""

                        Image {
                            anchors.centerIn: parent
                            source: statusProtected === "non-Active" ? pathResources + pathTheme + "/icons/other/icon_deactivate.svg" : pathResources + pathTheme + "/icons/other/icon_activate.svg"
                            mipmap: true
                            sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                        }

                        DapCustomToolTip {
                            bottomRect.visible: false
                            visible: protectArea.containsMouse
                            contentText: statusProtected === "non-Active" ? qsTr("Unlock wallet") : qsTr("Deactivate wallet")
                        }

                        MouseArea {
                            id: protectArea
                            hoverEnabled: true
                            anchors.fill: parent

                            onClicked: {
                                if (statusProtected === "non-Active") {
                                    dapBottomPopup.showActivateWallet(walletName, false);
                                } else {
                                    dapBottomPopup.showDeactivateWallet(walletName);
                                }
                            }
                        }
                    }

                    DapRadioButton {
                        id: radioBut

                        ButtonGroup.group: buttonGroup

                        indicatorInnerSize: 46 * guiApp.scaleFactor
                        implicitHeight: indicatorInnerSize
                        implicitWidth: indicatorInnerSize
                        nameRadioButton: qsTr("")
                        spaceIndicatorText: 0
                        checked: walletName === walletModule.currentWalletName ? true : false

                        onClicked: {
                            comboBoxCurrentNetwork.popupVisible = false;
                            comboBoxCurrentNetwork.popup.visible = false;
                            if (walletModule.currentWalletName !== walletName)
                                walletModule.setCurrentWallet(walletName);
                        }
                    }
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
            }
        }
    }
}
