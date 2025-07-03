import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard
import "qrc:/widgets"
import "../controls"

DapBottomScreen {
    id: root

    heightForm: 500 * guiApp.scaleFactor
    header.text: logicMainApp.transactionData.head || qsTr("Transaction Details")
    backButton.visible: false

    onClosedClicked: {
        modulesController.userTransactionApproved(false);
    }

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        // Scrollable content area
        ScrollView {
            id: scrollView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.bottomMargin: 16 * guiApp.scaleFactor
            clip: true

            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            contentData: ColumnLayout {
                id: listContent
                spacing: 8 * guiApp.scaleFactor
                width: scrollView.availableWidth

                Repeater {
                    id: repeater
                    model: logicMainApp.transactionData.body || []

                    delegate: Rectangle {
                        property var itemData: modelData

                        Layout.fillWidth: true
                        Layout.preferredHeight: rowContent.implicitHeight

                        // for debug
                        color: "transparent"
                        // border.color: "green"
                        // border.width: 1 * guiApp.scaleFactor

                        RowLayout {
                            id: rowContent
                            anchors.fill: parent
                            spacing: 4 * guiApp.scaleFactor

                            // Field name
                            Text {
                                id: nameText
                                Layout.minimumWidth: 95 * guiApp.scaleFactor
                                Layout.maximumWidth: 95 * guiApp.scaleFactor
                                Layout.alignment: itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter
                                text: itemData.name || ""
                                font: mainFont.dapFont.medium13
                                color: currTheme.gray
                                verticalAlignment: itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter
                            }

                            // Info value (clickable for copy)
                            Text {
                                id: dataText
                                Layout.alignment: Qt.AlignLeft | (itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter)
                                Layout.maximumWidth: parent.width - nameText.width - additionalInfoText.width - (copyButton.visible ? (copyButton.width * 2) : 0) - spacing * 2

                                text: itemData.info || ""
                                font: mainFont.dapFont.regular13
                                color: !itemData.copyButton ? currTheme.white : textArea.containsMouse || imgArea.containsMouse ? currTheme.lime : currTheme.white
                                horizontalAlignment: Qt.AlignLeft
                                verticalAlignment: itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter
                                wrapMode: Text.Wrap

                                MouseArea {
                                    id: textArea
                                    hoverEnabled: true
                                    anchors.fill: parent
                                    enabled: itemData.copyButton === true
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                    onClicked: {
                                        if (itemData.copyButton === true) {
                                            mainWindow.showInfoNotification(qsTr("Copied"), "check_icon.png");
                                            clipboard.setText(itemData.info);
                                        }
                                    }
                                }
                            }

                            // Additional info
                            Text {
                                id: additionalInfoText
                                Layout.maximumWidth: 100 * guiApp.scaleFactor
                                Layout.alignment: itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter
                                text: itemData.additionalInfo || ""
                                font: mainFont.dapFont.regular14
                                color: currTheme.gray
                                wrapMode: Text.WordWrap
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignLeft
                                visible: text !== ""
                            }
                            // Copy button
                            Image {
                                id: copyButton
                                Layout.alignment: (itemData.copyButton ? Qt.AlignTop : Qt.AlignVCenter) | Qt.AlignRight
                                Layout.maximumWidth: 16 * guiApp.scaleFactor
                                Layout.maximumHeight: 16 * guiApp.scaleFactor
                                Layout.minimumWidth: 16 * guiApp.scaleFactor
                                Layout.minimumHeight: 16 * guiApp.scaleFactor

                                mipmap: true
                                visible: itemData.copyButton === true
                                source: textArea.containsMouse || imgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg" : pathResources + pathTheme + "/icons/other/copy.svg"

                                MouseArea {
                                    id: imgArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        mainWindow.showInfoNotification(qsTr("Copied"), "check_icon.png");

                                        clipboard.setText(itemData.info);
                                    }
                                }
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // Button layout
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Cancel button
            DapButton {
                id: cancelButton
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    modulesController.userTransactionApproved(false);
                    dapBottomPopup.hide();
                }
            }

            // Confirm button
            DapButton {
                id: confirmButton
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Confirm Transaction")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    modulesController.userTransactionApproved(true);
                    setEnableButtons(false);
                }
            }
        }
    }

    Connections {
        target: dapServiceController

        function onWebTransactionSuccessSignal(isSuccess)
        {
            dapBottomPopup.hide();
        }
    }


    Connections {
        target: walletModule
        function onSigTxCreate(aResult) {
            logicMainApp.commandResult = aResult;
            dapBottomPopup.push(pathForms + "/Wallets/Parts/TokenSendDone.qml");
        }
    }

    function setEnableButtons(enable) {
        confirmButton.enabled = enable;
        cancelButton.enabled = enable;
    }
}
