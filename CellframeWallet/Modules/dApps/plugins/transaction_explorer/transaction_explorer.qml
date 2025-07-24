import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: transactionExplorer
    title: "Transaction Explorer"
    
    // === CORE DATA ===
    property var allTransactions: []
    property var networks: []
    property var wallets: []
    property string remoteNodeUrl: "rpc.cellframe.net"

    // === SEARCH ===
    property string searchNetwork: ""
    property string searchAddress: ""
    property string searchWalletName: ""
    property string searchTransactionHash: ""
    //property string searchDate: ""
    //property string searchStatus: ""
    //property string searchAmount: ""
    //property string searchToken: ""
    //property string searchType: ""
    //property string searchFrom: ""
    //property string searchTo: ""
    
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
    property bool isLoading: false           // Loading state for all operations
    property bool isCacheRefilling: false    // Cache refill state for navigation blocking
    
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
                            enabled: !isLoading && python.modulesLoaded
                            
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

                            onEditingFinished: {
                                loadAllData(searchField.text)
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
                            text: stableGlobalCount > 0 ? stableGlobalCount.toString() : "0"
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
                            Text { text: "Date"; font.pixelSize: 14; font.bold: true; color: accentColor; Layout.preferredWidth: 200 }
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
                            enabled: !isLoading
                            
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
                                        Layout.preferredWidth: 200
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
                            visible: isLoading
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
                                    running: isLoading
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
                                text: "📊"
                                font.pixelSize: 48
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                            
                            Text {
                                text: "Click 'Load All' to load transactions"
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
                        visible: transactionListModel.count > 0 || currentPage > 0 || isLoading
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            spacing: 15
                            
                            Button {
                                text: "← Previous"
                                enabled: currentPage > 0 && !isLoading && !isCacheRefilling
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: (isLoading || isCacheRefilling) ? 0.5 : 1.0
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
                                    if (isLoading) return "Working..."
                                    if (isCacheRefilling) return "Loading cache..."
                                    const startItem = currentPage * itemsPerPage + 1
                                    const totalCount = stableGlobalCount
                                    const endItem = Math.min((currentPage + 1) * itemsPerPage, totalCount)
                                    return startItem + "-" + endItem + " transactions (Page " + (currentPage + 1) + " of " + Math.max(1, totalPages) + ")"
                                }
                                font.pixelSize: 14
                                color: (isLoading || isCacheRefilling) ? accentColor : textColor
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            
                            Button {
                                text: "Next →"
                                enabled: currentPage < totalPages - 1 && !isLoading && !isCacheRefilling
                                width: 120
                                
                                background: Rectangle {
                                    color: parent.enabled ? 
                                           (parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor) : 
                                           subtextColor
                                    radius: 6
                                    opacity: (isLoading || isCacheRefilling) ? 0.5 : 1.0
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
                loadAllData()
            }
        }
        
        onError: function(traceback) {
            console.error("TransactionExplorer Python error:", traceback)
        }
    }
    
    // === MAIN FUNCTIONS ===

    function parseQuery(query) {
        // parse query, return method: "all", "transaction", "wallet", "chain", "notfound"
        // query can be:
        // - network name: e.g. "Backbone", "KelVPN"
        // - wallet name: e.g. "My Wallet", "123123"
        // - wallet address: 104 characters numbers and letters
        // - transaction hash: e.g. "0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef"

        if (query.length === 0) {
            return "all"
        }
        else if (query.length === 66 && query.startsWith("0x")) {
            return "transaction"
        }
        else if (query.length === 104) {
            return "address"
        }
        else {
            return "walletOrNetwork"
        }
    }

    function clearSearch() {
        searchNetwork = ""
        searchAddress = ""
        searchWalletName = ""
        searchTransactionHash = ""

        // clear search in the search bar
        searchField.text = ""
    }
    
    function loadAllData(query = "") {
        // Check if Python modules are loaded
        if (!python.modulesLoaded) {
            console.log("Python modules not loaded yet, waiting...")
            // Retry after a short delay
            Qt.callLater(function() {
                loadAllData(query)
            })
            return
        }
        
        isLoading = true
        
        // Reset all data
        allTransactions = []
        networks = []
        wallets = []
        networkBuffers = {}
        networkOffsets = {}
        networkTotalCounts = {}
        stableGlobalCount = 0
        currentPage = 0

        clearSearch()
        
        let method = parseQuery(query)
        if (method === "address") {
            searchAddress = query
            query = ""
        }
        else if (method === "transaction") {
            searchTransactionHash = query
            query = ""
        }
        else if (method === "walletOrNetwork") {
            // do nothing
        }

        loadNetworksAndWallets(query)
    }
    
    function loadNetworksAndWallets(query = "") {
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
                console.log("Networks loaded:", networks.length)
            } catch (e) {
                console.error("Error parsing networks:", e)
                console.log("Raw response:", result)
                networks = []
                totalNetworks = 0
            }

            if (query.length > 0) {
                networks.forEach(network => {
                    if (network === query) {
                        searchNetwork = network
                        query = ""
                    }
                })
            }

            totalNetworks = networks.length
            
            loadWallets(query)
            initializeBuffers()
        })
    }
    
    function loadWallets(query = "") {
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

            if (query.length > 0) {
                wallets.forEach(wallet => {
                    if (wallet === query) {
                        searchWalletName = wallet
                        query = ""
                    }
                })
                if (searchWalletName.length === 0) {
                    console.log("No wallet or network found for query:", query, " using fallback")
                    isLoading = false
                    return
                }
            }
        })
    }
    
    function initializeBuffers() {
        if (networks.length === 0) {
            console.log("No networks available, using fallback")
            isLoading = false
            return
        }

        if (searchNetwork.length > 0) {
            networks = [searchNetwork]
        }

        if (searchWalletName.length > 0) {
            wallets = [searchWalletName]
        }
        
        // Initialize network data structures
        networks.forEach(network => {
            networkBuffers[network] = []
            networkOffsets[network] = 0
            networkTotalCounts[network] = 0
        })
        
        refillCache(true)
    }

    function refillCache(appendMainList = false) {
        // Prevent multiple simultaneous refill operations
        if (isCacheRefilling && !appendMainList) {
            console.log("refillCache: Already refilling cache, skipping")
            return
        }
        
        // if searchNetwork is not empty, filter networks by searchNetwork
        if (searchNetwork !== "") {
            networks = networks.filter(network => network === searchNetwork)
        }
        
        let refillCount = 0
        
        // Check if there are networks to process
        if (networks.length === 0) {
            console.log("refillCache: No networks available")
            return
        }

        // Check how many networks need refilling before blocking UI
        let networksNeedingRefill = 0
        
        // First pass: count networks that need refilling
        networks.forEach(network => {
            let lenToRefill = cacheSize - networkBuffers[network].length
            if (lenToRefill > 0) {
                networksNeedingRefill++
            }
        })
        
        // If no networks need refilling, don't block UI
        if (networksNeedingRefill === 0) {
            console.log("refillCache: No networks need refilling")
            if (appendMainList) {
                updatePagination()
            }
            return
        }
        
        // Block navigation only when we actually need to refill
        isCacheRefilling = true
        console.log(`refillCache: ${networksNeedingRefill} networks need refilling, blocking navigation`)
        
        // Safety timeout to unblock UI if something goes wrong (5 seconds)
        let safetyTimer = Qt.createQmlObject(`
            import QtQuick 2.15
            Timer {
                interval: 5000
                repeat: false
                running: true
                onTriggered: {
                    if (isCacheRefilling) {
                        console.warn("refillCache: Safety timeout (5s) triggered, unblocking UI")
                        isCacheRefilling = false
                        if (appendMainList) {
                            isLoading = false
                            updatePagination()
                        }
                    }
                    destroy()
                }
            }
        `, transactionExplorer)
        
        // Second pass: actually refill networks
        networks.forEach((network, networkIndex) => {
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

                            if (typeof count !== 'number') {
                                throw new Error("Invalid count response: " + count)
                            }

                            console.log(`refillCache: Network ${network}: count: ${count}`)

                            if (networkTotalCounts[network] === 0) {
                                networkTotalCounts[network] = count
                                stableGlobalCount += count
                                networkOffsets[network] = 0

                                console.log(`refillCache: Network ${network}: offset was reset to 0`)
                                console.log(`refillCache: Network ${network}: networkTotalCounts: ${networkTotalCounts[network]}`)
                            }
                            else if (networkTotalCounts[network] < count) {
                                let oldOffset = networkOffsets[network]
                                let diff = count - networkTotalCounts[network]
                                networkOffsets[network] += diff
                                networkTotalCounts[network] = count
                                stableGlobalCount += diff

                                console.log(`refillCache: for network ${network}: ${diff} new transactions, offset was updated from ${oldOffset} to ${networkOffsets[network]} transactions`)
                            }
                            else {
                                console.log(`refillCache: Network ${network}: no new transactions, networkTotalCounts: ${networkTotalCounts[network]}`)
                            }
                        }
                        
                    } catch (e) {
                        console.error("refillCache: Error parsing count for", network, ":", e)
                        console.log("refillCache: Raw count response:", result)
                        networkTotalCounts[network] = 0
                    }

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
                                let parsedTransactions = parseTransactions(txData, network)
                                networkBuffers[network] = networkBuffers[network].concat(parsedTransactions)
                                
                                console.log(`refillCache: Network ${network}: requested ${lenToRefill}, actually parsed ${parsedTransactions.length} transactions`)
                                
                                if (parsedTransactions.length > 0) {
                                    console.log(`refillCache: Network ${network}: first, last: [${parsedTransactions[0].date}], [${parsedTransactions[parsedTransactions.length - 1].date}]`)
                                } else {
                                    console.log(`refillCache: Network ${network}: no transactions parsed from response`)
                                }
                                
                                networkOffsets[network] += parsedTransactions.length
                            }
                        }
                        catch (e) {
                            console.error("refillCache: Error parsing transactions for", network, ":", e)
                            console.log("refillCache: Raw transactions response:", txResult)
                        }

                        refillCount++
                        if (refillCount >= networksNeedingRefill) {
                            if (appendMainList) {
                                appendMainListFromCache()
                            } else {
                                // Unblock navigation when refill is complete
                                isCacheRefilling = false
                            }
                        }
                    })
                })
            } else {
                // Network doesn't need refilling, but we still need to increment counter
                // for networks that were skipped
                console.log(`refillCache: Network ${network}: skipping, no refill needed`)
            }
        })
    }

    function appendMainListFromCache() {
        console.log("appendMainListFromCache: Starting...")
        
        // Always ensure UI is unblocked at the end
        function ensureUnblocked() {
            isLoading = false
            isCacheRefilling = false
            console.log("appendMainListFromCache: UI unblocked")
        }
        
        // Early exit if no networks
        if (networks.length === 0) {
            console.log("appendMainListFromCache: No networks available")
            updatePagination()
            ensureUnblocked()
            return
        }
        
        // sort networkBuffers by date
        networks.forEach(network => {
            if (networkBuffers[network] && Array.isArray(networkBuffers[network])) {
                networkBuffers[network].sort((a, b) => {
                    const dateA = new Date(a.date || 0)
                    const dateB = new Date(b.date || 0)
                    return dateB - dateA
                })
            }
        })

        // update main list, take first cacheSize transactions from each network
        // remove duplicates and sort by date
        const uniqueTransactions = []
        const seenHashes = new Set()

        // Log buffer status
        let totalBufferItems = 0
        networks.forEach(network => {
            if (networkBuffers[network]) {
                totalBufferItems += networkBuffers[network].length
                console.log(`appendMainListFromCache: Network ${network}: ${networkBuffers[network].length} transactions in buffer`)
            }
        })
        console.log(`appendMainListFromCache: Total buffer items: ${totalBufferItems}`)

        for (let i = 0; i < itemsPerPage; i++) {
            let mostRecentNetwork = networks[0]
            let mostRecentTx = networkBuffers[mostRecentNetwork][0]

            // if mostRecentTx is undefined, find the first non-empty network buffer
            if (mostRecentTx === undefined) {
                for (let network of networks) {
                    if (networkBuffers[network].length > 0) {
                        mostRecentNetwork = network
                        mostRecentTx = networkBuffers[mostRecentNetwork][0]
                        break
                    }
                }
                if (mostRecentTx === undefined) {
                    break
                }
            }
            
            // find the most recent transaction among all networks
            for (let network of networks) {
                if (networkBuffers[network].length === 0) continue

                if (networkBuffers[network][0].date > mostRecentTx.date) {
                    mostRecentNetwork = network
                }
            }

            mostRecentTx = networkBuffers[mostRecentNetwork].shift()
            console.log(`appendMainListFromCache: mostRecentTx: ${mostRecentTx.date}, network: ${mostRecentNetwork}`)

            if (!seenHashes.has(mostRecentTx.hash)) {
                seenHashes.add(mostRecentTx.hash)
                uniqueTransactions.push(mostRecentTx)
            }
        }

        networks.forEach(network => {
            console.log(`appendMainListFromCache: Network ${network}: networkBuffers: ${networkBuffers[network].length}`)
        })

        uniqueTransactions.sort((a, b) => {
            const dateA = new Date(a.date || 0)
            const dateB = new Date(b.date || 0)
            return dateB - dateA
        })

        allTransactions = allTransactions.concat(uniqueTransactions)
        
        console.log(`appendMainListFromCache: Added ${uniqueTransactions.length} unique transactions, total now: ${allTransactions.length}`)
        
        updatePagination()

        // Unblock navigation after main list update
        ensureUnblocked()

        // Schedule background cache refill after UI update
        Qt.callLater(function() {
            if (!isCacheRefilling) {
                refillCache()
            }
        })
    }
    
    // === NAVIGATION ===
    
    function goToNextPage() {
        // Normal mode - check cache first
        const maxPage = Math.ceil(stableGlobalCount / itemsPerPage) - 1
        if (currentPage < maxPage) {
            currentPage++
            console.log(`goToNextPage: currentPage: ${currentPage}, allTransactions.length: ${allTransactions.length}`)
            if (allTransactions.length < (currentPage + 1) * itemsPerPage) {
                isLoading = true
                isCacheRefilling = true
                appendMainListFromCache()
            } else {
                updatePaginatedTransactions()
            }
        }
    }
    
    function goToPreviousPage() {
        if (currentPage > 0) {
            currentPage--
            updatePaginatedTransactions()
        }
    }
    
    // === DATA PROCESSING ===
    
    function parseTransactions(txData, network) {
        const transactions = []
        let totalItems = 0
        let validItems = 0
        
        if (!txData.result || !Array.isArray(txData.result) || txData.result.length === 0) {
            console.log(`parseTransactions: Network ${network}: empty or invalid result`)
            return transactions
        }
        
        for (let resultItem of txData.result) {
            if (Array.isArray(resultItem)) {
                for (let item of resultItem) {
                    totalItems++
                    if (item && typeof item === 'object' && item.hash) {
                        validItems++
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
        
        console.log(`parseTransactions: Network ${network}: processed ${totalItems} raw items, ${validItems} valid transactions`)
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
    
    function updatePagination() {
        totalPages = Math.ceil(stableGlobalCount / itemsPerPage)
        updatePaginatedTransactions()
    }
    
    function updatePaginatedTransactions() {
        const startIndex = currentPage * itemsPerPage
        const endIndex = startIndex + itemsPerPage
        
        Qt.callLater(function() {
            transactionListModel.clear()
            
            for (let i = startIndex; i < endIndex; ++i) {
                if (i < allTransactions.length) {
                    transactionListModel.append(allTransactions[i])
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
    
    function formatDate(dateInput) {
        if (!dateInput) return "N/A"
        try {
            const date = dateInput instanceof Date ? dateInput : new Date(dateInput)
            
            const dateString = date.toLocaleDateString()
            
            const hours = date.getHours().toString().padStart(2, '0')
            const minutes = date.getMinutes().toString().padStart(2, '0')
            const seconds = date.getSeconds().toString().padStart(2, '0')
            const timeString = `${hours}:${minutes}:${seconds}`
            
            const timeZoneOffset = date.getTimezoneOffset()
            const offsetHours = Math.floor(Math.abs(timeZoneOffset) / 60).toString().padStart(2, '0')
            const offsetMinutes = (Math.abs(timeZoneOffset) % 60).toString().padStart(2, '0')
            const offsetSign = timeZoneOffset <= 0 ? '+' : '-'
            const timeZoneString = `${offsetSign}${offsetHours}${offsetMinutes}`
            
            return `${dateString} ${timeString} ${timeZoneString}`
        } catch (e) {
            console.error("formatDate error:", e, "input:", dateInput)
            return dateInput.toString()
        }
    }
}
