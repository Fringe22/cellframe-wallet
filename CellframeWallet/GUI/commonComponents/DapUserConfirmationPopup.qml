import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

/**
 * DapUserConfirmationPopup - Universal confirmation popup (horizontal/desktop mode)
 * 
 * Generic popup for any user confirmation.
 * Caller provides data and callbacks.
 */
Popup {
    id: root
    
    // ==================== PROPERTIES ====================
    
    property var confirmationData: ({})
    
    // Callbacks - set by caller
    property var onConfirm: null  // function()
    property var onCancel: null   // function()
    
    width: 420 * guiApp.scaleFactor
    height: 500 * guiApp.scaleFactor
    
    parent: Overlay.overlay
    x: (parent.width - width) * 0.5
    y: (parent.height - height) * 0.5
    
    modal: true
    closePolicy: Popup.NoAutoClose
    
    // ==================== BACKGROUND ====================
    
    background: Rectangle {
        color: currTheme.secondaryBackground
        radius: 16 * guiApp.scaleFactor
        border.width: 1
        border.color: currTheme.border
    }
    
    // ==================== CONTENT ====================
    
    contentItem: DapUserConfirmationPopupContent {
        id: content
        
        confirmationData: root.confirmationData
        showHandleBar: false
        showCloseButton: true
        showModeToggle: true
        contentMargin: 16 * guiApp.scaleFactor
        bottomPadding: 24 * guiApp.scaleFactor
        
        onConfirmClicked: root.handleConfirm()
        onCancelClicked: root.handleCancel()
        onCloseClicked: root.handleCancel()
    }
    
    // ==================== HANDLERS ====================
    
    function handleConfirm() {
        root.close()
        if (typeof onConfirm === "function") {
            onConfirm()
        }
    }
    
    function handleCancel() {
        root.close()
        if (typeof onCancel === "function") {
            onCancel()
        }
    }
    
    // ==================== PUBLIC API ====================
    
    /**
     * Show confirmation popup
     * 
     * @param data - { head, body, rawParams, confirmText, cancelText }
     * @param confirmCallback - function to call on confirm
     * @param cancelCallback - function to call on cancel (optional)
     */
    function show(data, confirmCallback, cancelCallback) {
        confirmationData = data || {}
        onConfirm = confirmCallback || null
        onCancel = cancelCallback || null
        content.setData(data)
        root.open()
    }
    
    /**
     * Legacy API - openWithData for UI transactions
     */
    function openWithData(data) {
        show(data, function() {
            modulesController.userTransactionApproved(true)
        }, function() {
            modulesController.userTransactionApproved(false)
        })
    }
    
    function reset() {
        confirmationData = {}
        onConfirm = null
        onCancel = null
        content.reset()
    }
}
