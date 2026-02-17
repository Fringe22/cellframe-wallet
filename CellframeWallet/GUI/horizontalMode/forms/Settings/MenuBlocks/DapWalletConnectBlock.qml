import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "../../controls"
import "qrc:/widgets" as Widgets
import "qrc:/widgets"

ColumnLayout {
    id: control
    anchors.fill: parent
    spacing: 0

    // Unified API properties
    readonly property var wcStatus: (typeof web3Module !== "undefined" && web3Module) ? web3Module.protocolsStatus["walletconnect"] : null
    readonly property bool wcConnected: wcStatus ? wcStatus.connected : false
    readonly property var allSessions: (typeof web3Module !== "undefined" && web3Module) ? web3Module.activeSessions : []
    readonly property bool hasActiveSessions: allSessions.length > 0
    readonly property var firstSession: hasActiveSessions ? allSessions[0] : null

    Item {
        Layout.fillWidth: true
        height: 42 * guiApp.scaleFactor

        Text {
            anchors.fill: parent
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Connected dApps")
        }
    }

    // Status row
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        height: 36 * guiApp.scaleFactor
        radius: 8 * guiApp.scaleFactor
        color: hasActiveSessions ? "#22c55e20" : (wcConnected ? "#f59e0b20" : "#ef444420")

        Row {
            anchors.centerIn: parent
            spacing: 8 * guiApp.scaleFactor

            Rectangle {
                width: 8 * guiApp.scaleFactor
                height: 8 * guiApp.scaleFactor
                radius: 4 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                color: hasActiveSessions ? "#22c55e" : (wcConnected ? "#f59e0b" : "#ef4444")
            }

            Text {
                text: {
                    if (typeof web3Module === "undefined") return qsTr("Not available");
                    if (hasActiveSessions) {
                        return qsTr("%1 session(s)").arg(allSessions.length);
                    }
                    return wcConnected ? qsTr("Ready") : qsTr("Offline");
                }
                font: mainFont.dapFont.medium12
                color: hasActiveSessions ? "#22c55e" : (wcConnected ? "#f59e0b" : "#ef4444")
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    Item {
        height: 12 * guiApp.scaleFactor
    }

    // Sessions list header
    Text {
        Layout.leftMargin: 16 * guiApp.scaleFactor
        text: qsTr("Active Sessions")
        font: mainFont.dapFont.medium12
        color: currTheme.gray
    }

    Item {
        height: 8 * guiApp.scaleFactor
    }

    // Sessions list
    ScrollView {
        id: settingsSessionsScrollView
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        clip: true

        ColumnLayout {
            width: settingsSessionsScrollView.availableWidth
            spacing: 8 * guiApp.scaleFactor

            // No sessions placeholder
            ColumnLayout {
                visible: !hasActiveSessions
                Layout.fillWidth: true
                spacing: 8 * guiApp.scaleFactor

                DapImageRender {
                    Layout.preferredWidth: 24 * guiApp.scaleFactor
                    Layout.preferredHeight: 24 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    source: pathResources + pathTheme + "/icons/web3/icon_link.svg"
                    sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
                }

                Text {
                    text: qsTr("No connected dApps")
                    font: mainFont.dapFont.medium12
                    color: currTheme.gray
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: qsTr("Use the Connect button on Dashboard to connect")
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    Layout.alignment: Qt.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }

            // Active sessions list (Repeater for all sessions)
            Repeater {
                model: allSessions
                
            Rectangle {
                Layout.fillWidth: true
                height: 80 * guiApp.scaleFactor
                radius: 8 * guiApp.scaleFactor
                color: currTheme.mainBackground
                
                    property var sessionData: modelData
                    property bool isExpired: sessionData.expiryTimestamp > 0 && 
                                            (Date.now() / 1000) > sessionData.expiryTimestamp
                    property string expiresIn: {
                        if (!sessionData.expiryTimestamp || sessionData.expiryTimestamp === 0) return "";
                        var diff = sessionData.expiryTimestamp - (Date.now() / 1000);
                        if (diff <= 0) return qsTr("Expired");
                        var days = Math.floor(diff / 86400);
                        var hours = Math.floor((diff % 86400) / 3600);
                        if (days > 0) return qsTr("%1 days").arg(days);
                        if (hours > 0) return qsTr("%1 hours").arg(hours);
                        return qsTr("< 1 hour");
                    }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12 * guiApp.scaleFactor
                    spacing: 12 * guiApp.scaleFactor

                    Rectangle {
                        Layout.preferredWidth: 40 * guiApp.scaleFactor
                        Layout.preferredHeight: 40 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignVCenter
                        radius: 8 * guiApp.scaleFactor
                        color: currTheme.secondaryBackground

                        Text {
                            anchors.centerIn: parent
                            text: "🌐"
                            font.pixelSize: 20 * guiApp.scaleFactor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2 * guiApp.scaleFactor

                        Text {
                                text: sessionData.peerName || "Connected dApp"
                            font: mainFont.dapFont.bold12
                            color: currTheme.white
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                                text: sessionData.peerUrl || qsTr("Session active")
                            font: mainFont.dapFont.regular10
                            color: currTheme.gray
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        
                        Text {
                                text: expiresIn ? qsTr("Expires: ") + expiresIn : ""
                            font: mainFont.dapFont.regular10
                                color: isExpired ? "#ef4444" : "#22c55e"
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                                visible: expiresIn !== ""
                        }
                    }

                    // Disconnect button
                    Rectangle {
                        Layout.preferredWidth: 28 * guiApp.scaleFactor
                        Layout.preferredHeight: 28 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignVCenter
                        radius: 4 * guiApp.scaleFactor
                        color: disconnectArea.containsMouse ? "#ef444440" : "transparent"

                        DapImageRender {
                            anchors.centerIn: parent
                            width: 12 * guiApp.scaleFactor
                            height: 12 * guiApp.scaleFactor
                            source: pathResources + pathTheme + "/icons/other/cross.svg"
                            sourceSize: Qt.size(12 * guiApp.scaleFactor, 12 * guiApp.scaleFactor)
                        }

                        MouseArea {
                            id: disconnectArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                    if (typeof web3Module !== "undefined" && sessionData.sessionId) {
                                        web3Module.disconnectSession(sessionData.sessionId)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        height: 12 * guiApp.scaleFactor
    }

    // Connect button
    Widgets.DapButton {
        Layout.fillWidth: true
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        Layout.bottomMargin: 16 * guiApp.scaleFactor
        implicitHeight: 36 * guiApp.scaleFactor
        textButton: qsTr("Connect New dApp")
        fontButton: mainFont.dapFont.medium12
        horizontalAligmentText: Text.AlignHCenter

        onClicked: {
            mainWindow.walletConnectPopup.open()
        }
    }
}
