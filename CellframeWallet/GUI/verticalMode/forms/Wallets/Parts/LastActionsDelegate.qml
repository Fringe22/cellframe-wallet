import QtQuick 2.0
import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"


Item{
    width: transactionListView.width
    height: transactionListView.heightDelegate
    // visible: currentIndex <= 15

    Item
    {
        anchors.fill: parent
        anchors.leftMargin: 16 * guiApp.scaleFactor
        anchors.rightMargin: 16 * guiApp.scaleFactor

        RowLayout
        {
            anchors.fill: parent
            anchors.rightMargin: 6 * guiApp.scaleFactor
            anchors.leftMargin: 16 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            ColumnLayout
            {
                Layout.fillHeight: true
                Layout.fillWidth: true
                spacing: 3 * guiApp.scaleFactor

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
                    visible: direction !== "from" && 
                             (status === "Sent" || status === "Queued") && 
                             fee !== undefined &&
                             fee !== "" &&
                             address !== "Reward"
                    Layout.fillWidth: true
                    height: 15 * guiApp.scaleFactor
                    textColor: currTheme.gray
                    horizontalAlign: Qt.AlignRight
                    verticalAlign: Qt.AlignVCenter
                    fullText: qsTr("fee: ") + fee + " " + fee_token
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

        Rectangle
        {
            width: parent.width
            height: 1 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            anchors.bottom: parent.bottom
        }
    }
}

