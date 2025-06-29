<<<<<<< HEAD
import QtQuick 2.4
import QtQml 2.12
import Qt.labs.settings 1.0
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../../controls"
import "logic"

DapRightPanelWithRightAndLeftElements
{
    property alias detailsModel: logicOrderInfo.detailsModel
=======
import QtQuick
import QtQml
import Qt.labs.settings 1.0
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../Logic"
import "../../Tokens/parts"

DapRectangleLitAndShaded
{
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
    property var safeDetailsModel: detailsModel && detailsModel.count > 0 ? detailsModel.get(0) : null

    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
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

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked:
                {
                    navigator.clear()
                }
            }

            Text
            {
                id: textHeader
                text: qsTr("Info about order")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
//            Layout.topMargin: 12
//            Layout.leftMargin: 16
            clip: true

//            ScrollBar.vertical.policy: ScrollBar.AlwaysOn

            contentData:
            Loader{
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.fill: parent

                sourceComponent: logicOrders.currentTabTechName === "VPN"   ||
                                 logicOrders.currentTabTechName === "Stake"  ? vpnOrderDetails:
                                                                           dexOrderDetails

            }

        }
    }

    Component{
        id: vpnOrderDetails

        ColumnLayout
        {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor

            DetailsText {
                title.text: qsTr("Order Type")
                content: safeDetailsModel ? safeDetailsModel.srv_uid : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Date copied")
                title.text: qsTr("Created")
                content: safeDetailsModel ? safeDetailsModel.created : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Hash copied")
                title.text: qsTr("Hash")
                content: safeDetailsModel ? safeDetailsModel.hash : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Network")
                content: safeDetailsModel ? safeDetailsModel.network : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Version")
                content: safeDetailsModel ? safeDetailsModel.version : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Direction")
                content: safeDetailsModel ? safeDetailsModel.direction : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Units")
                content: safeDetailsModel ? safeDetailsModel.units : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Price copied")
                title.text: qsTr("Price")
                content: safeDetailsModel ? safeDetailsModel.price : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Price Token")
                content: safeDetailsModel ? safeDetailsModel.price_token : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Price Unit")
                content: safeDetailsModel ? safeDetailsModel.price_unit : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Location copied")
                title.text: qsTr("Node Location")
                content: safeDetailsModel ? safeDetailsModel.node_location : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Address copied")
                title.text: qsTr("Node Address")
                content: safeDetailsModel ? safeDetailsModel.node_addr : ""
                title.color: currTheme.gray
            }
        }
    }

    Component{
        id: dexOrderDetails

        ColumnLayout
        {
            anchors.fill: parent
            spacing: 16 * guiApp.scaleFactor

            DetailsText {
                title.text: qsTr("Order Type")
                content: safeDetailsModel ? safeDetailsModel.srv_uid : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Date copied")
                title.text: qsTr("Created")
                content: safeDetailsModel ? safeDetailsModel.created : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Hash copied")
                title.text: qsTr("Hash")
                content: safeDetailsModel ? safeDetailsModel.hash : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Network")
                content: safeDetailsModel ? safeDetailsModel.network : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Status")
                content: safeDetailsModel ? safeDetailsModel.status : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Amount copied")
                title.text: qsTr("Amount")
                content: safeDetailsModel ? safeDetailsModel.amount : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Buy Token")
                content: safeDetailsModel ? safeDetailsModel.buyToken : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Sell Token")
                content: safeDetailsModel ? safeDetailsModel.sellToken : ""
                title.color: currTheme.gray
            }
            DetailsText {
                title.text: qsTr("Filled")
                content: safeDetailsModel ? safeDetailsModel.filled : ""
                title.color: currTheme.gray
            }
            DetailsText {
                copyButton.visible: true
                copyButton.popupText: qsTr("Rate copied")
                title.text: qsTr("Rate")
                content: safeDetailsModel ? safeDetailsModel.rate : ""
                title.color: currTheme.gray
            }
        }
    }
}
