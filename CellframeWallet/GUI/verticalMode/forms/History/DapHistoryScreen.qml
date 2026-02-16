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
        visible: !modelHistory.count && txExplorerModule.dataIsLoad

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
            // Layout.bottomMargin: 4 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 40 * guiApp.scaleFactor
            Layout.maximumHeight: 40 * guiApp.scaleFactor

            font: mainFont.dapFont.regular14

            backgroundColorShow: "transparent"
            backgroundColorNormal: currTheme.secondaryBackground
            indicatorSource: pathResources + pathTheme + "/icons/other/icon_arrowDown.svg"

            rightMarginIndicator: 4 * guiApp.scaleFactor
            model: periodModel


            onItemSelected:
            {
                var data = [periodComboBox.currentText, false]
                modelHistory.setCurrentPeriod(data)
            }
        }

        PullToRefreshLoader
        {
            id: loader
            Layout.alignment: Qt.AlignHCenter
        }

        ListView
        {
            property bool initialPositioningDone: false

            id: listViewHistory
            Layout.fillHeight: true
            Layout.fillWidth: true
            model: modelHistory
            clip: true

            visible: txExplorerModule.dataIsLoad

            delegate: delegateToken

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: delegateDate

            currentIndex: logicExplorer.selectTxIndex


            ScrollBar.vertical: ScrollBar{
                interactive: true
                bottomPadding: mainMenu.height
            }

            Timer {
                id: resetScrollTimer
                interval: rootWindow.isMobile ? 150 : 10
                repeat: false
                onTriggered: {
                    listViewHistory.positionViewAtBeginning()
                    listViewHistory.initialPositioningDone = true
                    listViewHistory.visible = true
                }
            }
    
            onModelChanged: {
                if (!initialPositioningDone && modelHistory.count > 0) {
                    visible = false
                    resetScrollTimer.start()
                }
            }

            onFlickStarted: {
                if(verticalVelocity < 0 && contentY < 0)
                {
                    loader.start()
                    txExplorerModule.updateHistory()
                    console.log("Update history")
                }
            }

            onAtYEndChanged: {
                if(atYEnd && !txExplorerModule.isUpdating && txExplorerModule.hasMoreData) {
                    console.log("[history] onAtYEndChanged: Calling moreUpdate()!")
                    txExplorerModule.moreUpdate()
                }
            }

            onMovementEnded: {
                if(atYEnd && !txExplorerModule.isUpdating && txExplorerModule.hasMoreData) {
                    console.log("[history] onMovementEnded at bottom: Calling moreUpdate()!")
                    txExplorerModule.moreUpdate()
                }
            }

            footer: Item {
                width: listViewHistory.width
                height: (84 + 60) * guiApp.scaleFactor  // Extra space for bottom navigation

                AnimatedImage {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 20 * guiApp.scaleFactor
                    visible: txExplorerModule.isLoadingMore
                    source: pathResources + pathTheme + "/icons/Loader.gif"
                    width: 40 * guiApp.scaleFactor
                    height: 40 * guiApp.scaleFactor
                    mipmap: true
                    playing: visible
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 20 * guiApp.scaleFactor
                    visible: !txExplorerModule.isLoadingMore
                    text: qsTr("Scroll down to load more...")
                    color: currTheme.gray
                    font: mainFont.dapFont.regular12
                }
            }
        }

        AnimatedImage{
            visible: !txExplorerModule.dataIsLoad
            source: pathResources + pathTheme + "/icons/Loader.gif"

            // sourceSize: Qt.size(86, 86)

            Layout.preferredHeight: 100 * guiApp.scaleFactor
            Layout.preferredWidth: 100 * guiApp.scaleFactor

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

        Item{Layout.fillHeight: true; visible: !txExplorerModule.dataIsLoad}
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
                anchors.topMargin:  20 * guiApp.scaleFactor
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
                    color: currTheme.reflectionLight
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
                    color: currTheme.shadowColor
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
            width: listViewHistory.width
            height: 70 * guiApp.scaleFactor

            Rectangle
            {
                anchors.fill: parent
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.leftMargin: 16 * guiApp.scaleFactor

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

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Timestamp: ") + time
                            color: currTheme.gray
                            font: mainFont.dapFont.regular11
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
                            property string feeValue: fee !== undefined && fee !== "" ? fee : "0.0"
                            property string serviceFeeValue: service_fee !== undefined && service_fee !== "" ? service_fee : "0.0"
                            property string serviceFeeToken: service_fee_token !== undefined && service_fee_token !== "" ? service_fee_token : fee_token
                            visible: true
                            Layout.fillWidth: true
                            height: 15 * guiApp.scaleFactor
                            textColor: currTheme.gray
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: {
                                if (serviceFeeValue !== "0.0" && serviceFeeToken !== fee_token) {
                                    return qsTr("fee: ") + feeValue + " " + fee_token + " + " + serviceFeeValue + " " + serviceFeeToken
                                }
                                return qsTr("fee: ") + feeValue + " " + fee_token
                            }
                            textFont: mainFont.dapFont.regular12

                            width: 160 * guiApp.scaleFactor
                        }
                    }

                    DapToolTipInfo{
                        property string normalIcon:   pathResources + pathTheme + "/icons/other/browser.svg"
                        property string hoverIcon:    pathResources + pathTheme + "/icons/other/browser_hover.svg"
                        property string disabledIcon: pathResources + pathTheme + "/icons/other/browser_disabled.svg"
                        id: explorerIcon
                        Layout.preferredHeight: 18 * guiApp.scaleFactor
                        Layout.preferredWidth: 18 * guiApp.scaleFactor
                        contentText: qsTr("Explorer")

                        toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                        toolTip.x: -toolTip.width/2 + 8 * guiApp.scaleFactor
                        scaleFactor: guiApp.scaleFactor

                        enabled: tx_status === "DECLINED" || tx_status === "PROCESSING" ? false : true

                        indicatorSrcNormal: tx_status === "DECLINED"  || tx_status === "PROCESSING" ? disabledIcon : normalIcon

                        indicatorSrcHover: tx_status === "DECLINED"   || tx_status === "PROCESSING" ? disabledIcon : hoverIcon

                        onClicked: Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + tx_hash + "?net=" + network)

                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.rightMargin: 40 * guiApp.scaleFactor
                    onClicked: {
                        logicExplorer.initDetailsModel(model)
//                            detailsModel
                        dapBottomPopup.show(pathForms + "/History/TxInfo.qml")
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
        var data = ["All time", false]
        modelHistory.setCurrentPeriod(data)
        modelHistory.setNetworkFilter("All")

        today = new Date()
        yesterday = new Date(new Date().setDate(new Date().getDate()-1))
    }
}
