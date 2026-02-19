import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"
import "../../controls"
import qmlclipboard 1.0

DapRectangleLitAndShaded {
    id: control

    property alias dapLastActionsView: lastActionsView

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard {
        id: clipboard
    }

    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor
            visible: txExplorerModule.dataIsLoad && modulesController.nodeIsConnected

            Text {
                verticalAlignment: Qt.AlignLeft
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                font: mainFont.dapFont.bold14
                color: currTheme.white
                text: qsTr("Last actions")
            }

            DapUpdateButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 8 * guiApp.scaleFactor
                autoStart: txExplorerModule.isUpdating
                onClickUpdate: {
                    txExplorerModule.updateHistory();
                    console.log("Update history");
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 16 * guiApp.scaleFactor
            visible: !txExplorerModule.dataIsLoad && modulesController.nodeIsConnected

            Item {
                Layout.fillHeight: true
            }

            DapLoadIndicator {
                Layout.alignment: Qt.AlignHCenter

                indicatorSize: 64 * guiApp.scaleFactor
                countElements: 8
                elementSize: 10 * guiApp.scaleFactor

                running: !txExplorerModule.dataIsLoad
            }

            Text {
                Layout.alignment: Qt.AlignHCenter

                font: mainFont.dapFont.medium16
                color: currTheme.white
                text: qsTr("Last Actions data loading...")
            }
            Item {
                Layout.fillHeight: true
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
            visible: txExplorerModule.dataIsLoad && modulesController.nodeIsConnected

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: delegateSection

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
                            color: text === "Sent" ? currTheme.orange : text === "Pending" ? currTheme.darkYellow : text === "Error" || text === "Declined" ? currTheme.red : text === "Received" ? currTheme.lightGreen : text === "Queued" ? currTheme.textColorLightBlue : text === "Exchange" ? currTheme.statusExchange : text === "Order create" ? currTheme.statusOrderCreate : text === "Order cancel" ? currTheme.statusOrderCancel : text === "Poll Create" ? currTheme.yellowHistoryStatus : text === "Poll Vote" ? currTheme.yellowHistoryStatus : text === "Vote" ? currTheme.crayola : text === "Unknown" ? currTheme.mainButtonColorNormal0 : currTheme.white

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
                                    if ((status === "Sent" || status === "Queued" || 
                                         status === "Order create" || status === "Order cancel" || 
                                         status === "Exchange") && address !== "Reward") {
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
                                        // Add service fee if exists
                                        if (service_fee !== "0.0" && service_fee !== "" && service_fee !== undefined) {
                                            var srvFeeToken = service_fee_token || fee_token;
                                            append({
                                                name: qsTr("Service fee: "),
                                                number: service_fee,
                                                token_name: srvFeeToken
                                            });
                                        }
                                        // Calculate total with different tokens
                                        var totalFeeText = fee;
                                        var totalFeeToken = fee_token;
                                        if (service_fee !== "0.0" && service_fee !== "" && service_fee !== undefined) {
                                            var srvToken = service_fee_token || fee_token;
                                            if (srvToken !== fee_token) {
                                                // Different tokens - show both
                                                totalFeeText = fee + " " + fee_token + " + " + service_fee;
                                                totalFeeToken = srvToken;
                                            }
                                        }
                                        append({
                                            name: qsTr("Total fee: "),
                                            number: totalFeeText,
                                            token_name: totalFeeToken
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

    Component.onCompleted: {
        modelHistory.setFilterString("");
        modelHistory.setCurrentStatus("All statuses");
        modelHistory.setCurrentPeriod(["All time", false]);
        modelHistory.setNetworkFilter("All");
        modelHistory.setLastActions(true);
        // Only request update if data is not already loaded
        if (!txExplorerModule.dataIsLoad)
        {
            txExplorerModule.updateHistory();
        }
    }

    function getStatusName(tx_status, status) {
        //        return "TEST"
        var st = "TST";

        if (tx_status !== "ACCEPTED")
            st = qsTr("Declined");
        if (status === "Sent")
            st = qsTr("Sent");
        if (status === "Error")
            st = qsTr("Error");
        if (status === "Declined")
            st = qsTr("Declined");
        if (status === "Received")
            st = qsTr("Received");

        console.log("getStatusName", tx_status, status, st);
        return st;
    }
}
