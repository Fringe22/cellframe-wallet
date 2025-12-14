import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Qt5Compat.GraphicalEffects
import QtQuick.Dialogs
import "qrc:/widgets" as Widgets

/**
 * QR Scanner Popup for mobile devices
 * 
 * Features:
 * - Real-time camera preview with QR detection
 * - Animated scanning frame
 * - Gallery image picker option
 * - Permission handling
 */
Popup {
    id: qrScannerPopup
    
    modal: true
    anchors.centerIn: parent
    width: parent.width
    height: parent.height
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    focus: true
    
    // Handle Android back button - stop camera first, then close
    Shortcut {
        sequence: "Back"
        onActivated: {
            console.log("[QrScanner] Back button pressed, closing scanner...")
            stopCamera()
            cancelled()
            qrScannerPopup.close()
        }
    }
    
    // Also handle Escape key for desktop
    Keys.onEscapePressed: {
        console.log("[QrScanner] Escape pressed, closing scanner...")
        stopCamera()
        cancelled()
        qrScannerPopup.close()
    }
    
    // Properties
    property bool cameraActive: false
    property string detectedUri: ""
    property bool hasPermission: false
    property bool permissionRequested: false
    property bool isProcessing: false
    
    // Signals
    signal qrCodeScanned(string uri)
    signal cancelled()
    
    background: Rectangle {
        color: "#000000"
    }
    
    // Check permission on opening
    onOpened: {
        checkAndRequestPermission()
    }
    
    onClosed: {
        stopCamera()
    }
    
    // Connection for permission result from walletConnectModule
    Connections {
        target: typeof walletConnectModule !== "undefined" ? walletConnectModule : null
        
        function onCameraPermissionResult(granted) {
            console.log("[QrScanner] Permission result:", granted)
            hasPermission = granted
            if (granted && qrScannerPopup.visible) {
                startCamera()
            }
        }
    }
    
    function checkAndRequestPermission() {
        console.log("[QrScanner] Checking camera permission...")
        
        if (typeof walletConnectModule === "undefined") {
            console.log("[QrScanner] walletConnectModule not available")
            hasPermission = false
            permissionRequested = true
            return
        }
        
        // Check if camera is available on this platform
        if (!walletConnectModule.isCameraScannerAvailable()) {
            console.log("[QrScanner] Camera not available on this platform")
            hasPermission = false
            permissionRequested = true
            return
        }
        
        // Check current permission
        if (walletConnectModule.hasCameraPermission()) {
            console.log("[QrScanner] Camera permission already granted")
            hasPermission = true
            permissionRequested = true
            startCamera()
        } else {
            console.log("[QrScanner] Requesting camera permission...")
            permissionRequested = true
            walletConnectModule.requestCameraPermission()
        }
    }
    
    function startCamera() {
        if (!hasPermission) {
            console.log("[QrScanner] No camera permission")
            return
        }
        
        console.log("[QrScanner] Starting camera...")
        cameraActive = true  // This will trigger camera.active = true via binding
        // Delay scan timer start to give camera time to initialize
        scanStartDelay.start()
    }
    
    Timer {
        id: scanStartDelay
        interval: 1500  // Wait 1.5 seconds for camera to initialize
        repeat: false
        onTriggered: {
            console.log("[QrScanner] Starting scan timer, camera ready:", camera.active, "capture ready:", imageCapture.readyForCapture)
            scanTimer.start()
        }
    }
    
    function stopCamera() {
        console.log("[QrScanner] Stopping camera...")
        scanTimer.stop()
        cameraActive = false  // This will trigger camera.active = false via binding
    }
    
    function captureAndProcessFrame() {
        if (!cameraActive || isProcessing)
            return
        
        // Check if camera and capture are ready
        if (!camera.active) {
            console.log("[QrScanner] Camera not active, skipping capture")
            return
        }
        
        if (!imageCapture.readyForCapture) {
            console.log("[QrScanner] ImageCapture not ready, skipping")
            return
        }
        
        isProcessing = true
        imageCapture.captureToFile()
    }
    
    // Camera setup
    MediaDevices {
        id: mediaDevices
    }
    
    Camera {
        id: camera
        cameraDevice: mediaDevices.defaultVideoInput
        active: cameraActive  // Bind to our property
        focusMode: Camera.FocusModeAutoNear
        
        onActiveChanged: {
            console.log("[QrScanner] Camera active changed:", active)
        }
        
        onCameraDeviceChanged: {
            console.log("[QrScanner] Camera device:", cameraDevice.description)
        }
        
        onErrorOccurred: function(error, errorString) {
            console.log("[QrScanner] Camera error:", error, errorString)
            errorText.text = errorString
            errorText.visible = true
            hasPermission = false
        }
    }
    
    ImageCapture {
        id: imageCapture
        
        onReadyForCaptureChanged: {
            console.log("[QrScanner] ImageCapture readyForCapture:", readyForCapture)
        }
        
        onImageSaved: function(id, fileName) {
            // Process captured image with ZXing
            if (typeof walletConnectModule !== "undefined") {
                var uri = walletConnectModule.decodeQRFromImage("file://" + fileName)
                if (uri && uri.startsWith("wc:")) {
                    console.log("[QrScanner] QR detected from capture:", uri.substring(0, 50))
                    handleQrDetected(uri)
                }
            }
            isProcessing = false
        }
        
        onErrorOccurred: function(id, error, message) {
            console.log("[QrScanner] Capture error:", message)
            isProcessing = false
        }
    }
    
    CaptureSession {
        id: captureSession
        camera: camera
        videoOutput: videoOutput
        imageCapture: imageCapture
    }
    
    // Scan timer for periodic frame capture
    Timer {
        id: scanTimer
        interval: 500  // Capture every 500ms for QR detection
        repeat: true
        running: false
        
        onTriggered: captureAndProcessFrame()
    }
    
    // Main content
    Item {
        anchors.fill: parent
        
        // Camera preview
        VideoOutput {
            id: videoOutput
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
        }
        
        // Dark overlay with transparent center (scanning area)
        Item {
            id: scanOverlay
            anchors.fill: parent
            
            // Scanning frame size
            property real frameSize: Math.min(parent.width, parent.height) * 0.7
            property real frameX: (parent.width - frameSize) / 2
            property real frameY: (parent.height - frameSize) / 2 - 40 * guiApp.scaleFactor
            
            // Top dark area
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: scanOverlay.frameY
                color: "#80000000"
            }
            
            // Bottom dark area
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: scanFrame.bottom
                color: "#80000000"
            }
            
            // Left dark area
            Rectangle {
                anchors.top: scanFrame.top
                anchors.bottom: scanFrame.bottom
                anchors.left: parent.left
                width: scanOverlay.frameX
                color: "#80000000"
            }
            
            // Right dark area
            Rectangle {
                anchors.top: scanFrame.top
                anchors.bottom: scanFrame.bottom
                anchors.right: parent.right
                width: scanOverlay.frameX
                color: "#80000000"
            }
            
            // Scanning frame (transparent center with border)
            Rectangle {
                id: scanFrame
                x: scanOverlay.frameX
                y: scanOverlay.frameY
                width: scanOverlay.frameSize
                height: scanOverlay.frameSize
                color: "transparent"
                border.color: "#3b82f6"
                border.width: 2 * guiApp.scaleFactor
                radius: 12 * guiApp.scaleFactor
                
                // Corner decorations
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: "#3b82f6"
                    radius: 2
                }
                
                // Animated scan line
                Rectangle {
                    id: scanLine
                    width: parent.width - 20 * guiApp.scaleFactor
                    height: 2 * guiApp.scaleFactor
                    x: 10 * guiApp.scaleFactor
                    color: "#3b82f6"
                    opacity: 0.8
                    
                    SequentialAnimation on y {
                        loops: Animation.Infinite
                        running: cameraActive
                        
                        NumberAnimation {
                            from: 10 * guiApp.scaleFactor
                            to: scanFrame.height - 12 * guiApp.scaleFactor
                            duration: 2000
                            easing.type: Easing.InOutQuad
                        }
                        NumberAnimation {
                            from: scanFrame.height - 12 * guiApp.scaleFactor
                            to: 10 * guiApp.scaleFactor
                            duration: 2000
                            easing.type: Easing.InOutQuad
                        }
                    }
                }
            }
        }
        
        // Top bar with close button
        Rectangle {
            id: topBar
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 60 * guiApp.scaleFactor + (Qt.platform.os === "ios" ? 44 : 0)  // Safe area for iOS
            color: "#CC000000"
            
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                anchors.topMargin: Qt.platform.os === "ios" ? 44 : 0
                
                // Close button
                Rectangle {
                    Layout.preferredWidth: 40 * guiApp.scaleFactor
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    radius: 20 * guiApp.scaleFactor
                    color: closeArea.pressed ? "#40FFFFFF" : "transparent"
                    
                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        font.pixelSize: 20 * guiApp.scaleFactor
                        color: "white"
                    }
                    
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        onClicked: {
                            cancelled()
                            qrScannerPopup.close()
                        }
                    }
                }
                
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Scan QR Code")
                    font.pixelSize: 16; font.bold: true
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                }
                
                // Placeholder for symmetry
                Item {
                    Layout.preferredWidth: 40 * guiApp.scaleFactor
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                }
            }
        }
        
        // Instructions text
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: scanOverlay.top
            anchors.topMargin: scanOverlay.frameY + scanOverlay.frameSize + 24 * guiApp.scaleFactor
            text: qsTr("Point camera at WalletConnect QR code")
            font.pixelSize: 14
            color: "white"
            opacity: 0.8
        }
        
        // Error text
        Text {
            id: errorText
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: scanOverlay.top
            anchors.topMargin: scanOverlay.frameY + scanOverlay.frameSize + 60 * guiApp.scaleFactor
            visible: false
            color: "#ef4444"
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            width: parent.width - 48 * guiApp.scaleFactor
        }
        
        // Bottom bar with gallery button
        Rectangle {
            id: bottomBar
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 120 * guiApp.scaleFactor + (Qt.platform.os === "ios" ? 34 : 0)  // Safe area for iOS
            color: "#CC000000"
            
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16 * guiApp.scaleFactor
                anchors.bottomMargin: Qt.platform.os === "ios" ? 50 : 16 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor
                
                // Gallery button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: galleryArea.pressed ? "#3b82f6" : "#2563eb"
                    
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8 * guiApp.scaleFactor
                        
                        Text {
                            text: "🖼"
                            font.pixelSize: 20 * guiApp.scaleFactor
                        }
                        
                        Text {
                            text: qsTr("Choose from Gallery")
                            font.pixelSize: 14
                            color: "white"
                        }
                    }
                    
                    MouseArea {
                        id: galleryArea
                        anchors.fill: parent
                        onClicked: galleryFileDialog.open()
                    }
                }
                
                // Cancel button
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: cancelArea.pressed ? "#40FFFFFF" : "#20FFFFFF"
                    border.color: "#40FFFFFF"
                    border.width: 1
                    
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Cancel")
                        font.pixelSize: 14
                        color: "white"
                    }
                    
                    MouseArea {
                        id: cancelArea
                        anchors.fill: parent
                        onClicked: {
                            cancelled()
                            qrScannerPopup.close()
                        }
                    }
                }
            }
        }
        
        // No permission view
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            visible: permissionRequested && !hasPermission
            
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 24 * guiApp.scaleFactor
                width: parent.width - 48 * guiApp.scaleFactor
                
                Text {
                    text: "📷"
                    font.pixelSize: 64 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Text {
                    text: qsTr("Camera Permission Required")
                    font.pixelSize: 18; font.bold: true
                    color: "white"
                    Layout.alignment: Qt.AlignHCenter
                }
                
                Text {
                    text: qsTr("Please allow camera access in your device settings to scan QR codes.")
                    font.pixelSize: 14
                    color: "#999999"
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }
                
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: settingsArea.pressed ? "#3b82f6" : "#2563eb"
                    
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Open Settings")
                        font.pixelSize: 14
                        color: "white"
                    }
                    
                    MouseArea {
                        id: settingsArea
                        anchors.fill: parent
                        onClicked: {
                            // Open app settings
                            Qt.openUrlExternally("app-settings:")
                        }
                    }
                }
                
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 50 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: galleryFallbackArea.pressed ? "#40FFFFFF" : "#20FFFFFF"
                    border.color: "#40FFFFFF"
                    border.width: 1
                    
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8 * guiApp.scaleFactor
                        
                        Text {
                            text: "🖼"
                            font.pixelSize: 20 * guiApp.scaleFactor
                        }
                        
                        Text {
                            text: qsTr("Choose from Gallery Instead")
                            font.pixelSize: 14
                            color: "white"
                        }
                    }
                    
                    MouseArea {
                        id: galleryFallbackArea
                        anchors.fill: parent
                        onClicked: galleryFileDialog.open()
                    }
                }
            }
        }
        
        // Success overlay
        Rectangle {
            id: successOverlay
            anchors.fill: parent
            color: "#80000000"
            visible: false
            
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 16 * guiApp.scaleFactor
                
                Rectangle {
                    Layout.preferredWidth: 80 * guiApp.scaleFactor
                    Layout.preferredHeight: 80 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                    radius: 40 * guiApp.scaleFactor
                    color: "#22c55e"
                    
                    Text {
                        anchors.centerIn: parent
                        text: "✓"
                        font.pixelSize: 40 * guiApp.scaleFactor
                        font.bold: true
                        color: "white"
                    }
                }
                
                Text {
                    text: qsTr("QR Code Detected!")
                    font.pixelSize: 18; font.bold: true
                    color: "white"
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
    
    // File dialog for gallery selection
    FileDialog {
        id: galleryFileDialog
        title: qsTr("Select QR Code Image")
        nameFilters: [qsTr("Images (*.png *.jpg *.jpeg *.bmp *.gif)"), qsTr("All files (*)")]
        
        onAccepted: {
            console.log("[QrScanner] Selected image:", selectedFile)
            if (typeof walletConnectModule !== "undefined") {
                var uri = walletConnectModule.decodeQRFromImage(selectedFile)
                if (uri && uri.startsWith("wc:")) {
                    handleQrDetected(uri)
                } else {
                    errorText.text = qsTr("Could not find WalletConnect QR code in image")
                    errorText.visible = true
                    
                    // Hide error after 3 seconds
                    errorTimer.restart()
                }
            }
        }
    }
    
    Timer {
        id: errorTimer
        interval: 3000
        onTriggered: errorText.visible = false
    }
    
    Timer {
        id: successCloseTimer
        interval: 1000
        onTriggered: qrScannerPopup.close()
    }
    
    function handleQrDetected(uri) {
        console.log("[QrScanner] QR detected:", uri.substring(0, 50) + "...")
        
        detectedUri = uri
        stopCamera()
        
        // Show success overlay
        successOverlay.visible = true
        
        // Emit signal and close
        qrCodeScanned(uri)
        successCloseTimer.start()
    }
    
    // ZXing QML integration for real-time scanning
    // This requires ZXing QML wrapper to be properly set up
    Connections {
        target: videoOutput.videoSink
        enabled: cameraActive
        
        function onVideoFrameChanged(frame) {
            // Note: For production, integrate with QrCameraScanner C++ class
            // via videoSink property binding for efficient frame processing
        }
    }
}

