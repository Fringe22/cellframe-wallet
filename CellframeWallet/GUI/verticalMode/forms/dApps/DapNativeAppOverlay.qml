import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.12
import "qrc:/widgets"
import "../controls"

/**
 * Native dApp overlay - displays QML-based dApp plugins
 * Similar to DapBrowserOverlay but loads QML files instead of web content
 * 
 * Usage:
 *   nativeAppOverlay.openApp(name, qmlPath)
 *   nativeAppOverlay.closeApp()
 */
Item {
    id: nativeAppOverlay
    
    // Current app info
    property string currentAppName: ""
    property string currentAppPath: ""
    property bool appVisible: false
    
    visible: appVisible
    
    // Public API
    function openApp(name, qmlPath) {
        console.log("[NativeAppOverlay] Opening app:", name, "path:", qmlPath)
        currentAppName = name
        currentAppPath = qmlPath
        appVisible = true
        appLoader.source = qmlPath
    }
    
    function closeApp() {
        console.log("[NativeAppOverlay] Closing app:", currentAppName)
        appVisible = false
        appLoader.source = ""
        currentAppName = ""
        currentAppPath = ""
    }
    
    Rectangle {
        anchors.fill: parent
        color: currTheme.mainBackground
        
        // Block all clicks from passing through to elements below
        MouseArea {
            anchors.fill: parent
            // Consume all clicks - don't propagate to elements underneath
        }
        
        // Header with app name and close button
        Rectangle {
            id: appHeader
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: (isMobile ? SAFE_AREA_TOP : 0) + 56 * guiApp.scaleFactor
            color: currTheme.secondaryBackground
            z: 2
            
            // Block clicks on header area
            MouseArea {
                anchors.fill: parent
            }
            
            RowLayout {
                anchors.fill: parent
                anchors.topMargin: isMobile ? SAFE_AREA_TOP : 0
                anchors.leftMargin: 12 * guiApp.scaleFactor
                anchors.rightMargin: 12 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor
                
                // Close button
                Rectangle {
                    Layout.preferredWidth: 40 * guiApp.scaleFactor
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    radius: 20 * guiApp.scaleFactor
                    color: closeArea.pressed ? currTheme.thirdBackground : "transparent"
                    
                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 24 * guiApp.scaleFactor
                        font.bold: true
                        color: currTheme.white
                    }
                    
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        onClicked: closeApp()
                    }
                }
                
                // App icon placeholder
                Rectangle {
                    Layout.preferredWidth: 32 * guiApp.scaleFactor
                    Layout.preferredHeight: 32 * guiApp.scaleFactor
                    radius: 8 * guiApp.scaleFactor
                    color: "#22c55e"
                    
                    Text {
                        anchors.centerIn: parent
                        text: currentAppName.length > 0 ? currentAppName.charAt(0).toUpperCase() : "D"
                        font: mainFont.dapFont.bold14
                        color: "white"
                    }
                }
                
                // App name
                Text {
                    Layout.fillWidth: true
                    text: currentAppName || qsTr("Native dApp")
                    font: mainFont.dapFont.bold17
                    color: currTheme.white
                    elide: Text.ElideRight
                }
                
                // Verified badge (placeholder for future)
                Rectangle {
                    Layout.preferredWidth: 24 * guiApp.scaleFactor
                    Layout.preferredHeight: 24 * guiApp.scaleFactor
                    radius: 12 * guiApp.scaleFactor
                    color: "#22c55e20"
                    visible: true
                    
                    DapImageRender {
                        anchors.centerIn: parent
                        width: 14 * guiApp.scaleFactor
                        height: 14 * guiApp.scaleFactor
                        source: pathResources + pathTheme + "/icons/new/icon_verified.svg"
                        sourceSize: Qt.size(14 * guiApp.scaleFactor, 14 * guiApp.scaleFactor)
                    }
                }
            }
        }
        
        // Separator line
        Rectangle {
            id: separator
            anchors.top: appHeader.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: currTheme.border
            z: 2
        }
        
        // Content area - loads the dApp QML
        Item {
            id: appContainer
            anchors.top: separator.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            
            // Loading indicator
            Item {
                anchors.centerIn: parent
                visible: appLoader.status === Loader.Loading
                
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 16 * guiApp.scaleFactor
                    
                    DapLoadIndicator {
                        Layout.alignment: Qt.AlignHCenter
                        indicatorSize: 48 * guiApp.scaleFactor
                        countElements: 8
                        elementSize: 8 * guiApp.scaleFactor
                        running: appLoader.status === Loader.Loading
                    }
                    
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Loading %1...").arg(currentAppName)
                        font: mainFont.dapFont.regular14
                        color: currTheme.gray
                    }
                }
            }
            
            // Error state
            Item {
                anchors.centerIn: parent
                visible: appLoader.status === Loader.Error
                
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 16 * guiApp.scaleFactor
                    
                    Rectangle {
                        Layout.preferredWidth: 64 * guiApp.scaleFactor
                        Layout.preferredHeight: 64 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignHCenter
                        radius: 32 * guiApp.scaleFactor
                        color: "#ef444420"
                        
                        Text {
                            anchors.centerIn: parent
                            text: "!"
                            font.pixelSize: 32 * guiApp.scaleFactor
                            font.bold: true
                            color: "#ef4444"
                        }
                    }
                    
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Failed to load dApp")
                        font: mainFont.dapFont.bold17
                        color: currTheme.white
                    }
                    
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 280 * guiApp.scaleFactor
                        text: qsTr("The dApp could not be loaded. It may be corrupted or incompatible.")
                        font: mainFont.dapFont.regular12
                        color: currTheme.gray
                        wrapMode: Text.WordWrap
                        horizontalAlignment: Text.AlignHCenter
                    }
                    
                    DapButton {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 120 * guiApp.scaleFactor
                        Layout.topMargin: 8 * guiApp.scaleFactor
                        height: 40 * guiApp.scaleFactor
                        textButton: qsTr("Close")
                        onClicked: closeApp()
                    }
                }
            }
            
            // dApp content loader
            Loader {
                id: appLoader
                anchors.fill: parent
                asynchronous: true
                
                onStatusChanged: {
                    console.log("[NativeAppOverlay] Loader status:", status, 
                                "source:", source, 
                                "item:", item ? "loaded" : "null")
                }
                
                onLoaded: {
                    console.log("[NativeAppOverlay] dApp loaded successfully:", currentAppName)
                }
            }
        }
    }
    
    // Handle back button on Android
    Keys.onBackPressed: {
        if (appVisible) {
            closeApp()
            event.accepted = true
        }
    }
}

