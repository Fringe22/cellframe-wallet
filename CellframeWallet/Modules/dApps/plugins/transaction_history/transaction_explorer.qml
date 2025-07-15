import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: transactionExplorer
    
    title: "Transaction Explorer"
    
    property bool isLoading: false
    property var allTransactions: []
    property var filteredTransactions: []
    property var networks: []
    property var wallets: []
    property string remoteNodeUrl: "rpc.cellframe.net"
    property string searchQuery: ""
    property int totalTransactions: 0
    property int totalNetworks: 0
    property int totalWallets: 0
    
    // Cellframe colors
    readonly property color primaryColor: "#1A1B23"
    readonly property color secondaryColor: "#2A2D3A"
    readonly property color accentColor: "#00D4FF"
    readonly property color textColor: "#FFFFFF"
    readonly property color subtextColor: "#8A8A8A"
    readonly property color successColor: "#00FF94"
    readonly property color warningColor: "#FFB800"
    readonly property color errorColor: "#FF5555"
    
    Rectangle {
        anchors.fill: parent
        color: primaryColor
        
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20
            
            // Header
            Text {
                text: "Transaction Explorer"
                font.pixelSize: 28
                font.bold: true
                color: textColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            Text {
                text: "Explore transactions across all networks and wallets"
                font.pixelSize: 14
                color: subtextColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            // Control Panel
            Rectangle {
                Layout.fillWidth: true
                height: 120
                color: secondaryColor
                radius: 10
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 15
                    
                    // Remote node URL input
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        
                        Text {
                            text: "Remote node URL:"
                            font.pixelSize: 14
                            color: textColor
                            Layout.preferredWidth: 140
                        }
                        
                        TextField {
                            id: remoteUrlField
                            Layout.fillWidth: true
                            text: remoteNodeUrl
                            placeholderText: "rpc.cellframe.net"
                            
                            background: Rectangle {
                                color: primaryColor
                                radius: 6
                                border.color: parent.activeFocus ? accentColor : subtextColor
                                border.width: 1
                            }
                            
                            color: textColor
                            font.pixelSize: 14
                            leftPadding: 10
                            rightPadding: 10
                            
                            onEditingFinished: {
                                if (text !== remoteNodeUrl) {
                                    remoteNodeUrl = text
                                    console.log("Remote node URL changed to:", remoteNodeUrl)
                                    loadAllData()
                                }
                            }
                        }
                        
                        Button {
                            text: "Load All"
                            width: 80
                            
                            background: Rectangle {
                                color: parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor
                                radius: 6
                            }
                            
                            contentItem: Text {
                                text: parent.text
                                font.pixelSize: 12
                                color: primaryColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            
                            onClicked: loadAllData()
                        }
                    }
                    
                    // Search field
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        
                        Text {
                            text: "Search:"
                            font.pixelSize: 14
                            color: textColor
                            Layout.preferredWidth: 140
                        }
                        
                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            placeholderText: "Enter transaction hash, wallet address, or network name..."
                            
                            background: Rectangle {
                                color: primaryColor
                                radius: 6
                                border.color: parent.activeFocus ? accentColor : subtextColor
                                border.width: 1
                            }
                            
                            color: textColor
                            font.pixelSize: 14
                            leftPadding: 10
                            rightPadding: 10
                            
                            onTextChanged: {
                                searchQuery = text
                                filterTransactions()
                            }
                        }
                        
                        Button {
                            text: "Clear"
                            width: 60
                            
                            background: Rectangle {
                                color: parent.pressed ? Qt.darker(warningColor, 1.1) : warningColor
                                radius: 6
                            }
                            
                            contentItem: Text {
                                text: parent.text
                                font.pixelSize: 12
                                color: primaryColor
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            
                            onClicked: {
                                searchField.text = ""
                                searchQuery = ""
                                filterTransactions()
                            }
                        }
                    }
                }
            }
            
            // Information Block
            Rectangle {
                Layout.fillWidth: true
                height: 80
                color: secondaryColor
                radius: 10
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 30
                    
                    // Transactions count
                    ColumnLayout {
                        spacing: 5
                        
                        Text {
                            text: filteredTransactions.length.toString()
                            font.pixelSize: 24
                            font.bold: true
                            color: accentColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                        
                        Text {
                            text: "Transactions"
                            font.pixelSize: 12
                            color: subtextColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                    
                    Rectangle {
                        width: 1
                        Layout.fillHeight: true
                        color: subtextColor
                        opacity: 0.3
                    }
                    
                    // Networks count
                    ColumnLayout {
                        spacing: 5
                        
                        Text {
                            text: totalNetworks.toString()
                            font.pixelSize: 24
                            font.bold: true
                            color: successColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                        
                        Text {
                            text: "Networks"
                            font.pixelSize: 12
                            color: subtextColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                    
                    Rectangle {
                        width: 1
                        Layout.fillHeight: true
                        color: subtextColor
                        opacity: 0.3
                    }
                    
                    // Wallets count
                    ColumnLayout {
                        spacing: 5
                        
                        Text {
                            text: totalWallets.toString()
                            font.pixelSize: 24
                            font.bold: true
                            color: warningColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                        
                        Text {
                            text: "Wallets"
                            font.pixelSize: 12
                            color: subtextColor
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                    
                    Item {
                        Layout.fillWidth: true
                    }
                    
                    // Loading indicator
                    Rectangle {
                        width: 40
                        height: 40
                        radius: 20
                        color: isLoading ? accentColor : "transparent"
                        visible: isLoading
                        
                        RotationAnimation on rotation {
                            duration: 1000
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            running: isLoading
                        }
                    }
                }
            }
            
            // Transaction List
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: secondaryColor
                radius: 10
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 15
                    
                    Text {
                        text: "Transactions"
                        font.pixelSize: 18
                        font.bold: true
                        color: textColor
                    }
                    
                    // Table Header
                    Rectangle {
                        Layout.fillWidth: true
                        height: 40
                        color: primaryColor
                        radius: 6
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10
                            
                            Text {
                                text: "Status"
                                font.pixelSize: 14
                                font.bold: true
                                color: accentColor
                                Layout.preferredWidth: 80
                            }
                            
                            Text {
                                text: "Date"
                                font.pixelSize: 14
                                font.bold: true
                                color: accentColor
                                Layout.preferredWidth: 150
                            }
                            
                            Text {
                                text: "Amount"
                                font.pixelSize: 14
                                font.bold: true
                                color: accentColor
                                Layout.preferredWidth: 150
                            }
                            
                            Text {
                                text: "Hash"
                                font.pixelSize: 14
                                font.bold: true
                                color: accentColor
                                Layout.fillWidth: true
                            }
                        }
                    }
                    
                    // Transaction List View
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        
                        ListView {
                            id: transactionListView
                            model: filteredTransactions
                            
                            delegate: Rectangle {
                                width: parent.width
                                height: 50
                                color: index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.05)
                                
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    
                                    onEntered: parent.color = Qt.rgba(0, 212, 255, 0.1)
                                    onExited: parent.color = index % 2 === 0 ? "transparent" : Qt.rgba(1, 1, 1, 0.05)
                                }
                                
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 10
                                    
                                    // Status
                                    Rectangle {
                                        width: 60
                                        height: 25
                                        radius: 12
                                        color: getStatusColor(modelData.status || "UNKNOWN")
                                        Layout.preferredWidth: 80
                                        
                                        Text {
                                            anchors.centerIn: parent
                                            text: getStatusText(modelData.status || "UNKNOWN")
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: textColor
                                        }
                                    }
                                    
                                    // Date
                                    Text {
                                        text: formatDate(modelData.date)
                                        font.pixelSize: 12
                                        color: textColor
                                        Layout.preferredWidth: 150
                                        elide: Text.ElideRight
                                    }
                                    
                                    // Amount
                                    Text {
                                        text: formatAmount(modelData.amount, modelData.token, modelData.type)
                                        font.pixelSize: 12
                                        color: getAmountColor(modelData.type)
                                        Layout.preferredWidth: 150
                                        elide: Text.ElideRight
                                    }
                                    
                                    // Hash
                                    Text {
                                        text: formatHash(modelData.hash)
                                        font.pixelSize: 12
                                        color: subtextColor
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                    
                    // Empty State
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: "transparent"
                        visible: !isLoading && filteredTransactions.length === 0
                        
                        ColumnLayout {
                            anchors.centerIn: parent
                            
                            Text {
                                text: searchQuery.length > 0 ? "🔍" : "📊"
                                font.pixelSize: 48
                                Layout.alignment: Qt.AlignHCenter
                            }
                            
                            Text {
                                text: searchQuery.length > 0 ? 
                                      "No transactions found for '" + searchQuery + "'" :
                                      "Click 'Load All' to load transactions"
                                font.pixelSize: 16
                                color: subtextColor
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }
                }
            }
        }
    }
    
    // Python integration
    Python {
        id: python
        
        Component.onCompleted: {
            console.log("TransactionExplorer: Starting initialization")
            
            // Add import path
            addImportPath(Qt.resolvedUrl("./python"))
            
            // Import required modules
            importModule('remote_node_wrapper', function () {
                console.log("TransactionExplorer: remote_node_wrapper imported")
            })
            importModule('remote_node_api', function () {
                console.log("TransactionExplorer: remote_node_api imported")
            })
            importModule('remote_node_client_base', function () {
                console.log("TransactionExplorer: remote_node_client_base imported")
            })
            
            console.log("TransactionExplorer: Modules import initiated")
        }
        
        onError: function(traceback) {
            console.error("TransactionExplorer Python error:", traceback)
        }
    }
    
    // Helper functions
    function getStatusColor(status) {
        switch(status.toUpperCase()) {
            case "ACCEPTED": return successColor
            case "PENDING": return warningColor
            case "REJECTED": return errorColor
            default: return subtextColor
        }
    }
    
    function getStatusText(status) {
        switch(status.toUpperCase()) {
            case "ACCEPTED": return "OK"
            case "PENDING": return "PEND"
            case "REJECTED": return "FAIL"
            default: return "UNK"
        }
    }
    
    function getAmountColor(type) {
        switch(type) {
            case "IN": return successColor
            case "OUT": return errorColor
            default: return warningColor
        }
    }
    
    function formatAmount(amount, token, type) {
        const prefix = type === "OUT" ? "-" : (type === "IN" ? "+" : "")
        return prefix + (amount || "0") + " " + (token || "UNKNOWN")
    }
    
    function formatHash(hash) {
        if (!hash) return "N/A"
        if (hash.length > 20) {
            return hash.substring(0, 20) + "..."
        }
        return hash
    }
    
    function formatDate(dateString) {
        if (!dateString) return "N/A"
        try {
            const date = new Date(dateString)
            return date.toLocaleDateString() + " " + date.toLocaleTimeString([], {hour: '2-digit', minute:'2-digit'})
        } catch (e) {
            return dateString
        }
    }
    
    // Data loading functions
    function loadAllData() {
        console.log("Loading all data from remote node:", remoteNodeUrl)
        isLoading = true
        allTransactions = []
        filteredTransactions = []
        networks = []
        wallets = []
        
        // First, get available networks and wallets
        loadNetworksAndWallets()
    }
    
    function loadNetworksAndWallets() {
        // Load networks
        python.call('remote_node_wrapper.get_remote_node_networks', ["http://" + remoteNodeUrl], function(result) {
            console.log("Networks response:", result)
            try {
                const networksData = JSON.parse(result)
                console.log("Parsed networks data structure:", JSON.stringify(networksData.result, null, 2))
                if (networksData.result && Array.isArray(networksData.result)) {
                    for (let item of networksData.result) {
                        if (item.networks && Array.isArray(item.networks)) {
                            networks = item.networks
                            break
                        }
                        // Alternative structure check - in case the networks are directly in the array
                        if (Array.isArray(item)) {
                            networks = item
                            break
                        }
                    }
                }
                totalNetworks = networks.length
                console.log("Loaded networks count:", networks.length)
                console.log("Loaded networks list:", JSON.stringify(networks))
            } catch (e) {
                console.error("Error parsing networks:", e)
                networks = ["Backbone", "Kelvin", "Subzero"]  // fallback
                totalNetworks = networks.length
            }
            
            loadWallets()
        })
    }
    
    function loadWallets() {
        // Load wallets
        python.call('remote_node_wrapper.get_remote_node_wallets', ["http://" + remoteNodeUrl], function(result) {
            console.log("Wallets response:", result)
            try {
                const walletsData = JSON.parse(result)
                console.log("Parsed wallets data structure:", JSON.stringify(walletsData.result, null, 2))
                if (walletsData.result && Array.isArray(walletsData.result)) {
                    for (let item of walletsData.result) {
                        if (Array.isArray(item)) {
                            wallets = item
                                .filter(w => w.Wallet)  // Only items with Wallet property
                                .map(w => w.Wallet.replace('.dwallet', ''))  // Extract wallet name without extension
                            break
                        }
                    }
                }
                totalWallets = wallets.length
                console.log("Loaded wallets count:", wallets.length)
                console.log("Loaded wallets list:", JSON.stringify(wallets))
            } catch (e) {
                console.error("Error parsing wallets:", e)
                wallets = []
                totalWallets = 0
            }
            
            loadAllTransactions()
        })
    }
    
    function loadAllTransactions() {
        let transactionsToLoad = []
        let loadedCount = 0
        let expectedCount = networks.length * wallets.length
        
        if (expectedCount === 0) {
            console.log("No networks or wallets available")
            isLoading = false
            return
        }
        
        console.log("Loading transactions for", networks.length, "networks and", wallets.length, "wallets")
        
        // Load transactions for each network and wallet combination
        networks.forEach(network => {
            wallets.forEach(wallet => {
                python.call('remote_node_wrapper.get_transaction_history_from_remote_node', 
                    [wallet, network, 50, 0, "http://" + remoteNodeUrl], function(result) {
                    console.log("Transaction response for", wallet, network, ":", result)
                    
                    try {
                        const txData = JSON.parse(result)
                        if (txData.result && Array.isArray(txData.result)) {
                            // Parse transaction data from remote node response
                            parseTransactionHistory(txData, network)
                        }
                    } catch (e) {
                        console.error("Error parsing transactions for", wallet, network, ":", e)
                    }
                    
                    loadedCount++
                    if (loadedCount >= expectedCount) {
                        // All requests completed
                        console.log("All transaction requests completed, total transactions:", allTransactions.length)
                        sortTransactionsByDate()
                        filterTransactions()
                        isLoading = false
                    }
                })
            })
        })
    }
    
    function parseTransactionHistory(txData, network) {
        if (!txData.result || !Array.isArray(txData.result) || txData.result.length === 0) {
            return
        }
        
        // Parse transaction data structure from remote node
        for (let resultItem of txData.result) {
            if (Array.isArray(resultItem) && resultItem.length > 2) {
                // Transactions start from index 2 (after address and limit)
                for (let i = 2; i < resultItem.length; i++) {
                    const txItem = resultItem[i]
                    if (txItem && txItem.hash) {
                        const transaction = parseTransaction(txItem, network)
                        if (transaction) {
                            allTransactions.push(transaction)
                        }
                    }
                }
            }
        }
    }
    
    function parseTransaction(txItem, network) {
        try {
            // Parse single transaction
            const tx = {
                hash: txItem.hash || "",
                status: txItem.status || "UNKNOWN",
                date: txItem.tx_created || "",
                network: network,
                type: "UNKNOWN",
                amount: "0",
                token: "UNKNOWN",
                from: "",
                to: ""
            }
            
            // Parse transaction data
            if (txItem.data && Array.isArray(txItem.data) && txItem.data.length > 0) {
                const firstItem = txItem.data[0]
                
                if (firstItem.tx_type === "recv") {
                    tx.type = "IN"
                    tx.amount = firstItem.recv_coins || "0"
                    tx.token = firstItem.token || "UNKNOWN"
                    tx.from = firstItem.source_address || ""
                } else if (firstItem.tx_type === "send") {
                    tx.type = "OUT"
                    tx.amount = firstItem.send_coins || "0"
                    tx.token = firstItem.token || "UNKNOWN"
                    tx.to = firstItem.destination_address || ""
                } else {
                    tx.type = "OTHER"
                    tx.amount = firstItem.recv_coins || firstItem.send_coins || "0"
                    tx.token = firstItem.token || "UNKNOWN"
                }
            }
            
            return tx
        } catch (e) {
            console.error("Error parsing transaction:", e)
            return null
        }
    }
    
    function sortTransactionsByDate() {
        allTransactions.sort((a, b) => {
            const dateA = new Date(a.date || 0)
            const dateB = new Date(b.date || 0)
            return dateB - dateA  // Newest first
        })
        totalTransactions = allTransactions.length
    }
    
    function filterTransactions() {
        if (!searchQuery || searchQuery.length === 0) {
            filteredTransactions = allTransactions
            return
        }
        
        const query = searchQuery.toLowerCase()
        filteredTransactions = allTransactions.filter(tx => {
            // Search by hash
            if (tx.hash && tx.hash.toLowerCase().includes(query)) {
                return true
            }
            
            // Search by network
            if (tx.network && tx.network.toLowerCase().includes(query)) {
                return true
            }
            
            // Search by address (from or to)
            if ((tx.from && tx.from.toLowerCase().includes(query)) ||
                (tx.to && tx.to.toLowerCase().includes(query))) {
                return true
            }
            
            return false
        })
        
        console.log("Filtered", filteredTransactions.length, "transactions from", allTransactions.length, "total")
    }
} 