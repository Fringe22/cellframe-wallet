import QtQuick 2.12
import QtQml

QtObject
{
    id: logicWeb3
    
    // Properties for Web3 quota request data
    property var currentQuotaRequest: ({})
    property bool quotaRequestPending: false
    property string lastQuotaRequestId: ""
    
    // Properties for Web3 connection status
    property bool web3ServerRunning: false
    property bool securityManagerActive: false
    property int activeConnectionsCount: 0
    
    // Web3 quota popup instance
    property var quotaRequestPopup: null
    
    // Function to handle incoming quota request
    function handleQuotaRequest(site, requestData, requestIndex)
    {
        console.log("[LogicWeb3] Received quota request from site:", site)
        console.log("[LogicWeb3] Request data:", JSON.stringify(requestData))
        
        // Convert QVariant to JavaScript object if needed
        var data = requestData
        if (typeof requestData === "object" && requestData.toString) {
            try {
                data = JSON.parse(requestData.toString())
            } catch (e) {
                console.warn("[LogicWeb3] Failed to parse request data, using as-is")
                data = requestData
            }
        }
        
        // Store current request data
        currentQuotaRequest = {
            "site": site,
            "data": data,
            "index": requestIndex,
            "timestamp": Date.now()
        }
        
        quotaRequestPending = true
        lastQuotaRequestId = data.id || ""
        
        // Show quota request popup
        showQuotaRequestPopup()
    }
    
    // Function to show quota request popup
    function showQuotaRequestPopup()
    {
        if (!quotaRequestPopup) {
            console.error("[LogicWeb3] Quota request popup not initialized")
            return
        }
        
        // Prepare data for popup
        var popupData = {
            "applicationName": currentQuotaRequest.data.applicationName || "Unknown Application",
            "commandsCount": (currentQuotaRequest.data.allowedCommands || []).length,
            "commands": currentQuotaRequest.data.allowedCommands || [],
            "publicKey": currentQuotaRequest.data.publicKey || "",
            "id": currentQuotaRequest.data.id || "",
            "site": currentQuotaRequest.site || ""
        }
        
        quotaRequestPopup.openWithData(popupData)
    }
    
    // Function to approve quota request
    function approveQuotaRequest()
    {
        console.log("[LogicWeb3] Quota request approved for:", currentQuotaRequest.site)
        
        if (quotaRequestPending && currentQuotaRequest.index !== undefined) {
            // Send approval signal to Web3 module
            web3Module.webConnectRespond(true, currentQuotaRequest.index)
            clearCurrentRequest()
        }
    }
    
    // Function to reject quota request
    function rejectQuotaRequest()
    {
        console.log("[LogicWeb3] Quota request rejected for:", currentQuotaRequest.site)
        
        if (quotaRequestPending && currentQuotaRequest.index !== undefined) {
            // Send rejection signal to Web3 module
            web3Module.webConnectRespond(false, currentQuotaRequest.index)
            clearCurrentRequest()
        }
    }
    
    // Function to clear current request
    function clearCurrentRequest()
    {
        currentQuotaRequest = {}
        quotaRequestPending = false
        lastQuotaRequestId = ""
    }
    
    // Function to format commands list for display
    function formatCommandsList(commands)
    {
        if (!commands || commands.length === 0) {
            return "No commands specified"
        }
        
        return commands.join(", ")
    }
    
    // Function to get short ID for display
    function getShortId(id)
    {
        if (!id || id.length < 16) {
            return id
        }
        
        return id.substring(0, 8) + "..." + id.substring(id.length - 8)
    }
    
    // Function to get short public key for display
    function getShortPublicKey(publicKey)
    {
        if (!publicKey || publicKey.length < 20) {
            return publicKey
        }
        
        return publicKey.substring(0, 10) + "..." + publicKey.substring(publicKey.length - 10)
    }
}
