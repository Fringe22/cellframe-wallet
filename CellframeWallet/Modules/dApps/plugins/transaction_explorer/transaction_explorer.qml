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
    
    // Enhanced pagination properties
    property int currentPage: 0
    property int itemsPerPage: 20
    property int totalPages: 0
    property var paginatedTransactions: []
    
    // NEW: QML ListModel for more reliable ListView updates
    ListModel {
        id: transactionListModel
    }
    
    // NEW: UI blocking during list updates
    property bool isUpdatingList: false
    
    // NEW: Improved multi-network buffer architecture
    property var networkBuffers: ({}) // {network: [expanding buffer of transactions]}
    property var networkOffsets: ({}) // {network: current offset}
    property var networkTotalCounts: ({}) // {network: last known total count}
    property var stableGlobalCount: 0 // Stable count until "Load All" is pressed
    property bool isInitialLoad: true // Flag for initial vs subsequent loads
    property bool isLoadingMore: false
    property bool isPaginationLoading: false // NEW: Loading state for pagination
    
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
                            text: {
                                if (searchQuery && searchQuery.length > 0) {
                                    return filteredTransactions.length.toString()
                                }
                                return stableGlobalCount > 0 ? stableGlobalCount.toString() : "0"
                            }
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
                        color: (isLoading || isPaginationLoading) ? accentColor : "transparent"
                        visible: isLoading || isPaginationLoading
                        
                        RotationAnimation on rotation {
                            duration: 1000
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            running: isLoading || isPaginationLoading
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
                        
                        // Pagination loading overlay
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0, 0, 0, 0.3)
                            visible: isPaginationLoading
                            z: 10
                            
                            Rectangle {
                                anchors.centerIn: parent
                                width: 100
                                height: 100
                                radius: 50
                                color: accentColor
                                
                                Text {
                                    anchors.centerIn: parent
                                    text: "Loading..."
                                    color: primaryColor
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                
                                RotationAnimation on rotation {
                                    duration: 1000
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 360
                                    running: isPaginationLoading
                                }
                            }
                        }
                        
                        ListView {
                            id: transactionListView
                            anchors.fill: parent
                            model: transactionListModel
                            enabled: !isPaginationLoading && !isUpdatingList
                            
                            onCountChanged: {
                                console.log(`LISTVIEW: Model count changed to ${count}`)
                            }
                            
                            Component.onCompleted: {
                                console.log(`LISTVIEW: ListView completed. Initial count=${count}`)
                            }
                            
                            delegate: Rectangle {
                                width: ListView.view ? ListView.view.width : 200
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
                                        color: getStatusColor(model.status || "UNKNOWN")
                                        Layout.preferredWidth: 80
                                        
                                        Text {
                                            anchors.centerIn: parent
                                            text: getStatusText(model.status || "UNKNOWN")
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: textColor
                                        }
                                    }
                                    
                                    // Date
                                    Text {
                                        text: formatDate(model.date)
                                        font.pixelSize: 12
                                        color: textColor
                                        Layout.preferredWidth: 150
                                        elide: Text.ElideRight
                                    }
                                    
                                    // Amount
                                    Text {
                                        text: formatAmount(model.amount, model.token, model.type, model.from, model.to)
                                        font.pixelSize: 12
                                        color: getAmountColor(model.type, model.from, model.to)
                                        Layout.preferredWidth: 150
                                        elide: Text.ElideRight
                                    }
                                    
                                    // Hash
                                    Text {
                                        text: formatHash(model.hash)
                                        font.pixelSize: 12
                                        color: subtextColor
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                        
                        // List update loading overlay
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0, 0, 0, 0.1)
                            visible: isUpdatingList
                            z: 5
                            
                            Rectangle {
                                anchors.centerIn: parent
                                width: 60
                                height: 60
                                radius: 30
                                color: accentColor
                                opacity: 0.8
                                
                                Text {
                                    anchors.centerIn: parent
                                    text: "..."
                                    color: primaryColor
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                
                                RotationAnimation on rotation {
                                    duration: 500
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 360
                                    running: isUpdatingList
                                }
                            }
                        }
                    }
                    
                    // Empty State
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: "transparent"
                        visible: !isLoading && transactionListModel.count === 0
                        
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
                        visible: !isLoading && (transactionListModel.count > 0 || currentPage > 0 || isPaginationLoading)
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 15
                            
                            // Previous Page Button
                            Button {
                                text: "← Previous"
                                enabled: currentPage > 0 && !isPaginationLoading && !isUpdatingList
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: (isPaginationLoading || isUpdatingList) ? 0.5 : 1.0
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
                                    if (isPaginationLoading) {
                                        return "Loading next page..."
                                    }
                                    if (isUpdatingList) {
                                        return "Updating list..."
                                    }
                                    const startItem = currentPage * itemsPerPage + 1
                                    const totalCount = (searchQuery && searchQuery.length > 0) ? filteredTransactions.length : stableGlobalCount
                                    const endItem = Math.min((currentPage + 1) * itemsPerPage, totalCount)
                                    const searchText = (searchQuery && searchQuery.length > 0) ? " (filtered)" : ""
                                    return startItem + "-" + endItem + " transactions" + searchText + " (Page " + (currentPage + 1) + " of " + Math.max(1, totalPages) + ")"
                                }
                                font.pixelSize: 14
                                color: (isPaginationLoading || isUpdatingList) ? accentColor : textColor
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            
                            // Next Page Button
                            Button {
                                text: "Next →"
                                enabled: currentPage < totalPages - 1 && !isPaginationLoading && !isUpdatingList
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: (isPaginationLoading || isUpdatingList) ? 0.5 : 1.0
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
    
    // NEW: Enhanced data loading functions with buffer architecture
    function loadAllData() {
        console.log("=== LOAD ALL DATA - RESETTING EVERYTHING ===")
        console.log("Loading all data from remote node:", remoteNodeUrl)
        isLoading = true
        isInitialLoad = true
        isPaginationLoading = false // Reset pagination loading state
        isLoadingMore = false // Reset loading more state
        
        // Reset all data structures
        allTransactions = []
        filteredTransactions = []
        networks = []
        wallets = []
        networkBuffers = {}
        networkOffsets = {}
        networkTotalCounts = {}
        stableGlobalCount = 0
        currentPage = 0
        paginatedTransactions = []
        searchQuery = "" // Clear search query
        
        // Clear search field UI
        if (searchField) {
            searchField.text = ""
        }
        
        // Load networks and wallets first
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
            
            // NEW: Initialize buffer architecture with transaction count loading
            initializeBufferArchitecture()
        })
    }
    
    // NEW: Initialize the enhanced buffer architecture
    function initializeBufferArchitecture() {
        console.log("=== INITIALIZING BUFFER ARCHITECTURE ===")
        if (networks.length === 0) {
            console.log("No networks available")
            isLoading = false
            return
        }
        
        // Initialize data structures for each network
        networks.forEach(network => {
            networkBuffers[network] = []
            networkOffsets[network] = 0
            networkTotalCounts[network] = 0
        })
        
        // Load initial transaction counts for all networks
        loadInitialTransactionCounts()
    }
    
    // NEW: Load initial transaction counts (for stable pagination baseline)
    function loadInitialTransactionCounts() {
        console.log("=== LOADING INITIAL TRANSACTION COUNTS ===")
        
        let loadedCount = 0
        let expectedCount = networks.length
        let totalCount = 0
        
        networks.forEach(network => {
            python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                [network, "http://" + remoteNodeUrl], function(result) {
                console.log("Transaction count response for network", network, ":", result)
                
                try {
                    const countData = JSON.parse(result)
                    if (countData.result && Array.isArray(countData.result) && countData.result.length > 0) {
                        const txCount = countData.result[0]["Number of transaction"]
                        if (typeof txCount === 'number') {
                            networkTotalCounts[network] = txCount
                            totalCount += txCount
                            console.log(`Network ${network}: ${txCount} transactions`)
                        }
                    }
                } catch (e) {
                    console.error("Error parsing transaction count for network", network, ":", e)
                    networkTotalCounts[network] = 0
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    stableGlobalCount = totalCount
                    console.log("Stable global count set to:", stableGlobalCount)
                    
                    // Now load initial buffers (20 transactions per network)
                    loadInitialBuffers()
                }
            })
        })
    }
    
    // NEW: Load initial 20 transactions for each network
    function loadInitialBuffers() {
        console.log("=== LOADING INITIAL BUFFERS (20 per network) ===")
        
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            console.log(`Loading initial 20 transactions for network: ${network}`)
            
            python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                [network, 20, 0, "http://" + remoteNodeUrl], function(result) {
                console.log("Initial buffer response for network", network, ":", result)
                
                try {
                    const txData = JSON.parse(result)
                    if (txData.result && Array.isArray(txData.result)) {
                        const networkTxs = parseNetworkTransactionHistory(txData, network)
                        networkBuffers[network] = networkTxs.slice(0, 20) // Ensure exactly 20 or less
                        networkOffsets[network] = 20 // Set initial offset after loading 20 items
                        console.log(`Network ${network}: loaded ${networkBuffers[network].length} transactions into buffer, offset set to 20`)
                    }
                } catch (e) {
                    console.error("Error parsing initial buffer for network", network, ":", e)
                    networkBuffers[network] = []
                    networkOffsets[network] = 0
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    console.log("All initial buffers loaded")
                    
                    // Update pagination with initial data
                    updateGlobalPaginationFromBuffers()
                    isLoading = false
                    isInitialLoad = false
                }
            })
        })
    }
    
    // NEW: Update pagination using buffer architecture
    function updateGlobalPaginationFromBuffers() {
        console.log("=== UPDATING PAGINATION FROM BUFFERS ===")
        
        // Combine all buffer transactions and sort by date
        let allBufferTransactions = []
        networks.forEach(network => {
            if (networkBuffers[network] && Array.isArray(networkBuffers[network])) {
                console.log(`Network ${network}: ${networkBuffers[network].length} transactions in buffer`)
                allBufferTransactions = allBufferTransactions.concat(networkBuffers[network])
            }
        })
        
        // Remove duplicates and sort by date
        const uniqueTransactions = []
        const seenHashes = new Set()
        
        allBufferTransactions.forEach(tx => {
            if (!seenHashes.has(tx.hash)) {
                seenHashes.add(tx.hash)
                uniqueTransactions.push(tx)
            }
        })
        
        // Sort by date (newest first)
        uniqueTransactions.sort((a, b) => {
            const dateA = new Date(a.date || 0)
            const dateB = new Date(b.date || 0)
            return dateB - dateA
        })
        
        allTransactions = uniqueTransactions
        console.log(`Combined ${allTransactions.length} unique transactions from all buffers`)
        console.log(`DEBUG: allTransactions assigned, first hash: ${allTransactions.length > 0 ? allTransactions[0].hash : 'EMPTY'}`)
        
        // Update pagination
        updatePagination()
    }
    
    // NEW: Enhanced goToNextPage with buffer refill logic
    function goToNextPage() {
        console.log("=== GO TO NEXT PAGE (Enhanced) ===")
        console.log(`Current page: ${currentPage}`)
        console.log(`Search query: "${searchQuery}"`)
        
        // Don't allow navigation during pagination loading
        if (isPaginationLoading) {
            console.log("Pagination loading in progress, ignoring navigation request")
            return
        }
        
        if (searchQuery && searchQuery.length > 0) {
            // When searching, just navigate through filtered results
            const maxPage = Math.ceil(filteredTransactions.length / itemsPerPage) - 1
            console.log(`Search mode: max page = ${maxPage}`)
            
            if (currentPage < maxPage) {
                currentPage++
                console.log(`Moving to page ${currentPage}`)
                updatePaginatedTransactions()
            }
        } else {
            // Normal mode: check if we have enough data for next page
            const maxPage = Math.ceil(stableGlobalCount / itemsPerPage) - 1
            console.log(`Normal mode: max page = ${maxPage}, stable count = ${stableGlobalCount}`)
            
            if (currentPage < maxPage) {
                // Calculate what we need for the next page
                const nextPageStartIndex = (currentPage + 1) * itemsPerPage
                const nextPageEndIndex = (currentPage + 2) * itemsPerPage
                const futurePageEndIndex = (currentPage + 3) * itemsPerPage // Look ahead for preloading
                
                console.log(`Next page needs transactions from index ${nextPageStartIndex} to ${nextPageEndIndex}`)
                console.log(`Currently have ${allTransactions.length} transactions loaded`)
                
                // Check if we have enough data for the next page
                if (nextPageEndIndex <= allTransactions.length) {
                    // We have enough data - move to next page immediately
                    currentPage++
                    console.log(`Moving to page ${currentPage} (data available)`)
                    updatePaginatedTransactions()
                    
                    // Preload more data for future pages if needed
                    if (futurePageEndIndex > allTransactions.length && !isLoadingMore) {
                        console.log("Preloading data for future pages")
                        expandNetworkBuffers()
                    }
                } else {
                    // We don't have enough data - show loading and load data first
                    console.log("Need to load data for next page - showing loading state")
                    isPaginationLoading = true
                    loadDataForNextPage(currentPage + 1)
                }
            }
        }
    }
    
    // NEW: Load data specifically for next page navigation
    function loadDataForNextPage(targetPage) {
        console.log(`=== LOADING DATA FOR PAGE ${targetPage} ===`)
        
        // Store target page to ensure we navigate to correct page after loading
        const storedTargetPage = targetPage
        
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            // STEP 1: Get current transaction count to calculate offset compensation
            python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                [network, "http://" + remoteNodeUrl], function(countResult) {
                
                try {
                    const countData = JSON.parse(countResult)
                    let newTotalCount = 0
                    
                    if (countData.result && Array.isArray(countData.result) && countData.result.length > 0) {
                        newTotalCount = countData.result[0]["Number of transaction"]
                    }
                    
                    const oldTotalCount = networkTotalCounts[network] || 0
                    const countDifference = newTotalCount - oldTotalCount
                    
                    console.log(`Network ${network}: old count = ${oldTotalCount}, new count = ${newTotalCount}, difference = ${countDifference}`)
                    
                    // STEP 2: Calculate next offset (current buffer size + compensation)
                    const currentBufferSize = networkBuffers[network] ? networkBuffers[network].length : 0
                    const baseOffset = networkOffsets[network] || 0
                    const rawOffset = baseOffset + countDifference + currentBufferSize
                    const compensatedOffset = Math.max(0, rawOffset) // Prevent negative offset
                    
                    console.log(`Network ${network}: current buffer size = ${currentBufferSize}, raw offset = ${rawOffset}, final offset = ${compensatedOffset}`)
                    
                    // STEP 3: Load additional 20 transactions to expand buffer
                    const itemsToLoad = 20
                    
                    python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                        [network, itemsToLoad, compensatedOffset, "http://" + remoteNodeUrl], function(txResult) {
                        
                        try {
                            const txData = JSON.parse(txResult)
                            if (txData.result && Array.isArray(txData.result)) {
                                const newTxs = parseNetworkTransactionHistory(txData, network)
                                
                                // Add new transactions to buffer (expand, don't replace)
                                if (!networkBuffers[network]) {
                                    networkBuffers[network] = []
                                }
                                networkBuffers[network] = networkBuffers[network].concat(newTxs)
                                console.log(`Network ${network}: expanded buffer by ${newTxs.length} transactions, total buffer size: ${networkBuffers[network].length}`)
                            }
                        } catch (e) {
                            console.error("Error parsing expand transactions for network", network, ":", e)
                        }
                        
                        // Update network state
                        networkTotalCounts[network] = newTotalCount
                        
                        loadedCount++
                        if (loadedCount >= expectedCount) {
                            console.log(`All data loaded for page ${storedTargetPage} - updating pagination and navigating`)
                            updateGlobalPaginationFromBuffers()
                            
                            // CRITICAL: Set currentPage BEFORE updating UI
                            currentPage = storedTargetPage
                            console.log(`Navigation: currentPage set to ${currentPage}`)
                            
                            // Clear loading state
                            isPaginationLoading = false
                            
                            // Update UI with new page
                            updatePaginatedTransactions()
                        }
                    })
                    
                } catch (e) {
                    console.error("Error loading data for next page, network", network, ":", e)
                    loadedCount++
                    if (loadedCount >= expectedCount) {
                        updateGlobalPaginationFromBuffers()
                        
                        // Navigate even if there was an error and clear loading state
                        currentPage = storedTargetPage
                        isPaginationLoading = false
                        updatePaginatedTransactions()
                    }
                }
            })
        })
    }
    
    // NEW: Expand network buffers (don't remove, just add more) - for background preloading
    function expandNetworkBuffers() {
        console.log("=== EXPANDING NETWORK BUFFERS (Background) ===")
        
        if (isLoadingMore) {
            console.log("Already loading more data, skipping...")
            return
        }
        
        isLoadingMore = true
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            // STEP 1: Get current transaction count to calculate offset compensation
            python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                [network, "http://" + remoteNodeUrl], function(countResult) {
                
                try {
                    const countData = JSON.parse(countResult)
                    let newTotalCount = 0
                    
                    if (countData.result && Array.isArray(countData.result) && countData.result.length > 0) {
                        newTotalCount = countData.result[0]["Number of transaction"]
                    }
                    
                    const oldTotalCount = networkTotalCounts[network] || 0
                    const countDifference = newTotalCount - oldTotalCount
                    
                    console.log(`Network ${network}: old count = ${oldTotalCount}, new count = ${newTotalCount}, difference = ${countDifference}`)
                    
                    // STEP 2: Calculate next offset (current buffer size + compensation)
                    const currentBufferSize = networkBuffers[network] ? networkBuffers[network].length : 0
                    const baseOffset = networkOffsets[network] || 0
                    const rawOffset = baseOffset + countDifference + currentBufferSize
                    const compensatedOffset = Math.max(0, rawOffset) // Prevent negative offset
                    
                    console.log(`Network ${network}: current buffer size = ${currentBufferSize}, raw offset = ${rawOffset}, final offset = ${compensatedOffset}`)
                    
                    // STEP 3: Load additional 20 transactions to expand buffer
                    const itemsToLoad = 20
                    
                    python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                        [network, itemsToLoad, compensatedOffset, "http://" + remoteNodeUrl], function(txResult) {
                        
                        try {
                            const txData = JSON.parse(txResult)
                            if (txData.result && Array.isArray(txData.result)) {
                                const newTxs = parseNetworkTransactionHistory(txData, network)
                                
                                // Add new transactions to buffer (expand, don't replace)
                                if (!networkBuffers[network]) {
                                    networkBuffers[network] = []
                                }
                                networkBuffers[network] = networkBuffers[network].concat(newTxs)
                                console.log(`Network ${network}: expanded buffer by ${newTxs.length} transactions, total buffer size: ${networkBuffers[network].length}`)
                            }
                        } catch (e) {
                            console.error("Error parsing expand transactions for network", network, ":", e)
                        }
                        
                        // Update network state
                        networkTotalCounts[network] = newTotalCount
                        
                        loadedCount++
                        if (loadedCount >= expectedCount) {
                            console.log("All buffers expanded (background)")
                            updateGlobalPaginationFromBuffers()
                            isLoadingMore = false
                        }
                    })
                    
                } catch (e) {
                    console.error("Error in buffer expansion for network", network, ":", e)
                    loadedCount++
                    if (loadedCount >= expectedCount) {
                        updateGlobalPaginationFromBuffers()
                        isLoadingMore = false
                    }
                }
            })
        })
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
        return transactions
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
        console.log(`DEBUG: filterTransactions called with allTransactions.length = ${allTransactions.length}`)
        console.log(`DEBUG: searchQuery = "${searchQuery}"`)
        
        if (!searchQuery || searchQuery.length === 0) {
            filteredTransactions = allTransactions
            console.log(`DEBUG: No search query, using all transactions: ${filteredTransactions.length}`)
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
        console.log(`DEBUG: filteredTransactions assigned, first hash: ${filteredTransactions.length > 0 ? filteredTransactions[0].hash : 'EMPTY'}`)
    }
    
    function updatePagination() {
        filterTransactions()
        
        if (searchQuery && searchQuery.length > 0) {
            // When searching, calculate pages based on filtered results
            totalPages = Math.ceil(filteredTransactions.length / itemsPerPage)
        } else {
            // When not searching, use stable global count
            totalPages = Math.ceil(stableGlobalCount / itemsPerPage)
        }
        
        updatePaginatedTransactions()
    }
    
    function updatePaginatedTransactions() {
        console.log(`DEBUG: updatePaginatedTransactions called`)
        console.log(`DEBUG: allTransactions.length = ${allTransactions.length}`)
        console.log(`DEBUG: filteredTransactions.length = ${filteredTransactions.length}`)
        
        // Block UI during list update
        isUpdatingList = true
        
        const startIndex = currentPage * itemsPerPage
        const endIndex = startIndex + itemsPerPage
        
        console.log(`=== PAGINATION UPDATE ===`)
        console.log(`Current page: ${currentPage}, Items per page: ${itemsPerPage}`)
        console.log(`Start index: ${startIndex}, End index: ${endIndex}`)
        
        // Use Qt.callLater to make list update smoother
        Qt.callLater(function() {
            if (searchQuery && searchQuery.length > 0) {
                // When searching, use filtered transactions
                console.log(`Using filtered transactions (${filteredTransactions.length} total)`)
                transactionListModel.clear()
                for (let i = startIndex; i < endIndex; ++i) {
                    if (i < filteredTransactions.length) {
                        transactionListModel.append(filteredTransactions[i])
                    }
                }
            } else {
                // When not searching, use all loaded transactions 
                console.log(`Using all loaded transactions (${allTransactions.length} total)`)
                transactionListModel.clear()
                for (let i = startIndex; i < endIndex; ++i) {
                    if (i < allTransactions.length) {
                        transactionListModel.append(allTransactions[i])
                    }
                }
            }
            
            console.log(`Result: ${transactionListModel.count} transactions for current page`)
            if (transactionListModel.count > 0) {
                console.log(`First tx hash: ${transactionListModel.get(0).hash}`)
            }
            
            // Unblock UI after update
            isUpdatingList = false
            
            console.log(`=== END PAGINATION ===`)
        })
    }
    
    function goToPreviousPage() {
        // Don't allow navigation during pagination loading or list updating
        if (isPaginationLoading || isUpdatingList) {
            console.log("Pagination loading or list updating in progress, ignoring previous page request")
            return
        }
        
        if (currentPage > 0) {
            currentPage--
            updatePaginatedTransactions()
        }
    }
} 