import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
//import qmlclipboard 1.0

import "Chart"
import "OrderBook"
import "OpenOrders"
import "OrderHistory"

Page {
    id: walletsPage
    title: qsTr("DEX")
    hoverEnabled: true
    background:
    Rectangle
    {
        color: currTheme.mainBackground
    }
//    background: Rectangle
//    {
//        color: "blue"
//    }
//    anchors.fill: parent

    property int currentPage: 0

    property int roundPower: candleChartWorker.commonRoundPower

    ListModel
    {
        id: pageModel
        ListElement {
            name: qsTr("Chart")
        }
        ListElement {
            name: qsTr("Order book")
        }
        ListElement {
            name: qsTr("Open orders")
        }
        ListElement {
            name: qsTr("Order history")
        }
    }

    ColumnLayout
    {
        anchors.fill: parent
        anchors.topMargin: 20

        spacing: 0

        ListView {
            clip: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            orientation: ListView.Horizontal
            Layout.fillWidth: true
            height: 31
            interactive: true

            model: pageModel
            currentIndex: currentPage

            spacing: 25

            delegate:
            ColumnLayout
            {
                spacing: 0

                Label
                {
                    Layout.minimumHeight: 15
                    Layout.maximumHeight: 15
                    elide: Text.ElideMiddle
                    text: name
                    font: mainFont.dapFont.medium13
                    horizontalAlignment: Text.AlignHCenter
                    color: index === currentPage ?
                               currTheme.lime :
                               currTheme.white
                }

                Rectangle
                {
                    Layout.topMargin: 11
                    Layout.alignment: Qt.AlignCenter
                    Layout.minimumHeight: 3
                    Layout.maximumHeight: 3
                    width: 20
                    radius: 2
                    color: index === currentPage ?
                               currTheme.hilightColorComboBox :
                               currTheme.textColor
                }

                MouseArea
                {
                    width: parent.width
                    height: parent.height

                    onClicked:
                    {
                        if(currentPage !== index)
                        {
                            currentPage = index
                        }
                    }
                }
            }
        }

        SwipeView
        {
             id: swipeView

             Layout.fillWidth: true
             Layout.fillHeight: true
             Layout.topMargin: 16

             orientation: Qt.Horizontal
             currentIndex: currentPage

             interactive: true

//             interactive: currentIndex !== 0

             onCurrentIndexChanged: /* no call*/
             {
                 currentPage = currentIndex
             }

             clip: true

             ChartPage
             {
             }

             OrderBookPage
             {
             }

             OpenOrdersPage
             {
             }

             OrderHistoryPage
             {
             }
        }
    }

    Component.onCompleted:
    {

    }

    Component.onDestruction:
    {

    }

}
