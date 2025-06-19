import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "parts"
import "qrc:/widgets"

Item
{
    anchors.fill: parent

    // Header
    Item
    {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 42 * guiApp.scaleFactor
        Text
        {
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.topMargin: 10 * guiApp.scaleFactor
            anchors.bottomMargin: 10 * guiApp.scaleFactor

            verticalAlignment: Qt.AlignVCenter
            text: qsTr("My orders")
            font:  mainFont.dapFont.bold14
            color: currTheme.white
        }
    }

    ListView
    {
        id: list
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        clip: true
        model: ordersModel

        highlight: Rectangle{color: currTheme.inputActive; opacity: 0.12}
        highlightMoveDuration: 0

        headerPositioning: ListView.OverlayHeader
        header: Rectangle{
            
            width:list.width
            height: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground
            z:10

            RowLayout{
                id: headerComponent
                visible: !dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                // HeaderLabel{
                //     id: lblData
                //     Layout.preferredWidth: 135
                //     label.text: qsTr("Date")
                //     label.anchors.leftMargin: 16
                // }
                HeaderLabel{
                    id: lblPair
                    Layout.preferredWidth: 102 * guiApp.scaleFactor
                    label.text: qsTr("Pair")
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
//                HeaderLabel{
//                    Layout.preferredWidth: 96
//                    label.text: qsTr("Network")
//                }
                HeaderLabel{
                    id: lblSide
                    Layout.preferredWidth: 61 * guiApp.scaleFactor
                    label.text: qsTr("Side")
                }
                HeaderLabel{
                    id: lblAmount
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }
                HeaderLabel{
                    id: lblPrice
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Price")
                }
                HeaderLabel{
                    id: lblFilled
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: qsTr("Filled")
                }
                HeaderLabel{
                    Layout.preferredWidth: 69 * guiApp.scaleFactor
                    //label.text: qsTr("Cancel")
                }
            }

            RowLayout{
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                HeaderLabel{
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: qsTr("You pay")
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
                HeaderLabel{
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: qsTr("Your receive")
                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount")
                }                
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Order rate")
                }
                HeaderLabel{
                    Layout.preferredWidth: 135 * guiApp.scaleFactor
                    label.text: qsTr("Created")
                }
                HeaderLabel{
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: qsTr("Filled")
                }
                HeaderLabel{
                    Layout.preferredWidth: 69 * guiApp.scaleFactor
                    //label.text: qsTr("Cancel")
                }
            }

        }
        delegate: openOrdersdelegate
        Component.onCompleted: currentIndex = -1
    }

    Component{
        id: openOrdersdelegate
        Item{
            id: delegate
            width: list.width
            height: 50 * guiApp.scaleFactor

            MouseArea{
                anchors.fill: parent
                hoverEnabled: true

                onClicked: {
                    list.currentIndex = index
                    frameDelegate.color = "transparent";
                    logic.openOrdersDetails("open", model)
                }
                onEntered:
                    if(list.currentIndex !== index)
                        frameDelegate.color = currTheme.inputActive;
                onExited:
                        frameDelegate.color = "transparent";

            }
            RowLayout
            {
                visible: !dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                // HeaderLabel{
                //     Layout.preferredWidth: 135
                //     label.text: date
                //     label.anchors.leftMargin: 16
                //     label.font: mainFont.dapFont.regular13
                // }
                HeaderLabel{
                    Layout.preferredWidth: 102 * guiApp.scaleFactor
                    label.text: pair
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
//                HeaderLabel{
//                    Layout.minimumWidth: 96
//                    label.text: network
//                    label.font: mainFont.dapFont.regular13
//                }
                HeaderLabel{
                    Layout.preferredWidth: 61 * guiApp.scaleFactor
                    label.text: side
                    label.font: mainFont.dapFont.regular13
                    label.color: side === "Sell" ? currTheme.red : currTheme.green
                }
                HeaderBigLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: amount
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: price
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    id: cancel
                    Layout.preferredWidth: 69 * guiApp.scaleFactor
                    label.text: qsTr("Cancel")
                    label.font: mainFont.dapFont.regular13
                    label.color: mouseArea.containsMouse ?
                                     currTheme.red :
                                     currTheme.lime
                    MouseArea{
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            removeOrder(model)

                            logic.initOrdersModels()
                        }
                    }
                }
            }

            RowLayout
            {
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0

                HeaderLabel{
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: tokenSellOrigin
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: 16 * guiApp.scaleFactor
                }
                HeaderLabel{
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    label.text: tokenBuyOrigin
                    label.font: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: amount
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.fullText: price
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: 135 * guiApp.scaleFactor
                    label.text: date
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: 49 * guiApp.scaleFactor
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: 69 * guiApp.scaleFactor
                    label.text: qsTr("Cancel")
                    label.font: mainFont.dapFont.regular13
                    label.color: mouseArea.containsMouse ?
                                     currTheme.red :
                                     currTheme.lime
                    MouseArea{
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            removeOrder(model)

                            logic.initOrdersModels()
                        }
                    }
                }
            }
            Rectangle{
                id:frameDelegate
                anchors.fill: parent
                color: "transparent"
                opacity: 0.12
            }

            Rectangle{
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                height: 1 * guiApp.scaleFactor
                color: currTheme.input
            }
        }
    }

    Connections{
        target: myOrdersTab
        function onClosedDetailsSignal(){
            list.currentIndex = -1
        }
    }

    function removeOrder(model)
    {
        var hash = model.hash
        var network = model.network
        var side = model.side
        var amount = model.amount

        var feeStruct = walletModule.getFee(network);

        var isBuy = side !== "Buy"

        var resultTokenName = !isBuy ? dexModule.token1 : dexModule.token2
        console.log("An order with a hash is deleted " + hash + " in the " + network + " network")
        dexModule.requestOrderDelete(network, hash, feeStruct.validator_fee, resultTokenName, amount)
    }
}
