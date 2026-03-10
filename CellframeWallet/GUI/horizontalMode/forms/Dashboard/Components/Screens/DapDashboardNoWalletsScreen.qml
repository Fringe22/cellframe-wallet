import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "../../../controls"
import "qrc:/widgets"

Page {
    id: dapDiagnosticScreen

    background: Item{}

    contentData: Item {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.bottomMargin: 67 * guiApp.scaleFactor
            spacing: 0
            visible: (walletModule.currentWalletIndex < 0 ? true : walletModelList.get(walletModule.currentWalletIndex).isLoad) || !(guiApp.nodeMode ? true : cellframeNodeWrapper.nodeInstalled)

            Item {
                Layout.fillHeight: true
            }

            Image {
                Layout.alignment: Qt.AlignHCenter
                source: pathResources + pathTheme + "/Illustratons/wallet_illustration.png"
                mipmap: true
                fillMode: Image.PreserveAspectFit
            }

            // Wrapper item for button + tooltip overlay
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 48 * guiApp.scaleFactor
                implicitWidth: addWalletButton.implicitWidth
                implicitHeight: addWalletButton.implicitHeight

                DapButton {
                    id: addWalletButton
                    anchors.fill: parent

                    enabled: modulesController.nodeIsConnected

                    implicitWidth: 184 * guiApp.scaleFactor
                    implicitHeight: 36 * guiApp.scaleFactor
                    textButton: qsTr("Get started")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Qt.AlignCenter
                    onClicked: {
                        // Show wallet settings popup with no wallets available (false, false)
                        mainWindow.walletSettingsPopup.show(false, false);
                    }
                }

                // Tooltip overlay on hover over the disabled button
                MouseArea {
                    id: disabledButtonHoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    visible: !addWalletButton.enabled

                    DapCustomToolTip {
                        visible: disabledButtonHoverArea.containsMouse
                        contentText: disabledHintText.text
                        wrapEnabled: true
                        onVisibleChanged: updatePos()
                    }
                }
            }

            // Hint text shown below the button when disabled
            Text {
                id: disabledHintText
                Layout.topMargin: 12 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 360 * guiApp.scaleFactor

                visible: !addWalletButton.enabled
                color: currTheme.gray
                font: mainFont.dapFont.regular12
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: {
                    if (app.nodeMode === 1 && app.nodeURL === "") {
                        return qsTr("To get started, enter the node address in Settings → General → Remote node address");
                    } else if (app.nodeMode === 0) {
                        return qsTr("Waiting for local node connection...");
                    } else {
                        return qsTr("Waiting for node connection...");
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor
            visible: (walletModule.currentWalletIndex < 0 ? false : !walletModelList.get(walletModule.currentWalletIndex).isLoad) && (guiApp.nodeMode ? true : cellframeNodeWrapper.nodeInstalled)

            Item {
                Layout.fillHeight: true
            }

            DapLoadIndicator {
                Layout.alignment: Qt.AlignHCenter

                indicatorSize: 64 * guiApp.scaleFactor
                countElements: 8
                elementSize: 10 * guiApp.scaleFactor

                running: !walletModule.statusInit
            }

            Text {
                Layout.alignment: Qt.AlignHCenter

                font: mainFont.dapFont.medium18
                color: currTheme.white
                text: (walletModelList.count && !networkModel.count) ? qsTr("Connecting to a node...") : qsTr("Wallet data loading...")
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }

}
