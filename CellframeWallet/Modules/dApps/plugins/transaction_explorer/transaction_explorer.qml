import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: transactionExplorer
    title: "Transaction Explorer"
    
    // === CORE DATA ===
    property var allTransactions: []
    property var filteredTransactions: []
    property var networks: []
    property var wallets: []
    property string remoteNodeUrl: "rpc.cellframe.net"
    property string searchQuery: ""
    
    // === PAGINATION ===
    property int currentPage: 0
    property int itemsPerPage: 20
    property int totalPages: 0
    property int cacheSize: 20
    
    // === NETWORK BUFFERS ===
    property var networkBuffers: ({})        // {network: [transactions]}
    property var networkOffsets: ({})        // {network: offset}
    property var networkTotalCounts: ({})    // {network: count}
    property var stableGlobalCount: 0        // Stable total count
    
    // === UI STATES ===
    property bool isLoading: false           // Main loading
    property bool isOperating: false        // Any operation (navigation/cache check/loading more)
    
    // === COUNTERS ===
    property int totalNetworks: 0
    property int totalWallets: 0
    
    // === QML MODEL ===
    ListModel { id: transactionListModel }
    
    // === COLORS ===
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
            
            // === HEADER ===
            Column {
                Layout.alignment: Qt.AlignHCenter
                spacing: 5
                
                Text {
                    text: "Transaction Explorer"
                    font.pixelSize: 28
                    font.bold: true
                    color: textColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: "Explore transactions across all networks and wallets"
                    font.pixelSize: 14
                    color: subtextColor
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
            
            // === CONTROL PANEL ===
            Rectangle {
                Layout.fillWidth: true
                height: 120
                color: secondaryColor
                radius: 10
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 15
                    
                    // Remote node URL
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
                                    loadAllData()
                                }
                            }
                        }
                        
                        Button {
                            text: "Load All"
                            width: 80
                            enabled: !isLoading && !isOperating && python.modulesLoaded
                            
                            background: Rectangle {
                                color: parent.enabled ? 
                                       (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                       subtextColor
                                radius: 6
                            }
                            
                            contentItem: Text {
                                text: parent.text
                                font.pixelSize: 12
                                color: parent.enabled ? primaryColor : Qt.darker(subtextColor, 1.3)
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            
                            onClicked: loadAllData()
                        }
                    }
                    
                    // Search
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
                                currentPage = 0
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
                                currentPage = 0
                                updatePagination()
                            }
                        }
                    }
                }
            }
            
            // === INFORMATION BLOCK ===
            Rectangle {
                Layout.fillWidth: true
                height: 80
                color: secondaryColor
                radius: 10
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 30
                    
                    // Transactions
                    Column {
                        spacing: 5
                        
                        Text {
                            text: {
                                if (searchQuery.length > 0) {
                                    return filteredTransactions.length.toString()
                                }
                                return stableGlobalCount > 0 ? stableGlobalCount.toString() : "0"
                            }
                            font.pixelSize: 24
                            font.bold: true
                            color: accentColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        
                        Text {
                            text: "Transactions"
                            font.pixelSize: 12
                            color: subtextColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                    
                    Rectangle { width: 1; Layout.fillHeight: true; color: subtextColor; opacity: 0.3 }
                    
                    // Networks
                    Column {
                        spacing: 5
                        
                        Text {
                            text: totalNetworks.toString()
                            font.pixelSize: 24
                            font.bold: true
                            color: successColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        
                        Text {
                            text: "Networks"
                            font.pixelSize: 12
                            color: subtextColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                    
                    Rectangle { width: 1; Layout.fillHeight: true; color: subtextColor; opacity: 0.3 }
                    
                    // Wallets
                    Column {
                        spacing: 5
                        
                        Text {
                            text: totalWallets.toString()
                            font.pixelSize: 24
                            font.bold: true
                            color: warningColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        
                        Text {
                            text: "Wallets"
                            font.pixelSize: 12
                            color: subtextColor
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    // Status
                    Column {
                        spacing: 5
                        
                        Rectangle {
                            width: 40
                            height: 40
                            radius: 20
                            color: (isLoading || isOperating || !python.modulesLoaded) ? accentColor : "transparent"
                            visible: isLoading || isOperating || !python.modulesLoaded
                            anchors.horizontalCenter: parent.horizontalCenter
                            
                            Text {
                                anchors.centerIn: parent
                                text: {
                                    if (!python.modulesLoaded) return "⚙"
                                    if (isLoading) return "..."
                                    return "⟳"
                                }
                                color: primaryColor
                                font.pixelSize: 16
                                font.bold: true
                            }
                            
                            RotationAnimation on rotation {
                                duration: 1000
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                running: isLoading || isOperating || !python.modulesLoaded
                            }
                        }
                        
                        Text {
                            text: {
                                if (!python.modulesLoaded) return "Initializing..."
                                if (isLoading) return "Loading..."
                                if (isOperating) return "Working..."
                                return ""
                            }
                            font.pixelSize: 10
                            color: accentColor
                            visible: isLoading || isOperating || !python.modulesLoaded
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }
            }
            
            // === TRANSACTION LIST ===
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
                            
                            Text { text: "Status"; font.pixelSize: 14; font.bold: true; color: accentColor; Layout.preferredWidth: 80 }
                            Text { text: "Date"; font.pixelSize: 14; font.bold: true; color: accentColor; Layout.preferredWidth: 150 }
                            Text { text: "Amount"; font.pixelSize: 14; font.bold: true; color: accentColor; Layout.preferredWidth: 150 }
                            Text { text: "Hash"; font.pixelSize: 14; font.bold: true; color: accentColor; Layout.fillWidth: true }
                        }
                    }
                    
                    // List Container
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        
                        ListView {
                            id: transactionListView
                            anchors.fill: parent
                            model: transactionListModel
                            enabled: !isOperating
                            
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
                        
                        // Operation overlay
                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0, 0, 0, 0.1)
                            visible: isOperating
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
                                    text: "⟳"
                                    color: primaryColor
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                
                                RotationAnimation on rotation {
                                    duration: 500
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 360
                                    running: isOperating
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
                        
                        Column {
                            anchors.centerIn: parent
                            spacing: 10
                            
                            Text {
                                text: searchQuery.length > 0 ? "🔍" : "📊"
                                font.pixelSize: 48
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                            
                            Text {
                                text: searchQuery.length > 0 ? 
                                      "No transactions found for '" + searchQuery + "'" :
                                      "Click 'Load All' to load transactions"
                                font.pixelSize: 16
                                color: subtextColor
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }
                    }
                    
                    // Pagination
                    Rectangle {
                        Layout.fillWidth: true
                        height: 60
                        color: secondaryColor
                        radius: 10
                        visible: !isLoading && (transactionListModel.count > 0 || currentPage > 0 || isOperating)
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 15
                            
                            Button {
                                text: "← Previous"
                                enabled: currentPage > 0 && !isOperating
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: isOperating ? 0.5 : 1.0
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
                            
                            Text {
                                text: {
                                    if (isOperating) return "Working..."
                                    const startItem = currentPage * itemsPerPage + 1
                                    const totalCount = searchQuery.length > 0 ? filteredTransactions.length : stableGlobalCount
                                    const endItem = Math.min((currentPage + 1) * itemsPerPage, totalCount)
                                    const searchText = searchQuery.length > 0 ? " (filtered)" : ""
                                    return startItem + "-" + endItem + " transactions" + searchText + " (Page " + (currentPage + 1) + " of " + Math.max(1, totalPages) + ")"
                                }
                                font.pixelSize: 14
                                color: isOperating ? accentColor : textColor
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            
                            Button {
                                text: "Next →"
                                enabled: currentPage < totalPages - 1 && !isOperating
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: isOperating ? 0.5 : 1.0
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
    
    // === PYTHON INTEGRATION ===
    Python {
        id: python
        
        property bool modulesLoaded: false
        property int loadedModulesCount: 0
        
        Component.onCompleted: {
            addImportPath(Qt.resolvedUrl("./python"))
            
            // Load modules with callbacks to track completion
            importModule('remote_node_wrapper', function() {
                loadedModulesCount++
                console.log("remote_node_wrapper loaded")
                checkAllModulesLoaded()
            })
            
            importModule('remote_node_api', function() {
                loadedModulesCount++
                console.log("remote_node_api loaded")
                checkAllModulesLoaded()
            })
            
            importModule('remote_node_client_base', function() {
                loadedModulesCount++
                console.log("remote_node_client_base loaded")
                checkAllModulesLoaded()
            })
        }
        
        function checkAllModulesLoaded() {
            if (loadedModulesCount >= 3) {
                modulesLoaded = true
                console.log("All Python modules loaded successfully")
            }
        }
        
        onError: function(traceback) {
            console.error("TransactionExplorer Python error:", traceback)
        }
    }
    
    // === MAIN FUNCTIONS ===
    
    function loadAllData() {
        // Check if Python modules are loaded
        if (!python.modulesLoaded) {
            console.log("Python modules not loaded yet, waiting...")
            // Retry after a short delay
            Qt.callLater(function() {
                loadAllData()
            })
            return
        }
        
        isLoading = true
        isOperating = true
        
        // Reset all data
        allTransactions = []
        filteredTransactions = []
        networks = []
        wallets = []
        networkBuffers = {}
        networkOffsets = {}
        networkTotalCounts = {}
        stableGlobalCount = 0
        currentPage = 0
        searchQuery = ""
        
        if (searchField) searchField.text = ""
        
        loadNetworksAndWallets()
    }
    
    function loadNetworksAndWallets() {
        // Load networks
        python.call('remote_node_wrapper.get_remote_node_networks', ["http://" + remoteNodeUrl], function(result) {
            console.log("Networks response received")
            try {
                // Validate JSON before parsing
                if (!result || typeof result !== 'string' || result.trim() === '') {
                    throw new Error("Empty or invalid response")
                }
                
                const data = JSON.parse(result)
                if (data.result && Array.isArray(data.result)) {
                    for (let item of data.result) {
                        if (item.networks && Array.isArray(item.networks)) {
                            networks = item.networks
                            break
                        }
                        if (Array.isArray(item)) {
                            networks = item
                            break
                        }
                    }
                }
                totalNetworks = networks.length
                console.log("Networks loaded:", networks.length)
            } catch (e) {
                console.error("Error parsing networks:", e)
                console.log("Raw response:", result)
                networks = ["Backbone", "KelVPN"]
                totalNetworks = networks.length
            }
            
            loadWallets()
            initializeBuffers()
        })
    }
    
    function loadWallets() {
        // Load wallets  
        python.call('remote_node_wrapper.get_remote_node_wallets', ["http://" + remoteNodeUrl], function(result) {
            console.log("Wallets response received")
            try {
                // Validate JSON before parsing
                if (!result || typeof result !== 'string' || result.trim() === '') {
                    throw new Error("Empty or invalid response")
                }
                
                const data = JSON.parse(result)
                if (data.result && Array.isArray(data.result)) {
                    for (let item of data.result) {
                        if (Array.isArray(item)) {
                            wallets = item
                                .filter(w => w.Wallet)
                                .map(w => w.Wallet.replace('.dwallet', ''))
                            break
                        }
                    }
                }
                totalWallets = wallets.length
                console.log("Wallets loaded:", wallets.length)
            } catch (e) {
                console.error("Error parsing wallets:", e)
                console.log("Raw response:", result)
                wallets = []
                totalWallets = 0
            }
        })
    }
    
    function initializeBuffers() {
        if (networks.length === 0) {
            console.log("No networks available, using fallback")
            isLoading = false
            isOperating = false
            return
        }
        
        // Initialize network data structures
        networks.forEach(network => {
            networkBuffers[network] = []
            networkOffsets[network] = 0
            networkTotalCounts[network] = 0
        })
        
        loadInitialData()
    }

    function refillCache() {
        // Refill cache with new transactions
        networks.forEach(network => {
            let lenToRefill = cacheSize - networkBuffers[network].length
            console.log(`refillCache: Network ${network}: lenToRefill: ${lenToRefill}`)

            if (lenToRefill > 0) {
                // check if there are new transactions
                // update number of transactions and increment offset if there are new transactions
                python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                    [network, "http://" + remoteNodeUrl], function(result) {
                    
                    try {
                        // Validate JSON before parsing
                        if (!result || typeof result !== 'string' || result.trim() === '') {
                            throw new Error("refillCache: Empty count response")
                        }
                        
                        const data = JSON.parse(result)
                        if (data.result && Array.isArray(data.result) && data.result.length > 0) {
                            const count = data.result[0]["Number of transaction"]
                            if (typeof count === 'number' && networkTotalCounts[network] < count) {
                                let oldOffset = networkOffsets[network]
                                networkOffsets[network] += count - networkTotalCounts[network]
                                networkTotalCounts[network] = count

                                console.log(`refillCache: offset was updated for network ${network}: from ${oldOffset} to ${networkOffsets[network]} transactions`)
                            }
                            else {
                                console.log(`refillCache: Network ${network}: no new transactions`)
                            }
                        }
                    } catch (e) {
                        console.error("refillCache: Error parsing count for", network, ":", e)
                        console.log("refillCache: Raw count response:", result)
                        networkTotalCounts[network] = 0
                    }
                })

                // load new transactions
                python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                    [network, lenToRefill, networkOffsets[network], "http://" + remoteNodeUrl], function(txResult) {
                    
                    try {
                        // Validate JSON before parsing
                        if (!txResult || typeof txResult !== 'string' || txResult.trim() === '') {
                            throw new Error("Empty transactions response")
                        }

                        const txData = JSON.parse(txResult)
                        if (txData.result && Array.isArray(txData.result)) {
                            networkBuffers[network] = networkBuffers[network].concat(parseTransactions(txData, network))
                            console.log(`refillCache: Network ${network}: parsed ${networkBuffers[network].length} transactions`)

                            networkOffsets[network] += lenToRefill
                            console.log(`refillCache: Network ${network}: offset updated to ${networkOffsets[network]}`)
                        } catch (e) {
                            console.error("refillCache: Error parsing transactions for", network, ":", e)
                            console.log("refillCache: Raw transactions response:", txResult)
                        }
                    }
                })
            }
        })
    }
    
    function loadInitialData() {
        refillCache()
        updateMainList()
    }

    function updateMainList() {
        // sort networkBuffers by date
        networks.forEach(network => {
            networkBuffers[network].sort((a, b) => {
                const dateA = new Date(a.date || 0)
                const dateB = new Date(b.date || 0)
                return dateB - dateA
            })
        })

        // update main list, take first cacheSize transactions from each network
        // remove duplicates and sort by date
        const uniqueTransactions = []
        const seenHashes = new Set()

        for (let i = 0; i < cacheSize; i++) {

            // take most recent transaction among all networks
            let mostRecentTx = null
            networks.forEach(network => {
                if (networkBuffers[network][i].date > mostRecentTx.date) {
                    mostRecentTx = networkBuffers[network][i]
                }
            })
            
        }

        uniqueTransactions.sort((a, b) => {
    }
    
    function updateGlobalData() {
        // Combine all network transactions
        let allBufferTransactions = []
        networks.forEach(network => {
            if (networkBuffers[network] && Array.isArray(networkBuffers[network])) {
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
        
        uniqueTransactions.sort((a, b) => {
            const dateA = new Date(a.date || 0)
            const dateB = new Date(b.date || 0)
            return dateB - dateA
        })
        
        allTransactions = uniqueTransactions
        updatePagination()
    }
    
    // === NAVIGATION ===
    
    function goToNextPage() {
        if (isOperating) return
        
        if (searchQuery.length > 0) {
            // Search mode - simple navigation
            const maxPage = Math.ceil(filteredTransactions.length / itemsPerPage) - 1
            if (currentPage < maxPage) {
                currentPage++
                updatePaginatedTransactions()
            }
        } else {
            // Normal mode - check cache first
            const maxPage = Math.ceil(stableGlobalCount / itemsPerPage) - 1
            if (currentPage < maxPage) {
                ensureCacheIsFresh(function() {
                    const nextPageEnd = (currentPage + 2) * itemsPerPage
                    
                    if (nextPageEnd <= allTransactions.length) {
                        currentPage++
                        updatePaginatedTransactions()
                    } else {
                        isOperating = true
                        loadMoreData(currentPage + 1)
                    }
                })
            }
        }
    }
    
    function goToPreviousPage() {
        if (isOperating) return
        
        if (currentPage > 0) {
            if (searchQuery.length > 0) {
                currentPage--
                updatePaginatedTransactions()
            } else {
                ensureCacheIsFresh(function() {
                    currentPage--
                    updatePaginatedTransactions()
                })
            }
        }
    }
    
    function loadMoreData(targetPage) {
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            const currentSize = networkBuffers[network] ? networkBuffers[network].length : 0
            const offset = currentSize
            
            python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                [network, 40, offset, "http://" + remoteNodeUrl], function(result) {
                
                try {
                    // Validate JSON before parsing
                    if (!result || typeof result !== 'string' || result.trim() === '') {
                        throw new Error("Empty response for more data")
                    }
                    
                    const data = JSON.parse(result)
                    if (data.result && Array.isArray(data.result)) {
                        const newTxs = parseTransactions(data, network)
                        if (!networkBuffers[network]) networkBuffers[network] = []
                        networkBuffers[network] = networkBuffers[network].concat(newTxs)
                        console.log(`Network ${network}: loaded ${newTxs.length} more transactions`)
                    }
                } catch (e) {
                    console.error("Error loading more data for", network, ":", e)
                    console.log("Raw response:", result)
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    updateGlobalData()
                    currentPage = targetPage
                    isOperating = false
                    updatePaginatedTransactions()
                }
            })
        })
    }
    
    function ensureCacheIsFresh(callback) {
        isOperating = true
        
        let checkedCount = 0
        let expectedCount = networks.length
        let needsRefresh = false
        
        networks.forEach(network => {
            python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                [network, "http://" + remoteNodeUrl], function(result) {
                
                try {
                    // Validate JSON before parsing
                    if (!result || typeof result !== 'string' || result.trim() === '') {
                        throw new Error("Empty cache check response")
                    }
                    
                    const data = JSON.parse(result)
                    let newCount = 0
                    
                    if (data.result && Array.isArray(data.result) && data.result.length > 0) {
                        newCount = data.result[0]["Number of transaction"]
                    }
                    
                    const oldCount = networkTotalCounts[network] || 0
                    if (newCount > oldCount) {
                        needsRefresh = true
                        console.log(`Cache stale for ${network}: ${oldCount} -> ${newCount}`)
                    }
                } catch (e) {
                    console.error("Error checking cache for", network, ":", e)
                    console.log("Raw response:", result)
                }
                
                checkedCount++
                if (checkedCount >= expectedCount) {
                    if (needsRefresh) {
                        console.log("Cache refresh needed")
                        refreshCache(callback)
                    } else {
                        console.log("Cache is fresh")
                        isOperating = false
                        callback()
                    }
                }
            })
        })
    }
    
    function refreshCache(callback) {
        let loadedCount = 0
        let expectedCount = networks.length
        
        networks.forEach(network => {
            python.call('remote_node_wrapper.get_all_transaction_history_from_remote_node', 
                [network, 80, 0, "http://" + remoteNodeUrl], function(result) {
                
                try {
                    // Validate JSON before parsing
                    if (!result || typeof result !== 'string' || result.trim() === '') {
                        throw new Error("Empty cache refresh response")
                    }
                    
                    const data = JSON.parse(result)
                    if (data.result && Array.isArray(data.result)) {
                        networkBuffers[network] = parseTransactions(data, network)
                        console.log(`Network ${network}: refreshed with ${networkBuffers[network].length} transactions`)
                        
                        // Update count
                        python.call('remote_node_wrapper.get_transaction_count_from_remote_node', 
                            [network, "http://" + remoteNodeUrl], function(countResult) {
                            try {
                                if (!countResult || typeof countResult !== 'string' || countResult.trim() === '') {
                                    throw new Error("Empty count update response")
                                }
                                
                                const countData = JSON.parse(countResult)
                                if (countData.result && Array.isArray(countData.result) && countData.result.length > 0) {
                                    networkTotalCounts[network] = countData.result[0]["Number of transaction"]
                                }
                            } catch (e) {
                                console.error("Error updating count for", network, ":", e)
                                console.log("Raw count response:", countResult)
                            }
                        })
                    }
                } catch (e) {
                    console.error("Error refreshing cache for", network, ":", e)
                    console.log("Raw response:", result)
                }
                
                loadedCount++
                if (loadedCount >= expectedCount) {
                    updateGlobalData()
                    isOperating = false
                    callback()
                }
            })
        })
    }
    
    // === DATA PROCESSING ===
    
    function parseTransactions(txData, network) {
        const transactions = []
        
        if (!txData.result || !Array.isArray(txData.result) || txData.result.length === 0) {
            return transactions
        }
        
        for (let resultItem of txData.result) {
            if (Array.isArray(resultItem)) {
                for (let item of resultItem) {
                    if (item && typeof item === 'object' && item.hash) {
                        transactions.push({
                            hash: item.hash,
                            date: item["tx created"] ? new Date(item["tx created"]) : new Date(),
                            amount: extractAmount(item),
                            token: extractToken(item),
                            type: item.status || "UNKNOWN",
                            status: item.status || "UNKNOWN",
                            network: network,
                            from: extractFromAddress(item),
                            to: extractToAddress(item)
                        })
                    }
                }
            }
        }
        
        return transactions
    }
    
    function extractAmount(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) return "0"
        
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "OUT" && item.Coins) {
                return item.Coins
            }
        }
        return "0"
    }
    
    function extractToken(txItem) {
        if (txItem["token ticker"] && txItem["token ticker"].trim() !== "") {
            return txItem["token ticker"]
        }
        
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) return "CELL"
        
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "IN_EMS" && item.ticker && item.ticker.trim() !== "") {
                return item.ticker
            }
        }
        return "CELL"
    }
    
    function extractFromAddress(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) return ""
        
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "SIG" && item["Sender addr"]) {
                return item["Sender addr"]
            }
        }
        return ""
    }
    
    function extractToAddress(txItem) {
        if (!txItem.ITEMS || !Array.isArray(txItem.ITEMS)) return ""
        
        for (let item of txItem.ITEMS) {
            if (item["item type"] === "OUT" && item.Address) {
                return item.Address
            }
        }
        return ""
    }
    
    function filterTransactions() {
        if (!searchQuery || searchQuery.length === 0) {
            filteredTransactions = allTransactions
            return
        }
        
        const query = searchQuery.toLowerCase()
        filteredTransactions = allTransactions.filter(tx => {
            return (tx.hash && tx.hash.toLowerCase().includes(query)) ||
                   (tx.network && tx.network.toLowerCase().includes(query)) ||
                   (tx.from && tx.from.toLowerCase().includes(query)) ||
                   (tx.to && tx.to.toLowerCase().includes(query))
        })
    }
    
    function updatePagination() {
        filterTransactions()
        
        if (searchQuery.length > 0) {
            totalPages = Math.ceil(filteredTransactions.length / itemsPerPage)
        } else {
            totalPages = Math.ceil(stableGlobalCount / itemsPerPage)
        }
        
        updatePaginatedTransactions()
    }
    
    function updatePaginatedTransactions() {
        const startIndex = currentPage * itemsPerPage
        const endIndex = startIndex + itemsPerPage
        
        Qt.callLater(function() {
            transactionListModel.clear()
            
            const sourceArray = searchQuery.length > 0 ? filteredTransactions : allTransactions
            
            for (let i = startIndex; i < endIndex; ++i) {
                if (i < sourceArray.length) {
                    transactionListModel.append(sourceArray[i])
                }
            }
            
            // Reset scroll to top after pagination
            transactionListView.positionViewAtBeginning()
        })
    }
    
    // === HELPER FUNCTIONS ===
    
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
        if (to && !from) return successColor   // Incoming
        if (from && !to) return errorColor     // Outgoing
        
        switch(type) {
            case "IN": return successColor
            case "OUT": return errorColor
            case "ACCEPTED": return successColor
            case "DECLINED": return errorColor
            default: return warningColor
        }
    }
    
    function formatAmount(amount, token, type, from, to) {
        let prefix = ""
        if (to && !from) prefix = "+"
        else if (from && !to) prefix = "-"
        else prefix = type === "OUT" ? "-" : (type === "IN" ? "+" : "")
        
        return prefix + (amount || "0") + " " + (token || "UNKNOWN")
    }
    
    function formatHash(hash) {
        if (!hash) return "N/A"
        return hash.length > 20 ? hash.substring(0, 20) + "..." : hash
    }
    
    function formatDate(dateString) {
        if (!dateString) return "N/A"
        try {
            const date = new Date(dateString)
            return date.toLocaleDateString() + " " + date.toLocaleTimeString([], {hour: '2-digit', minute:'2-digit', second:'2-digit'})
        } catch (e) {
            return dateString
        }
    }
} 