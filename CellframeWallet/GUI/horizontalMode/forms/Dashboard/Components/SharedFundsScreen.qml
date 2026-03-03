import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../controls"
import "qrc:/widgets"

import qmlclipboard 1.0

Page {
    property alias listViewSharedFunds: listViewSharedFunds

    background: Item {}

    QMLClipboard {
        id: clipboard
    }

    Component.onCompleted: {
        // Activate tab - starts timer and loads data
        sharedFundsController.activateTab();
        sharedFundsProxyModel.setWalletFilter(walletModelList.get(walletModule.currentWalletIndex).walletName);
    }

    Component.onDestruction: {
        // Deactivate tab - stops timer and clears pending requests
        sharedFundsController.deactivateTab();
    }

    // Update wallet filter when current wallet changes
    Connections {
        target: walletModule

        function onCurrentWalletChanged() {
            sharedFundsProxyModel.setWalletFilter(walletModelList.get(walletModule.currentWalletIndex).walletName);
            navigator.openDefaultSharedFundsPanel();
        }
    }

    contentData: Item {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.bottomMargin: 67 * guiApp.scaleFactor
            spacing: 0
            visible: !sharedFundsProxyModel.count

            Item {
                Layout.fillHeight: true
            }

            Image {
                Layout.alignment: Qt.AlignHCenter
                source: "qrc:/otherQrc/otherQrc/gui_illustrations/shared_funds.png"
                mipmap: true
                fillMode: Image.PreserveAspectFit
            }

            DapButton {
                id: addSharedFund
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 48 * guiApp.scaleFactor

                enabled: modulesController.nodeIsConnected && modulesController.isNodeWorking && walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"

                implicitWidth: 184 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor
                textButton: qsTr("Create shared fund")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Qt.AlignCenter
                onClicked: {
                    navigator.openCreateSharedFundsPanel();
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            visible: sharedFundsProxyModel.count

            ListView {
                id: listViewSharedFunds
                Layout.fillHeight: true
                Layout.fillWidth: true
                clip: true
                visible: walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
                model: sharedFundsProxyModel
                spacing: 0 * guiApp.scaleFactor

                ScrollBar.vertical: ScrollBar {
                    active: true
                }

                section.property: "network"
                section.criteria: ViewSection.FullString
                section.delegate: delegateNetwork

                delegate: delegateSharedFund

                Component.onCompleted: currentIndex = -1

                Connections
                {
                    target: dashboardTab
                    function onChangeCurrentRightPanel(panel) {
                        if(panel === dashboardTab.defaultSharedFunds   ||
                           panel === dashboardTab.createNewWallet      ||
                           panel === dashboardTab.recoveryWallet       ||
                           panel === dashboardTab.doneWallet           ||
                           panel === dashboardTab.lastActionsWallet    ||
                           panel === dashboardTab.newPaymentMain       ||
                           panel === dashboardTab.newPaymentAddToQueue ||
                           panel === dashboardTab.newPaymentDone)
                        {
                            listViewSharedFunds.currentIndex = -1
                        }
                    }
                }
            }

            Component {
                id: delegateNetwork

                Rectangle {
                    height: 30 * guiApp.scaleFactor
                    width: parent.width
                    color: currTheme.mainBackground

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor
                        verticalAlignment: Qt.AlignVCenter
                        horizontalAlignment: Qt.AlignLeft
                        color: currTheme.white
                        text: section
                        font: mainFont.dapFont.medium12
                    }
                }
            }

            Component {
                id: delegateSharedFund

                Rectangle {
                    id: screenItem
                    width: listViewSharedFunds.width
                    height: 84 * guiApp.scaleFactor
                    color: mouseArea.containsMouse || listViewSharedFunds.currentIndex === index || addrArea.containsMouse || addrImgArea.containsMouse || tagItm.hovered || balance.hovered || verificators.hovered || signs.hovered ? currTheme.thirdBackground : currTheme.secondaryBackground

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        // cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            screenItem.openActions()
                        }
                    }

                    function openActions()
                    {
                        forceActiveFocus()
                        listViewSharedFunds.currentIndex = index
                        sharedFundsController.setSelectedSharedFund(model.txHash, model.network);
                        if(dashboardTab.currentRightPanel !== dashboardTab.actionsSharedFunds)
                            navigator.openActionsSharedFunds();
                    }

                    ColumnLayout {
                        anchors.fill: parent

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 16 * guiApp.scaleFactor
                            height: 30 * guiApp.scaleFactor
                            spacing: 8 * guiApp.scaleFactor

                            DapBigText {
                                id: tagItm
                                Layout.fillWidth: true
                                Layout.minimumWidth: 80 * guiApp.scaleFactor
                                Layout.maximumWidth: Math.max(tagItm.textElement.implicitWidth, 110 * guiApp.scaleFactor)

                                height: 30 * guiApp.scaleFactor

                                tooltip.bottomRect.visible: false
                                horizontalAlign: Qt.AlignLeft
                                verticalAlign: Qt.AlignVCenter

                                textColor: currTheme.lime
                                fullText: qsTr("Tag: ") + (model.tag === "" ? "<tag is empty>" : model.tag)
                                textFont: mainFont.dapFont.medium12
                                onClickedItem: screenItem.openActions()
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                width: 1 * guiApp.scaleFactor
                                height: 15 * guiApp.scaleFactor
                                color: currTheme.disabledClickableObjects
                            }

                            Text {
                                text: qsTr("Hash: ") + model.txHash
                                Layout.alignment: Qt.AlignVCenter
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 80 * guiApp.scaleFactor
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignLeft
                                font: mainFont.dapFont.regular12
                                color: addrArea.containsMouse || addrImgArea.containsMouse ? currTheme.lime : currTheme.white
                                elide: Text.ElideMiddle

                                MouseArea {
                                    id: addrArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        showInfoNotification("Hash copied", "check_icon.png");
                                        clipboard.setText(model.txHash);
                                    }
                                }
                            }

                            Image {
                                id: networkAddressCopyButtonImage
                                Layout.alignment: Qt.AlignVCenter
                                width: 16 * guiApp.scaleFactor
                                height: 16 * guiApp.scaleFactor
                                mipmap: true
                                source: addrArea.containsMouse || addrImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg" : pathResources + pathTheme + "/icons/other/copy_small.svg"

                                MouseArea {
                                    id: addrImgArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        showInfoNotification("Hash copied", "check_icon.png");
                                        clipboard.setText(model.txHash);
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: 16 * guiApp.scaleFactor

                            // Balance column
                            ColumnLayout {
                                Layout.minimumWidth: 140 * guiApp.scaleFactor
                                Layout.maximumWidth: 140 * guiApp.scaleFactor
                                spacing: 0

                                Text {
                                    text: qsTr("Balance:")
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 18 * guiApp.scaleFactor
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignLeft
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.gray
                                }

                                DapBigText {
                                    id: balance
                                    fullText: (model.balance) + " " + (model.token)
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 36 * guiApp.scaleFactor
                                    width: 140 * guiApp.scaleFactor
                                    verticalAlign: Text.AlignVCenter
                                    horizontalAlign: Text.AlignLeft
                                    textFont: mainFont.dapFont.regular14
                                    textColor: currTheme.white
                                    onClickedItem: screenItem.openActions()
                                }
                            }

                            // Verificators column
                            ColumnLayout {
                                Layout.minimumWidth: 140 * guiApp.scaleFactor
                                Layout.maximumWidth: 140 * guiApp.scaleFactor
                                spacing: 0

                                Text {
                                    text: qsTr("Verificators:")
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 18 * guiApp.scaleFactor
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignLeft
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.gray
                                }

                                DapBigText {
                                    id: verificators
                                    fullText: model.verificators
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 36 * guiApp.scaleFactor
                                    width: 140 * guiApp.scaleFactor
                                    verticalAlign: Text.AlignVCenter
                                    horizontalAlign: Text.AlignLeft
                                    textFont: mainFont.dapFont.regular14
                                    textColor: currTheme.white
                                    onClickedItem: screenItem.openActions()
                                }
                            }

                            // Signature threshold column
                            ColumnLayout {
                                Layout.minimumWidth: 140 * guiApp.scaleFactor
                                Layout.maximumWidth: 140 * guiApp.scaleFactor
                                spacing: 0

                                Text {
                                    text: qsTr("Signature threshold:")
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 18 * guiApp.scaleFactor
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignLeft
                                    font: mainFont.dapFont.medium11
                                    color: currTheme.gray
                                }

                                DapBigText {
                                    id: signs
                                    fullText: model.signatureThreshold
                                    Layout.alignment: Qt.AlignVCenter
                                    height: 36 * guiApp.scaleFactor
                                    width: 140 * guiApp.scaleFactor
                                    verticalAlign: Text.AlignVCenter
                                    horizontalAlign: Text.AlignLeft
                                    textFont: mainFont.dapFont.regular14
                                    textColor: currTheme.white
                                    onClickedItem: screenItem.openActions()
                                }
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                        }
                    }

                    //separator
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }
            }
        }
    }
}
