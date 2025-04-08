import QtQuick 2.12
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"
import "../controls"

Page
{
    id: historyScreen
    property alias dapHistoryTopPanel: historyTopPanel
    property alias dapListViewHistory: listViewHistory
    property bool isHistoryRequest: false
    property int countTransaction: modelHistory.getCount()

    background: Rectangle{color: currTheme.mainBackground}
    hoverEnabled: true

    ListModel {
        id: periodModel
        ListElement {
            name: qsTr("All time")
        }
        ListElement {
            name: qsTr("Today")
        }
        ListElement {
            name: qsTr("Yesterday")
        }
        ListElement {
            name: qsTr("Last week")
        }
    }

    Text{
        id: noTransactionsText
        visible: !countTransaction && isHistoryRequest

        anchors.fill: parent
        verticalAlignment: Qt.AlignVCenter
        horizontalAlignment: Qt.AlignHCenter
        color: currTheme.gray
        text: qsTr("There are no transactions yet")
        font: mainFont.dapFont.medium14
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        DapHistoryTopPanel
        {
            id: historyTopPanel
            Layout.alignment:  Qt.AlignTop
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor

            onSelected:
            {
//                console.log("modelHistory.count", modelHistory.count)
            }
        }

        DefaultComboBox
        {
            id: periodComboBox
            Layout.alignment:  Qt.AlignTop
            z: 10
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.bottomMargin: 4 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor

            font: mainFont.dapFont.regular14

            backgroundColor: popupVisible? currTheme.secondaryBackground : "transparent"
            indicatorSource: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/icon_arrowDown.svg"

            rightMarginIndicator: 4 * guiApp.scaleFactor
            model: periodModel


            onItemSelected:
            {
                var data = [periodComboBox.currentText, false]
                modelHistory.setCurrentPeriod(data)
            }
        }

        ListView
        {
            property bool initialPositioningDone: false

            id: listViewHistory
            Layout.fillHeight: true
            Layout.fillWidth: true
            model: modelHistory
            clip: true

            visible: isHistoryRequest

            delegate: delegateToken

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: delegateDate

            currentIndex: logicExplorer.selectTxIndex


            ScrollBar.vertical: ScrollBar{
                interactive: true
                bottomPadding: mainMenu.height
            }

            onModelChanged: {
                if (!initialPositioningDone && modelHistory.count > 0) {
                    Qt.callLater(() => {
                        positionViewAtBeginning()
                        initialPositioningDone = true
                    })
                }
            }
        }

        AnimatedImage{
            visible: !isHistoryRequest
            source: "qrc:/verticalMode/Resources/BlackTheme/icons/Loader.gif"

            // sourceSize: Qt.size(86, 86)

            Layout.preferredHeight: 86 * guiApp.scaleFactor
            Layout.preferredWidth: 86 * guiApp.scaleFactor

            mipmap: true

            playing: visible

            Layout.topMargin: 180 * guiApp.scaleFactor
            Layout.alignment:  Qt.AlignHCenter

            Text{
                anchors.top: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 42 * guiApp.scaleFactor

                text: qsTr("History loading...")
                color: currTheme.gray
                font: mainFont.dapFont.medium14
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Item{Layout.fillHeight: true; visible: !isHistoryRequest}
    }

    Component
    {
        id: delegateDate

        Item{
            property date payDate: new Date(Date.parse(section))
            height: 60 * guiApp.scaleFactor
            width: listViewHistory.width
            x: 0
            Item{
                anchors.fill: parent
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.topMargin: 20 * guiApp.scaleFactor
                anchors.bottomMargin: 10 * guiApp.scaleFactor

                //background
                Rectangle
                {
                    id: itemRect
                    anchors.fill: parent
                    color: currTheme.thirdBackground
                    radius: 12
                }

                DropShadow {
                    anchors.fill: itemRect
                    source: itemRect
                    color: currTheme.mainBlockShadowDrop
                    horizontalOffset: 1
                    verticalOffset: 1
                    radius: 0
                    samples: 0
                    opacity: 0.49
                    fast: true
                    cached: true
                }
                InnerShadow {
                    id: shadow
                    anchors.fill: itemRect
                    radius: 5
                    samples: 10
                    horizontalOffset: 3
                    verticalOffset: 3
                    color: currTheme.shadowMain
                    opacity: 0.33
                    source: itemRect
                }

                Text
                {
                    anchors.fill: parent
                    anchors.topMargin: 1 * guiApp.scaleFactor
                    anchors.leftMargin: 14 * guiApp.scaleFactor
                    verticalAlignment: Qt.AlignVCenter
                    horizontalAlignment: Qt.AlignLeft
                    color: currTheme.white
                    text: logicExplorer.getDateString(payDate)
                    font: mainFont.dapFont.medium12
                }
            }
        }
    }

    Component
    {
        id: delegateToken

        Item{
            property string date: date

            property bool lastItem: index === modelHistory.getCount() - 1

            width: listViewHistory.width
            x: 0
            height: guiApp.scaleFactor * (lastItem ? 150 : 50)

            Rectangle
            {
                anchors.fill: parent
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.bottomMargin: guiApp.scaleFactor * (lastItem ? 100 : 0)

                color: logicExplorer.selectTxIndex === index? currTheme.grayDark : "transparent"

                RowLayout
                {
                    anchors.fill: parent
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    ColumnLayout
                    {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        spacing: 3

                        Text
                        {
                            Layout.fillWidth: true
                            text: network
                            color: currTheme.white
                            font: mainFont.dapFont.regular11
                            elide: Text.ElideRight
                        }

                        Text
                        {
                            Layout.fillWidth: true
                            text: logicExplorer.getStatusName(tx_status, status)
                            color: logicExplorer.getStatusColor(tx_status, status)
                            font: mainFont.dapFont.regular12
                        }
                    }

                    ColumnLayout
                    {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        spacing: 0

                        DapBigText
                        {
                            property string sign: direction === "to"? "- " : "+ "
                            Layout.fillWidth: true
                            height: 20 * guiApp.scaleFactor
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: sign + value + " " + token
                            textFont: mainFont.dapFont.regular14

                            width: 160 * guiApp.scaleFactor
                        }
                        DapBigText
                        {
                            visible: fee !== ""
                            Layout.fillWidth: true
                            height: 15 * guiApp.scaleFactor
                            textColor: currTheme.gray
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: qsTr("fee: ") + fee + " " + token
                            textFont: mainFont.dapFont.regular12

                            width: 160 * guiApp.scaleFactor
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
//                    anchors.rightMargin: 50
                    onClicked: {
                            logicExplorer.initDetailsModel(model)
//                            detailsModel
                            dapBottomPopup.show("qrc:/verticalMode/forms/History/TxInfo.qml")                        
                    }
                }

                Rectangle
                {
                    height: 1
                    color: currTheme.secondaryBackground
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                }
            }
        }
    }

    Connections{
        target: dapBottomPopup
        function onClosed()
        {
            logicExplorer.selectTxIndex = -1
        }
    }

    Component.onCompleted:
    {
        modelHistory.setLastActions(false)

        today = new Date()
        yesterday = new Date(new Date().setDate(new Date().getDate()-1))

        isHistoryRequest = modelHistory.getCount() > 0
        countTransaction = modelHistory.getCount()
    }

    Connections
    {
        target: modelHistory
        function onCountChanged()
        {
            isHistoryRequest = true
            countTransaction = modelHistory.getCount()
            noTransactionsText.visible = !countTransaction
        }
    }

    Connections
    {
        target: txExplorerModule
        function onUpdateHistoryModel()
        {
            isHistoryRequest = true
        }
    }

    Connections
    {
        target: walletModule
        function onCurrentWalletChanged()
        {
            isHistoryRequest = false
        }
    }
}
