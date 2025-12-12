import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.2
import "qrc:/widgets"
import "../controls"
import "../../"

Item {
    id: topPanel
    
    implicitHeight: 60 * guiApp.scaleFactor
    
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24 * guiApp.scaleFactor
        anchors.rightMargin: 24 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("WalletConnect")
            font: mainFont.dapFont.bold18
            color: currTheme.white
            Layout.alignment: Qt.AlignVCenter
        }
        
        Item { Layout.fillWidth: true }
        
        // Connection status indicator
        Rectangle {
            width: statusRow.width + 20 * guiApp.scaleFactor
            height: 32 * guiApp.scaleFactor
            radius: 16 * guiApp.scaleFactor
            color: walletConnectModule.isConnected ? 
                   (walletConnectModule.isSessionActive ? "#22c55e20" : "#f59e0b20") : "#ef444420"
            
            Row {
                id: statusRow
                anchors.centerIn: parent
                spacing: 8 * guiApp.scaleFactor
                
                Rectangle {
                    width: 8 * guiApp.scaleFactor
                    height: 8 * guiApp.scaleFactor
                    radius: 4 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    color: walletConnectModule.isConnected ? 
                           (walletConnectModule.isSessionActive ? "#22c55e" : "#f59e0b") : "#ef4444"
                }
                
                Text {
                    text: walletConnectModule.isConnected ? 
                          (walletConnectModule.isSessionActive ? qsTr("Connected") : qsTr("Ready")) : 
                          qsTr("Offline")
                    font: mainFont.dapFont.medium12
                    color: walletConnectModule.isConnected ? 
                           (walletConnectModule.isSessionActive ? "#22c55e" : "#f59e0b") : "#ef4444"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
