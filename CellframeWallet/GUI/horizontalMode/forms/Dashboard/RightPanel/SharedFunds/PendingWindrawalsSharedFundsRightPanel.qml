import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"

import qmlclipboard 1.0

DapRectangleLitAndShaded {

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    // Current user public key hash for filtering
    property string currentUserPublicKeyHash: ""
    property string sharedFundToken: sharedFundsSelectedItemModel.getVariantListItem(0).token

    Component.onCompleted: {
        currentUserPublicKeyHash = walletModule.getCurrentPkeyWallet()
        sharedFundsController.setWaitingOperationsUserFilter(currentUserPublicKeyHash);
        sharedFundsController.setWaitingOperationsTxFilter(sharedFundsSelectedItemModel.getVariantListItem(0).txHash);
        sharedFundsController.setWaitingOperationsShowOnlyUser(true);
        sharedFundsController.loadWaitingOperationDetailsForUser(currentUserPublicKeyHash);
    }

    QMLClipboard {
        id: clipboard
    }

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

                onClicked: {
                    navigator.openActionsSharedFunds();
                }
            }

            Text {
                text: qsTr("Pending withdrawals")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ListView {
            id: pendingView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: sharedFundsOperationsProxyModel
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: Rectangle {}

            delegate: Item {
                id: delegateItem
                width: pendingView.width
                height: 132 * guiApp.scaleFactor

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.topMargin: 8 * guiApp.scaleFactor
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12 * guiApp.scaleFactor

                        Item {
                            height: 66 * guiApp.scaleFactor
                            Layout.fillWidth: true

                            Text {
                                text: network
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                elide: Text.ElideRight
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 7 * guiApp.scaleFactor
                            }

                            Text {
                                id: statusText
                                text: "Outcome"
                                color: currTheme.lime

                                font: mainFont.dapFont.regular12
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 24 * guiApp.scaleFactor
                            }

                            Text {
                                id: timestamp
                                text: qsTr("Timestamp:")
                                color: currTheme.gray
                                font: mainFont.dapFont.regular11
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 42 * guiApp.scaleFactor
                            }

                            Text {
                                text: createdTime
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                anchors.left: timestamp.right
                                anchors.top: timestamp.top
                                anchors.leftMargin: 4 * guiApp.scaleFactor
                            }

                            Text {
                                id: verificators
                                text: qsTr("Verificators:")
                                color: currTheme.gray
                                font: mainFont.dapFont.regular11
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: 60 * guiApp.scaleFactor
                            }

                            Text {
                                text: currentSignatures + "/" + requiredSignatures
                                color: currTheme.white
                                font: mainFont.dapFont.regular11
                                anchors.left: verificators.right
                                anchors.top: verificators.top
                                anchors.leftMargin: 4 * guiApp.scaleFactor
                            }

                            DapBigText {
                                id: val
                                property var opData: model.operationData || operationData
                                property string amountTotal: opData && opData["amount_total"] ? opData["amount_total"] : (opData && opData.amount_total ? opData.amount_total : "")
                                visible: opData && amountTotal !== "" && amountTotal !== "0.00"
                                width: 160 * guiApp.scaleFactor
                                height: 20 * guiApp.scaleFactor
                                tooltip.bottomRect.visible: false
                                horizontalAlign: Qt.AlignRight
                                verticalAlign: Qt.AlignVCenter
                                fullText: amountTotal !== "" ? "- " + amountTotal + " " + sharedFundToken : ""
                                textFont: mainFont.dapFont.regular13
                                anchors.right: copyBtn.left
                                anchors.top: parent.top
                                anchors.rightMargin: 3 * guiApp.scaleFactor
                                anchors.topMargin: 13 * guiApp.scaleFactor
                            }

                            DapCopyButton {
                                id: copyBtn
                                property var opData: model.operationData || operationData
                                property string amountTotal: opData && opData["amount_total"] ? opData["amount_total"] : (opData && opData.amount_total ? opData.amount_total : "")
                                visible: val.visible
                                popupText: qsTr("Value copied")
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.topMargin: 13 * guiApp.scaleFactor
                                onCopyClicked: {
                                    clipboard.setText(amountTotal !== "" ? amountTotal : "0.00");
                                }
                            }

                            DapBigText {
                                id: hashText
                                width: 160 * guiApp.scaleFactor
                                height: 20 * guiApp.scaleFactor
                                tooltip.bottomRect.visible: false
                                horizontalAlign: Qt.AlignRight
                                verticalAlign: Qt.AlignVCenter
                                fullText: operationHash
                                textFont: mainFont.dapFont.regular13
                                anchors.right: copyHash.left
                                anchors.top: val.bottom
                                anchors.rightMargin: 3 * guiApp.scaleFactor
                                anchors.topMargin: 13 * guiApp.scaleFactor
                            }

                            DapCopyButton {
                                id: copyHash
                                popupText: qsTr("Hash copied")
                                anchors.right: parent.right
                                anchors.top: val.bottom
                                anchors.topMargin: 13 * guiApp.scaleFactor
                                onCopyClicked: {
                                    clipboard.setText(operationHash);
                                }
                            }
                        }
                    }

                    DapButton {
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillWidth: true
                        visible: userNotVoted
                        implicitHeight: 26 * guiApp.scaleFactor

                        textButton: qsTr("Sign")
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter
                        onClicked: {
                            // Sign the operation
                            var currentWallet = walletModelList.get(walletModule.currentWalletIndex);

                            sharedFundsController.sharedSign({
                                network: network,
                                transaction_hash: operationHash,
                                wallet_name: currentWallet ? currentWallet.walletName : ""
                            });
                        }
                    }

                    // Refresh only this item after a successful sign
                    Connections {
                        target: sharedFundsController
                        function onSigSharedSign (result) {
                            if (!result)
                                showInfoNotification("Sign error", "no_icon.png");

                            if (result.idQueue) {
                                showInfoNotification("Queued", "check_icon.png");
                            } else {
                                if (result.success) {
                                    showInfoNotification("Signed", "check_icon.png");
                                    sharedFundsController.refreshWaitingOperationDetails(operationHash);
                                } else
                                    showInfoNotification("Sign error", "no_icon.png");
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor

                        visible: !userNotVoted
                        text: qsTr("You have already signed")
                        color: currTheme.lime
                        font: mainFont.dapFont.regular11
                        horizontalAlignment: Qt.AlignHCenter
                        verticalAlignment: Qt.AlignVCenter
                        height: 26 * guiApp.scaleFactor
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }
            }
        }
    }
}
