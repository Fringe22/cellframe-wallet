import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/mode/horizontal/horizontalMode/forms/controls"
import "qrc:/widgets"

/**
 * In-App Browser Popup using QtWebView (mobile only)
 * 
 * Opens on top of wallet UI on Android/iOS.
 * Main event loop keeps running - HTTP protocol works.
 * On desktop, browserModule.openUrl() opens system browser instead.
 */
Item {
    id: browserPopup
    anchors.fill: parent
    visible: false
    z: 1000

    // Uses global isMobile from main.qml
    
    // Browser module reference
    readonly property var browser: typeof browserModule !== "undefined" ? browserModule : null
    
    // Track if browser should be visible
    property bool browserVisible: browser ? browser.browserVisible : false
    
    // Pending URL to load when WebView is ready
    property string pendingUrl: ""
    
    Component.onCompleted: {
        console.log("[BrowserPopup] Initialized - isMobile:", isMobile, "platform:", Qt.platform.os)
        console.log("[BrowserPopup] browserModule available:", browser !== null)
        if (browser) {
            console.log("[BrowserPopup] Initial browserVisible:", browser.browserVisible)
        }
    }
    
    onBrowserVisibleChanged: {
        console.log("[BrowserPopup] browserVisible changed to:", browserVisible, "isMobile:", isMobile)
        if (isMobile) {
            visible = browserVisible
            console.log("[BrowserPopup] Setting visible:", browserVisible)
            if (browserVisible && browser) {
                webViewLoader.active = true
                console.log("[BrowserPopup] WebView loader activated")
            }
        }
    }

    // Connect to browser module signals
    Connections {
        target: browser
        enabled: browser !== null && isMobile

        function onNavigateToUrl(url) {
            console.log("[BrowserPopup] onNavigateToUrl:", url)
            pendingUrl = url
            if (webViewLoader.item) {
                webViewLoader.item.url = url
            } else {
                console.log("[BrowserPopup] webViewLoader.item is null, URL queued")
            }
        }

        function onRequestGoBack() {
            if (webViewLoader.item) {
                webViewLoader.item.goBack()
            }
        }

        function onRequestGoForward() {
            if (webViewLoader.item) {
                webViewLoader.item.goForward()
            }
        }

        function onRequestReload() {
            if (webViewLoader.item) {
                webViewLoader.item.reload()
            }
        }

        function onRequestClose() {
            browserPopup.visible = false
            webViewLoader.active = false
        }
        
        function onBrowserVisibleChanged() {
            browserPopup.visible = browser.browserVisible
            if (!browser.browserVisible) {
                webViewLoader.active = false
            }
        }
    }

    // Close function
    function close() {
        if (browser) {
            browser.closeBrowser()
        } else {
            visible = false
            webViewLoader.active = false
        }
    }

    // Dark overlay behind browser
    Rectangle {
        anchors.fill: parent
        color: "#1a1a2e"
    }

    // Main content
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Header with URL bar and close button
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            color: "#16213e"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12

                // Close button
                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 20
                    color: closeMouseArea.containsMouse ? "#2a3a5e" : "transparent"

                    DapImageRender {
                        anchors.centerIn: parent
                        width: 18 * guiApp.scaleFactor
                        height: 18 * guiApp.scaleFactor
                        source: pathResources + pathTheme + "/icons/other/cross.svg"
                        sourceSize: Qt.size(18 * guiApp.scaleFactor, 18 * guiApp.scaleFactor)
                    }

                    MouseArea {
                        id: closeMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: browserPopup.close()
                    }
                }

                // URL display (read-only)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 8
                    color: "#0f0f23"
                    border.color: "#2a3a5e"
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        // Lock icon for HTTPS
                        DapImageRender {
                            visible: browser && browser.currentUrl.toString().startsWith("https://")
                            width: 14 * guiApp.scaleFactor
                            height: 14 * guiApp.scaleFactor
                            source: "qrc:/otherQrc/otherQrc/gui_icons/lock_icon.svg"
                            sourceSize: Qt.size(14 * guiApp.scaleFactor, 14 * guiApp.scaleFactor)
                        }

                        // URL text
                        Text {
                            Layout.fillWidth: true
                            text: {
                                if (!browser) return ""
                                var url = browser.currentUrl
                                // Show just the domain for cleaner look
                                try {
                                    var match = url.match(/^https?:\/\/([^\/]+)/)
                                    return match ? match[1] : url
                                } catch (e) {
                                    return url
                                }
                            }
                            font.pixelSize: 14
                            font.family: "monospace"
                            color: "#94a3b8"
                            elide: Text.ElideMiddle
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                // Reload button
                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 40
                    radius: 20
                    color: reloadMouseArea.containsMouse ? "#2a3a5e" : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: browser && browser.loading ? "⏹" : "↻"
                        font.pixelSize: 18
                        color: "#ffffff"
                    }

                    MouseArea {
                        id: reloadMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (browser) {
                                browser.reload()
                            }
                        }
                    }
                }
            }
        }

        // Loading progress bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: browser && browser.loading ? 3 : 0
            color: "#0f0f23"

            Rectangle {
                width: parent.width * ((browser ? browser.loadProgress : 0) / 100)
                height: parent.height
                color: "#6366f1"
                
                Behavior on width {
                    NumberAnimation { duration: 100 }
                }
            }

            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 200 }
            }
        }

        // WebView (loaded dynamically on mobile only)
        Loader {
            id: webViewLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: false
            
            sourceComponent: isMobile ? webViewComponent : null
            
            onLoaded: {
                console.log("[BrowserPopup] WebView loader ready")
                if (pendingUrl && item) {
                    console.log("[BrowserPopup] Loading pending URL:", pendingUrl)
                    item.url = pendingUrl
                }
            }
        }
        
        // WebView component (uses QtWebView on mobile)
        Component {
            id: webViewComponent
            
            Item {
                id: webViewContainer
                
                property alias url: webViewInner.url
                
                function goBack() { webViewInner.goBack() }
                function goForward() { webViewInner.goForward() }
                function reload() { webViewInner.reload() }
                function stop() { webViewInner.stop() }
                
                // QtWebView WebView - only available on mobile
                Loader {
                    id: webViewInner
                    anchors.fill: parent
                    
                    property url url
                    property bool loading: item ? item.loading : false
                    property int loadProgress: item ? item.loadProgress : 0
                    property string title: item ? item.title : ""
                    
                    function goBack() { if (item) item.goBack() }
                    function goForward() { if (item) item.goForward() }
                    function reload() { if (item) item.reload() }
                    function stop() { if (item) item.stop() }
                    
                    onUrlChanged: {
                        if (item) item.url = url
                    }
                    
                    source: "qrc:/mode/horizontal/browser/WebViewComponent.qml"
                    
                    onLoaded: {
                        if (item) {
                            item.url = url
                        }
                    }
                    
                    onStatusChanged: {
                        if (status === Loader.Error) {
                            console.warn("[Browser] WebView not available, falling back to message")
                        }
                    }
                }
                
                // Fallback message if WebView fails to load
                Rectangle {
                    anchors.fill: parent
                    color: "#1a1a2e"
                    visible: webViewInner.status === Loader.Error
                    
                    Column {
                        anchors.centerIn: parent
                        spacing: 20
                        
                        DapImageRender {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 48 * guiApp.scaleFactor
                            height: 48 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/other/indicator_error.png"
                            sourceSize: Qt.size(48 * guiApp.scaleFactor, 48 * guiApp.scaleFactor)
                        }
                        
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "WebView not available"
                            font.pixelSize: 16
                            color: "#94a3b8"
                        }
                        
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Please close and try again"
                            font.pixelSize: 14
                            color: "#64748b"
                        }
                    }
                }
            }
        }
    }

    // Loading indicator
    Rectangle {
        anchors.fill: parent
        color: "#1a1a2e"
        visible: webViewLoader.active && webViewLoader.status === Loader.Loading

        Column {
            anchors.centerIn: parent
            spacing: 20

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "🌐"
                font.pixelSize: 64
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Loading dApp..."
                font.pixelSize: 18
                color: "#94a3b8"
            }
        }
    }
}
