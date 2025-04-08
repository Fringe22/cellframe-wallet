import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../../"
import "../../controls"
import "../../Settings/NodeSettings"


DapRectangleLitAndShaded
{
    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    Item
    {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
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

            normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
            hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
            
            onClicked: dapRightPanel.push(baseMasterNodePanel)
        }

        Text
        {
            id: textHeader
            text: qsTr("Orders")
            horizontalAlignment: Qt.AlignLeft
            anchors.left: itemButtonClose.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10 * guiApp.scaleFactor

            font: mainFont.dapFont.bold14
            color: currTheme.white
        }

        DapCustomComboBox
        {
            id: filterOrders
            height: 42 * guiApp.scaleFactor
            width: 126 * guiApp.scaleFactor
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: 8 * guiApp.scaleFactor
            rightMarginIndicator: 8 * guiApp.scaleFactor
            leftMarginDisplayText: 20 * guiApp.scaleFactor
            font: mainFont.dapFont.regular14
            mainTextRole: "displayName"
            defaultText: "All"
            backgroundColorShow: "transparent"

            model:
                ListModel {
                ListElement {
                    displayName: qsTr("All")
                    techName: "All"
                }
                ListElement {
                    displayName: qsTr("Personal")
                    techName: "Personal"
                }
            }

            onCurrentIndexChanged:
            {
                var tachName = model.get(currentIndex).techName
                if(tachName === "All")
                {
                    ordersModule.setPkeyFilterText(tachName)
                }
                else
                {
                    ordersModule.setPkeyFilterText(nodeMasterModule.getMasterNodeData("certHash"))
                }
            }
        }
    }

    contentData:
    ScrollView
    {
        id: scrollView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 42 * guiApp.scaleFactor
        anchors.bottomMargin: 96 * guiApp.scaleFactor

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AlwaysOn
        clip: true

        contentData:
            ColumnLayout
        {
            width: scrollView.width
            spacing: 20 * guiApp.scaleFactor

            ListView
            {
                id: listView
                width: parent.width
                implicitHeight: contentHeight
                Layout.fillWidth: true
                clip: true
                model: modelOrdersProxy
                spacing: 0

                delegate:
                    Item
                {
                    width: listView.width
                    height: 94 * guiApp.scaleFactor
                    anchors.left: listView.left

                    Rectangle
                    {
                        width: parent.width
                        height: 30 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.left: parent.left
                        color: currTheme.mainBackground

                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            anchors.rightMargin: 16 * guiApp.scaleFactor
                            font: mainFont.dapFont.regular12
                            horizontalAlignment: Text.AlignLeft
                            color: currTheme.white
                            text: created
                        }
                    }

                    Item
                    {
                        width: parent.width
                        height: 64 * guiApp.scaleFactor
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left

                        Text
                        {
                            id: priceKeyText
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.topMargin: 12 * guiApp.scaleFactor
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            text: qsTr("Price")
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                        }

                        DapBigText
                        {
                            id: priceValueText
                            height: 16 * guiApp.scaleFactor
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.topMargin: 12 * guiApp.scaleFactor
                            anchors.leftMargin: 79 * guiApp.scaleFactor
                            anchors.rightMargin: 16 * guiApp.scaleFactor
                            fullText: model.price + " " + model.price_token
                            textFont: mainFont.dapFont.regular13
                            textColor: currTheme.white
                        }

                        Text
                        {
                            id: hashKeyText
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.bottomMargin: 12 * guiApp.scaleFactor
                            anchors.leftMargin: 16 * guiApp.scaleFactor
                            text: qsTr("Hash")
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                        }

                        DapBigText
                        {
                            id: hashValueText
                            width: 80 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.bottomMargin: 12 * guiApp.scaleFactor
                            anchors.leftMargin: 79 * guiApp.scaleFactor
                            fullText: model.hash
                            textFont: mainFont.dapFont.regular13
                            textColor: currTheme.white
                        }

                        DapCopyButton
                        {
                            width: 16 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            onCopyClicked: hashValueText.copyFullText()
                            popupText: qsTr("Address copied")
                            anchors.left: hashValueText.right
                            anchors.verticalCenter: hashValueText.verticalCenter
                            anchors.leftMargin: 6 * guiApp.scaleFactor
                        }
                    }
                }
            }
        }
    }

    // Buttons
    Item
    {
        height: 96 * guiApp.scaleFactor
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        DapButton
        {
            id: buttonEditOrder

            width: 132 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40 * guiApp.scaleFactor
            anchors.left: parent.left
            anchors.leftMargin: 36 * guiApp.scaleFactor
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            textButton: qsTr("Edit order")
            enabled: false

            onClicked:
            {
                console.log("Edit order clicked!")
            }
        }

        DapButton
        {
            id: buttonCreateOrder

            width: 132 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40 * guiApp.scaleFactor
            anchors.left: buttonEditOrder.right
            anchors.leftMargin: 14 * guiApp.scaleFactor
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
            textButton: qsTr("Create order")

            onClicked:
            {
                dapRightPanel.push(orderCreateMasterNodePanel)
            }
        }
    }

    Component.onCompleted:
    {
        ordersModule.currentTab = 2
        ordersModule.statusProcessing = true

    }

    Component.onDestruction:
    {
        ordersModule.statusProcessing = false
    }
}



