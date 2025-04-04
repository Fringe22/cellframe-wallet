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
        height: guiApp.scale(42)

        HeaderButtonForRightPanels{
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: guiApp.scale(16)

            id: itemButtonClose
            height: guiApp.scale(20)
            width: guiApp.scale(20)
            heightImage: guiApp.scale(20)
            widthImage: guiApp.scale(20)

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
            anchors.leftMargin: guiApp.scale(10)

            font: mainFont.dapFont.bold14
            color: currTheme.white
        }

        DapCustomComboBox
        {
            id: filterOrders
            height: guiApp.scale(42)
            width: guiApp.scale(126)
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: guiApp.scale(8)
            rightMarginIndicator: guiApp.scale(8)
            leftMarginDisplayText: guiApp.scale(20)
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
        anchors.topMargin: guiApp.scale(42)
        anchors.bottomMargin: guiApp.scale(96)

        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AlwaysOn
        clip: true

        contentData:
            ColumnLayout
        {
            width: scrollView.width
            spacing: guiApp.scale(20)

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
                    height: guiApp.scale(94)
                    anchors.left: listView.left

                    Rectangle
                    {
                        width: parent.width
                        height: guiApp.scale(30)
                        anchors.top: parent.top
                        anchors.left: parent.left
                        color: currTheme.mainBackground

                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: guiApp.scale(16)
                            anchors.rightMargin: guiApp.scale(16)
                            font: mainFont.dapFont.regular12
                            horizontalAlignment: Text.AlignLeft
                            color: currTheme.white
                            text: created
                        }
                    }

                    Item
                    {
                        width: parent.width
                        height: guiApp.scale(64)
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left

                        Text
                        {
                            id: priceKeyText
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.topMargin: guiApp.scale(12)
                            anchors.leftMargin: guiApp.scale(16)
                            text: qsTr("Price")
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                        }

                        DapBigText
                        {
                            id: priceValueText
                            height: guiApp.scale(16)
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.topMargin: guiApp.scale(12)
                            anchors.leftMargin: guiApp.scale(79)
                            anchors.rightMargin: guiApp.scale(16)
                            fullText: model.price + " " + model.price_token
                            textFont: mainFont.dapFont.regular13
                            textColor: currTheme.white
                        }

                        Text
                        {
                            id: hashKeyText
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.bottomMargin: guiApp.scale(12)
                            anchors.leftMargin: guiApp.scale(16)
                            text: qsTr("Hash")
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                        }

                        DapBigText
                        {
                            id: hashValueText
                            width: guiApp.scale(80)
                            height: guiApp.scale(16)
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.bottomMargin: guiApp.scale(12)
                            anchors.leftMargin: guiApp.scale(79)
                            fullText: model.hash
                            textFont: mainFont.dapFont.regular13
                            textColor: currTheme.white
                        }

                        DapCopyButton
                        {
                            width: guiApp.scale(16)
                            height: guiApp.scale(16)
                            onCopyClicked: hashValueText.copyFullText()
                            popupText: qsTr("Address copied")
                            anchors.left: hashValueText.right
                            anchors.verticalCenter: hashValueText.verticalCenter
                            anchors.leftMargin: guiApp.scale(6)
                        }
                    }
                }
            }
        }
    }

    // Buttons
    Item
    {
        height: guiApp.scale(96)
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        DapButton
        {
            id: buttonEditOrder

            width: guiApp.scale(132)
            implicitHeight: guiApp.scale(36)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: guiApp.scale(40)
            anchors.left: parent.left
            anchors.leftMargin: guiApp.scale(36)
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

            width: guiApp.scale(132)
            implicitHeight: guiApp.scale(36)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: guiApp.scale(40)
            anchors.left: buttonEditOrder.right
            anchors.leftMargin: guiApp.scale(14)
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



