import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.12
import "qrc:/widgets"
import "../parts"
import "../../../../controls"

DapRectangleLitAndShaded {
    id: root
    property var safeBufferDetails: bufferDetails && bufferDetails.count > 0 ? bufferDetails.get(0) : null

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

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
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage: pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: logic.closedDetails()
            }

            Text {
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

            //            ScrollBar.vertical.policy: ScrollBar.AlwaysOn

            contentData: ColumnLayout {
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
                DetailsText {
                    title.text: qsTr("Network")
                    content.text: safeBufferDetails ? safeBufferDetails.network : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Order Hash")
                    content.text: safeBufferDetails ? safeBufferDetails.hash : ""
                    title.color: currTheme.gray
                    copyButton.visible: true
                }
                DetailsText {
                    title.text: qsTr("Sell Token")
                    content.text: safeBufferDetails ? safeBufferDetails.tokenSell : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Buy Token")
                    content.text: safeBufferDetails ? safeBufferDetails.tokenBuy : ""
                    title.color: currTheme.gray
                }
                // DetailsText {
                //     title.text: qsTr("Amount (Datoshi)")
                //     content.text: safeBufferDetails ? safeBufferDetails.amountDatoshi : ""
                //     title.color: currTheme.gray
                // }
                DetailsText {
                    title.text: qsTr("Created Unix Time")
                    content.text: safeBufferDetails ? safeBufferDetails.unixDate : ""
                    title.color: currTheme.gray
                }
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
                Item {
                    height: 10 * guiApp.scaleFactor
                }
            }
        }
    }
}   //root
