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
            name: qsTr("DEX")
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
        spacing: guiApp.scale(16)
        visible: !ordersModule.statusInit
        //visible: logicWallet.spiner === true

        Item{Layout.fillHeight: true}

        DapLoadIndicator {
            Layout.alignment: Qt.AlignHCenter

            indicatorSize: guiApp.scale(64)
            countElements: 8
            elementSize: guiApp.scale(10)

            running: !ordersModule.statusInit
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
        spacing: guiApp.scale(24)
        visible: ordersModule.statusInit

        DapRectangleLitAndShaded
        {
            Layout.fillWidth: true
            height: guiApp.scale(42)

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

                currentIndex: 0
                onCurrentIndexChanged:
                {
                    logicOrders.currentTabName = tabsModel.get(currentIndex).name
                    logicOrders.currentTabTechName = tabsModel.get(currentIndex).techName
                    ordersModule.currentTab = currentIndex
                    navigator.clear()
                }

                delegate:
                Item{
                    property int textWidth: tabName.implicitWidth
                    property int spacing: guiApp.scale(24)
                    height: guiApp.scale(42)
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
                    anchors.topMargin: guiApp.scale(-3)
                    width: tabsView.currentItem.width
                    height: guiApp.scale(2)

                    radius: 8
                    x: tabsView.currentItem.x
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

            Layout.rightMargin: guiApp.scale(-24)

            model: modelOrders
        }
    }

    Component.onCompleted:
    {
        ordersModule.statusProcessing = true
    }

    Component.onDestruction:
    {
        ordersModule.statusProcessing = false
    }
}
