import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"

/**
 * Web3 Session Delegate - displays a single session with expandable details
 * 
 * Shows:
 * - dApp name
 * - URL
 * - Expiry time
 * - Protocol type (WC/HTTP)
 * - Expandable details section with allowed methods
 */
Item {
    id: delegate
    
    property var sessionData: ({})
    property bool isExpanded: false
    
    signal toggleExpand()
    signal openDApp()
    signal disconnectSession()
    
    // Calculate height based on expanded state
    implicitHeight: mainContent.height + (isExpanded ? detailsContent.height + 8 * guiApp.scaleFactor : 0)
    
    Behavior on implicitHeight {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
    
    // Helper functions
    function getProtocolColor() {
        return sessionData.protocolId === "walletconnect" ? "#22c55e" : "#3b82f6"
    }
    
    function getProtocolLabel() {
        return sessionData.protocolId === "walletconnect" ? "WC" : "HTTP"
    }
    
    function formatExpiryTime() {
        if (!sessionData.expiryTimestamp) return ""
        
        var now = Date.now() / 1000  // Current time in seconds
        var expiry = sessionData.expiryTimestamp
        var diff = expiry - now
        
        if (diff <= 0) return qsTr("Expired")
        
        var days = Math.floor(diff / 86400)
        var hours = Math.floor((diff % 86400) / 3600)
        var minutes = Math.floor((diff % 3600) / 60)
        
        if (days > 0) {
            return qsTr("Expires in %1d %2h").arg(days).arg(hours)
        } else if (hours > 0) {
            return qsTr("Expires in %1h %2m").arg(hours).arg(minutes)
        } else {
            return qsTr("Expires in %1m").arg(minutes)
        }
    }
    
    function getAllowedMethods() {
        // Check for methods array from WcSession
        // Note: QStringList from C++ may not pass Array.isArray(), so check length directly
        if (sessionData.methods && sessionData.methods.length > 0) {
            return sessionData.methods.join("\n")
        }
        // WalletConnect sessions with empty methods = all methods allowed
        if (sessionData.protocolId === "walletconnect") {
            return qsTr("All methods allowed")
        }
        // HTTP sessions allow all methods by default
        if (sessionData.protocolId === "http") {
            return qsTr("All methods allowed")
        }
        return qsTr("No methods specified")
    }

    // Main content card
    Rectangle {
        id: mainContent
        width: parent.width
        height: contentColumn.height + 24 * guiApp.scaleFactor
        radius: 12 * guiApp.scaleFactor
        color: currTheme.mainBackground
        border.color: getProtocolColor()
        border.width: 1

        ColumnLayout {
            id: contentColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12 * guiApp.scaleFactor
            spacing: 6 * guiApp.scaleFactor

            // First row: Protocol badge + Name + Chevron
            RowLayout {
                Layout.fillWidth: true
                spacing: 10 * guiApp.scaleFactor

                // Protocol badge
                Rectangle {
                    Layout.preferredWidth: 32 * guiApp.scaleFactor
                    Layout.preferredHeight: 32 * guiApp.scaleFactor
                    radius: 6 * guiApp.scaleFactor
                    color: Qt.rgba(getProtocolColor().r, getProtocolColor().g, getProtocolColor().b, 0.15)
                    
                    Text {
                        anchors.centerIn: parent
                        text: getProtocolLabel()
                        font.pixelSize: 10 * guiApp.scaleFactor
                        font.bold: true
                        color: getProtocolColor()
                    }
                }

                // dApp name with clickable highlight
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32 * guiApp.scaleFactor
                    radius: 6 * guiApp.scaleFactor
                    color: nameArea.pressed ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.08)
                    
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 8 * guiApp.scaleFactor
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: 8 * guiApp.scaleFactor
                        text: sessionData.peerName || qsTr("Connected dApp")
                        font: mainFont.dapFont.bold14
                        color: currTheme.white
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    
                    MouseArea {
                        id: nameArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: openDApp()
                    }
                    
                    DapCustomToolTip {
                        visible: nameArea.containsMouse
                        contentText: qsTr("Open in browser")
                    }
                }

                // Disconnect button
                Rectangle {
                    Layout.preferredWidth: 28 * guiApp.scaleFactor
                    Layout.preferredHeight: 28 * guiApp.scaleFactor
                    radius: 6 * guiApp.scaleFactor
                    color: "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 20 * guiApp.scaleFactor
                        font.bold: true
                        color: "#ef4444"
                    }

                    MouseArea {
                        id: disconnectArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            mouse.accepted = true
                            disconnectSession()
                        }
                    }
                    
                    DapCustomToolTip {
                        visible: disconnectArea.containsMouse
                        contentText: qsTr("Disconnect")
                    }
                }

                // Expand/collapse chevron
                Rectangle {
                    Layout.preferredWidth: 28 * guiApp.scaleFactor
                    Layout.preferredHeight: 28 * guiApp.scaleFactor
                    radius: 4 * guiApp.scaleFactor
                    color: chevronArea.containsMouse ? currTheme.rowHover : "transparent"

                    DapImageRender {
                        anchors.centerIn: parent
                        width: 12 * guiApp.scaleFactor
                        height: 12 * guiApp.scaleFactor
                        source: isExpanded ? 
                            pathResources + pathTheme + "/icons/web3/icon_chevron_up.svg" :
                            pathResources + pathTheme + "/icons/web3/icon_chevron_down.svg"
                        sourceSize: Qt.size(12 * guiApp.scaleFactor, 12 * guiApp.scaleFactor)
                        
                        Behavior on source {
                            SequentialAnimation {
                                NumberAnimation { target: parent; property: "opacity"; to: 0; duration: 100 }
                                PropertyAction { }
                                NumberAnimation { target: parent; property: "opacity"; to: 1; duration: 100 }
                            }
                        }
                    }

                    MouseArea {
                        id: chevronArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            mouse.accepted = true
                            toggleExpand()
                        }
                    }
                }
            }

            // URL row
            Text {
                Layout.fillWidth: true
                text: sessionData.peerUrl || ""
                font: mainFont.dapFont.regular11
                color: currTheme.gray
                elide: Text.ElideMiddle
                maximumLineCount: 1
                visible: text !== ""
            }

            // Expiry row
            RowLayout {
                Layout.fillWidth: true
                spacing: 6 * guiApp.scaleFactor
                visible: sessionData.expiryTimestamp > 0

                Rectangle {
                    Layout.preferredWidth: 6 * guiApp.scaleFactor
                    Layout.preferredHeight: 6 * guiApp.scaleFactor
                    radius: 3 * guiApp.scaleFactor
                    color: {
                        if (!sessionData.expiryTimestamp) return currTheme.gray
                        var diff = sessionData.expiryTimestamp - (Date.now() / 1000)
                        if (diff < 3600) return "#ef4444"      // < 1 hour - red
                        if (diff < 86400) return "#f59e0b"     // < 1 day - orange
                        return "#22c55e"                       // > 1 day - green
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: formatExpiryTime()
                    font: mainFont.dapFont.regular10
                    color: currTheme.gray
                }
            }
        }
    }

    // Expandable details section
    Rectangle {
        id: detailsContent
        anchors.top: mainContent.bottom
        anchors.topMargin: 8 * guiApp.scaleFactor
        anchors.left: parent.left
        anchors.right: parent.right
        height: detailsColumn.height + 20 * guiApp.scaleFactor
        radius: 8 * guiApp.scaleFactor
        color: currTheme.mainBackground
        border.color: currTheme.border
        border.width: 1
        visible: isExpanded
        opacity: isExpanded ? 1 : 0
        
        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: detailsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor

            // Details header
            Text {
                text: qsTr("Session Details")
                font: mainFont.dapFont.bold12
                color: currTheme.white
            }

            // Protocol info
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * guiApp.scaleFactor
                
                Text {
                    text: qsTr("Protocol:")
                    font: mainFont.dapFont.regular11
                    color: currTheme.gray
                }
                
                Text {
                    text: sessionData.protocolId === "walletconnect" ? "WalletConnect v2" : "HTTP API"
                    font: mainFont.dapFont.regular11
                    color: currTheme.white
                }
            }

            // Session ID (truncated)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * guiApp.scaleFactor
                
                Text {
                    text: qsTr("Session ID:")
                    font: mainFont.dapFont.regular11
                    color: currTheme.gray
                }
                
                Text {
                    Layout.fillWidth: true
                    text: sessionData.sessionId ? sessionData.sessionId.substring(0, 20) + "..." : ""
                    font: mainFont.dapFont.regular11
                    color: currTheme.white
                    elide: Text.ElideRight
                }
            }

            // Allowed methods section
            Text {
                Layout.topMargin: 4 * guiApp.scaleFactor
                text: qsTr("Allowed Methods:")
                font: mainFont.dapFont.medium11
                color: currTheme.gray
            }

            // Methods scrollable area
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(100 * guiApp.scaleFactor, methodsText.contentHeight + 16 * guiApp.scaleFactor)
                radius: 6 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
                border.color: currTheme.border
                border.width: 1

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 8 * guiApp.scaleFactor
                    clip: true

                    Text {
                        id: methodsText
                        width: parent.width
                        text: getAllowedMethods()
                        font.family: "monospace"
                        font.pixelSize: 10 * guiApp.scaleFactor
                        color: currTheme.white
                        wrapMode: Text.WrapAnywhere
                    }
                }
            }
        }
    }
}

