import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.12
import "qrc:/widgets"
import "../parts"
import "../../../../controls"

<<<<<<< HEAD
DapRightPanelWithRightAndLeftElements
{
    property var safeBufferDetails: bufferDetails && bufferDetails.count > 0 ? bufferDetails.get(0) : null

    id: root
=======
DapRectangleLitAndShaded {
    id: root
    property var safeBufferDetails: bufferDetails && bufferDetails.count > 0 ? bufferDetails.get(0) : null
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

<<<<<<< HEAD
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
=======
    contentData: ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels {
                id: itemButtonClose
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
<<<<<<< HEAD
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: logic.closedDetails()
            }

            Text
            {
=======
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: logic.closedDetails()
            }

            Text {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                id: textHeader
                text: qsTr("Order details")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ScrollView {
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            clip: true

<<<<<<< HEAD
//            ScrollBar.vertical.policy: ScrollBar.AlwaysOn


            contentData:
            ColumnLayout
            {
=======
            //            ScrollBar.vertical.policy: ScrollBar.AlwaysOn

            contentData: ColumnLayout {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                spacing: 16 * guiApp.scaleFactor

                DetailsText {
                    title.text: qsTr("Date")
                    content.text: safeBufferDetails ? safeBufferDetails.date : ""
                    title.color: currTheme.gray
                }
                // DetailsText {
                //     title.text: qsTr("Closed date")
                //     content.text: bufferDetails.get(0).closedDate
                //     title.color: currTheme.gray
                // }
                DetailsText {
                    title.text: qsTr("Pair")
                    content.text: safeBufferDetails ? safeBufferDetails.pair : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Type")
                    content.text: safeBufferDetails ? safeBufferDetails.type : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Side")
                    content.text: safeBufferDetails ? safeBufferDetails.side : ""
                    title.color: currTheme.gray
                }
                // DetailsText {
                //     title.text: qsTr("Average price")
                //     content.text: bufferDetails.get(0).averagePrice
                //     title.color: currTheme.gray
                // }
                DetailsText {
                    title.text: qsTr("Price")
                    content.text: safeBufferDetails ? safeBufferDetails.price : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Filled")
                    content.text: safeBufferDetails ? safeBufferDetails.filled : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Amount")
                    content.text: safeBufferDetails ? safeBufferDetails.amount : ""
                    title.color: currTheme.gray
                }
<<<<<<< HEAD
=======
                DetailsText {
                    title.text: qsTr("Network")
                    content.text: safeBufferDetails ? safeBufferDetails.network : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Order Hash")
                    content.text: safeBufferDetails ? safeBufferDetails.hash : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Sell Token")
                    content.text: safeBufferDetails ? safeBufferDetails.sellToken : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Buy Token")
                    content.text: safeBufferDetails ? safeBufferDetails.buyToken : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Amount (Datoshi)")
                    content.text: safeBufferDetails ? safeBufferDetails.amountDatoshi : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Created Unix Time")
                    content.text: safeBufferDetails ? safeBufferDetails.unixTime : ""
                    title.color: currTheme.gray
                }
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                // DetailsText {
                //     title.text: qsTr("Total")
                //     content.text: bufferDetails.get(0).total
                //     title.color: currTheme.gray
                // }
                // DetailsText {
                //     title.text: qsTr("Trigger condition")
                //     content.text: bufferDetails.get(0).triggerCondition
                //     title.color: currTheme.gray
                // }
                // DetailsText {
                //     title.text: qsTr("Status")
                //     content.text: bufferDetails.get(0).status
                //     title.color: currTheme.gray
                // }
<<<<<<< HEAD
                Item{
=======
                Item {
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
                    height: 10 * guiApp.scaleFactor
                }
            }
        }
    }
}   //root
<<<<<<< HEAD



=======
>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
