import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import Qt.labs.settings 1.0
import QtQuick.Layouts 1.3
import qmlclipboard 1.0
import "qrc:/widgets"
import "../controls"
import "logic"

DapBottomScreen{
    property var model: selectedTX && selectedTX.count > 0 ? selectedTX.get(0) : null

    heightForm: 492 * guiApp.scaleFactor
    header.text: qsTr("Transaction details")

    LogicTxExplorer
    {
        id: logicExplorer
    }

    dataItem:
    ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0

        spacing: 20 * guiApp.scaleFactor

        TextDetailsTx {
            Layout.topMargin: 16 * guiApp.scaleFactor
            title.text: qsTr("Network")
            content.text: model ? model.network : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Hash")
            content.text: model ? model.tx_hash : ""
            content.elide: Text.ElideMiddle
            title.color: currTheme.gray
            copyButton.visible: true
            copyButton.popupText: qsTr("Hash copied")
        }
        TextDetailsTx {

            title.text: qsTr("State")
            title.color: currTheme.gray
            content.text: model ? logicExplorer.getTxStatusName(model.tx_status) : ""
            content.color: model ? logicExplorer.getTxStatusColor(model.tx_status) : currTheme.white
//            content.text: model.tx_status
//            content.color: model.tx_status === "DECLINED" ?
//                                   currTheme.textColorRed :
//                                   currTheme.textColorLightGreen
        }
        TextDetailsTx {
            title.text: qsTr("Value")
            content.text: model ? (model.value + " " + model.token) : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            visible: model
            title.text: qsTr("Network fee")
            content.text: model ? ((model.fee_net || "0.0") + " " + model.fee_token) : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            visible: model
            title.text: qsTr("Validator fee")
            content.text: model ? ((model.fee_validator || "0.0") + " " + model.fee_token) : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            visible: model && model.service_fee !== "0.0" && model.service_fee !== ""
            title.text: qsTr("Service fee")
            content.text: model ? ((model.service_fee || "0.0") + " " + (model.service_fee_token || model.fee_token)) : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            visible: model
            title.text: qsTr("Total fee")
            content.text: {
                if (!model) return ""
                var feeToken = model.fee_token
                var serviceFee = model.service_fee || "0.0"
                var serviceFeeToken = model.service_fee_token || feeToken
                if (serviceFee !== "0.0" && serviceFee !== "" && serviceFeeToken !== feeToken) {
                    return (model.fee || "0.0") + " " + feeToken + " + " + serviceFee + " " + serviceFeeToken
                }
                return (model.fee || "0.0") + " " + feeToken
            }
            title.color: currTheme.gray
        }

        TextDetailsTx {
            title.text: qsTr("From")
            content.text: model ? (model.status === "Sent" || model.status === "Queued" ? model.wallet_name : model.address) : ""
            content.elide: Text.ElideMiddle
            title.color: currTheme.gray
            copyButton.visible: content.text.length === 104 ? true : false
        }
        TextDetailsTx {
            title.text: qsTr("To")
            content.text: model ? (model.status === "Sent" || model.status === "Queued" ? model.address : model.wallet_name) : ""
            content.elide: Text.ElideMiddle
            title.color: currTheme.gray
            copyButton.visible: content.text.length === 104 ? true : false
        }
        TextDetailsTx {
            title.text: qsTr("Date")
            content.text: model ? model.date : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Time")
            content.text: model ? model.time : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Status")
            title.color: currTheme.gray
            content.text: model ?
                logicExplorer.getStatusName(model.tx_status, model.status) : ""
            content.color: model ?
                logicExplorer.getStatusColor(model.tx_status, model.status) : currTheme.white

        }
        TextDetailsTx {
            visible: model && model.atom !== ""
            title.text: qsTr("Atom")
            content.text: model ? model.atom : ""
            content.elide: Text.ElideMiddle
            title.color: currTheme.gray
            copyButton.visible: true
            copyButton.popupText: qsTr("Atom copied")
        }


        Item{Layout.fillHeight: true}
    }
}
