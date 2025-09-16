import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

import "qrc:/widgets"
import "../../"

ColumnLayout {
    spacing: 0

    property alias text: inputRpcAddress.text
    property alias placeholderText: inputRpcAddress.defaultPlaceholderText
    property bool showHistoryButton: true
    property bool showSetButton: true
    property bool showResetButton: true
    property alias header: header

    signal addressSelected(string address)

    Rectangle {
        id: header
        visible: app.nodeMode === 1
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        color: currTheme.mainBackground

        Text {
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Remote node address")
        }
    }

    // Main input field with history dropdown
    Item {
        visible: app.nodeMode === 1 //remote
        height: 70 * guiApp.scaleFactor
        Layout.fillWidth: true

        DapTextField {
            id: inputRpcAddress
            anchors.fill: parent
            anchors.margins: 16 * guiApp.scaleFactor
            anchors.rightMargin: showHistoryButton ? (historyButton.width + 24 * guiApp.scaleFactor) : 16 * guiApp.scaleFactor

            defaultPlaceholderText: "<ip_address:port> or <domain_name>"
            text: app.nodeURL
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignLeft
            borderWidth: 1 * guiApp.scaleFactor
            borderRadius: 4 * guiApp.scaleFactor
            selectByMouse: true

            regExpValidator: /^[a-zA-Z0-9.-:]*$/

            onTextChanged: {
                setAddress.enabled = app.getRPCAddress() !== inputRpcAddress.text &&
                                     inputRpcAddress.text !== "dev.rpc.cellframe.net";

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
            anchors.rightMargin: 16 * guiApp.scaleFactor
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
                onVisibleChanged: updatePos()
            }
        }

        // History dropdown popup
        Popup {
            id: historyDropdown
            x: 16 * guiApp.scaleFactor //16 - left margin
            y: historyButton.y + historyButton.height + 8 * guiApp.scaleFactor
            width: inputRpcAddress.width
            height: Math.min(historyListView.contentHeight + 16 * guiApp.scaleFactor, 200 * guiApp.scaleFactor)
            visible: false
            modal: true
            focus: false

            background: Rectangle {
                color: currTheme.mainBackground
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
                        color: historyItemMouseArea.containsMouse ? currTheme.secondaryBackground : "transparent"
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
                            onVisibleChanged: updatePos()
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

    // Set and Reset History buttons row
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 42 * guiApp.scaleFactor
        Layout.topMargin: -8 * guiApp.scaleFactor
        Layout.bottomMargin: 8 * guiApp.scaleFactor
        visible: (showSetButton && showResetButton) && app.nodeMode === 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.rightMargin: 16 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Clear history button
            DapButton {
                id: setAddress
                Layout.fillWidth: true
                Layout.minimumHeight: 26 * guiApp.scaleFactor
                Layout.maximumHeight: 26 * guiApp.scaleFactor
                visible: showSetButton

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

                    mainWindow.infoItem.showInfo(235 * guiApp.scaleFactor, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, qsTr("Address setting successful"), pathResources + pathTheme + "/icons/other/check_icon.png");
                }

                DapCustomToolTip {
                    contentText: qsTr("Set remote address")
                    visible: parent.containsMouse
                    onVisibleChanged: updatePos()
                }
            }

            // Reset button
            DapButton {
                id: resetAddress
                focus: false
                Layout.fillWidth: true
                Layout.minimumHeight: 26 * guiApp.scaleFactor
                Layout.maximumHeight: 26 * guiApp.scaleFactor
                enabled: app.getRPCAddress() !== ""
                visible: showResetButton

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

                    mainWindow.infoItem.showInfo(235 * guiApp.scaleFactor, 0, mainWindow.width * 0.5, 8 * guiApp.scaleFactor, qsTr("Address reset successful"), pathResources + pathTheme + "/icons/other/check_icon.png");
                }

                DapCustomToolTip {
                    contentText: qsTr("Reset remote address")
                    visible: parent.containsMouse
                    onVisibleChanged: updatePos()
                }
            }
        }
    }
}
