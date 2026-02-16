import QtQuick 2.12
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../controls"
import qmlclipboard 1.0

Page
{
    id: historyScreen
    property alias dapHistoryRightPanel: historyRightPanel
    property alias dapHistoryVerticalScrollBar: historyVerticalScrollBar
    property alias dapListViewHistory: listViewHistory

    background: Rectangle
    {
        color: currTheme.mainBackground
    }

    QMLClipboard{
        id: clipboard
    }

    RowLayout
    {
        anchors.fill: parent
        spacing: 24 * guiApp.scaleFactor

        DapRectangleLitAndShaded
        {
            Layout.fillWidth: true
            Layout.fillHeight: true
//            anchors.fill: parent
            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            shadowColor: currTheme.shadowColor
            lightColor: currTheme.reflectionLight

            contentData:
            Item{
                anchors.fill: parent
                ListView
                {
                    property bool initialPositioningDone: false
                    
                    id: listViewHistory
                    anchors.fill: parent
                    visible: txExplorerModule.statusInit
                    model: modelHistory
                    clip: true

                    delegate: delegateToken

                    section.property: "date"
                    section.criteria: ViewSection.FullString
                    section.delegate: delegateDate

                    ScrollBar.vertical: ScrollBar {
                        id: historyVerticalScrollBar
                        active: true
                    }
                    currentIndex: logicExplorer.selectTxIndex

                    // Footer with loading indicator for pagination
                    footer: Component {
                        Item {
                            width: listViewHistory.width
                            height: 50 * guiApp.scaleFactor

                            DapLoadIndicator {
                                anchors.centerIn: parent
                                visible: txExplorerModule.isLoadingMore
                                indicatorSize: 32 * guiApp.scaleFactor
                                countElements: 8
                                elementSize: 6 * guiApp.scaleFactor
                                running: txExplorerModule.isLoadingMore
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !txExplorerModule.isLoadingMore
                                text: qsTr("Scroll down to load more...")
                                color: currTheme.gray
                                font: mainFont.dapFont.regular12
                            }
                        }
                    }

                    // Trigger moreUpdate when reaching end of list
                    onAtYEndChanged: {
                        if(atYEnd && !txExplorerModule.isUpdating && txExplorerModule.hasMoreData) {
                            console.log("[history] onAtYEndChanged: Calling moreUpdate()!")
                            txExplorerModule.moreUpdate()
                        }
                    }

                    // Also trigger when scroll movement ends at the bottom
                    onMovementEnded: {
                        if(atYEnd && !txExplorerModule.isUpdating && txExplorerModule.hasMoreData) {
                            console.log("[history] onMovementEnded at bottom: Calling moreUpdate()!")
                            txExplorerModule.moreUpdate()
                        }
                    }

                    
                    onModelChanged: {
                        if (!initialPositioningDone && modelHistory.count > 0) {
                            visible = false
                            Qt.callLater(() => {
                                positionViewAtBeginning()
                                initialPositioningDone = true
                                visible = true
                            })
                        }
                    }
                }

                ColumnLayout{
                    anchors.fill: parent
                    spacing: 16 * guiApp.scaleFactor
                    visible: !txExplorerModule.statusInit && !modulesController.nodeIsConnected

                    Item{Layout.fillHeight: true}

                    DapLoadIndicator {
                        Layout.alignment: Qt.AlignHCenter

                        indicatorSize: 64 * guiApp.scaleFactor
                        countElements: 8
                        elementSize: 10 * guiApp.scaleFactor

                        running: !txExplorerModule.statusInit
                    }


                    Text
                    {
                        Layout.alignment: Qt.AlignHCenter

                        font: mainFont.dapFont.medium18
                        color: currTheme.white
                        text: qsTr("History data loading...")
                    }
                    Item{Layout.fillHeight: true}
                }
            }


        }

        DapHistoryRightPanel
        {
            id: historyRightPanel

            Layout.fillHeight: true
            Layout.minimumWidth: 350 * guiApp.scaleFactor
            Layout.maximumWidth: 350 * guiApp.scaleFactor
        }

    }

    Component
    {
        id: delegateDate
        Rectangle
        {
            height: 30 * guiApp.scaleFactor
            width: parent.width
            color: currTheme.mainBackground

//            property date payDate: new Date(Date.parse(section))

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                verticalAlignment: Qt.AlignVCenter
                horizontalAlignment: Qt.AlignLeft
                color: currTheme.white
                text: dateWorker.getDateString(section)
                font: mainFont.dapFont.regular12
            }
        }
    }

    Component
    {
        id: delegateToken
        Rectangle
        {
            width:  dapListViewHistory.width
            height: 50 * guiApp.scaleFactor
            color: listViewHistory.currentIndex === index? currTheme.rowHover : currTheme.secondaryBackground

            RowLayout
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                spacing: 10 * guiApp.scaleFactor

                // Network name and timestamp
                Item
                {
                    Layout.minimumWidth: 190 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignLeft
                    Layout.fillHeight: true

                    Text
                    {
                        id: textNetworkName
                        text: network
                        color: currTheme.white
                        font:  mainFont.dapFont.regular14
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.topMargin: 4 * guiApp.scaleFactor
                    }

                    Text
                    {
                        id: textTimestamp
                        text: qsTr("Timestamp:")
                        color: currTheme.gray
                        font: mainFont.dapFont.regular11
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.topMargin: 26 * guiApp.scaleFactor
                    }

                    Text
                    {
                        text: time
                        color: currTheme.white
                        font: mainFont.dapFont.regular11
                        anchors.left: textTimestamp.right
                        anchors.top: textTimestamp.top
                        anchors.leftMargin: 3 * guiApp.scaleFactor
                    }
                }

                // Status
                Text
                {
                    id: textSatus
                    Layout.minimumWidth: 80 * guiApp.scaleFactor
                    text: tx_status === "ACCEPTED" || tx_status === "PROCESSING" ? status : "Declined"
                    color: text === "Sent"         ?  currTheme.orange :
                           text === "Pending"      ?  currTheme.darkYellow :
                           text === "Error"        ||
                           text === "Declined"     ?  currTheme.red :
                           text === "Received"     ?  currTheme.lightGreen :
                           text === "Queued"       ?  currTheme.textColorLightBlue :
                           text === "Exchange"     ?  currTheme.statusExchange :
                           text === "Order create" ?  currTheme.statusOrderCreate :
                           text === "Order cancel" ?  currTheme.statusOrderCancel :
                           text === "Poll Create"  ?  currTheme.yellowHistoryStatus :
                           text === "Poll Vote"    ?  currTheme.yellowHistoryStatus :
                           text === "Vote"         ?  currTheme.crayola :
                           text === "Unknown"      ?  currTheme.mainButtonColorNormal0 :
                                                      currTheme.white

                    font:  mainFont.dapFont.regular14
                }


                // Balance
                //  Token currency

                Item
                {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    DapBigText
                    {
                        id: lblAmount
                        height: 20 * guiApp.scaleFactor
                        property string sign: direction === "to"? "- " : "+ "
                        anchors.right: copyBtn.left
                        anchors.rightMargin: 4 * guiApp.scaleFactor
                        anchors.top: parent.top
                        anchors.topMargin: !x_lblAmount.visible ? 16 * guiApp.scaleFactor : 4 * guiApp.scaleFactor
                        anchors.left: parent.left
                        textFont: mainFont.dapFont.regular14
                        fullText: sign + value + " " + token
                        horizontalAlign: Text.AlignRight
                    }

                    DapCopyButton {
                        id: copyBtn
                        height: 16 * guiApp.scaleFactor
                        popupText: qsTr("Value copied")
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: !x_lblAmount.visible ? 18 * guiApp.scaleFactor : 6 * guiApp.scaleFactor
                        onCopyClicked: {
                            clipboard.setText(value)
                        }
                    }


                    DapBigText
                    {
                        id: x_lblAmount
                        visible: x_value !== ""
                        height: 20 * guiApp.scaleFactor
                        property string sign: x_direction === "to"? "- " : "+ "
                        anchors.right: copyBtn.left
                        anchors.rightMargin: 4 * guiApp.scaleFactor
                        anchors.left: parent.left
                        anchors.topMargin: 0
                        anchors.top: lblAmount.bottom
                        textFont: mainFont.dapFont.regular14
                        fullText: sign + x_value + " " + x_token
                        horizontalAlign: Text.AlignRight
                    }

                    DapCopyButton
                    {
                        id: copyBtn2
                        height: 16 * guiApp.scaleFactor
                        visible: x_lblAmount.visible
                        popupText: qsTr("Value copied")
                        anchors.right: parent.right
                        anchors.top: copyBtn.bottom
                        anchors.topMargin: 4 * guiApp.scaleFactor
                        onCopyClicked: {
                            clipboard.setText(x_value)
                        }
                    }
                }

                Item{
                    Layout.minimumWidth: 142 * guiApp.scaleFactor
                    Layout.fillHeight: true

                    DapBigText
                    {
                        id: lblFee
                        property string feeValue: fee !== undefined && fee !== "" ? fee : "0.0"
                        property string serviceFeeValue: service_fee !== undefined && service_fee !== "" ? service_fee : "0.0"
                        property string serviceFeeToken: service_fee_token !== undefined && service_fee_token !== "" ? service_fee_token : fee_token
                        visible: true
                        anchors.fill: parent
                        textFont: mainFont.dapFont.regular12
                        textColor: currTheme.gray
                        fullText: {
                            // If service fee exists and has different token, show both
                            if (serviceFeeValue !== "0.0" && serviceFeeToken !== fee_token) {
                                return qsTr("fee: ") + feeValue + " " + fee_token + " + " + serviceFeeValue + " " + serviceFeeToken
                            }
                            return qsTr("fee: ") + feeValue + " " + fee_token
                        }
                        horizontalAlign: Text.AlignRight
                    }
                }

                DapToolTipInfo{
                    property string normalIcon: textSatus.text === "Queued" ? pathResources + pathTheme + "/icons/other/delete_button.svg"
                                                                            : pathResources + pathTheme + "/icons/other/browser.svg"

                    property string hoverIcon: textSatus.text === "Queued" ?  pathResources + pathTheme + "/icons/other/delete_button_hover.svg"
                                                                           :  pathResources + pathTheme + "/icons/other/browser_hover.svg"

                    property string disabledIcon: pathResources + pathTheme +"/icons/other/browser_disabled.svg"

                    id: explorerIcon
                    Layout.preferredHeight: textSatus.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                    Layout.preferredWidth: textSatus.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                    contentText: textSatus.text === "Queued" ? qsTr("Remove") : qsTr("Explorer")

                    toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                    toolTip.x: -toolTip.width/2 + 8 * guiApp.scaleFactor
                    scaleFactor: guiApp.scaleFactor

                    enabled: textSatus.text === "Queued" ? true : tx_status === "DECLINED" || tx_status === "PROCESSING" ? false :
                              network !== "private"?
                              true : false

                    indicatorSrcNormal: textSatus.text === "Queued" ? normalIcon : tx_status === "DECLINED"  || tx_status === "PROCESSING" ? disabledIcon :
                                            network !== "private"?
                                            normalIcon : disabledIcon

                    indicatorSrcHover: textSatus.text === "Queued" ? hoverIcon : tx_status === "DECLINED"   || tx_status === "PROCESSING" ? disabledIcon :
                                            network !== "private"?
                                            hoverIcon : disabledIcon
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: !(copyBtn.mouseArea.containsMouse || copyBtn2.mouseArea.containsMouse)
                onClicked: {
                    if(explorerIcon.mouseArea.containsMouse && explorerIcon.enabled)
                        if(textSatus.text === "Queued")
                        {
                                var transaction = {"network": network,
                                                     "wallet_address": wallet_addr,
                                                     "queueHash": queue_hash}
                                txExplorerModule.tryRemoveTransactions(transaction)
                        }
                        else
                        {
                            Qt.openUrlExternally("https://scan.cellframe.net/datum-details/" + tx_hash + "?net=" + network)
                        }
                    else if(logicExplorer.selectTxIndex !== index)
                    {
                        logicExplorer.initDetailsModel(model)
                        navigator.txInfo()
                    }
                }
            }

            //  Underline
            Rectangle
            {
                x: 16 * guiApp.scaleFactor
                y: parent.height - 1 * guiApp.scaleFactor
                width: parent.width - 32 * guiApp.scaleFactor
                height: 1 * guiApp.scaleFactor
                color: currTheme.mainBackground
            }
        }
    }

    function getStatusName(tx_status, status)
    {
        if (tx_status !== "ACCEPTED")
            return qsTr("Declined")
        if (status === "Sent")
            return qsTr("Sent")
        if (status === "Error")
            return qsTr("Error")
        if (status === "Declined")
            return qsTr("Declined")
        if (status === "Received")
            return qsTr("Received")
        return status
    }

    function getStatusColor(tx_status, status)
    {
        if (tx_status !== "ACCEPTED" || status === "Error")
            return currTheme.red
        if (status === "Sent")
            return currTheme.orange
        if (status === "Received")
            return currTheme.lightGreen
        if (status === "Exchange" || status === "Order create" || status === "Order cancel")
            return currTheme.coral
        return currTheme.white
    }
}
