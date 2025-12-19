import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import qmlclipboard 1.0

/**
 * DapUserConfirmationPopupContent - Universal confirmation content
 * 
 * Simple generic UI for any user confirmation:
 * - Transactions, session proposals, quota settings, pairing, etc.
 * 
 * Just displays data passed in, emits signals on user action.
 * Caller decides what to do with the response.
 * 
 * Data format:
 * {
 *     head: "Title",
 *     body: [{ name: "Field:", info: "value", copyButton: true, additionalInfo: "unit" }],
 *     rawParams: {},  // optional - for technical view
 *     confirmText: "Confirm",  // optional
 *     cancelText: "Cancel"     // optional
 * }
 */
ColumnLayout {
    id: root
    
    // ==================== PROPERTIES ====================
    
    property var confirmationData: null
    
    // Display mode: "details" or "technical"
    property string displayMode: "details"
    
    // UI customization
    property bool showHandleBar: false
    property bool showCloseButton: true
    property bool showModeToggle: true
    property real contentMargin: 16 * guiApp.scaleFactor
    property real bottomPadding: 24 * guiApp.scaleFactor
    
    // ==================== SIGNALS ====================
    
    signal confirmClicked()
    signal cancelClicked()
    signal closeClicked()
    
    spacing: 0
    
    // ==================== INTERNAL ====================
    
    QMLClipboard { id: clipboard }
    
    // Computed from data
    readonly property string title: confirmationData && confirmationData.head ? confirmationData.head : ""
    readonly property var bodyItems: confirmationData && confirmationData.body ? confirmationData.body : []
    readonly property bool hasRawParams: confirmationData !== null && confirmationData !== undefined && confirmationData.rawParams !== undefined
    readonly property string confirmText: confirmationData && confirmationData.confirmText ? confirmationData.confirmText : qsTr("Confirm")
    readonly property string cancelText: confirmationData && confirmationData.cancelText ? confirmationData.cancelText : qsTr("Cancel")
    
    // ==================== HEADER ====================
    
    // Handle bar (for mobile)
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 12 * guiApp.scaleFactor
        width: 40 * guiApp.scaleFactor
        height: 4 * guiApp.scaleFactor
        radius: 2 * guiApp.scaleFactor
        color: currTheme.gray
        opacity: 0.5
        visible: root.showHandleBar === true
    }
    
    // Header row with title and close button
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 48 * guiApp.scaleFactor
        
        // Title "Action required" (center)
        Text {
            anchors.centerIn: parent
            text: qsTr("Action required")
            font: mainFont.dapFont.medium16
            color: currTheme.white
        }
        
        // Close button (right)
        Rectangle {
            visible: root.showCloseButton === true
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: contentMargin
            width: 28 * guiApp.scaleFactor
            height: 28 * guiApp.scaleFactor
            radius: 14 * guiApp.scaleFactor
            color: closeArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
            
            Text {
                anchors.centerIn: parent
                text: "✕"
                font.pixelSize: 14 * guiApp.scaleFactor
                color: closeArea.containsMouse ? currTheme.lime : currTheme.gray
            }
            
            MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.closeClicked()
            }
        }
    }
    
    // ==================== MODE TOGGLE + DESCRIPTION ====================
    
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: contentMargin
        Layout.rightMargin: contentMargin
        Layout.topMargin: 4 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor
        
        // Mode toggle button
        Rectangle {
            id: modeToggleBtn
            visible: root.showModeToggle === true && hasRawParams
            width: modeToggleRow.implicitWidth + 16 * guiApp.scaleFactor
            height: 26 * guiApp.scaleFactor
            radius: 13 * guiApp.scaleFactor
            color: modeToggleArea.containsMouse ? currTheme.rowHover : currTheme.mainBackground
            border.color: currTheme.border
            border.width: 1
            
            Row {
                id: modeToggleRow
                anchors.centerIn: parent
                spacing: 6 * guiApp.scaleFactor
                
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: displayMode === "technical" ? "{ }" : "≡"
                    font.pixelSize: 12 * guiApp.scaleFactor
                    font.bold: true
                    color: currTheme.gray
                }
                
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: displayMode === "technical" ? qsTr("Technical") : qsTr("Details")
                    font: mainFont.dapFont.medium11
                    color: currTheme.gray
                }
            }
            
            MouseArea {
                id: modeToggleArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: displayMode = displayMode === "details" ? "technical" : "details"
            }
        }
        
        // Operation description (e.g., "Token transfer")
        Text {
            Layout.fillWidth: true
            text: title
            font: mainFont.dapFont.regular14
            color: currTheme.white
            elide: Text.ElideRight
        }
    }
    
    // ==================== DETAILS VIEW ====================
    
    ScrollView {
        id: detailsView
        visible: displayMode === "details" && bodyItems.length > 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 20 * guiApp.scaleFactor
        Layout.leftMargin: contentMargin * 2
        Layout.rightMargin: contentMargin * 2
        Layout.bottomMargin: 16 * guiApp.scaleFactor
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        
        ColumnLayout {
            width: detailsView.availableWidth
            spacing: 8 * guiApp.scaleFactor
            
            Repeater {
                model: bodyItems
                
                delegate: RowLayout {
                    property var itemData: modelData
                    Layout.fillWidth: true
                    spacing: 4 * guiApp.scaleFactor
                    
                    // Name
                    Text {
                        Layout.minimumWidth: 95 * guiApp.scaleFactor
                        Layout.maximumWidth: 95 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignTop
                        text: itemData && itemData.name ? itemData.name : ""
                        font: mainFont.dapFont.medium13
                        color: currTheme.gray
                    }
                    
                    // Value
                    Text {
                        Layout.fillWidth: true
                        text: itemData && itemData.info !== null && itemData.info !== undefined ? String(itemData.info) : ""
                        font: mainFont.dapFont.regular13
                        color: (itemData && itemData.copyButton) ? (valueArea.containsMouse ? currTheme.lime : currTheme.white) : currTheme.white
                        wrapMode: Text.WrapAnywhere
                        
                        MouseArea {
                            id: valueArea
                            anchors.fill: parent
                            enabled: itemData && itemData.copyButton === true
                            hoverEnabled: enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (itemData && itemData.info) {
                                    clipboard.setText(String(itemData.info))
                                    if (typeof showInfoNotification === "function") {
                                        showInfoNotification(qsTr("Copied"), "check_icon.png")
                                    }
                                }
                            }
                        }
                    }
                    
                    // Additional info
                    Text {
                        visible: itemData && itemData.additionalInfo && itemData.additionalInfo !== ""
                        Layout.maximumWidth: 100 * guiApp.scaleFactor
                        text: itemData && itemData.additionalInfo ? itemData.additionalInfo : ""
                        font: mainFont.dapFont.regular13
                        color: currTheme.gray
                        elide: Text.ElideRight
                    }
                    
                    // Copy button
                    Rectangle {
                        visible: itemData && itemData.copyButton === true
                        Layout.preferredWidth: 20 * guiApp.scaleFactor
                        Layout.preferredHeight: 20 * guiApp.scaleFactor
                        radius: 4 * guiApp.scaleFactor
                        color: copyBtnArea.containsMouse ? currTheme.rowHover : "transparent"
                        
                        Text {
                            anchors.centerIn: parent
                            text: "⎘"
                            font.pixelSize: 14 * guiApp.scaleFactor
                            color: copyBtnArea.containsMouse ? currTheme.lime : currTheme.gray
                        }
                        
                        MouseArea {
                            id: copyBtnArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (itemData && itemData.info) {
                                    clipboard.setText(String(itemData.info))
                                    if (typeof showInfoNotification === "function") {
                                        showInfoNotification(qsTr("Copied"), "check_icon.png")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // Empty body - show message
    Item {
        visible: displayMode === "details" && bodyItems.length === 0
        Layout.fillHeight: true
        Layout.fillWidth: true
        
        Text {
            anchors.centerIn: parent
            text: confirmationData === null ? "" : qsTr("No details available")
            font: mainFont.dapFont.regular14
            color: currTheme.gray
        }
    }
    
    // ==================== TECHNICAL VIEW ====================
    // Simple JSON view with full session and operation data
    
    Rectangle {
        id: technicalView
        visible: displayMode === "technical" && hasRawParams
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 12 * guiApp.scaleFactor
        Layout.leftMargin: contentMargin
        Layout.rightMargin: contentMargin
        Layout.bottomMargin: 16 * guiApp.scaleFactor
        color: currTheme.rowHover
        radius: 8 * guiApp.scaleFactor
        
        // Copy button
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8 * guiApp.scaleFactor
            z: 1
            width: 28 * guiApp.scaleFactor
            height: 28 * guiApp.scaleFactor
            radius: 4 * guiApp.scaleFactor
            color: copyJsonArea.containsMouse ? currTheme.mainBackground : "transparent"
            
            Text {
                anchors.centerIn: parent
                text: "⎘"
                font.pixelSize: 14 * guiApp.scaleFactor
                color: copyJsonArea.containsMouse ? currTheme.lime : currTheme.gray
            }
            
            MouseArea {
                id: copyJsonArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    clipboard.setText(jsonText.text)
                    if (typeof showInfoNotification === "function") {
                        showInfoNotification(qsTr("Copied"), "check_icon.png")
                    }
                }
            }
        }
        
        // JSON content
        ScrollView {
            anchors.fill: parent
            anchors.margins: 10 * guiApp.scaleFactor
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            
            TextArea {
                id: jsonText
                width: parent.width
                text: hasRawParams ? JSON.stringify(confirmationData.rawParams, null, 2) : "{}"
                readOnly: true
                font.family: "monospace"
                font.pixelSize: 11 * guiApp.scaleFactor
                color: currTheme.white
                wrapMode: Text.WrapAnywhere
                background: Item {}
                selectByMouse: true
            }
        }
    }
    
    // ==================== BUTTONS ====================
    
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: contentMargin
        Layout.rightMargin: contentMargin
        Layout.bottomMargin: bottomPadding
        Layout.topMargin: 16 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor
        
        DapButton {
            id: cancelButton
            Layout.fillWidth: true
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: root.cancelText
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            colorBackgroundNormal: currTheme.mainBackground
            colorBackgroundHover: currTheme.rowHover
            onClicked: root.cancelClicked()
        }
        
        DapButton {
            id: confirmButton
            Layout.fillWidth: true
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            textButton: root.confirmText
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter
            onClicked: root.confirmClicked()
        }
    }
    
    // ==================== PUBLIC API ====================
    
    function setData(data) {
        confirmationData = data
        displayMode = "details"
    }
    
    function reset() {
        confirmationData = null
        displayMode = "details"
    }
    
    function setButtonsEnabled(enabled) {
        confirmButton.enabled = enabled
        cancelButton.enabled = enabled
    }
}
