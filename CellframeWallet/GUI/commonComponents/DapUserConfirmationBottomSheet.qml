import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import qmlclipboard 1.0
import "qrc:/widgets"

/**
 * DapUserConfirmationBottomSheet - Universal confirmation sheet (vertical/mobile mode)
 * 
 * Generic bottom sheet for any user confirmation.
 * Caller provides data and callbacks.
 * 
 * Usage:
 *   sheet.setData(data, onConfirm, onCancel)
 *   dapBottomPopup.show(sheet)
 */
Item {
    id: root
    
    // ==================== PROPERTIES ====================
    
    property var confirmationData: null
    
    // Callbacks - set by caller
    property var onConfirm: null  // function()
    property var onCancel: null   // function()
    
    // Sheet properties
    property real heightForm: 480 * guiApp.scaleFactor
    
    signal animationStopped
    signal closedClicked
    
    // ==================== PAGE ====================
    
    Page {
        id: sheetRoot
        hoverEnabled: true
        
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: heightForm
        
        background: Rectangle {
            color: currTheme.mainBackground
            radius: 30
            border.width: 1 * guiApp.scaleFactor
            border.color: currTheme.reflectionLight
            
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                color: currTheme.mainBackground
            }
            Rectangle {
                width: 30 * guiApp.scaleFactor
                height: 30 * guiApp.scaleFactor
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                color: currTheme.mainBackground
            }
        }
        
        // Header - just handle bar, content has its own header
        Rectangle {
            id: headerRect
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 20 * guiApp.scaleFactor
            color: "transparent"
            
            // Handle bar
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 12 * guiApp.scaleFactor
                width: 40 * guiApp.scaleFactor
                height: 4 * guiApp.scaleFactor
                radius: 2 * guiApp.scaleFactor
                color: currTheme.gray
                opacity: 0.5
            }
        }
        
        // Content
        DapUserConfirmationPopupContent {
            id: content
            anchors.top: headerRect.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 8 * guiApp.scaleFactor
            
            confirmationData: root.confirmationData
            showHandleBar: false
            showCloseButton: true
            showModeToggle: true
            contentMargin: 8 * guiApp.scaleFactor
            bottomPadding: 32 * guiApp.scaleFactor
            
            onConfirmClicked: root.handleConfirm()
            onCancelClicked: root.handleCancel()
            onCloseClicked: root.handleCancel()
        }
    }
    
    // ==================== HANDLERS ====================
    
    function handleConfirm() {
        console.log("[ConfirmationSheet] Confirm clicked")
        var callback = onConfirm
        popSheet()
        if (typeof callback === "function") {
            callback()
        }
    }
    
    function handleCancel() {
        console.log("[ConfirmationSheet] Cancel clicked")
        var callback = onCancel
        root.closedClicked()
        popSheet()
        if (typeof callback === "function") {
            callback()
        }
    }
    
    function popSheet() {
        if (typeof dapBottomPopup !== "undefined" && dapBottomPopup) {
            dapBottomPopup.pop()
        }
    }
    
    // ==================== PUBLIC API ====================
    
    /**
     * Set data and callbacks
     */
    function setData(data, confirmCallback, cancelCallback) {
        console.log("[ConfirmationSheet] setData called")
        confirmationData = data
        onConfirm = confirmCallback || null
        onCancel = cancelCallback || null
        content.setData(data)
    }
    
    function reset() {
        confirmationData = null
        onConfirm = null
        onCancel = null
        content.reset()
    }
    
    // Legacy compatibility
    Connections {
        target: typeof dapServiceController !== "undefined" ? dapServiceController : null
        function onWebTransactionSuccessSignal(isSuccess) {
            if (typeof dapBottomPopup !== "undefined" && dapBottomPopup) {
                dapBottomPopup.hide()
            }
        }
    }
}
