import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import Qt5Compat.GraphicalEffects
import "../controls"
import "../../"
import "Parts"
import "qrc:/widgets"

Page {
    id: dapOrdersScreen

    property alias ordersView: ordersView

    Component.onCompleted:
    {
        logicOrders.currentTabName = tabsModel.get(ordersModule.currentTab).name
        logicOrders.currentTabTechName = tabsModel.get(ordersModule.currentTab).techName
    }

    background: Rectangle
    {
        color: currTheme.mainBackground
    }

    ListModel
    {
        id: tabsModel

        ListElement
        {
            name: qsTr("VPN")
            techName: "VPN"
        }
        ListElement
        {
            name: qsTr("DEX Legacy")
            techName: "DEX"
        }
        ListElement
        {
            name: qsTr("Validator's fee")
            techName: "Stake"
        }
    }


    ColumnLayout
    {
        anchors.fill: parent
        spacing: 16 * guiApp.scaleFactor
        visible: !ordersModule.dataIsLoad
        //visible: logicWallet.spiner === true

        Item{Layout.fillHeight: true}

        DapLoadIndicator {
            Layout.alignment: Qt.AlignHCenter

            indicatorSize: 64 * guiApp.scaleFactor
            countElements: 8
            elementSize: 10 * guiApp.scaleFactor

            running: !ordersModule.dataIsLoad
        }

        Text
        {
            Layout.alignment: Qt.AlignHCenter

            font: mainFont.dapFont.medium16
            color: currTheme.white
            text: qsTr("Orders loading...")
        }
        Item{Layout.fillHeight: true}
    }


    ColumnLayout
    {
        id: layout
        anchors.fill: parent
        spacing: 24 * guiApp.scaleFactor
        visible: ordersModule.dataIsLoad

        DapRectangleLitAndShaded
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            contentData:
            ListView
            {
                id: tabsView
                anchors.fill: parent
                orientation: ListView.Horizontal
                model: tabsModel
                interactive: false

                currentIndex: ordersModule.currentTab
                onCurrentIndexChanged:
                {
                    if(ordersModule.currentTab !== currentIndex)
                    {
                        logicOrders.currentTabName = tabsModel.get(currentIndex).name
                        logicOrders.currentTabTechName = tabsModel.get(currentIndex).techName
                        ordersModule.currentTab = currentIndex
                        navigator.clear()
                        ordersView.positionViewAtBeginning()
                    }
                }

                delegate:
                Item{
                    property int textWidth: tabName.implicitWidth
                    property int spacing: 24 * guiApp.scaleFactor
                    height: 42 * guiApp.scaleFactor
                    width: textWidth + spacing*2

                    MouseArea
                    {
                        anchors.fill: parent
                        onClicked: tabsView.currentIndex = index
                    }

                    Text{
                        id: tabName
                        anchors.centerIn: parent
                        height: parent.height
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter

                        color: tabsView.currentIndex === index ? currTheme.white : currTheme.gray
                        font:  mainFont.dapFont.medium14
                        text: name

                        Behavior on color {ColorAnimation{duration: 200}}
                    }
                }

                Rectangle
                {
                    anchors.top: parent.bottom
                    anchors.topMargin: -3 * guiApp.scaleFactor
                    width: tabsView.currentItem ? tabsView.currentItem.width : 0
                    height: 2 * guiApp.scaleFactor

                    radius: 8
                    x: tabsView.currentItem ? tabsView.currentItem.x : 0
                    color: currTheme.lime

                    Behavior on x {NumberAnimation{duration: 200}}
                    Behavior on width {NumberAnimation{duration: 200}}
                }
            }
        }

        DapOrdersGridView {
            id: ordersView
            Layout.fillHeight: true
            Layout.fillWidth: true

            // Layout.rightMargin: -24 * guiApp.scaleFactor

            model: modelOrders

            onCurrentIndexChanged: {
                console.log("Orders GridView currentIndex changed to:", currentIndex)
            }
        }
    }
}
