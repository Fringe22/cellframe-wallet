import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.12
import "../../controls"
import "qrc:/widgets"
import "../parts"


DapRightPanelWithRightAndLeftElements
{
    property alias detailsModel: logicToken.detailsModel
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
                    logicTokens.unselectToken()
                    navigator.clear()
                }
            }

            Text
            {
                id: textHeader
                text: qsTr("Info about token")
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
            ColumnLayout
            {
                spacing: 16 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor

                DetailsText {
                    title.text: qsTr("Name")
                    content: safeDetailsModel ? safeDetailsModel.name : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Auth signs")
                    content: safeDetailsModel ? safeDetailsModel.auth_signs : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Type")
                    content: safeDetailsModel ? safeDetailsModel.type : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Flags")
                    content: safeDetailsModel ? safeDetailsModel.flags : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Decimals")
                    content: safeDetailsModel ? safeDetailsModel.decimals : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Current supply")
                    content: safeDetailsModel ? mathWorker.balanceToCoins(safeDetailsModel.current_supply) : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Total supply")
                    content: safeDetailsModel ? mathWorker.balanceToCoins(safeDetailsModel.total_supply) : ""
                    title.color: currTheme.gray
                }
                DetailsText {
                    title.text: qsTr("Total emissions")
                    content: safeDetailsModel ? safeDetailsModel.total_emissions : ""
                    title.color: currTheme.gray
                }

                DetailsText {
                    visible: safeDetailsModel && safeDetailsModel.tsd && safeDetailsModel.tsd.tsd_ticker_from !== ""
                    title.text: qsTr("Ticker from")
                    content: safeDetailsModel.tsd.tsd_ticker_from
                    title.color: currTheme.gray
                }
                DetailsText {
                    visible: safeDetailsModel && safeDetailsModel.tsd && safeDetailsModel.tsd.tsd_rate !== ""
                    title.text: qsTr("Ticker rate")
                    content: safeDetailsModel.tsd.tsd_rate
                    title.color: currTheme.gray
                }

                Rectangle{
                    Layout.leftMargin: -16 * guiApp.scaleFactor
                    Layout.rightMargin: -16 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor
                    color: currTheme.mainBackground

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
//                        Layout.leftMargin: 16
//                        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter
                        font: mainFont.dapFont.medium12
                        color: currTheme.white
                        text: qsTr("Signatures")
                    }
                }


                //signs
                Repeater{
                    model: safeDetailsModel && safeDetailsModel.signatures ? safeDetailsModel.signatures : []

                    ColumnLayout{
                        spacing: 16 * guiApp.scaleFactor

                        DetailsText {
                            title.text: qsTr("KEY")
                            content: model.sign_key
                            title.color: currTheme.gray
                            copyButton.visible: true
                        }
                        DetailsText {
                            title.text: qsTr("TYPE")
                            content: model.sign_type
                            title.color: currTheme.gray
                        }
                        DetailsText {
                            title.text: qsTr("Size")
                            content: model.sign_size
                            title.color: currTheme.gray
                        }
                        Rectangle{
                            Layout.leftMargin: -16 * guiApp.scaleFactor
                            Layout.rightMargin: -16 * guiApp.scaleFactor
                            Layout.fillWidth: true
                            height: 1 * guiApp.scaleFactor
                            color: currTheme.mainBackground
                        }
                    }
                }


                Item{
                    height: 10 * guiApp.scaleFactor
                }
            }
        }
        DapButton
        {
            enabled: false
            implicitWidth: 163 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            Layout.bottomMargin: 40 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            textButton: qsTr("Emission")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText:Qt.AlignCenter
            onClicked: navigator.emission()
        }
    }
}



