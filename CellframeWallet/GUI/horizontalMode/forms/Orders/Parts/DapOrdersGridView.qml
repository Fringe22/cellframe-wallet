import QtQuick 2.7
import Qt5Compat.GraphicalEffects
import QtQuick.Controls 2.7
import QtQuick.Layouts 1.2
import "qrc:/widgets"

GridView {
    id: control

    property int delegateMargin: 12 * guiApp.scaleFactor
    property int delegateContentMargin: 11 * guiApp.scaleFactor
    property int delegateWidth: 327 * guiApp.scaleFactor
    property int delegateHeight: 174 * guiApp.scaleFactor

    signal orderDetailsShow(var index)


//    model: testOrdersModel

    cellWidth: delegateWidth + delegateMargin * 2
    cellHeight: delegateHeight + delegateMargin * 2

    clip: true
    currentIndex: -1
    focus: true
    
    // Disable highlight following current item
    highlightFollowsCurrentItem: false

        // Save and restore scroll position
    property bool skipScrollUpdate: false
    
    onContentYChanged: {
        if (!skipScrollUpdate) {
            ordersModule.currentScrollPosition = contentY;
        }
    }

    // Restore scroll position when module changes
    Connections {
        target: ordersModule
        function onCurrentScrollPositionChanged(scrollPosition) {
            if (Math.abs(contentY - scrollPosition) > 1.0) {
                skipScrollUpdate = true;
                contentY = scrollPosition;
                skipScrollUpdate = false;
            }
        }
    }

    //TODO: scrolling is hidden behind the right border
    ScrollBar.vertical: ScrollBar {
        active: true
    }


    delegate: logicOrders.currentTabTechName === "VPN" ? vpn_component:
              logicOrders.currentTabTechName === "DEX" ? dex_component: stake_component


    Component
    {
        id: vpn_component

        DapOrderHeader
        {
            width: delegateWidth
            height: delegateHeight

            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            focus: true

            ColumnLayout {

                anchors.fill: parent
                anchors.topMargin: 30 * guiApp.scaleFactor + delegateContentMargin //header height + margin
                anchors.rightMargin: 15 * guiApp.scaleFactor
                anchors.leftMargin: 15 * guiApp.scaleFactor
                anchors.bottomMargin: 12 * guiApp.scaleFactor

                spacing: delegateContentMargin

                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Network")
                    value: network
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Direction")
                    value: direction
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Price")
                    value: price
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Location")
                    value: node_location
                    visible: node_location === "None-None" ? false : true
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Node address")
                    value: node_addr
                }

                Item{
                    Layout.fillHeight: true
                }
            }
        }
    }

    Component
    {
        id: dex_component

        DapOrderHeader
        {
            width: delegateWidth
            height: delegateHeight

            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            focus: true

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 30 * guiApp.scaleFactor + delegateContentMargin //header height + margin
                anchors.rightMargin: 15 * guiApp.scaleFactor
                anchors.leftMargin: 15 * guiApp.scaleFactor
                anchors.bottomMargin: 12 * guiApp.scaleFactor

                spacing: delegateContentMargin

                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Network")
                    value: network
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Pair")
                    value: buyToken + "/" + sellToken
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: status === "OPENED" ? qsTr("Amount") : qsTr("Status")
                    value: status === "OPENED" ? amount : status
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Filled")
                    value: filled
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Rate")
                    value: rate
                }

                Item{
                    Layout.fillHeight: true
                }
            }
        }
    }

    Component
    {
        id: stake_component

        DapOrderHeader
        {
            width: delegateWidth
            height: delegateHeight

            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            focus: true

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 30 * guiApp.scaleFactor + delegateContentMargin //header height + margin
                anchors.rightMargin: 15 * guiApp.scaleFactor
                anchors.leftMargin: 15 * guiApp.scaleFactor
                anchors.bottomMargin: 12 * guiApp.scaleFactor

                spacing: delegateContentMargin

                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Network")
                    value: network
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Created")
                    value: created
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Price")
                    value: price
                }
                DapOrderInfoLine {
                    Layout.fillWidth: true
                    name: qsTr("Node address")
                    value: node_addr
                }
                Item{
                    Layout.fillHeight: true
                }
            }
        }
    }
}
