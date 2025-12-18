import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../../controls"
import "../"

DapBottomScreen{

    heightForm: 572 * guiApp.scaleFactor
    header.text: qsTr("Pending Withdrawals")
    backButton.visible: true

    property string currentWalletPkey: walletModule.getCurrentPkeyWallet()
    property string sharedFundToken: sharedFundsSelectedItemModel.getVariantListItem(0).token

    Component.onCompleted: {
        sharedFundsController.setWaitingOperationsUserFilter(currentWalletPkey);
        sharedFundsController.setWaitingOperationsTxFilter(sharedFundsSelectedItemModel.getVariantListItem(0).txHash);
        sharedFundsController.setWaitingOperationsShowOnlyUser(true);
        sharedFundsController.loadWaitingOperationDetailsForUser(currentWalletPkey);
    }


    dataItem:
    ListView {
        id: pendingView
        anchors.fill: parent
        clip: true
        model: sharedFundsOperationsProxyModel
        ScrollBar.vertical: ScrollBar {
            active: true
        }

        // section.property: "date"
        // section.criteria: ViewSection.FullString
        // section.delegate: Rectangle {}

        delegate: Item {
            id: delegateItem
            width: pendingView.width
            height: 144 * guiApp.scaleFactor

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
                            font: mainFont.dapFont.semiBold11
                            elide: Text.ElideRight
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 7 * guiApp.scaleFactor
                        }

                        Text {
                            id: statusText
                            text: "Outcome"
                            color: currTheme.lime

                            font: mainFont.dapFont.semiBold12
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 24 * guiApp.scaleFactor
                        }

                        Text {
                            id: timestamp
                            text: qsTr("Timestamp:")
                            color: currTheme.gray
                            font: mainFont.dapFont.semiBold10
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 42 * guiApp.scaleFactor
                        }

                        Text {
                            text: createdTime
                            color: currTheme.white
                            font: mainFont.dapFont.semiBold10
                            anchors.left: timestamp.right
                            anchors.top: timestamp.top
                            anchors.leftMargin: 4 * guiApp.scaleFactor
                        }

                        Text {
                            id: verificators
                            text: qsTr("Verificators:")
                            color: currTheme.gray
                            font: mainFont.dapFont.semiBold10
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 60 * guiApp.scaleFactor
                        }

                        Text {
                            text: currentSignatures + "/" + requiredSignatures
                            color: currTheme.white
                            font: mainFont.dapFont.semiBold10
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
                            textFont: mainFont.dapFont.semiBold12
                            anchors.right: copyBtn.left
                            anchors.top: parent.top
                            anchors.rightMargin: 3 * guiApp.scaleFactor
                            anchors.topMargin: 13 * guiApp.scaleFactor
                        }

                        CopyButton {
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
                            textFont: mainFont.dapFont.semiBold12
                            anchors.right: copyHash.left
                            anchors.top: val.bottom
                            anchors.rightMargin: 3 * guiApp.scaleFactor
                            anchors.topMargin: 13 * guiApp.scaleFactor
                        }

                        CopyButton {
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
                    implicitHeight: 36 * guiApp.scaleFactor
                    radius: 4 * guiApp.scaleFactor

                    colorButtonTextNormal: currTheme.primaryBlack
                    colorButtonTextHover: currTheme.primaryBlack
                    textButton: qsTr("Sign")
                    fontButton: mainFont.dapFont.semiBold14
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
                            mainWindow.showInfoNotification("Sign error", "no_icon.png");

                        if (result.idQueue) {
                            mainWindow.showInfoNotification("Queued", "Verified.svg");
                        } else {
                            if (result.success) {
                                mainWindow.showInfoNotification("Signed", "Verified.svg");
                                sharedFundsController.refreshWaitingOperationDetails(operationHash);
                            } else
                                mainWindow.showInfoNotification("Sign error", "no_icon.png");
                        }
                        dapBottomPopup.hide()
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
                    font: mainFont.dapFont.semiBold12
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
