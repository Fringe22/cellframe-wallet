import QtQuick
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.5
import "qrc:/widgets"
import "../../../"
import "../../controls"
import qmlclipboard 1.0

DapRectangleLitAndShaded
{
    id:control

    property int lastHistoryLength: 0
    property alias dapLastActionsView: lastActionsView

    ListModel{id: newModelLastActions}
    ListModel{id: temporaryModel}
    ListModel{id: previousModel}

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard
    {
        id: clipboard
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        // Header
        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor
            visible: txExplorerModule.statusInit

            HeaderButtonForRightPanels
            {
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

                onClicked: dapRightPanel.push(baseMasterNodePanel)
            }


            Text
            {
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor
                font: mainFont.dapFont.bold14
                color: currTheme.white
                text: qsTr("Last actions")
            }
        }

        // Preloader
        ColumnLayout
        {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 16 * guiApp.scaleFactor
            visible: walletModelList.count > 0 && networkModel.count ? !txExplorerModule.statusInit : false

            Item{Layout.fillHeight: true}

            DapLoadIndicator
            {
                Layout.alignment: Qt.AlignHCenter

                indicatorSize: 64 * guiApp.scaleFactor
                countElements: 8
                elementSize: 10 * guiApp.scaleFactor

                running: !txExplorerModule.statusInit
            }


            Text
            {
                Layout.alignment: Qt.AlignHCenter

                font: mainFont.dapFont.medium16
                color: currTheme.white
                text: qsTr("Last Actions data loading...")
            }
            Item{Layout.fillHeight: true}
        }

        // Body
        ListView
        {
            id: lastActionsView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: modelHistory
            ScrollBar.vertical: ScrollBar {
                active: true
            }
            visible: txExplorerModule.statusInit

            section.property: "date"
            section.criteria: ViewSection.FullString
            section.delegate: delegateSection

            delegate:
                Item
            {
                width: lastActionsView.width

                height: 67 * guiApp.scaleFactor

                RowLayout
                {
                    anchors.fill: parent
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    Item
                    {
                        Layout.fillHeight: true
                        Layout.fillWidth: true

                        Text
                        {
                            text: network
                            color: currTheme.white
                            font: mainFont.dapFont.regular11
                            elide: Text.ElideRight
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 7
                        }

                        Text
                        {
                            id: statusText
                            text: tx_status === "ACCEPTED" || tx_status === "PROCESSING" ? status : "Declined"
                            color: text === "Sent" ?      currTheme.orange :
                                   text === "Pending" ?   currTheme.darkYellow :
                                   text === "Error" ||
                                   text === "Declined" ?  currTheme.red :
                                   text === "Received"  ? currTheme.lightGreen :
                                   text === "Queued"    ? currTheme.textColorLightBlue :
                                   text === "Exchange"  ? currTheme.coral :
                                   text === "Poll Create"  ? currTheme.yellowHistoryStatus :
                                   text === "Poll Vote" ? currTheme.yellowHistoryStatus :
                                   text === "Unknown"   ? currTheme.mainButtonColorNormal0 :
                                                          currTheme.white

                            font: mainFont.dapFont.regular12
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 24 * guiApp.scaleFactor
                        }

                        Text
                        {
                            id: timestamp
                            text: qsTr("Timestamp:")
                            color: currTheme.gray
                            font: mainFont.dapFont.regular11
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 42 * guiApp.scaleFactor
                        }

                        Text
                        {
                            text: time
                            color: currTheme.white
                            font: mainFont.dapFont.regular11
                            anchors.left: timestamp.right
                            anchors.top: timestamp.top
                            anchors.leftMargin: 4 * guiApp.scaleFactor
                        }

                        DapBigText
                        {
                            id: x_text
                            visible: x_value !== ""

                            property string sign: x_direction === "to"? "- " : "+ "
                            width: 160 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: sign + x_value + " " + x_token
                            textFont: mainFont.dapFont.regular13
                            anchors.right: copyBtn.left
                            anchors.top: val.bottom
                            anchors.rightMargin: 3 * guiApp.scaleFactor
                            anchors.topMargin: 2 * guiApp.scaleFactor
                        }

                        DapCopyButton
                        {
                            visible: x_text.visible
                            popupText: qsTr("Value copied")
                            anchors.right: parent.right
                            anchors.top: val.bottom
                            anchors.topMargin: 2 * guiApp.scaleFactor
                            onCopyClicked: {
                                clipboard.setText(x_value)
                            }
                        }

                        DapBigText
                        {
                            property string sign: direction === "to"? "- " : "+ "
                            id: val
                            width: 160 * guiApp.scaleFactor
                            height: !x_text.visible ? 20 * guiApp.scaleFactor : 14 * guiApp.scaleFactor
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: sign + value + " " + token
                            textFont: mainFont.dapFont.regular13
                            anchors.right: copyBtn.left
                            anchors.top: parent.top
                            anchors.rightMargin: 3 * guiApp.scaleFactor
                            anchors.topMargin: !x_text.visible ? 13 * guiApp.scaleFactor : 6 * guiApp.scaleFactor
                        }

                        DapCopyButton
                        {
                            id: copyBtn
                            popupText: qsTr("Value copied")
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.topMargin: !x_text.visible ? 13 * guiApp.scaleFactor : 5 * guiApp.scaleFactor
                            onCopyClicked: {
                                clipboard.setText(value)
                            }
                        }

                        DapTextWithList
                        {
                            ListModel
                            {
                                id: model_tooltip
                                Component.onCompleted:
                                {
                                    append ({
                                                name: qsTr("Fee: "),
                                                number: fee_net ,
                                                token_name: fee_token
                                            })
                                    append ({
                                                name: qsTr("Validator fee: "),
                                                number: fee,
                                                token_name: fee_token
                                            })
                                    if(m_value !== "0.0" && m_value !== "")
                                    {
                                        var str = m_direction === "from" ? "+" : "-"
                                        str += " "+ m_value
                                        append ({
                                                    name: m_direction === "from" ? qsTr("Deposited: ") : qsTr("Burning: "),
                                                    number: str,
                                                    token_name: m_token
                                                })
                                    }
                                }
                            }

                            alwaysHoverShow: true
                            height: 15 * guiApp.scaleFactor
                            textColor: currTheme.lime
                            textHoverColor: currTheme.orange
                            horizontalAlign: Qt.AlignRight
                            verticalAlign: Qt.AlignVCenter
                            fullText: qsTr("Details")
                            textAndMenuFont: mainFont.dapFont.regular12
                            listView.model: model_tooltip
                            width: 40 * guiApp.scaleFactor
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.topMargin: 42 * guiApp.scaleFactor
                        }
                    }

                    DapToolTipInfo
                    {
                        property string normalIcon: statusText.text === "Queued" ? pathResources + pathTheme + "/icons/other/delete_button.svg"
                                                                                 : pathResources + pathTheme + "/icons/other/browser.svg"

                        property string hoverIcon: statusText.text === "Queued" ?  pathResources + pathTheme + "/icons/other/delete_button_hover.svg"
                                                                                :  pathResources + pathTheme + "/icons/other/browser_hover.svg"

                        property string disabledIcon: pathResources + pathTheme + "/icons/other/browser_disabled.svg"

                        id: explorerIcon
                        Layout.preferredHeight: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                        Layout.preferredWidth: statusText.text === "Queued" ? 16 * guiApp.scaleFactor : 18 * guiApp.scaleFactor
                        contentText: statusText.text === "Queued" ? qsTr("Remove") : qsTr("Explorer")

                        toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                        toolTip.x: -toolTip.width/2 + 8 * guiApp.scaleFactor

                        enabled: statusText.text === "Queued" ? true : tx_status === "DECLINED" || tx_status === "PROCESSING" ? false :
                                  network !== "private"?
                                  true : false

                        indicatorSrcNormal: statusText.text === "Queued" ? normalIcon : tx_status === "DECLINED"  || tx_status === "PROCESSING" ? disabledIcon :
                                                network !== "private"?
                                                normalIcon : disabledIcon

                        indicatorSrcHover: statusText.text === "Queued" ? hoverIcon : tx_status === "DECLINED"   || tx_status === "PROCESSING" ? disabledIcon :
                                                network !== "private"?
                                                hoverIcon : disabledIcon

                        onClicked:
                        {
                            if(statusText.text === "Queued")
                            {
                                var transaction = {"network": network,
                                                     "wallet_address": wallet_addr,
                                                     "queueHash": queue_hash}
                                    txExplorerModule.tryRemoveTransactions(transaction)
                            }
                            else
                            {
                                Qt.openUrlExternally("https://explorer.cellframe.net/transaction/" + network + "/" + tx_hash)
                            }
                        }
                    }
                }

                Rectangle
                {
                    width: parent.width
                    height: 1 * guiApp.scaleFactor
                    color: currTheme.mainBackground
                    anchors.bottom: parent.bottom
                }
            }
        }
    }

    Component
    {
        id: delegateSection
        Rectangle
        {
            height: 30 * guiApp.scaleFactor
            width: parent.width
            color: currTheme.mainBackground

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                verticalAlignment: Qt.AlignVCenter
                horizontalAlignment: Qt.AlignLeft
                color: currTheme.white
                text: dateWorker.getDateString(section)
                font: mainFont.dapFont.medium12
            }
        }
    }

    Component.onCompleted:
    {
        modelHistory.setNetworkFilter(nodeMasterModule.currentNetwork)
        modelHistory.setLastActions(true)
        lastHistoryLength = 0
        // txExplorerModule.updateHistory(true)
    }

    Component.onDestruction:
    {
        modelHistory.setNetworkFilter("All")
        modelHistory.setLastActions(false)
    }
}
