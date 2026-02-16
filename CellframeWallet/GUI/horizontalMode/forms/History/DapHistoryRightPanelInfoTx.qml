import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../controls"
import "qrc:/widgets"

DapRectangleLitAndShaded {
    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                id: itemButtonClose
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked:
                {
                    logicExplorer.selectTxIndex = -1
                    navigator.clear()
                }
            }

            Text
            {
                id: textHeader
                text: qsTr("Transaction details")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
//            Layout.topMargin: 12
            Layout.leftMargin: 16 * guiApp.scaleFactor
            clip: true

//            ScrollBar.vertical.policy: ScrollBar.AlwaysOn


            contentData:
            ColumnLayout
            {
                spacing: 20 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor

                TextDetailsTx {
                    title.text: qsTr("Network")
                    content.text: detailsModel.get(0).network
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("TX hash")
                    content.text: detailsModel.get(0).tx_hash
                    title.color: currTheme.gray
                    copyButton.visible: true
                    copyButton.popupText: qsTr("Hash copied")
                }
                TextDetailsTx {
                    title.text: qsTr("TX status")
                    content.text: detailsModel.get(0).tx_status
                    title.color: currTheme.gray

                    content.color: detailsModel.get(0).tx_status === "DECLINED" ?
                                           currTheme.red :
                                           currTheme.lightGreen
                }
                TextDetailsTx {
                    title.text: qsTr("Date")
                    content.text: detailsModel.get(0).date
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Time")
                    content.text: detailsModel.get(0).time
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Status")
                    content.text: detailsModel.get(0).status
                    title.color: currTheme.gray
                    content.color: detailsModel.get(0).status === "Sent"         ? currTheme.orange :
                                   detailsModel.get(0).status === "Pending"      ? currTheme.darkYellow :
                                   detailsModel.get(0).status === "Queued"       ? currTheme.textColorLightBlue :
                                   detailsModel.get(0).status === "Error"        ? currTheme.red :
                                   detailsModel.get(0).status === "Exchange"     ? currTheme.statusExchange :
                                   detailsModel.get(0).status === "Order create" ? currTheme.statusOrderCreate :
                                   detailsModel.get(0).status === "Order cancel" ? currTheme.statusOrderCancel :
                                   detailsModel.get(0).status === "Poll Create"  ? currTheme.yellowHistoryStatus :
                                   detailsModel.get(0).status === "Poll Vote"    ? currTheme.yellowHistoryStatus :
                                   detailsModel.get(0).status === "Received"     ? currTheme.lightGreen :
                                                                          currTheme.white
                }
                TextDetailsTx {
                    title.text: qsTr("From")
                    content.text: detailsModel.get(0).status === "Sent" || detailsModel.get(0).status === "Queued" ? detailsModel.get(0).wallet_name : detailsModel.get(0).address
                    title.color: currTheme.gray
                    copyButton.visible: content.text.length === 104 ? true : false
                }
                TextDetailsTx {
                    title.text: qsTr("To")
                    content.text: detailsModel.get(0).status === "Sent" || detailsModel.get(0).status === "Queued" ? detailsModel.get(0).address : detailsModel.get(0).wallet_name
                    title.color: currTheme.gray
                    copyButton.visible: content.text.length === 104 ? true : false
                }
                TextDetailsTx {
                    title.text: qsTr("Token")
                    content.text: detailsModel.get(0).token
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Value")
                    content.text: detailsModel.get(0).value + " " + detailsModel.get(0).token
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: detailsModel.get(0).m_direction === "from" ? qsTr("Deposited") : qsTr("Burning")
                    content.text:
                    {
                        var str = detailsModel.get(0).m_direction === "from" ? "+" : "-"
                        str += " " + detailsModel.get(0).m_value + " " + detailsModel.get(0).m_token
                        return str
                    }
                    title.color: currTheme.gray
                    visible: detailsModel.get(0).m_value !== "0.0" && detailsModel.get(0).m_value !== ""
                }
                TextDetailsTx {
                    title.text: qsTr("Validator fee")
                    content.text: (detailsModel.get(0).fee_validator || "0.0") + " " + detailsModel.get(0).fee_token
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Network fee")
                    content.text: (detailsModel.get(0).fee_net || "0.0") + " " + detailsModel.get(0).fee_token
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Service fee")
                    content.text: (detailsModel.get(0).service_fee || "0.0") + " " + (detailsModel.get(0).service_fee_token || detailsModel.get(0).fee_token)
                    title.color: currTheme.gray
                    visible: detailsModel.get(0).service_fee !== "0.0" && detailsModel.get(0).service_fee !== ""
                }
                TextDetailsTx {
                    title.text: qsTr("Total fee")
                    content.text: {
                        var validatorFee = detailsModel.get(0).fee_validator || "0.0"
                        var networkFee = detailsModel.get(0).fee_net || "0.0"
                        var serviceFee = detailsModel.get(0).service_fee || "0.0"
                        var feeToken = detailsModel.get(0).fee_token
                        var serviceFeeToken = detailsModel.get(0).service_fee_token || feeToken
                        
                        // If service fee exists and has different token
                        if (serviceFee !== "0.0" && serviceFee !== "" && serviceFeeToken !== feeToken) {
                            var mainFee = detailsModel.get(0).fee || "0.0"
                            return mainFee + " " + feeToken + " + " + serviceFee + " " + serviceFeeToken
                        }
                        return (detailsModel.get(0).fee || "0.0") + " " + feeToken
                    }
                    title.color: currTheme.gray
                }
                TextDetailsTx {
                    title.text: qsTr("Atom")
                    content.text: detailsModel.get(0).atom
                    title.color: currTheme.gray
                    copyButton.visible: true
                    copyButton.popupText: qsTr("Atom copied")
                    visible: detailsModel.get(0).atom !== ""
                }

                TextDetailsTx {
                    title.text: qsTr("Receive from exchange")
                    content.text:
                    {
                        var str = detailsModel.get(0).x_direction === "from" ? "+" : "-"
                        str += " " + detailsModel.get(0).x_value + " " + detailsModel.get(0).x_token
                        return str
                    }
                    title.color: currTheme.gray
                    visible: detailsModel.get(0).x_value !== ""
                }
                Item{
                    height: 10 * guiApp.scaleFactor
                }
            }
        }
    }
}



