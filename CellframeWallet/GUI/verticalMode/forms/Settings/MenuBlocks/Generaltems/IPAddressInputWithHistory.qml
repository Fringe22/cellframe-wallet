import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout {
    spacing: 0

    property alias text: inputRpcAddress.text
    property alias placeholderText: inputRpcAddress.defaultPlaceholderText
    property bool showHistoryButton: true

    signal addressSelected(string address)

    HeaderSection {
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        text: qsTr("Remote node address")
    }

    // Main input field with history dropdown
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 20 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor

        DapTextField {
            id: inputRpcAddress
            anchors.fill: parent
            anchors.rightMargin: showHistoryButton ? (historyButton.width + 8 * guiApp.scaleFactor) : 0

            defaultPlaceholderText: inputRpcAddress.text === "" ? "<ip_address:port> or <domain_name>" : ""
            text: app.nodeURL
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignLeft
            borderWidth: 1 * guiApp.scaleFactor
            borderRadius: 4 * guiApp.scaleFactor
            selectByMouse: true

            regExpValidator: /^[a-zA-Z0-9.-:]*$/

            onTextChanged: {
                setAddress.enabled = app.getRPCAddress() !== inputRpcAddress.text && inputRpcAddress.text !== "dev.rpc.cellframe.net";


                // Restore placeholder when text becomes empty
                if (inputRpcAddress.text === "" && !inputRpcAddress.activeFocus) {
                    inputRpcAddress.placeholderText = inputRpcAddress.defaultPlaceholderText
                }
            }

            DapContextMenu {}
        }

        // History dropdown button
        DapButton {
            id: historyButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 32 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            enabled: ipHistoryManager.historySize > 0
            visible: showHistoryButton

            onClicked: {
                historyDropdown.visible = !historyDropdown.visible;
            }

            DapImageRender {
                anchors.centerIn: parent
                source: pathResources + pathTheme + "/icons/other/icon_arrowDown.svg"
                rotation: historyDropdown.visible ? 180 : 0
                sourceSize: Qt.size(16 * guiApp.scaleFactor, 16 * guiApp.scaleFactor)

                Behavior on rotation {
                    NumberAnimation {
                        duration: 200
                    }
                }
            }

            DapCustomToolTip {
                contentText: qsTr("Select from previously used IP addresses")
                visible: parent.containsMouse
                bottomRect.visible: false
            }
        }

        // History dropdown popup
        Popup {
            id: historyDropdown
            y: historyButton.y + historyButton.height + 8 * guiApp.scaleFactor
            width: inputRpcAddress.width
            height: Math.min(historyListView.contentHeight + 16 * guiApp.scaleFactor, 200 * guiApp.scaleFactor)
            visible: false
            modal: true
            focus: false

            background: Rectangle {
                color: currTheme.secondaryBackground
            }

            contentItem: ListView {
                id: historyListView
                anchors.fill: parent
                anchors.topMargin: 8 * guiApp.scaleFactor
                clip: true
                model: ipHistoryManager.history
                spacing: 2 * guiApp.scaleFactor

                delegate: RowLayout {
                    width: historyListView.width
                    height: 32 * guiApp.scaleFactor
                    spacing: 4 * guiApp.scaleFactor

                    Rectangle {
                        Layout.fillWidth: true
                        height: 32 * guiApp.scaleFactor
                        Layout.leftMargin: 8 * guiApp.scaleFactor
                        color: historyItemMouseArea.containsMouse ? currTheme.mainBackground : "transparent"
                        radius: 2 * guiApp.scaleFactor

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 8 * guiApp.scaleFactor
                            anchors.rightMargin: 8 * guiApp.scaleFactor
                            verticalAlignment: Text.AlignVCenter
                            text: modelData
                            font: mainFont.dapFont.regular12
                            color: currTheme.white
                            elide: Text.ElideMiddle
                        }

                        MouseArea {
                            id: historyItemMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                inputRpcAddress.text = modelData;
                                addressSelected(modelData);
                                historyDropdown.visible = false;
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 32 * guiApp.scaleFactor
                        Layout.preferredHeight: 32 * guiApp.scaleFactor
                        Layout.rightMargin: 8 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignVCenter
                        radius: 6 * guiApp.scaleFactor

                        color: clearItem.containsMouse ? currTheme.rowHover : currTheme.thirdBackground

                        DapImageRender {
                            anchors.centerIn: parent
                            sourceSize.width: 20 * guiApp.scaleFactor
                            sourceSize.height: 20 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/other/cross.svg"
                        }

                        DapCustomToolTip {
                            bottomRect.visible: false
                            contentText: qsTr("Remove address")
                            visible: clearItem.containsMouse
                        }

                        MouseArea {
                            id: clearItem
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: ipHistoryManager.removeFromHistory(modelData)
                        }
                    }
                }

                ScrollBar.vertical: ScrollBar {}
            }

            Connections {
                target: ipHistoryManager
                function onSigHistoryIsEmpty() {
                    historyDropdown.close()
                }
            }
        }
    }

    // Reset and Clear History buttons row
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 10 * guiApp.scaleFactor
        spacing: 8 * guiApp.scaleFactor

        // Set button
        DapButton {
            id: setAddress
            Layout.fillWidth: true
            Layout.minimumHeight: 26 * guiApp.scaleFactor
            Layout.maximumHeight: 26 * guiApp.scaleFactor
            enabled: app.getRPCAddress() !== inputRpcAddress.text

            textButton: qsTr("Set")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onVisibleChanged: {
                if (visible)
                    enabled = app.getRPCAddress() !== inputRpcAddress.text;
            }

            onClicked: {
                app.setRPCAddress(inputRpcAddress.text);
                resetAddress.enabled = inputRpcAddress.text !== "";
                enabled = app.getRPCAddress() !== inputRpcAddress.text;
                inputRpcAddress.focus = false

                mainWindow.showInfoNotification("Address setting successful", "Verified.svg");
            }

            DapCustomToolTip {
                contentText: qsTr("Set remote address")
                visible: parent.containsMouse
                bottomRect.visible: false
            }
        }

        // Reset button
        DapButton {
            id: resetAddress
            Layout.fillWidth: true
            Layout.minimumHeight: 26 * guiApp.scaleFactor
            Layout.maximumHeight: 26 * guiApp.scaleFactor
            enabled: app.getRPCAddress() !== ""

            textButton: qsTr("Reset")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onVisibleChanged: {
                if (visible)
                    enabled = app.getRPCAddress() !== "";
            }

            onClicked: {
                app.resetRPCAddress();
                inputRpcAddress.text = app.getRPCAddress();
                resetAddress.enabled = inputRpcAddress.text !== "";
                inputRpcAddress.focus = false

                mainWindow.showInfoNotification("Address reset successful", "Verified.svg");
            }

            DapCustomToolTip {
                contentText: qsTr("Reset remote address")
                visible: parent.containsMouse
                bottomRect.visible: false
            }
        }
    }
}
