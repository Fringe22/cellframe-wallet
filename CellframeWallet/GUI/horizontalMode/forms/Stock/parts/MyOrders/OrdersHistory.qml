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
        height: guiApp.scale(42)
        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.topMargin: guiApp.scale(10)
            anchors.bottomMargin: guiApp.scale(10)

            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Order history")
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
        header: Rectangle
        {
            width:parent.width
            height: guiApp.scale(30)
            color: currTheme.mainBackground
            z:10

            RowLayout
            {
                visible: !dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                // HeaderLabel{
                //     Layout.preferredWidth: 135
                //     label.text: qsTr("Date")
                //     label.anchors.leftMargin: 16
                // }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(102)
                    label.text: qsTr("Pair")
                    label.anchors.leftMargin: guiApp.scale(16)
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(96)
                    label.text: qsTr("network")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(61)
                    label.text: qsTr("Side")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: qsTr("Amount")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: qsTr("Price")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(49)
                    label.text: qsTr("Filled")
                }
            }

            RowLayout{
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(80)
                    label.text: qsTr("You pay")
                    label.anchors.leftMargin: guiApp.scale(16)
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(80)
                    label.text: qsTr("Your receive")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: qsTr("Amount")
                }                
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: qsTr("Order rate")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(135)
                    label.text: qsTr("Created")
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(49)
                    label.text: qsTr("Filled")
                }
            }
        }
        delegate: openOrdersdelegate
        Component.onCompleted: currentIndex = -1
    }

    Component{
        id: openOrdersdelegate
        Item
        {
            id: delegate
            anchors.left: parent.left
            anchors.right: parent.right
            height: guiApp.scale(50)

            MouseArea{
                anchors.fill: parent
                hoverEnabled: true

                onClicked: {
                    list.currentIndex = index
                    frameDelegate.color = "transparent";
                    logic.openOrdersDetails("history", model)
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
                    Layout.preferredWidth: guiApp.scale(102)
                    label.text: pair
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: guiApp.scale(16)
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(96)
                    label.text: network
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(61)
                    label.text: side
                    label.font: mainFont.dapFont.regular13
                    label.color: side === "Sell" ? currTheme.red : currTheme.green
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: amount
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.text: price
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(49)
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
            }

            RowLayout
            {
                visible: dexModule.isRegularTypePanel
                anchors.fill: parent
                spacing: 0

                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(80)
                    label.text: tokenSellOrigin
                    label.font: mainFont.dapFont.regular13
                    label.anchors.leftMargin: guiApp.scale(16)
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(80)
                    label.text: tokenBuyOrigin
                    label.font: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.fullText: amount
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderBigLabel{
                    Layout.preferredWidth: guiApp.scale(150)
                    label.fullText: price
                    label.textFont: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(135)
                    label.text: date
                    label.font: mainFont.dapFont.regular13
                }
                HeaderLabel{
                    Layout.preferredWidth: guiApp.scale(49)
                    label.text: filled
                    label.font: mainFont.dapFont.regular13
                }
            }

            Rectangle
            {
                id:frameDelegate
                anchors.fill: parent
                color: "transparent"
                opacity: 0.12
            }

            Rectangle
            {
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                height: guiApp.scale(1)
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
}
