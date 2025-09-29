import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts 1.3

import "qrc:/widgets"
import "../"
import "./popup"

Item
{
    id: web3Screen
    
    // Reference to Web3 logic
    property alias logicWeb3: logicWeb3
    
    // Web3 Logic component
    LogicWeb3
    {
        id: logicWeb3
        
        // Initialize quota popup reference
        quotaRequestPopup: quotaPopup
    }
    
    // Web3 Quota Request Popup
    Web3QuotaRequestPopup
    {
        id: quotaPopup
        parent: Overlay.overlay
    }
    
    // Main content area - placeholder for future Web3 features
    Rectangle
    {
        anchors.fill: parent
        color: currTheme.secondaryBackground
        
        ColumnLayout
        {
            anchors.centerIn: parent
            spacing: 20 * guiApp.scaleFactor
            
            Image
            {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 64 * guiApp.scaleFactor
                Layout.preferredHeight: 64 * guiApp.scaleFactor
                source: pathResources + pathTheme + "/icons/other/web3_icon.svg"
                mipmap: true
                
                // Fallback if icon doesn't exist
                onStatusChanged: {
                    if (status == Image.Error) {
                        visible = false
                    }
                }
            }
            
            Text
            {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Web3 API")
                font: mainFont.dapFont.medium20
                color: currTheme.white
            }
            
            Text
            {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("Web3 API interface is active")
                font: mainFont.dapFont.regular14
                color: currTheme.gray
            }
            
            // Status indicators
            Column
            {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8 * guiApp.scaleFactor
                
                Row
                {
                    spacing: 8 * guiApp.scaleFactor
                    
                    Rectangle
                    {
                        width: 8 * guiApp.scaleFactor
                        height: 8 * guiApp.scaleFactor
                        radius: width / 2
                        color: logicWeb3.web3ServerRunning ? currTheme.lime : currTheme.red
                    }
                    
                    Text
                    {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Server Status: ") + (logicWeb3.web3ServerRunning ? qsTr("Running") : qsTr("Stopped"))
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                    }
                }
                
                Row
                {
                    spacing: 8 * guiApp.scaleFactor
                    
                    Rectangle
                    {
                        width: 8 * guiApp.scaleFactor
                        height: 8 * guiApp.scaleFactor
                        radius: width / 2
                        color: logicWeb3.securityManagerActive ? currTheme.lime : currTheme.red
                    }
                    
                    Text
                    {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Security Manager: ") + (logicWeb3.securityManagerActive ? qsTr("Active") : qsTr("Inactive"))
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                    }
                }
                
                Row
                {
                    spacing: 8 * guiApp.scaleFactor
                    
                    Rectangle
                    {
                        width: 8 * guiApp.scaleFactor
                        height: 8 * guiApp.scaleFactor
                        radius: width / 2
                        color: logicWeb3.activeConnectionsCount > 0 ? currTheme.lime : currTheme.gray
                    }
                    
                    Text
                    {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Active Connections: ") + logicWeb3.activeConnectionsCount
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                    }
                }
            }
        }
    }
    
    // Connect to Web3 module signals
    Connections
    {
        target: web3Module
        
        // Handle quota request signal
        function onQuotaRequestReceived(site, requestData, index)
        {
            console.log("[Web3Screen] Quota request received from:", site)
            logicWeb3.handleQuotaRequest(site, requestData, index)
        }
        
        // Handle connection request signal (existing)
        function onRcvWebConenctRequest(site, index)
        {
            console.log("[Web3Screen] Web connect request from:", site, "index:", index)
            // For now, just show quota request with minimal data
            // This can be enhanced later to show different types of requests
            var fallbackData = {
                "applicationName": site,
                "allowedCommands": ["getBalance", "getNetworkInfo"],
                "publicKey": "N/A",
                "id": "temp_" + Date.now(),
                "idUser": index
            }
            logicWeb3.handleQuotaRequest(site, fallbackData, index)
        }
        
        // Handle transaction success signal
        function onWebTransactionSuccessSignal(isSuccess)
        {
            console.log("[Web3Screen] Web transaction result:", isSuccess)
            // TODO: Show transaction result notification
        }
        
        // Handle server start error
        function onWeb3ServerStartError(errorMessage)
        {
            console.log("[Web3Screen] Web3 server error:", errorMessage)
            // TODO: Show error notification
        }
    }
}



