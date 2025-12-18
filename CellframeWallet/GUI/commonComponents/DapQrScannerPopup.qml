import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Qt5Compat.GraphicalEffects
import QtQuick.Dialogs
import QtCore
import "qrc:/widgets" as Widgets
import "qrc:/widgets"

/**
 * QR Scanner Popup for devices with camera
 * 
 * Features:
 * - Real-time camera preview with QR detection
 * - Animated scanning frame
 * - Gallery image picker option
 * - Permission handling
 * 
 * Note: Available on any device with camera (phones, tablets in any mode)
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
            stopScanning()
            cancelled()
            qrScannerPopup.close()
        }
    }
    
    // Also handle Escape key for desktop
    Keys.onEscapePressed: {
        console.log("[QrScanner] Escape pressed, closing scanner...")
        stopScanning()
        cancelled()
        qrScannerPopup.close()
    }
    
    // Properties
    property bool cameraActive: false
    property string detectedUri: ""
    property bool hasPermission: false
    property bool permissionRequested: false
    
    // Signals
    signal qrCodeScanned(string uri)
    signal cancelled()
    
    background: Rectangle {
        color: "#000000"
    }
    
    // Reset state BEFORE showing (prevents flash of old state)
    onAboutToShow: {
        console.log("[QrScanner] About to show - resetting state")
        successOverlay.visible = false
        errorText.visible = false
        detectedUri = ""
        cameraActive = false
        hasPermission = false
        permissionRequested = false
    }
    
    // Check permission on opening
    onOpened: {
        console.log("[QrScanner] Popup opened")
        checkAndRequestPermission()
    }
    
    onClosed: {
        console.log("[QrScanner] Popup closed - cleaning up")
        stopScanning()
        // Also reset state on close for good measure
        successOverlay.visible = false
        errorText.visible = false
        detectedUri = ""
    }
    
    // Connection for permission result from qrScannerModule
    Connections {
        target: typeof qrScannerModule !== "undefined" ? qrScannerModule : null
        
        function onPermissionResult(granted) {
            console.log("[QrScanner] Permission result:", granted)
            hasPermission = granted
            if (granted && qrScannerPopup.visible) {
                startScanning()
            }
        }
        
        function onBarcodeDetected(text) {
            console.log("[QrScanner] Barcode from module:", text.substring(0, 50))
            if (text.startsWith("wc:") || text.startsWith("http://") || text.startsWith("https://")) {
                handleQrDetected(text)
            }
        }
    }
    
    function checkAndRequestPermission() {
        console.log("[QrScanner] ========= PERMISSION CHECK START =========")
        
        if (typeof qrScannerModule === "undefined") {
            console.log("[QrScanner] ERROR: qrScannerModule not available")
            hasPermission = false
            permissionRequested = true
            return
        }
        
        console.log("[QrScanner] qrScannerModule available")
        
        // Check if camera is available on this platform
        var scannerAvailable = qrScannerModule.cameraAvailable
        console.log("[QrScanner] cameraAvailable:", scannerAvailable)
        
        if (!scannerAvailable) {
            console.log("[QrScanner] Camera not available on this platform")
            hasPermission = false
            permissionRequested = true
            return
        }
        
        // Check current permission
        var currentPermission = qrScannerModule.hasPermission
        console.log("[QrScanner] hasPermission:", currentPermission)
        
        if (currentPermission) {
            console.log("[QrScanner] Camera permission already granted, starting...")
            hasPermission = true
            permissionRequested = true
            startScanning()
        } else {
            console.log("[QrScanner] Permission NOT granted, requesting...")
            permissionRequested = true
            qrScannerModule.requestPermission()
        }
        
        console.log("[QrScanner] ========= PERMISSION CHECK END =========")
    }
    
    function startScanning() {
        if (!hasPermission) {
            console.log("[QrScanner] No camera permission")
            return
        }
        
        console.log("[QrScanner] Starting scanning")
        cameraActive = true
        
        // Start frame grabbing after camera init delay
        scanStartDelay.start()
    }
    
    Timer {
        id: scanStartDelay
        interval: 500  // Wait for camera to initialize
        repeat: false
        onTriggered: {
            console.log("[QrScanner] Starting frame grabbing...")
            frameGrabTimer.start()
        }
    }
    
    // Timer for periodic frame grabbing (Android requires grabToImage for GPU textures)
    Timer {
        id: frameGrabTimer
        interval: 200  // 5 fps - good balance between speed and CPU usage
        repeat: true
        running: false
        onTriggered: {
            if (cameraActive && videoOutput.visible && !isCapturing) {
                captureFrame()
            }
        }
    }
    
    property bool isCapturing: false
    
    function captureFrame() {
        isCapturing = true
        
        // Capture WITHOUT specifying size to preserve aspect ratio!
        // Specifying square size distorts the image and breaks QR detection
        videoOutput.grabToImage(function(result) {
            isCapturing = false
            if (result && result.image) {
                processGrabbedImage(result.image)
            }
        })
    }
    
    function processGrabbedImage(image) {
        if (typeof qrScannerModule === "undefined") return
        
        var reader = qrScannerModule.barcodeReader()
        if (!reader) return
        
        // Decode QR from grabbed image (in-memory, no file I/O)
        var barcode = reader.decodeFromVariant(image)
        if (barcode && barcode.isValid) {
            console.log("[QrScanner] QR detected:", barcode.text.substring(0, 50))
            if (barcode.text.startsWith("wc:") || barcode.text.startsWith("http://") || barcode.text.startsWith("https://")) {
                handleQrDetected(barcode.text)
            }
        }
    }
    
    function stopScanning() {
        console.log("[QrScanner] Stopping scanning...")
        frameGrabTimer.stop()
        cameraActive = false
    }
    
    // Camera setup
    MediaDevices {
        id: mediaDevices
    }
    
    Camera {
        id: camera
        cameraDevice: mediaDevices.defaultVideoInput
        active: cameraActive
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
    
    CaptureSession {
        id: captureSession
        camera: camera
        videoOutput: videoOutput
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
                    color: parent.border.color
                    radius: 2
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 30 * guiApp.scaleFactor
                    height: 4 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 4 * guiApp.scaleFactor
                    height: 30 * guiApp.scaleFactor
                    color: parent.border.color
                    radius: 2
                }
                
                // Animated scan line
                Rectangle {
                    id: scanLine
                    width: parent.width - 20 * guiApp.scaleFactor
                    height: 2 * guiApp.scaleFactor
                    x: 10 * guiApp.scaleFactor
                    color: parent.border.color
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
                    
                    DapImageRender {
                        anchors.centerIn: parent
                        width: 20 * guiApp.scaleFactor
                        height: 20 * guiApp.scaleFactor
                        source: pathResources + pathTheme + "/icons/other/cross.svg"
                        sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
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
            anchors.topMargin: scanOverlay.frameY + scanOverlay.frameSize + 50 * guiApp.scaleFactor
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
            height: 150 * guiApp.scaleFactor + (Qt.platform.os === "ios" ? 34 : 0)  // Safe area for iOS
            color: "#CC000000"
            
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16 * guiApp.scaleFactor
                anchors.bottomMargin: Qt.platform.os === "ios" ? 50 : 32 * guiApp.scaleFactor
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
                        
                        DapImageRender {
                            width: 20 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/web3/icon_image.svg"
                            sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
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
                
                DapImageRender {
                    Layout.preferredWidth: 64 * guiApp.scaleFactor
                    Layout.preferredHeight: 64 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                    source: pathResources + pathTheme + "/icons/web3/icon_qr_code.svg"
                    sourceSize: Qt.size(64 * guiApp.scaleFactor, 64 * guiApp.scaleFactor)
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
                            console.log("[QrScanner] Opening app settings, platform:", Qt.platform.os)
                            
                            if (Qt.platform.os === "android") {
                                // Try to request permission again first
                                console.log("[QrScanner] Android: Re-requesting camera permission...")
                                qrScannerModule.requestPermission()
                            } else if (Qt.platform.os === "ios") {
                                // iOS: Open app settings
                                Qt.openUrlExternally("app-settings:")
                            } else {
                                console.log("[QrScanner] Settings not available on this platform")
                            }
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
                        
                        DapImageRender {
                            width: 20 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/web3/icon_image.svg"
                            sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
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
                    
                    DapImageRender {
                        anchors.centerIn: parent
                        width: 40 * guiApp.scaleFactor
                        height: 40 * guiApp.scaleFactor
                        source: "qrc:/commonResources/icons/new/icon_verified.svg"
                        sourceSize: Qt.size(40 * guiApp.scaleFactor, 40 * guiApp.scaleFactor)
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
            if (typeof qrScannerModule !== "undefined") {
                var uri = qrScannerModule.decodeFromFile(selectedFile.toString())
                if (uri && (uri.startsWith("wc:") || uri.startsWith("http://") || uri.startsWith("https://"))) {
                    handleQrDetected(uri)
                } else {
                    errorText.text = qsTr("Could not find valid QR code in image")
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
        stopScanning()
        
        // Show success overlay
        successOverlay.visible = true
        
        // Emit signal and close
        qrCodeScanned(uri)
        successCloseTimer.start()
    }
}
