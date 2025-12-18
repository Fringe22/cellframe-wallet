import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import QtWebView
import "qrc:/widgets"

/**
 * Persistent WebView overlay that lives at MainWindow level
 * Survives tab switches (StackView.clear destroys child pages)
 * 
 * On Android, when approval popups are shown, the app switches to Wallet tab
 * to avoid WebView z-order issues (WebView uses SurfaceView which renders
 * in a separate system layer above all QML elements).
 */
Item {
    id: browserOverlay
    
    // WebView access - can be null when not loaded!
    // Using function to avoid initialization order issues
    function getWebView() {
        return webViewLoader && webViewLoader.item ? webViewLoader.item : null
    }
    property var embeddedWebView: null
    
    onVisibleChanged: {
        console.log("[BrowserOverlay] visible changed to:", visible)
    }
    
    Rectangle {
        anchors.fill: parent
        color: currTheme.mainBackground
        
        // Header with URL and controls - extends to top of screen with safe area padding
        Rectangle {
            id: webViewHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            // Header height includes safe area at top + actual content height
            height: (isMobile ? SAFE_AREA_TOP : 0) + 56 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            z: 2
            
            RowLayout {
                anchors.fill: parent
                // Top margin accounts for safe area (status bar/notch)
                anchors.topMargin: isMobile ? SAFE_AREA_TOP : 0
                anchors.leftMargin: 12 * guiApp.scaleFactor
                anchors.rightMargin: 12 * guiApp.scaleFactor
                spacing: 8 * guiApp.scaleFactor
                
                // Close button
                Rectangle {
                    Layout.preferredWidth: 40 * guiApp.scaleFactor
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    radius: 20 * guiApp.scaleFactor
                    color: closeArea.containsMouse ? currTheme.thirdBackground : "transparent"
                    
                    DapImageRender {
                        anchors.centerIn: parent
                        width: 18 * guiApp.scaleFactor
                        height: 18 * guiApp.scaleFactor
                        source: pathResources + pathTheme + "/icons/other/cross.svg"
                        sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                    }
                    
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: browserModule.closeBrowser()
                    }
                }
                
                // URL display
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: currTheme.mainBackground
                    border.color: currTheme.border
                    border.width: 1
                    
                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12 * guiApp.scaleFactor
                        anchors.rightMargin: 12 * guiApp.scaleFactor
                        spacing: 8 * guiApp.scaleFactor
                        
                        // Lock icon
                        DapImageRender {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: browserModule && browserModule.currentUrl.toString().startsWith("https://")
                            width: 14 * guiApp.scaleFactor
                            height: 14 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/lock_icon.svg"
                            sourceSize: Qt.size(14 * guiApp.scaleFactor, 14 * guiApp.scaleFactor)
                        }
                        
                        // URL
                        Text {
                            width: parent.width - 40 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            text: browserModule ? browserModule.currentUrl : ""
                            font.pixelSize: 13 * guiApp.scaleFactor
                            color: currTheme.gray
                            elide: Text.ElideMiddle
                        }
                    }
                }
                
                // Reload button
                Rectangle {
                    Layout.preferredWidth: 40 * guiApp.scaleFactor
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    radius: 20 * guiApp.scaleFactor
                    color: reloadArea.containsMouse ? currTheme.thirdBackground : "transparent"
                    
                    DapImageRender {
                        anchors.centerIn: parent
                        width: 18 * guiApp.scaleFactor
                        height: 18 * guiApp.scaleFactor
                        source: pathResources + pathTheme + "/icons/web3/icon_reload.svg"
                        sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                    }
                    
                    MouseArea {
                        id: reloadArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (getWebView()) getWebView().reload()
                    }
                }
                
            }
        }
        
        // Progress bar
        Rectangle {
            id: progressBar
            anchors.top: webViewHeader.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 3 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            z: 2
            
            Rectangle {
                width: parent.width * (getWebView() ? getWebView().loadProgress / 100 : 0)
                height: parent.height
                color: currTheme.lime
                visible: getWebView() ? getWebView().loading : false
                
                Behavior on width {
                    NumberAnimation { duration: 100 }
                }
            }
        }
        
        // WebView content - loaded lazily
        // Visibility is controlled at parent level (DapMainApplicationWindow)
        // using the same mechanism as tab switching (visible: false)
        Item {
            id: webViewContainer
            anchors.top: progressBar.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            
            onVisibleChanged: {
                console.log("[BrowserOverlay] webViewContainer visible:", visible, "width:", width, "height:", height)
            }
            
            Loader {
                id: webViewLoader
                anchors.fill: parent
                active: browserModule && browserModule.browserVisible
                
                onStatusChanged: {
                    console.log("[BrowserOverlay] Loader status:", status, "item:", item ? "exists" : "null", "active:", active)
                }
                
                onActiveChanged: {
                    console.log("[BrowserOverlay] Loader active changed to:", active)
                }
                
                sourceComponent: WebView {
                    id: innerWebView
                
                Component.onCompleted: {
                    console.log("[BrowserOverlay] WebView created")
                    // Notify native code that WebView is ready for bridge configuration
                    if (browserModule) {
                        browserModule.onWebViewCreated()
                    }
                    // Load initial URL if set
                    if (browserModule && browserModule.currentUrl) {
                        url = browserModule.currentUrl
                    }
                }
                
                onUrlChanged: {
                    if (browserModule) browserModule.onUrlChanged(url)
                }
                onTitleChanged: {
                    if (browserModule) browserModule.onTitleChanged(title)
                }
                onLoadingChanged: {
                    if (browserModule) browserModule.onLoadingChanged(loading)
                }
                onLoadProgressChanged: {
                    if (browserModule) browserModule.onLoadProgressChanged(loadProgress)
                }
            }
            
            onLoaded: {
                console.log("[BrowserOverlay] WebView loaded, configuring...")
            }
        }
        }  // End webViewContainer
    }
    
    // Connect to browserModule signals
    Connections {
        target: browserModule
        
        function onNavigateToUrl(url) {
            console.log("[BrowserOverlay] Navigating to:", url)
            if (webViewLoader.item) {
                webViewLoader.item.url = url
            }
        }
        
        function onRequestGoBack() {
            if (webViewLoader.item) webViewLoader.item.goBack()
        }
        
        function onRequestGoForward() {
            if (webViewLoader.item) webViewLoader.item.goForward()
        }
        
        function onRequestReload() {
            if (webViewLoader.item) webViewLoader.item.reload()
        }
    }
}

