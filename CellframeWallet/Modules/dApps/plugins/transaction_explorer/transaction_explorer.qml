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
    
    // Pagination properties
    property int currentPage: 0
    property int itemsPerPage: 20
    property int totalPages: 0
    property var paginatedTransactions: []
    
    // Multi-network pagination properties
    property var networkTransactions: ({}) // {network: [transactions]}
    property var networkOffsets: ({}) // {network: offset}
    property var allLoadedTransactions: [] // Combined and sorted transactions from all networks
    property int globalTotalCount: 0
    property bool isLoadingMore: false // Flag to prevent multiple simultaneous loads
    property int pendingPageNavigation: -1 // Page to navigate to after loading completes
    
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
                                currentPage = 0 // Reset to first page when searching
                                updatePagination()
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
                                currentPage = 0 // Reset to first page when clearing search
                                updatePagination()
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
                            text: (searchQuery && searchQuery.length > 0) ? filteredTransactions.length.toString() : globalTotalCount.toString()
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
                            model: paginatedTransactions
                            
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
                                        text: formatAmount(modelData.amount, modelData.token, modelData.type, modelData.from, modelData.to)
                                        font.pixelSize: 12
                                        color: getAmountColor(modelData.type, modelData.from, modelData.to)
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
                        visible: !isLoading && paginatedTransactions.length === 0
                        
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
                    
                    // Pagination Controls
                    Rectangle {
                        Layout.fillWidth: true
                        height: 60
                        color: secondaryColor
                        radius: 10
                        visible: !isLoading && (paginatedTransactions.length > 0 || currentPage > 0)
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 15
                            
                            // Previous Page Button
                            Button {
                                text: "← Previous"
                                enabled: currentPage > 0
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                }
                                
                                contentItem: Text {
                                    text: parent.text
                                    font.pixelSize: 14
                                    color: parent.enabled ? primaryColor : Qt.darker(subtextColor, 1.3)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                
                                onClicked: goToPreviousPage()
                            }
                            
                            // Page Info
                            Text {
                                text: {
                                    const startItem = currentPage * itemsPerPage + 1
                                    const totalCount = (searchQuery && searchQuery.length > 0) ? filteredTransactions.length : globalTotalCount
                                    const endItem = Math.min((currentPage + 1) * itemsPerPage, totalCount)
                                    const searchText = (searchQuery && searchQuery.length > 0) ? " (filtered)" : ""
                                    return startItem + "-" + endItem + " transactions" + searchText + " (Page " + (currentPage + 1) + " of " + Math.max(1, totalPages) + ")"
                                }
                                font.pixelSize: 14
                                color: textColor
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            
                            // Next Page Button
                            Button {
                                text: "Next →"
                                enabled: currentPage < totalPages - 1
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                }
                                
                                contentItem: Text {
                                    text: parent.text
                                    font.pixelSize: 14
                                    color: parent.enabled ? primaryColor : Qt.darker(subtextColor, 1.3)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                
                                onClicked: goToNextPage()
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
    
    // Transaction parsing helper functions
    function extractAmountFromTransaction(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) {
            return "0"
        }
        
        // Look for OUT items which contain the amount
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "OUT" && item.Coins) {
                return item.Coins
            }
        }
        return "0"
    }
    
    function extractTokenFromTransaction(txItem) {
        // First check the top-level token ticker
        if (txItem["token ticker"] && txItem["token ticker"].trim() !== "") {
            return txItem["token ticker"]
        }
        
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) {
            return "UNKNOWN"
        }
        
        // Look for IN_EMS items which contain token ticker
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "IN_EMS" && item.ticker && item.ticker.trim() !== "") {
                return item.ticker
            }
        }
        
        // Default to CELL if no specific token found
        return "CELL"
    }
    
    function extractFromAddressFromTransaction(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) {
            return ""
        }
        
        // Look for SIG items which contain sender address
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "SIG" && item["Sender addr"]) {
                return item["Sender addr"]
            }
        }
        return ""
    }
    
    function extractToAddressFromTransaction(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) {
            return ""
        }
        
        // Look for OUT items which contain recipient address
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "OUT" && item.Address) {
                return item.Address
            }
        }
        return ""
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
    
    function getAmountColor(type, from, to) {
        // For new API format, determine direction by checking addresses
        // If we have a 'to' address but no 'from', it's likely incoming
        // If we have a 'from' address but no 'to', it's likely outgoing
        if (to && !from) {
            return successColor  // Incoming (green)
        } else if (from && !to) {
            return errorColor    // Outgoing (red)
        } else {
            // Fallback to status-based coloring
            switch(type) {
                case "IN": return successColor
                case "OUT": return errorColor
                case "ACCEPTED": return successColor
                case "DECLINED": return errorColor
                default: return warningColor
            }
        }
    }
    
    function formatAmount(amount, token, type, from, to) {
        // Determine direction based on addresses for new API format
        let prefix = ""
        if (to && !from) {
            prefix = "+"  // Incoming
        } else if (from && !to) {
            prefix = "-"  // Outgoing  
        } else {
            // Fallback to type-based detection
            prefix = type === "OUT" ? "-" : (type === "IN" ? "+" : "")
        }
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
            
            loadGlobalTransactionCount()
        })
    }
    
    function loadGlobalTransactionCount() {
        if (networks.length === 0) {
            console.log("No networks available")
            return
        }
        
        console.log("Loading global transaction count from all networks")
        
        let loadedCount = 0
        let expectedCount = networks.length
        globalTotalCount = 0
        
        networks.forEach(network => {
            python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                [network, "http://" + remoteNodeUrl], function(result) {
                console.log("Transaction count response for network", network, ":", result)
                
                try {
                    const countData = JSON.parse(result)
                    console.log("Parsed count data for network", network, ":", countData)
                    
                    if (countData.result && Array.isArray(countData.result) && countData.result.length > 0) {
                        const txCount = countData.result[0]["Number of transaction"]
                        if (typeof txCount === 'number') {
                            console.log("Adding", txCount, "transactions from network", network)
                            globalTotalCount += txCount
                        } else {
                            console.warn("Transaction count is not a number for network", network, ":", txCount)
                        }
                    } else {
                        console.warn("Invalid result structure for network", network, ":", countData.result)
                    }
                } catch (e) {
                    console.error("Error parsing transaction count for network", network, ":", e)
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    console.log("Global transaction count loaded:", globalTotalCount)
                    totalTransactions = globalTotalCount
                    // Initialize network offsets
                    initializeNetworkOffsets()
                    // Start loading first page
                    loadAllTransactions()
                }
            })
        })
    }
    
    function initializeNetworkOffsets() {
        networkOffsets = {}
        networkTransactions = {}
        allLoadedTransactions = []
        isLoadingMore = false
        pendingPageNavigation = -1
        
        networks.forEach(network => {
            networkOffsets[network] = 0
            networkTransactions[network] = []
        })
    }
    
    function loadAllTransactions() {
        if (networks.length === 0) {
            console.log("No networks available")
            isLoading = false
            isLoadingMore = false
            return
        }
        
        if (!isLoading) {
            isLoading = true
        }
        isLoadingMore = true
        console.log("Loading transactions from all networks for pagination")
        
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            const offset = networkOffsets[network] || 0
            console.log(`Loading 20 transactions from network ${network}, offset: ${offset}`)
            
            python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                [network, 20, offset, "http://" + remoteNodeUrl], function(result) {
                console.log("Transactions response for network", network, ":", result)
                
                try {
                    const txData = JSON.parse(result)
                    if (txData.result && Array.isArray(txData.result)) {
                        const networkTxs = parseNetworkTransactionHistory(txData, network)
                        console.log(`Network ${network}: parsed ${networkTxs.length} transactions, offset was ${networkOffsets[network] || 0}`)
                        
                        if (!networkTransactions[network]) {
                            networkTransactions[network] = []
                        }
                        
                        // Avoid duplicates - check if transactions already exist
                        const existingHashes = new Set(networkTransactions[network].map(tx => tx.hash))
                        const newTxs = networkTxs.filter(tx => !existingHashes.has(tx.hash))
                        
                        networkTransactions[network] = networkTransactions[network].concat(newTxs)
                        console.log(`Network ${network}: total cached transactions: ${networkTransactions[network].length}, added new: ${newTxs.length}`)
                    }
                    else {
                        console.error("Invalid result structure for network", network, ":", txData.result)
                    }
                } catch (e) {
                    console.error("Error parsing transactions for network", network, ":", e)
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    // All network requests completed
                    combineAndSortTransactions()
                    updatePagination()
                    isLoading = false
                    isLoadingMore = false
                    
                    // Handle pending navigation after loading completes
                    if (pendingPageNavigation >= 0) {
                        console.log(`Loading completed, navigating to pending page: ${pendingPageNavigation}`)
                        const targetPage = pendingPageNavigation
                        pendingPageNavigation = -1
                        currentPage = targetPage
                        updatePaginatedTransactions()
                    }
                }
            })
        })
    }
    
    function parseNetworkTransactionHistory(txData, network) {
        const transactions = []
        
        if (!txData.result || !Array.isArray(txData.result) || txData.result.length === 0) {
            return transactions
        }
        
        // Parse transaction data structure from remote node
        // Fixed: Now properly handles new tx_history API format where:
        // - Metadata objects (offset/limit) can be anywhere in the array
        // - Network summary objects can be anywhere in the array  
        // - Only objects with 'hash' field are actual transactions
        for (let resultItem of txData.result) {
            if (Array.isArray(resultItem)) {
                // Iterate through all items in the array and check each one
                for (let item of resultItem) {
                    // Check if this item is a transaction (has hash field)
                    if (item && typeof item === 'object' && item.hash) {
                        // Create transaction object with additional network info
                        const transaction = {
                            hash: item.hash,
                            date: item["tx created"] ? new Date(item["tx created"]) : new Date(),
                            amount: extractAmountFromTransaction(item),
                            token: extractTokenFromTransaction(item),
                            type: item.status || "UNKNOWN",
                            status: item.status || "UNKNOWN", 
                            network: network,
                            from: extractFromAddressFromTransaction(item),
                            to: extractToAddressFromTransaction(item)
                        }
                        transactions.push(transaction)
                    }
                    // Skip non-transaction objects (offset/limit metadata, network summary, etc.)
                }
            }
        }
        
        console.log(`Parsed ${transactions.length} transactions from network ${network}`)
        if (transactions.length > 0) {
            console.log(`  First tx hash: ${transactions[0].hash}`)
            console.log(`  Last tx hash: ${transactions[transactions.length - 1].hash}`)
        }
        return transactions
    }
    
    function parseTransactionHistory(txData, network) {
        if (!txData.result || !Array.isArray(txData.result) || txData.result.length === 0) {
            return
        }
        
        // Parse transaction data structure from remote node
        for (let resultItem of txData.result) {
            if (Array.isArray(resultItem)) {
                // Iterate through all items in the array and check each one
                for (let item of resultItem) {
                    // Check if this item is a transaction (has hash field)
                    if (item && typeof item === 'object' && item.hash) {
                        const transaction = parseTransaction(item, network)
                        if (transaction) {
                            allTransactions.push(transaction)
                        }
                    }
                    // Skip non-transaction objects (offset/limit metadata, network summary, etc.)
                }
            }
        }
    }
    
    function parseTransaction(txItem, network) {
        try {
            // Parse single transaction using new API format
            const tx = {
                hash: txItem.hash || "",
                status: txItem.status || "UNKNOWN",
                date: txItem["tx created"] || "",
                network: network,
                type: txItem.status || "UNKNOWN",
                amount: extractAmountFromTransaction(txItem),
                token: extractTokenFromTransaction(txItem),
                from: extractFromAddressFromTransaction(txItem),
                to: extractToAddressFromTransaction(txItem)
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
    
    function combineAndSortTransactions() {
        // Combine all transactions from all networks
        allLoadedTransactions = []
        
        console.log("=== COMBINING TRANSACTIONS ===")
        let expectedTotal = 0
        networks.forEach(network => {
            const networkOffset = networkOffsets[network] || 0
            const expectedForNetwork = networkOffset + 20
            expectedTotal += expectedForNetwork
            
            if (networkTransactions[network] && Array.isArray(networkTransactions[network])) {
                const networkTxCount = networkTransactions[network].length
                console.log(`Network ${network}: ${networkTxCount} transactions (expected: ${expectedForNetwork}, offset: ${networkOffset})`)
                allLoadedTransactions = allLoadedTransactions.concat(networkTransactions[network])
            } else {
                console.log(`Network ${network}: no transactions (expected: ${expectedForNetwork})`)
            }
        })
        
        console.log(`Expected total from all networks: ${expectedTotal} transactions`)
        
        console.log(`Before sorting: ${allLoadedTransactions.length} total transactions`)
        
        // Remove duplicates across networks (same transaction hash)
        const uniqueTransactions = []
        const seenHashes = new Set()
        
        allLoadedTransactions.forEach(tx => {
            if (!seenHashes.has(tx.hash)) {
                seenHashes.add(tx.hash)
                uniqueTransactions.push(tx)
            }
        })
        
        console.log(`After deduplication: ${uniqueTransactions.length} unique transactions`)
        
        // Sort by date (newest first)
        uniqueTransactions.sort((a, b) => {
            const dateA = new Date(a.date || 0)
            const dateB = new Date(b.date || 0)
            return dateB - dateA
        })
        
        allLoadedTransactions = uniqueTransactions
        console.log(`Final combined and sorted: ${allLoadedTransactions.length} transactions`)
        console.log("=== END COMBINING ===")
        
        // Update allTransactions for compatibility with existing functions
        allTransactions = allLoadedTransactions.slice()
    }
    
    function updatePagination() {
        filterTransactions()
        
        if (searchQuery && searchQuery.length > 0) {
            // When searching, calculate pages based on filtered results
            totalPages = Math.ceil(filteredTransactions.length / itemsPerPage)
        } else {
            // When not searching, use global count
            totalPages = Math.ceil(globalTotalCount / itemsPerPage)
        }
        
        updatePaginatedTransactions()
    }
    
    function updatePaginatedTransactions() {
        const startIndex = currentPage * itemsPerPage
        const endIndex = startIndex + itemsPerPage
        
        console.log(`=== PAGINATION UPDATE ===`)
        console.log(`Current page: ${currentPage}, Items per page: ${itemsPerPage}`)
        console.log(`Start index: ${startIndex}, End index: ${endIndex}`)
        
        if (searchQuery && searchQuery.length > 0) {
            // When searching, use filtered transactions
            console.log(`Using filtered transactions (${filteredTransactions.length} total)`)
            paginatedTransactions = filteredTransactions.slice(startIndex, endIndex)
        } else {
            // When not searching, use all loaded transactions 
            console.log(`Using all loaded transactions (${allLoadedTransactions.length} total)`)
            paginatedTransactions = allLoadedTransactions.slice(startIndex, endIndex)
        }
        
        console.log(`Result: ${paginatedTransactions.length} transactions for current page`)
        console.log(`=== END PAGINATION ===`)
    }
    
    function goToNextPage() {
        console.log(`=== GO TO NEXT PAGE ===`)
        console.log(`Current page: ${currentPage}`)
        console.log(`Search query: "${searchQuery}"`)
        
        if (searchQuery && searchQuery.length > 0) {
            // When searching, just navigate through filtered results
            const maxPage = Math.ceil(filteredTransactions.length / itemsPerPage) - 1
            console.log(`Search mode: max page = ${maxPage}`)
            
            if (currentPage < maxPage) {
                currentPage++
                console.log(`Moving to page ${currentPage}`)
                updatePaginatedTransactions()
            } else {
                console.log(`Already at last page in search mode`)
            }
        } else {
            // When not searching, check if we need to load more data
            const currentPageEndIndex = (currentPage + 1) * itemsPerPage
            const nextPageEndIndex = (currentPage + 2) * itemsPerPage
            console.log(`Normal mode: current page ends at index ${currentPageEndIndex}`)
            console.log(`Next page would end at index ${nextPageEndIndex}`)
            console.log(`Currently loaded: ${allLoadedTransactions.length} transactions`)
            console.log(`Global total: ${globalTotalCount} transactions`)
            
            // Load more data if current page needs more transactions OR if we're close to running out
            if ((currentPageEndIndex > allLoadedTransactions.length || nextPageEndIndex > allLoadedTransactions.length) && 
                allLoadedTransactions.length < globalTotalCount && !isLoadingMore) {
                console.log(`Need to load more data - calling loadMoreTransactionsFromNetworks()`)
                pendingPageNavigation = currentPage + 1
                loadMoreTransactionsFromNetworks()
                return // Wait for loading to complete
            }
            
            const maxGlobalPage = Math.ceil(globalTotalCount / itemsPerPage) - 1
            console.log(`Max global page: ${maxGlobalPage}`)
            
            if (currentPage < maxGlobalPage) {
                currentPage++
                console.log(`Moving to page ${currentPage}`)
                updatePaginatedTransactions()
            } else {
                console.log(`Already at last page globally`)
            }
        }
        console.log(`=== END GO TO NEXT PAGE ===`)
    }
    
    function goToPreviousPage() {
        if (currentPage > 0) {
            currentPage--
            updatePaginatedTransactions()
        }
    }
    
    function loadMoreTransactionsFromNetworks() {
        console.log("=== LOADING MORE TRANSACTIONS ===")
        console.log(`Currently have ${allLoadedTransactions.length} transactions, need more`)
        console.log("Current network offsets before increment:")
        networks.forEach(network => {
            const cached = networkTransactions[network] ? networkTransactions[network].length : 0
            console.log(`  ${network}: offset ${networkOffsets[network] || 0}, cached: ${cached}`)
        })
        
        // Increment offsets for all networks
        networks.forEach(network => {
            const oldOffset = networkOffsets[network] || 0
            networkOffsets[network] = oldOffset + 20
            console.log(`${network}: offset ${oldOffset} -> ${networkOffsets[network]}`)
        })
        
        console.log(`Expected to load ${networks.length * 20} more transactions (20 per network)`)
        console.log("Loading next batch with new offsets...")
        // Load next batch
        loadAllTransactions()
    }
} 