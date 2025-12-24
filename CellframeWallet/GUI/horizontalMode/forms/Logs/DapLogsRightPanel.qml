import QtQuick
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.5
import "qrc:/widgets"


Page {
    id: logsRightPanel
    
    // Popup for displaying full JSON details
    property var selectedEntryJson: ""

    background: Rectangle {
        color: "transparent"
    }

    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        // Header
        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor

                Text
                {
                    Layout.fillWidth: true
                    font: mainFont.dapFont.bold14
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: qsTr("Command History")
                }
                
                // Refresh button
                DapButton {
                    implicitWidth: 32 * guiApp.scaleFactor
                    implicitHeight: 32 * guiApp.scaleFactor
                    textButton: "⟳"
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    onClicked: commandHistoryModel.refresh()
                    
                    DapCustomToolTip {
                        contentText: qsTr("Refresh history")
                    }
                }
            }
        }

        // Subheader with count
        Rectangle
        {
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                
                Text
                {
                    Layout.fillWidth: true
                    font: mainFont.dapFont.medium12
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: qsTr("Recent command executions") + " (" + commandHistoryModel.count + ")"
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: commandHistoryModel.count === 0
            
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12 * guiApp.scaleFactor
                
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "📋"
                    font.pixelSize: 48 * guiApp.scaleFactor
                    color: currTheme.gray
                }
                
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("No command history yet")
                    font: mainFont.dapFont.medium14
                    color: currTheme.gray
                }
                
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Commands will appear here as they execute")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    opacity: 0.7
                }
            }
        }

        // History list
        ListView
        {
            id: historyListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: commandHistoryModel.count > 0
            model: commandHistoryModel
            
            ScrollBar.vertical: ScrollBar {
                active: true
            }

            delegate: Rectangle {
                id: delegateRoot
                width: historyListView.width
                height: delegateContent.implicitHeight + 26 * guiApp.scaleFactor
                color: delegateMouseArea.containsMouse ? Qt.rgba(currTheme.white.r, currTheme.white.g, currTheme.white.b, 0.05) : "transparent"
                
                MouseArea {
                    id: delegateMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        selectedEntryJson = model.fullJson
                        detailPopup.open()
                    }
                }
                
                ColumnLayout {
                    id: delegateContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: 12 * guiApp.scaleFactor
                    spacing: 4 * guiApp.scaleFactor

                    // Command name and time
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        Text
                        {
                            Layout.fillWidth: true
                            text: model.commandName || "Unknown"
                            color: currTheme.white
                            font: mainFont.dapFont.bold14
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                        }

                        Text {
                            text: model.formattedTime || ""
                            color: currTheme.gray
                            font: mainFont.dapFont.regular12
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // Session info
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor

                        // Session source badge
                        Rectangle {
                            visible: model.sessionSource !== ""
                            implicitWidth: sourceText.implicitWidth + 12 * guiApp.scaleFactor
                            implicitHeight: 18 * guiApp.scaleFactor
                            radius: 4 * guiApp.scaleFactor
                            color: getSourceColor(model.sessionSource)
                            
                            Text {
                                id: sourceText
                                anchors.centerIn: parent
                                text: model.sessionSource || "UI"
                                font: mainFont.dapFont.medium10
                                color: currTheme.white
                            }
                        }
                        
                        Text {
                            Layout.fillWidth: true
                            text: model.sessionDisplayName || model.sessionId || "-"
                            color: currTheme.gray
                            font: mainFont.dapFont.regular12
                            elide: Text.ElideMiddle
                        }
                    }

                    // Status row
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16 * guiApp.scaleFactor
                        Layout.rightMargin: 16 * guiApp.scaleFactor
                        spacing: 4 * guiApp.scaleFactor

                        // Status indicator
                        Rectangle {
                            width: 8 * guiApp.scaleFactor
                            height: 8 * guiApp.scaleFactor
                            radius: 4 * guiApp.scaleFactor
                            color: model.statusColor || currTheme.gray
                        }

                        Text {
                            text: model.statusText || "Pending"
                            color: model.statusColor || currTheme.gray
                            font: mainFont.dapFont.regular12
                            horizontalAlignment: Text.AlignLeft
                        }

                        Item { Layout.fillWidth: true }

                        // Duration
                        Text {
                            visible: model.durationMs > 0
                            text: model.durationMs + " ms"
                            color: currTheme.gray
                            font: mainFont.dapFont.regular11
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // Separator
                    Rectangle
                    {
                        Layout.topMargin: 12 * guiApp.scaleFactor
                        Layout.fillWidth: true
                        height: 1 * guiApp.scaleFactor
                        color: currTheme.mainBackground
                    }
                }
            }
        }
    }
    
    // Detail popup
    Popup {
        id: detailPopup
        
        parent: Overlay.overlay
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        width: Math.min(600 * guiApp.scaleFactor, parent.width - 40 * guiApp.scaleFactor)
        height: Math.min(500 * guiApp.scaleFactor, parent.height - 80 * guiApp.scaleFactor)
        
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        
        background: Rectangle {
            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
            border.color: currTheme.mainBackground
            border.width: 1
        }
        
        contentItem: ColumnLayout {
            spacing: 12 * guiApp.scaleFactor
            
            // Header
            RowLayout {
                Layout.fillWidth: true
                
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Command Details")
                    font: mainFont.dapFont.bold16
                    color: currTheme.white
                }
                
                // Copy button
                DapButton {
                    implicitWidth: 80 * guiApp.scaleFactor
                    implicitHeight: 28 * guiApp.scaleFactor
                    textButton: qsTr("Copy")
                    fontButton: mainFont.dapFont.medium12
                    horizontalAligmentText: Text.AlignHCenter
                    onClicked: {
                        // Copy JSON to clipboard
                        if (typeof clipboard !== 'undefined') {
                            clipboard.setText(selectedEntryJson)
                        }
                    }
                }
                
                // Close button
                DapButton {
                    implicitWidth: 28 * guiApp.scaleFactor
                    implicitHeight: 28 * guiApp.scaleFactor
                    textButton: "✕"
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter
                    onClicked: detailPopup.close()
                }
            }
            
            // JSON content
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: currTheme.mainBackground
                radius: 4 * guiApp.scaleFactor
                
                Flickable {
                    id: jsonFlickable
                    anchors.fill: parent
                    anchors.margins: 8 * guiApp.scaleFactor
                    contentWidth: jsonText.paintedWidth
                    contentHeight: jsonText.paintedHeight
                    clip: true
                    
                    ScrollBar.vertical: ScrollBar { active: true }
                    ScrollBar.horizontal: ScrollBar { active: true }
                    
                    TextEdit {
                        id: jsonText
                        width: jsonFlickable.width
                        text: selectedEntryJson
                        font.family: "monospace"
                        font.pixelSize: 11 * guiApp.scaleFactor
                        color: currTheme.white
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.WrapAtWordBoundaryOrAnywhere
                    }
                }
            }
        }
    }
    
    // Helper function to get color for session source
    function getSourceColor(source) {
        switch(source) {
            case "WalletConnect": return "#3B99FC"  // WalletConnect blue
            case "HTTP": return "#8B5CF6"           // Purple
            case "Console": return "#059669"        // Green
            case "UI": return "#6B7280"             // Gray
            default: return currTheme.gray
        }
    }
}
