import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "../../../controls"
import "qrc:/widgets"

Rectangle {
    id: root
    color: currTheme.mainBackground

    // Initialize reactive filter for pending operations count
    Component.onCompleted: {
        if (sharedFundsSelectedItemModel.count > 0) {
            sharedFundsController.setWaitingOperationsTxFilter(sharedFundsSelectedItemModel.getVariantListItem(0).txHash);
            sharedFundsController.setWaitingOperationsShowOnlyUser(false);
        }
    }

    ScrollView {
        id: scrollView

        anchors.fill: parent

        // Auto-calculate height by content for proper scrolling
        contentHeight: column.implicitHeight

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        clip: true

        contentData: ColumnLayout {
            id: column
            width: Math.max(implicitWidth, scrollView.availableWidth)
            height: implicitHeight
            spacing: 16 * guiApp.scaleFactor

            DapRectangleLitAndShaded {
                Layout.fillWidth: true
                height: 380 * guiApp.scaleFactor

                color: currTheme.secondaryBackground
                radius: 12
                shadowColor: currTheme.shadowColor
                lightColor: currTheme.reflectionLight

                contentData: ColumnLayout {
                    anchors.fill: parent
                    spacing: 0 * guiApp.scaleFactor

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
                                // Clear selected shared fund data when closing the panel
                                sharedFundsController.clearSelectedSharedFund();
                                navigator.openDefaultSharedFundsPanel();
                            }
                        }

                        Text {
                            text: qsTr("Tag: ") + (sharedFundsSelectedItemModel.count > 0 ? (sharedFundsSelectedItemModel.getVariantListItem(0).tag === "" ? "<tag is empty>" : sharedFundsSelectedItemModel.getVariantListItem(0).tag) : "")
                            verticalAlignment: Qt.AlignLeft
                            anchors.left: itemButtonClose.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10 * guiApp.scaleFactor

                            font: mainFont.dapFont.bold14
                            color: currTheme.white
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        color: currTheme.mainBackground
                        height: 30 * guiApp.scaleFactor
                        Text {
                            // id: textFrameSenderWallet
                            color: currTheme.white
                            text: qsTr("Shared fund actions")
                            font: mainFont.dapFont.medium12
                            horizontalAlignment: Text.AlignLeft
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                        }
                    }

                    DapButton {
                        id: refillButton
                        textButton: qsTr("Refill")

                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        Layout.leftMargin: 36 * guiApp.scaleFactor
                        Layout.rightMargin: 36 * guiApp.scaleFactor
                        Layout.topMargin: 32 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        Layout.alignment: Qt.AlignHCenter
                        implicitHeight: 36 * guiApp.scaleFactor

                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14
                        enabled: modulesController.nodeIsConnected

                        onClicked: {
                            refillSharedFundsPopup.show();
                        }

                        DapCustomToolTip {
                            visible: refillButton.hovered
                            contentText: qsTr("Refill")
                            onVisibleChanged: updatePos()
                        }
                    }

                    DapButton {
                        id: withdrawalButton
                        textButton: qsTr("Request withdrawal")

                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        Layout.leftMargin: 36 * guiApp.scaleFactor
                        Layout.rightMargin: 36 * guiApp.scaleFactor
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        Layout.alignment: Qt.AlignHCenter
                        implicitHeight: 36 * guiApp.scaleFactor

                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14
                        enabled: modulesController.nodeIsConnected

                        onClicked: {
                            withdrawalSharedFundsPopup.show();
                        }

                        DapCustomToolTip {
                            visible: withdrawalButton.hovered
                            contentText: qsTr("Request withdrawal")
                            onVisibleChanged: updatePos()
                        }
                    }

                    DapButton {
                        id: pendingButton
                        textButton: qsTr("Pending withdrawals ") + "(" + sharedFundsController.pendingCountForSelected + ")"

                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        Layout.leftMargin: 36 * guiApp.scaleFactor
                        Layout.rightMargin: 36 * guiApp.scaleFactor
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        Layout.alignment: Qt.AlignHCenter
                        implicitHeight: 36 * guiApp.scaleFactor

                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14
                        enabled: modulesController.nodeIsConnected

                        onClicked: {
                            navigator.openPendingSharedFunds();
                        }

                        DapCustomToolTip {
                            visible: pendingButton.hovered
                            contentText: qsTr("Pending withdrawals")
                            onVisibleChanged: updatePos()
                        }
                    }

                    DapButton {
                        id: verificators
                        textButton: qsTr("Verificators ") + "(" + (sharedFundsSelectedItemModel.count > 0 ? sharedFundsSelectedItemModel.getVariantListItem(0).verificators : "0") + ")"

                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        Layout.leftMargin: 36 * guiApp.scaleFactor
                        Layout.rightMargin: 36 * guiApp.scaleFactor
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        Layout.alignment: Qt.AlignHCenter
                        implicitHeight: 36 * guiApp.scaleFactor

                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14
                        enabled: modulesController.nodeIsConnected

                        onClicked: {
                            navigator.openVerificatorsSharedFunds();
                        }

                        DapCustomToolTip {
                            visible: verificators.hovered
                            contentText: qsTr("Verificators")
                            onVisibleChanged: updatePos()
                        }
                    }

                    DapButton {
                        id: details
                        textButton: qsTr("Details")

                        Layout.preferredHeight: 36 * guiApp.scaleFactor
                        Layout.leftMargin: 36 * guiApp.scaleFactor
                        Layout.rightMargin: 36 * guiApp.scaleFactor
                        Layout.topMargin: 16 * guiApp.scaleFactor
                        Layout.bottomMargin: 32 * guiApp.scaleFactor
                        Layout.fillWidth: true

                        Layout.alignment: Qt.AlignHCenter
                        implicitHeight: 36 * guiApp.scaleFactor

                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14
                        enabled: modulesController.nodeIsConnected

                        onClicked: {
                            navigator.openDetailsSharedFunds();
                        }

                        DapCustomToolTip {
                            visible: details.hovered
                            contentText: qsTr("Details")
                            onVisibleChanged: updatePos()
                        }
                    }
                }
            }

            DapRectangleLitAndShaded {
                Layout.fillWidth: true
                implicitHeight: lastColumn.implicitHeight

                color: currTheme.secondaryBackground
                radius: 12
                shadowColor: currTheme.shadowColor
                lightColor: currTheme.reflectionLight
                visible: false //todo: need new model and new command for gettings shared funds history

                contentData: ColumnLayout {
                    id: lastColumn
                    width: parent.width
                    spacing: 0 * guiApp.scaleFactor
                    height: lastActionsView.implicitHeight + header.height

                    Item {
                        id: header
                        Layout.fillWidth: true
                        height: 42 * guiApp.scaleFactor

                        Text {
                            text: qsTr("Last actions")
                            verticalAlignment: Qt.AlignLeft
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 16 * guiApp.scaleFactor

                            font: mainFont.dapFont.bold14
                            color: currTheme.white
                        }
                    }

                    ListView {
                        id: lastActionsView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: modelHistory
                        ScrollBar.vertical: ScrollBar {
                            active: true
                        }

                        section.property: "date"
                        section.criteria: ViewSection.FullString
                        section.delegate: Rectangle {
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
                                text: dateWorker.getDateString(section)
                                font: mainFont.dapFont.medium12
                            }
                        }

                        delegate: Item {
                            width: lastActionsView.width

                            height: 67 * guiApp.scaleFactor

                            RowLayout {
                                anchors.fill: parent
                                anchors.rightMargin: 16 * guiApp.scaleFactor
                                anchors.leftMargin: 16 * guiApp.scaleFactor
                                spacing: 12 * guiApp.scaleFactor

                                Item {
                                    Layout.fillHeight: true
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
                                        text: tx_status === "ACCEPTED" || tx_status === "PROCESSING" ? status : "Declined"
                                        color: text === "Sent" ? currTheme.orange : text === "Pending" ? currTheme.darkYellow : text === "Error" || text === "Declined" ? currTheme.red : text === "Received" ? currTheme.lightGreen : text === "Queued" ? currTheme.textColorLightBlue : text === "Exchange" ? currTheme.coral : text === "Poll Create" ? currTheme.yellowHistoryStatus : text === "Poll Vote" ? currTheme.yellowHistoryStatus : text === "Vote" ? currTheme.crayola : text === "Unknown" ? currTheme.mainButtonColorNormal0 : currTheme.white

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
                                        text: time
                                        color: currTheme.white
                                        font: mainFont.dapFont.regular11
                                        anchors.left: timestamp.right
                                        anchors.top: timestamp.top
                                        anchors.leftMargin: 4 * guiApp.scaleFactor
                                    }

                                    DapBigText {
                                        id: x_text
                                        visible: x_value !== ""

                                        property string sign: x_direction === "to" ? "- " : "+ "
                                        width: 160 * guiApp.scaleFactor
                                        height: 20 * guiApp.scaleFactor
                                        horizontalAlign: Qt.AlignRight
                                        verticalAlign: Qt.AlignVCenter
                                        fullText: sign + x_value + " " + x_token
                                        textFont: mainFont.dapFont.regular13
                                        anchors.right: copyBtn.left
                                        anchors.top: val.bottom
                                        anchors.rightMargin: 3 * guiApp.scaleFactor
                                        anchors.topMargin: 2 * guiApp.scaleFactor
                                    }

                                    DapCopyButton {
                                        visible: x_text.visible
                                        popupText: qsTr("Value copied")
                                        anchors.right: parent.right
                                        anchors.top: val.bottom
                                        anchors.topMargin: 2 * guiApp.scaleFactor
                                        onCopyClicked: {
                                            clipboard.setText(x_value);
                                        }
                                    }

                                    DapBigText {
                                        id: val
                                        property string sign: direction === "to" ? "- " : "+ "
                                        width: 160 * guiApp.scaleFactor
                                        height: !x_text.visible ? 20 * guiApp.scaleFactor : 14 * guiApp.scaleFactor
                                        horizontalAlign: Qt.AlignRight
                                        verticalAlign: Qt.AlignVCenter
                                        fullText: sign + value + " " + token
                                        textFont: mainFont.dapFont.regular13
                                        anchors.right: copyBtn.left
                                        anchors.top: parent.top
                                        anchors.rightMargin: 3 * guiApp.scaleFactor
                                        anchors.topMargin: !x_text.visible ? 13 * guiApp.scaleFactor : 6 * guiApp.scaleFactor
                                    }

                                    DapCopyButton {
                                        id: copyBtn
                                        popupText: qsTr("Value copied")
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.topMargin: !x_text.visible ? 13 * guiApp.scaleFactor : 5 * guiApp.scaleFactor
                                        onCopyClicked: {
                                            clipboard.setText(value);
                                        }
                                    }

                                    DapTextWithList {
                                        ListModel {
                                            id: model_tooltip
                                            Component.onCompleted: {
                                                if ((status === "Sent" || status === "Queued") && address !== "Reward") {
                                                    append({
                                                        name: qsTr("Network fee: "),
                                                        number: fee_net,
                                                        token_name: fee_token
                                                    });
                                                    append({
                                                        name: qsTr("Validator fee: "),
                                                        number: fee_validator,
                                                        token_name: fee_token
                                                    });
                                                    append({
                                                        name: qsTr("Total fee: "),
                                                        number: fee,
                                                        token_name: fee_token
                                                    });
                                                }
                                                if (m_value !== "0.0" && m_value !== "") {
                                                    var str = m_direction === "from" ? "+" : "-";
                                                    str += " " + m_value;
                                                    append({
                                                        name: m_direction === "from" ? qsTr("Deposited: ") : qsTr("Burning: "),
                                                        number: str,
                                                        token_name: m_token
                                                    });
                                                }
                                            }
                                        }

                                        alwaysHoverShow: model_tooltip.count > 0
                                        showToolTip: model_tooltip.count > 0
                                        height: 15 * guiApp.scaleFactor
                                        textColor: model_tooltip.count > 0 ? currTheme.lime : currTheme.gray
                                        textHoverColor: model_tooltip.count > 0 ? currTheme.orange : currTheme.gray
                                        horizontalAlign: Qt.AlignRight
                                        verticalAlign: Qt.AlignVCenter
                                        fullText: qsTr("Details")
                                        textAndMenuFont: mainFont.dapFont.regular12
                                        listView.model: model_tooltip
                                        width: 40 * guiApp.scaleFactor
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.topMargin: 42 * guiApp.scaleFactor
                                    }
                                }

                                DapToolTipInfo {
                                    id: explorerIcon
                                    property string normalIcon: statusText.text === "Queued" ? pathResources + pathTheme + "/icons/other/delete_button.svg" : pathResources + pathTheme + "/icons/other/browser.svg"

                                    property string hoverIcon: statusText.text === "Queued" ? pathResources + pathTheme + "/icons/other/delete_button_hover.svg" : pathResources + pathTheme + "/icons/other/browser_hover.svg"

                                    property string disabledIcon: pathResources + pathTheme + "/icons/other/browser_disabled.svg"
                                    Layout.preferredHeight: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                                    Layout.preferredWidth: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                                    contentText: statusText.text === "Queued" ? qsTr("Remove") : qsTr("Explorer")

                                    toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                                    toolTip.x: -toolTip.width / 2 + 8 * guiApp.scaleFactor
                                    scaleFactor: guiApp.scaleFactor

                                    enabled: statusText.text === "Queued" ? true : tx_status === "DECLINED" || tx_status === "PROCESSING" ? false : network !== "private" ? true : false

                                    indicatorSrcNormal: statusText.text === "Queued" ? normalIcon : tx_status === "DECLINED" || tx_status === "PROCESSING" ? disabledIcon : network !== "private" ? normalIcon : disabledIcon

                                    indicatorSrcHover: statusText.text === "Queued" ? hoverIcon : tx_status === "DECLINED" || tx_status === "PROCESSING" ? disabledIcon : network !== "private" ? hoverIcon : disabledIcon

                                    onClicked: {
                                        if (statusText.text === "Queued") {
                                            var transaction = {
                                                "network": network,
                                                "wallet_address": wallet_addr,
                                                "queueHash": queue_hash
                                            };

                                            txExplorerModule.tryRemoveTransactions(transaction);
                                        } else {
                                            Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + tx_hash + "?net=" + network);
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1 * guiApp.scaleFactor
                                color: currTheme.mainBackground
                                anchors.bottom: parent.bottom
                            }
                        }
                    }
                }
            }
        }
    }
}
