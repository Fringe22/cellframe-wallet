import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "parts"
import "qrc:/widgets"

Item
{
    property var layoutCoeff:
        ( new Map
         ([
            ["Price", 80],
            ["Available", 80],
            ["Limit", 80],
            ["Button", 50]
          ])
        )

    Component.onCompleted:
    {
        print("AllOrders currentSide", myOrdersTab.currentSide)
        dexModule.startTxListTimer()
        dexModule.startOrdersHistoryTimer()
    }

    Component.onDestruction:
    {
        dexModule.stopTxListTimer()
        dexModule.stopOrdersHistoryTimer()
    }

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
            anchors.left: parent.left
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.topMargin: 10 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10 * guiApp.scaleFactor

            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Orders")
            font:  mainFont.dapFont.bold14
            color: currTheme.white
        }

        DapRefreshButton
        {
            anchors.right: parent.right
            anchors.rightMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            lastUpdateTime: dexModule.ordersLastUpdateTime
            onRefreshClicked: dexModule.manualRefreshOrders()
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

        highlight:
            Rectangle
            {
                color: currTheme.inputActive
                opacity: 0.12
            }
        highlightMoveDuration: 0

        headerPositioning:
            ListView.OverlayHeader
        header:
            Rectangle
            {
                width: list.width
                height: 30 * guiApp.scaleFactor
                color: currTheme.mainBackground
                z: 10

                RowLayout{
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    spacing: 10 * guiApp.scaleFactor

    //                Rectangle {
    //                    Layout.preferredWidth: layoutCoeff.get("Price")
    //                    Layout.fillWidth: true
    //                    height: 10
    //                    color: "blue"
    //                }
                HeaderLabel{
                    Layout.preferredWidth: 120 * guiApp.scaleFactor
                    label.text: qsTr("Date")
                }
                HeaderLabel{
                    Layout.preferredWidth: 90 * guiApp.scaleFactor
                    label.text: qsTr("Pair")
                }
//                HeaderLabel{
//                    Layout.preferredWidth: 80
//                    label.text: qsTr("Network")
//                }
//                HeaderLabel{
//                    Layout.preferredWidth: 61
//                    label.text: qsTr("Side")
//                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Amount") + " (" + (!ordersModel.isSellFilter ? dexModule.token2 : dexModule.token1)  + ")"
                }
                HeaderLabel{
                    Layout.preferredWidth: 150 * guiApp.scaleFactor
                    label.text: qsTr("Price")
                }
//                HeaderLabel{
//                    Layout.preferredWidth: 49
//                    label.text: qsTr("Filled")
//                }


                    // HeaderLabel{
                    //     Layout.preferredWidth: layoutCoeff.get("Price")
                    //     label.text: qsTr("Price")
                    // }

                    // HeaderLabel{
                    //     Layout.preferredWidth: layoutCoeff.get("Available")
                    //     label.text: qsTr("Available")
                    // }
                    // HeaderLabel{
                    //     Layout.preferredWidth: layoutCoeff.get("Limit")
                    //     label.text: qsTr("Limit")
                    // }
    //                Rectangle {
    //                    Layout.preferredWidth: layoutCoeff.get("Button")
    //                    Layout.fillWidth: true
    //                    height: 10
    //                    color: "red"
    //                }
                    Item {
                        Layout.preferredWidth: 100 * guiApp.scaleFactor
                        //Layout.preferredWidth: layoutCoeff.get("Button")
                        Layout.fillWidth: true
                        height: 10 * guiApp.scaleFactor
                    }
                }
            }
        delegate: allOrdersDelegate

        Component.onCompleted:
            currentIndex = -1
    }

    Component
    {
        id: allOrdersDelegate

        Item
        {
            id: delegate
            visible: true//side === myOrdersTab.currentSide
            width: list.width
            height: visible ? 50 * guiApp.scaleFactor : 0

            Component.onCompleted:
            {
//                print("allOrdersDelegate",
//                      side, price, available, limit, tokenSell, tokenBuy)
            }

/*            MouseArea
            {
                anchors.fill: parent
                hoverEnabled: true

                onClicked: {
                    list.currentIndex = index
                    frameDelegate.color = "transparent"
                    print("MouseArea", list.model.get(index).price)
                    logic.openBuySellDialog(list.model.get(index))
                }
                onEntered:
                    if(list.currentIndex !== index)
                        frameDelegate.color = currTheme.placeHolderTextColor
                onExited:
                        frameDelegate.color = "transparent"

            }*/

            RowLayout
            {
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.fill: parent
                spacing: 10 * guiApp.scaleFactor
                HeaderLabel{
                    Layout.minimumWidth: 120 * guiApp.scaleFactor
                    label.text: date
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.minimumWidth: 90 * guiApp.scaleFactor
                    label.text: pair
                    label.font: mainFont.dapFont.regular13
                }
//                HeaderLabel{
//                    Layout.minimumWidth: 80
//                    label.text: network
//                    label.font: mainFont.dapFont.regular13
//                }
//                HeaderLabel{
//                    Layout.minimumWidth: 61
//                    label.text: side
//                    label.font: mainFont.dapFont.regular13
//                    label.color: side === "Sell" ? currTheme.red : currTheme.green
//                }
                HeaderBigLabel{
                    Layout.minimumWidth: 150 * guiApp.scaleFactor
                    label.fullText: amount
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.minimumWidth: 150 * guiApp.scaleFactor
                    label.fullText: price
                    label.textFont: mainFont.dapFont.regular13
                }
//                HeaderLabel{
//                    Layout.minimumWidth: 49
//                    label.text: filled
//                    label.font: mainFont.dapFont.regular13
//                }

//                 DapBigNumberText
//                 {
//                     Layout.fillHeight: true
//                     Layout.fillWidth: true
//                     Layout.preferredWidth: layoutCoeff.get("Price")
//                     textFont: mainFont.dapFont.regular13
//                     outSymbols: 15
// //                    test: available
//                     fullNumber: price
//                     tokenName: side === "Buy" ?
//                                     tokenSell : tokenBuy
//                     copyButtonVisible: true
//                 }

//                 DapBigNumberText
//                 {
//                     Layout.fillHeight: true
//                     Layout.fillWidth: true
//                     Layout.preferredWidth: layoutCoeff.get("Available")
//                     textFont: mainFont.dapFont.regular13
//                     outSymbols: 15
//                     fullNumber: price
//                     tokenName: side === "Buy" ?
//                                     tokenSell : tokenBuy
//                     copyButtonVisible: true
//                 }

//                 DapBigNumberText
//                 {
//                     Layout.fillHeight: true
//                     Layout.fillWidth: true
//                     Layout.preferredWidth: layoutCoeff.get("Limit")
//                     textFont: mainFont.dapFont.regular13
//                     outSymbols: 15
//                     fullNumber: price
//                     tokenName: side === "Buy" ?
//                                     tokenSell : tokenBuy
//                     copyButtonVisible: true
//                 }

/*                HeaderLabel{
                    Layout.preferredWidth: layoutCoeff.get("Available")
                    label.text: available + " " +
                                (side == "buy" ?
                                     tokenSell : tokenBuy)
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: layoutCoeff.get("Limit")
                    label.text: limit + " " +
                                (side == "buy" ?
                                     tokenSell : tokenBuy)
                    label.font: mainFont.dapFont.regular13
                }*/

                Item
                {
                    // Layout.preferredWidth: layoutCoeff.get("Button")
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 100 * guiApp.scaleFactor
                    height: 20 * guiApp.scaleFactor
//                    color: "green"

                    DapButton
                    {
                        id: buysellButton
                        anchors.centerIn: parent
                        implicitWidth: 100 * guiApp.scaleFactor
                        implicitHeight: 25 * guiApp.scaleFactor
                        //TODO: need update colors
                        defaultColorNormal0:
                            side !== "Buy" ?
                                currTheme.textColorGreen :
                                currTheme.textColorRed
                        defaultColorNormal1:
                            side !== "Buy" ?
                                currTheme.textColorGreen :
                                currTheme.textColorRed
                        defaultColorHovered0:
                            side !== "Buy" ?
                                currTheme.textColorGreenHovered :
                                currTheme.textColorRedHovered
                        defaultColorHovered1:
                            side !== "Buy" ?
                                currTheme.textColorGreenHovered :
                                currTheme.textColorRedHovered
                        textButton:
                            side !== "Buy" ?
                                qsTr("Buy ") + dexModule.token1 :
                                qsTr("Sell ") + dexModule.token1 
                        horizontalAligmentText: Text.AlignHCenter
                        indentTextRight: 0
                        fontButton: mainFont.dapFont.medium14

                        onClicked:
                        {
                            frameDelegate.color = "transparent"
                            print("DapButton", model.price)
                            logic.openBuySellDialog(model)
                        }
                    }
                }

/*                HeaderLabel{
                    Layout.preferredWidth: layoutCoeff.get("Button")
//                    label.text: limit
                    label.font: mainFont.dapFont.regular13
                }*/
/*                HeaderLabel{
                    id: cancel
                    Layout.preferredWidth: layoutCoeff.get("Button")
                    Layout.maximumWidth: 69
//                    Layout.minimumWidth: 69
                    label.text: qsTr("Cancel")
                    label.font: mainFont.dapFont.regular13
                    label.color: mouseArea.containsMouse ?
                                     currTheme.textColorRed :
                                     currTheme.hilightColorComboBox
                    MouseArea{
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            logicStock.cancelationOrder(index)
                            logic.initOrdersModels()
                        }
                    }
                }*/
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

        function onClosedDetailsSignal()
        {
            list.currentIndex = -1
        }
    }

}
