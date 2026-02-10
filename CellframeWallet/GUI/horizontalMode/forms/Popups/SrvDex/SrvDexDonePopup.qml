import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard 1.0
import "qrc:/widgets"
import "../../controls"
import "../Transactions"

BasePopupTransaction
{
    id: root

    property string verifyIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/verify_icon_88.svg"
    property string queueIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/queue_icon_88.svg"
    property string errorIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/no_verify_icon_88.svg"

    // Scenario types:
    // "orderCreated" - order created
    // "tradeExecuted" - trade executed
    // "cancelled" - order cancelled
    // "cancelledAll" - all orders cancelled
    // "migrated" - order migrated
    // "error" - operation failed
    property string scenario: "orderCreated"
    property bool isQueue: false
    property string txHash: ""
    property string errorMessage: ""
    property string customTitle: ""

    // Signals for navigation
    signal goToMyOrders()
    signal goToTradeHistory()

    titleText: ""
    showHeader: false
    widthFrame: 370 * guiApp.scaleFactor
    verticalScrollMode: ScrollBar.AlwaysOff

    onShowSignal:
    {
        if (!savedData)
            return

        errorMessage = ""
        customTitle = ""
        isQueue = savedData.isQueue === true

        // Error state
        if (savedData.status === false)
        {
            scenario = "error"
            errorMessage = savedData.errorMessage || qsTr("Unknown error")
            txHash = ""
            return
        }

        txHash = savedData.txHash || savedData.hash || savedData.idQueue || ""

        // New pattern: explicit scenario
        if (savedData.scenario)
        {
            scenario = savedData.scenario
            if (savedData.mainMessage)
                customTitle = savedData.mainMessage
            return
        }

        // Legacy pattern: map operationType to scenario
        var op = savedData.operationType || ""
        switch (op)
        {
            case "cancel":
            case "cancelLegacy":
                scenario = "cancelled"
                break
            case "cancelAll":
                scenario = "cancelledAll"
                break
            case "migrate":
                scenario = "migrated"
                break
            default:
                scenario = "orderCreated"
                break
        }

        if (savedData.mainMessage)
            customTitle = savedData.mainMessage
    }

    onHideSignal:
    {
        scenario = "orderCreated"
        isQueue = false
        txHash = ""
        errorMessage = ""
        customTitle = ""
    }

    content: Item
    {
        implicitWidth: 370 * guiApp.scaleFactor
        implicitHeight: scenario === "error"
            ? mainColumnLayout.implicitHeight + 32 * guiApp.scaleFactor
            : (txHash === "" ? 292 * guiApp.scaleFactor : 324 * guiApp.scaleFactor)

        ColumnLayout
        {
            id: mainColumnLayout
            anchors.fill: parent
            anchors.margins: 16 * guiApp.scaleFactor
            spacing: 40 * guiApp.scaleFactor  // gap between content block and buttons

            // Content block (icon + text + hash)
            ColumnLayout
            {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: 8 * guiApp.scaleFactor

                // Status icon
                DapImageLoader
                {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 40 * guiApp.scaleFactor
                    innerWidth: 88 * guiApp.scaleFactor
                    innerHeight: 88 * guiApp.scaleFactor
                    source:
                    {
                        if (scenario === "error") return errorIconSrc
                        if (isQueue) return queueIconSrc
                        return verifyIconSrc
                    }
                }

                // Title text
                Text
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48 * guiApp.scaleFactor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font: mainFont.dapFont.semiBold18
                    wrapMode: Text.WordWrap
                    color: currTheme.white
                    text:
                    {
                        if (customTitle !== "")
                            return customTitle

                        if (scenario === "error")
                            return qsTr("Error")

                        var action = ""
                        switch(scenario)
                        {
                            case "orderCreated": action = qsTr("Order Created"); break
                            case "tradeExecuted": action = qsTr("Trade Executed"); break
                            case "cancelled": action = qsTr("Order Cancelled"); break
                            case "cancelledAll": action = qsTr("Orders Cancelled"); break
                            case "migrated": action = qsTr("Order Migrated"); break
                            default: action = qsTr("Success"); break
                        }

                        if (isQueue)
                        {
                            switch(scenario)
                            {
                                case "orderCreated": return qsTr("Order Creation\nQueued!")
                                case "tradeExecuted": return qsTr("Trade\nQueued!")
                                case "cancelled": return qsTr("Cancellation\nQueued!")
                                case "cancelledAll": return qsTr("Cancelled All\nQueued!")
                                case "migrated": return qsTr("Migration\nQueued!")
                                default: return action + "\n" + qsTr("Queued!")
                            }
                        }

                        return action + "\n" + qsTr("Successfully!")
                    }
                }

                // Error message
                Text
                {
                    Layout.fillWidth: true
                    visible: scenario === "error" && errorMessage !== ""
                    horizontalAlignment: Text.AlignHCenter
                    font: mainFont.dapFont.medium14
                    wrapMode: Text.WordWrap
                    color: currTheme.gray
                    text: errorMessage
                }

                // Hash row (only for success with hash)
                RowLayout
                {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: 24 * guiApp.scaleFactor
                    visible: scenario !== "orderQueued" && scenario !== "error" && txHash !== ""
                    spacing: 0

                    // "Hash:" label
                    Text
                    {
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.gray
                        text: qsTr("Hash:")
                    }

                    // Hash value
                    Text
                    {
                        Layout.leftMargin: 4 * guiApp.scaleFactor
                        font: mainFont.dapFont.semiBold15
                        color: hashMouseArea.containsMouse
                            ? Qt.lighter(currTheme.primaryPurple, 1.2)
                            : currTheme.primaryPurple
                        text: formatHash(txHash)
                        verticalAlignment: Text.AlignVCenter

                        MouseArea
                        {
                            id: hashMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: copyHashToClipboard()

                            DapCustomToolTip
                            {
                                parent: hashMouseArea
                                bottomRect.visible: false
                                visible: hashMouseArea.containsMouse
                                contentText: txHash
                            }
                        }
                    }

                    // Copy button
                    Image
                    {
                        Layout.leftMargin: 4 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignVCenter
                        width: 16 * guiApp.scaleFactor
                        height: 16 * guiApp.scaleFactor
                        source: copyMouseArea.containsMouse
                            ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg"
                            : pathResources + pathTheme + "/icons/other/copy_small.svg"
                        fillMode: Image.PreserveAspectFit

                        MouseArea
                        {
                            id: copyMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: copyHashToClipboard()
                        }
                    }
                }
            }

            // Bottom buttons (338px width = 370 - 16*2)
            RowLayout
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                spacing: 16 * guiApp.scaleFactor

                // Done button
                Rectangle
                {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    color: doneMouseArea.containsMouse
                        ? Qt.darker(currTheme.primaryPurple, 1.1)
                        : currTheme.primaryPurple
                    radius: 4 * guiApp.scaleFactor

                    Text
                    {
                        anchors.centerIn: parent
                        text: qsTr("Done")
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.primaryBlack
                    }

                    MouseArea
                    {
                        id: doneMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            if (txHash !== "")
                            {
                                copyHashToClipboard()
                            }
                            root.hide()
                        }
                    }
                }

                // Navigation button
                Rectangle
                {
                    visible: scenario !== "error"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36 * guiApp.scaleFactor
                    color: navMouseArea.containsMouse
                        ? Qt.darker(currTheme.primaryPurple, 1.1)
                        : currTheme.primaryPurple
                    radius: 4 * guiApp.scaleFactor

                    Text
                    {
                        anchors.centerIn: parent
                        text: scenario === "tradeExecuted"
                            ? qsTr("View trade history")
                            : qsTr("View orders")
                        font: mainFont.dapFont.semiBold14
                        color: currTheme.primaryBlack
                    }

                    MouseArea
                    {
                        id: navMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked:
                        {
                            if (scenario === "tradeExecuted")
                            {
                                root.goToTradeHistory()
                            }
                            else
                            {
                                root.goToMyOrders()
                            }
                            root.hide()
                        }
                    }
                }
            }
        }
    }

    function formatHash(hash)
    {
        if (!hash || hash.length < 16)
            return hash
        return hash.substring(0, 6) + "..." + hash.substring(hash.length - 5)
    }

    function copyHashToClipboard()
    {
        if (txHash !== "")
        {
            copyText(qsTr("Hash copied"), txHash)
        }
    }
}
