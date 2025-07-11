import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: transactionHistoryPlugin
    
    title: "Transaction History"
    
    property bool isLoading: false
    property var wallets: []
    property var networks: []
    property var transactions: []
    property var selectedWallet: null
    property var selectedNetwork: null
    property var selectedTransaction: null
    property string dataSource: "remote" // "cli" или "remote"
    property string remoteNodeUrl: "http://rpc.cellframe.net" // URL удаленной ноды
    
    // Цвета в стиле Cellframe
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
            
            // Заголовок
            Text {
                text: "Transaction History"
                font.pixelSize: 28
                font.bold: true
                color: textColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            Text {
                text: "Просматривайте историю транзакций ваших кошельков"
                font.pixelSize: 14
                color: subtextColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            // Панель управления
            Rectangle {
                Layout.fillWidth: true
                height: dataSource === "remote" ? 160 : 120
                color: secondaryColor
                radius: 10
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 10
                    
                    // Поле ввода URL удаленной ноды (только для remote)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        visible: dataSource === "remote"
                        
                        Text {
                            text: "URL удаленной ноды:"
                            font.pixelSize: 14
                            color: textColor
                        }
                        
                        TextField {
                            id: remoteUrlField
                            Layout.fillWidth: true
                            text: remoteNodeUrl
                            placeholderText: "http://rpc.cellframe.net"
                            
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
                                if (text !== remoteNodeUrl) {
                                    remoteNodeUrl = text
                                }
                            }
                            
                            onEditingFinished: {
                                console.log("Remote node URL changed to:", remoteNodeUrl)
                                // Очищаем данные при смене URL
                                wallets = []
                                networks = ["Все сети"]
                                transactions = []
                                selectedWallet = null
                                selectedNetwork = "Все сети"
                                selectedTransaction = null
                                
                                // Перезагружаем данные с новым URL
                                if (dataSource === "remote") {
                                    testRemoteConnection()
                                    loadWallets()
                                    loadNetworks()
                                }
                            }
                        }
                        
                        Button {
                            text: "Тест"
                            width: 60
                            
                            background: Rectangle {
                                color: parent.pressed ? Qt.darker(successColor, 1.1) : successColor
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
                                console.log("Testing connection to:", remoteNodeUrl)
                                testRemoteConnection()
                            }
                        }
                    }
                    
                    // Верхняя строка - источник данных
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        
                        Text {
                            text: "Источник данных:"
                            font.pixelSize: 14
                            color: textColor
                        }
                        
                        RowLayout {
                            spacing: 10
                            
                            RadioButton {
                                id: cliRadio
                                text: "Локальный CLI"
                                checked: dataSource === "cli"
                                
                                contentItem: Text {
                                    text: parent.text
                                    font.pixelSize: 14
                                    color: textColor
                                    leftPadding: parent.indicator.width + parent.spacing
                                    verticalAlignment: Text.AlignVCenter
                                }
                                
                                indicator: Rectangle {
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 10
                                    color: parent.checked ? accentColor : "transparent"
                                    border.color: accentColor
                                    border.width: 2
                                    
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        anchors.centerIn: parent
                                        color: textColor
                                        visible: parent.parent.checked
                                    }
                                }
                                
                                onCheckedChanged: {
                                    if (checked) {
                                        dataSource = "cli"
                                        console.log("Switched to CLI source")
                                        
                                        // Сбрасываем выбранные элементы при смене источника
                                        selectedWallet = null
                                        selectedNetwork = null
                                        transactions = []
                                        selectedTransaction = null
                                        
                                        // Сбрасываем индексы ComboBox'ов
                                        walletCombo.currentIndex = -1
                                        networkCombo.currentIndex = -1
                                        
                                        // Загружаем данные для нового источника
                                        loadWallets()
                                        loadNetworks()
                                    }
                                }
                            }
                            
                            RadioButton {
                                id: remoteRadio
                                text: "Удаленная нода"
                                checked: dataSource === "remote"
                                
                                contentItem: Text {
                                    text: parent.text
                                    font.pixelSize: 14
                                    color: textColor
                                    leftPadding: parent.indicator.width + parent.spacing
                                    verticalAlignment: Text.AlignVCenter
                                }
                                
                                indicator: Rectangle {
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 10
                                    color: parent.checked ? accentColor : "transparent"
                                    border.color: accentColor
                                    border.width: 2
                                    
                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        anchors.centerIn: parent
                                        color: textColor
                                        visible: parent.parent.checked
                                    }
                                }
                                
                                onCheckedChanged: {
                                    if (checked) {
                                        dataSource = "remote"
                                        console.log("Switched to remote node source")
                                        
                                        // Сбрасываем выбранные элементы при смене источника
                                        selectedWallet = null
                                        selectedNetwork = null
                                        transactions = []
                                        selectedTransaction = null
                                        
                                        // Сбрасываем индексы ComboBox'ов
                                        walletCombo.currentIndex = -1
                                        networkCombo.currentIndex = -1
                                        
                                        // Тестируем соединение и загружаем данные
                                        testRemoteConnection()
                                        loadWallets()
                                        loadNetworks()
                                    }
                                }
                            }
                        }
                        
                        // Индикатор статуса подключения
                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            color: dataSource === "cli" ? successColor : (remoteNodeConnected ? successColor : errorColor)
                            
                            property bool remoteNodeConnected: false
                        }
                    }
                    
                    // Нижняя строка - основные элементы управления
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 15
                    
                    // Выбор кошелька
                    ColumnLayout {
                        Layout.preferredWidth: 200
                        spacing: 5
                        
                        Text {
                            text: "Кошелек:"
                            font.pixelSize: 14
                            color: textColor
                        }
                        
                        ComboBox {
                            id: walletCombo
                            Layout.fillWidth: true
                            model: wallets
                            displayText: selectedWallet || "Выберите кошелек"
                            
                            background: Rectangle {
                                color: primaryColor
                                radius: 8
                                border.color: accentColor
                                border.width: 1
                            }
                            
                            contentItem: Text {
                                text: parent.displayText
                                font.pixelSize: 14
                                color: textColor
                                leftPadding: 10
                                verticalAlignment: Text.AlignVCenter
                            }
                            
                            onCurrentTextChanged: {
                                if (currentText !== selectedWallet) {
                                    selectedWallet = currentText
                                    loadTransactions()
                                }
                            }
                            
                            // Обновляем ComboBox при изменении модели
                            onModelChanged: {
                                console.log("Wallet model updated:", model)
                                if (model && model.length > 0) {
                                    // Проверяем, есть ли текущий selectedWallet в новой модели
                                    if (selectedWallet && model.indexOf(selectedWallet) !== -1) {
                                        // Сохраняем текущий выбор если он есть в новой модели
                                        currentIndex = model.indexOf(selectedWallet)
                                    } else {
                                        // Если текущего выбора нет в модели, сбрасываем
                                        currentIndex = -1
                                        selectedWallet = null
                                    }
                                } else {
                                    currentIndex = -1
                                    selectedWallet = null
                                }
                            }
                        }
                    }
                    
                    // Выбор сети
                    ColumnLayout {
                        Layout.preferredWidth: 200
                        spacing: 5
                        
                        Text {
                            text: "Сеть:"
                            font.pixelSize: 14
                            color: textColor
                        }
                        
                        ComboBox {
                            id: networkCombo
                            Layout.fillWidth: true
                            model: networks
                            displayText: selectedNetwork || "Все сети"
                            
                            background: Rectangle {
                                color: primaryColor
                                radius: 8
                                border.color: accentColor
                                border.width: 1
                            }
                            
                            contentItem: Text {
                                text: parent.displayText
                                font.pixelSize: 14
                                color: textColor
                                leftPadding: 10
                                verticalAlignment: Text.AlignVCenter
                            }
                            
                            onCurrentTextChanged: {
                                selectedNetwork = currentText
                                loadTransactions()
                            }
                            
                            // Обновляем ComboBox при изменении модели
                            onModelChanged: {
                                if (model && model.length > 0) {
                                    console.log("Network model updated:", model)
                                    // Автоматически выбираем "Все сети" (первый элемент)
                                    currentIndex = 0
                                    selectedNetwork = model[0]
                                } else {
                                    currentIndex = -1
                                    selectedNetwork = null
                                }
                            }
                        }
                    }
                    
                    // Кнопка обновления
                    Button {
                        text: "Обновить"
                        enabled: !isLoading && selectedWallet
                        
                        background: Rectangle {
                            color: parent.pressed ? Qt.darker(accentColor, 1.1) : accentColor
                            radius: 8
                        }
                        
                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: 14
                            color: primaryColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        
                        onClicked: loadTransactions()
                    }
                    
                    // Кнопка тестирования (отладка)
                    Button {
                        text: "Тест"
                        visible: true // Можно скрыть в продакшене
                        
                        background: Rectangle {
                            color: parent.pressed ? Qt.darker(warningColor, 1.1) : warningColor
                            radius: 8
                        }
                        
                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: 14
                            color: primaryColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        
                        onClicked: testModules()
                    }
                    
                    // Кнопка перезагрузки модулей (отладка)
                    Button {
                        text: "Перезагрузить"
                        visible: true // Можно скрыть в продакшене
                        
                        background: Rectangle {
                            color: parent.pressed ? Qt.darker(errorColor, 1.1) : errorColor
                            radius: 8
                        }
                        
                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: 14
                            color: primaryColor
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        
                        onClicked: reloadModules()
                    }
                }
            }
            }
            
            // Основной контент
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 20
                
                // Левая панель - список транзакций
                Rectangle {
                    Layout.preferredWidth: 500
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: "Транзакции"
                            font.pixelSize: 18
                            font.bold: true
                            color: textColor
                        }
                        
                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: subtextColor
                            opacity: 0.3
                        }
                        
                        // Индикатор загрузки
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: "transparent"
                            visible: isLoading
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                
                                Rectangle {
                                    width: 50
                                    height: 50
                                    radius: 25
                                    color: accentColor
                                    Layout.alignment: Qt.AlignHCenter
                                    
                                    RotationAnimation on rotation {
                                        duration: 1000
                                        loops: Animation.Infinite
                                        from: 0
                                        to: 360
                                    }
                                }
                                
                                Text {
                                    text: "Загрузка транзакций..."
                                    font.pixelSize: 14
                                    color: subtextColor
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                        
                        // Список транзакций
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: !isLoading
                            
                            ListView {
                                id: transactionListView
                                model: transactions
                                delegate: Rectangle {
                                    width: parent.width
                                    height: 100
                                    color: selectedTransaction === modelData ? accentColor : "transparent"
                                    radius: 8
                                    
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            selectedTransaction = modelData
                                        }
                                    }
                                    
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        
                                        // Индикатор типа транзакции
                                        Rectangle {
                                            width: 60
                                            height: 60
                                            radius: 8
                                            color: getTransactionTypeColor(modelData.type)
                                            
                                            Text {
                                                anchors.centerIn: parent
                                                text: getTransactionTypeIcon(modelData.type)
                                                font.pixelSize: 20
                                                color: textColor
                                            }
                                        }
                                        
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            
                                            Text {
                                                text: modelData.hash ? modelData.hash.substring(0, 20) + "..." : "No Hash"
                                                font.pixelSize: 14
                                                font.bold: true
                                                color: textColor
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            
                                            Text {
                                                text: `${modelData.amount || "0"} ${modelData.token || "DAP"}`
                                                font.pixelSize: 13
                                                color: modelData.type === "OUT" ? errorColor : successColor
                                            }
                                            
                                            Text {
                                                text: modelData.network || "Unknown Network"
                                                font.pixelSize: 12
                                                color: subtextColor
                                            }
                                        }
                                        
                                        Text {
                                            text: formatDate(modelData.date)
                                            font.pixelSize: 12
                                            color: subtextColor
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Пустое состояние
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: "transparent"
                            visible: !isLoading && !selectedWallet
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                
                                Text {
                                    text: "💳"
                                    font.pixelSize: 48
                                    Layout.alignment: Qt.AlignHCenter
                                }
                                
                                Text {
                                    text: "Выберите кошелек для просмотра транзакций"
                                    font.pixelSize: 16
                                    color: subtextColor
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }
                }
                
                // Правая панель - детали транзакции
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: selectedTransaction ? "Детали транзакции" : "Выберите транзакцию"
                            font.pixelSize: 18
                            font.bold: true
                            color: textColor
                        }
                        
                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: subtextColor
                            opacity: 0.3
                        }
                        
                        // Детали транзакции
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: selectedTransaction !== null
                            
                            ColumnLayout {
                                width: parent.width
                                spacing: 15
                                
                                // Общая информация
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 200
                                    color: primaryColor
                                    radius: 8
                                    
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 15
                                        
                                        Text {
                                            text: "Общая информация"
                                            font.pixelSize: 16
                                            font.bold: true
                                            color: accentColor
                                        }
                                        
                                        GridLayout {
                                            columns: 2
                                            columnSpacing: 20
                                            rowSpacing: 10
                                            
                                            Text {
                                                text: "Хеш:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? (selectedTransaction.hash || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            
                                            Text {
                                                text: "Тип:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? getTransactionTypeText(selectedTransaction.type) : "N/A"
                                                font.pixelSize: 14
                                                color: selectedTransaction ? getTransactionTypeColor(selectedTransaction.type) : textColor
                                            }
                                            
                                            Text {
                                                text: "Сумма:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? `${selectedTransaction.amount || "0"} ${selectedTransaction.token || "DAP"}` : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                            
                                            Text {
                                                text: "Сеть:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? (selectedTransaction.network || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                            
                                            Text {
                                                text: "Дата:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? formatDate(selectedTransaction.date) : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                        }
                                    }
                                }
                                
                                // Адреса
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 150
                                    color: primaryColor
                                    radius: 8
                                    
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 15
                                        
                                        Text {
                                            text: "Адреса"
                                            font.pixelSize: 16
                                            font.bold: true
                                            color: accentColor
                                        }
                                        
                                        GridLayout {
                                            columns: 2
                                            columnSpacing: 20
                                            rowSpacing: 10
                                            
                                            Text {
                                                text: "От:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? (selectedTransaction.from || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            
                                            Text {
                                                text: "К:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: selectedTransaction ? (selectedTransaction.to || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Пустое состояние
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: "transparent"
                            visible: selectedTransaction === null
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                
                                Text {
                                    text: "📋"
                                    font.pixelSize: 48
                                    Layout.alignment: Qt.AlignHCenter
                                }
                                
                                Text {
                                    text: "Выберите транзакцию для просмотра деталей"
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
    }
    
    // Python интеграция
    Python {
        id: python
        
        Component.onCompleted: {
            console.log("PyOtherSide: Starting initialization")
            
            // Добавляем путь к новым модулям
            addImportPath(Qt.resolvedUrl("./python"))
            
            console.log("PyOtherSide: Import paths added")
            
            // Импортируем модули по очереди с обработкой ошибок
            importModule('cellframe_cli', function () {
                console.log("PyOtherSide: cellframe_cli imported")
            })
            importModule('transaction_parser', function () {
                console.log("PyOtherSide: transaction_parser imported")
            })
            importModule('transaction_history', function () {
                console.log("PyOtherSide: transaction_history imported")
                
                // Тестируем простую функцию после импорта
                call('transaction_history.test_simple_transaction_history', [], function(result) {
                    console.log("PyOtherSide: Simple test result:", result)
                })
                
                // Загружаем данные при запуске
                loadWallets()
                loadNetworks()
                
                // Если источник данных - удаленная нода, тестируем соединение
                if (dataSource === "remote") {
                    testRemoteConnection()
                }
            })
            importModule('test_module', function () {
                console.log("PyOtherSide: test_module imported")
            })
            importModule('remote_node_client', function () {
                console.log("PyOtherSide: remote_node_client imported")
            })
            
            console.log("PyOtherSide: Modules import initiated")
        }
        
        onError: function(traceback) {
            console.error("Python error:", traceback)
        }
    }
    
    // Вспомогательные функции
    function getTransactionTypeColor(type) {
        switch(type) {
            case "IN": return successColor
            case "OUT": return errorColor
            default: return warningColor
        }
    }
    
    function getTransactionTypeIcon(type) {
        switch(type) {
            case "IN": return "↓"
            case "OUT": return "↑"
            default: return "↔"
        }
    }
    
    function getTransactionTypeText(type) {
        switch(type) {
            case "IN": return "Получение"
            case "OUT": return "Отправка"
            default: return "Неизвестно"
        }
    }
    
    function formatDate(dateString) {
        if (!dateString) return "N/A"
        const date = new Date(dateString)
        return date.toLocaleDateString() + " " + date.toLocaleTimeString()
    }
    
    // Функции для работы с данными
    function loadWallets() {
        if (dataSource === "remote") {
            python.call('remote_node_client.get_remote_node_wallets', [remoteNodeUrl], function(result) {
                if (result && result.length > 0) {
                    wallets = result
                    console.log("Loaded wallets from remote node:", remoteNodeUrl, "->", result)
                } else {
                    wallets = []
                    console.log("No wallets received from remote node:", remoteNodeUrl)
                }
            })
        } else {
            python.call('cellframe_cli.get_wallet_list', [], function(result) {
                if (result && result.length > 0) {
                    wallets = result
                    console.log("Loaded wallets from local CLI:", result)
                } else {
                    wallets = []
                }
            })
        }
    }
    
    function loadNetworks() {
        if (dataSource === "remote") {
            python.call('remote_node_client.get_remote_node_networks', [remoteNodeUrl], function(result) {
                if (result && result.length > 0) {
                    networks = ["Все сети"].concat(result)
                    console.log("Loaded networks from remote node:", remoteNodeUrl, "->", result)
                } else {
                    networks = ["Все сети"]
                    console.log("No networks received from remote node:", remoteNodeUrl)
                }
            })
        } else {
            python.call('cellframe_cli.get_networks', [], function(result) {
                if (result && result.length > 0) {
                    networks = ["Все сети"].concat(result)
                    console.log("Loaded networks from local CLI:", result)
                } else {
                    networks = ["Все сети"]
                }
            })
        }
    }
    
    function loadTransactions() {
        console.log("loadTransactions called with selectedWallet:", selectedWallet, "selectedNetwork:", selectedNetwork, "dataSource:", dataSource)
        
        if (!selectedWallet || selectedWallet === "") {
            console.log("No wallet selected, returning")
            return
        }
        
        isLoading = true
        transactions = []
        selectedTransaction = null
        
        // Обработка значений для API
        const network = (selectedNetwork === "Все сети" || !selectedNetwork) ? "" : selectedNetwork
        const wallet = selectedWallet || ""
        
        console.log("Processed values - wallet:", wallet, "network:", network)
        
        console.log("Calling Python function with wallet:", wallet, "network:", network, "dataSource:", dataSource)
        
        if (dataSource === "remote") {
            // Используем удаленную ноду
            python.call('remote_node_client.get_transaction_history_from_remote_node', [wallet, network, 50, 0, remoteNodeUrl], function(result) {
                console.log("Remote node function returned:", result)
                console.log("Result type:", typeof result, "length:", result ? result.length : "null")
                console.log("Used URL:", remoteNodeUrl)
                isLoading = false
                if (result && Array.isArray(result) && result.length > 0) {
                    transactions = result
                    console.log("Loaded", result.length, "transactions from remote node")
                } else {
                    transactions = []
                    console.log("No transactions received from remote node")
                }
            })
        } else {
            // Используем локальный CLI
            python.call('transaction_history.get_transaction_history_for_qml', [wallet, network], function(result) {
                console.log("CLI function returned:", result)
                console.log("Result type:", typeof result, "length:", result ? result.length : "null")
                isLoading = false
                if (result && Array.isArray(result) && result.length > 0) {
                    transactions = result
                    console.log("Loaded", result.length, "transactions from CLI")
                } else {
                    transactions = []
                    console.log("No transactions received from CLI")
                }
            })
        }
    }
    
    function testModules() {
        console.log("Testing Python modules...")
        
        // ДИАГНОСТИКА PYOTHERSIDE ПРОБЛЕМЫ
        console.log("🔍 Запуск диагностики PyOtherSide...")
        python.call('remote_node_client.diagnose_pyotherside_issue', [], function(result) {
            console.log("PyOtherSide диагностика:", JSON.stringify(result, null, 2))
        })
        
        // Информация о версии модуля
        python.call('remote_node_client.get_module_version_info', [], function(result) {
            console.log("Версия модуля:", JSON.stringify(result, null, 2))
        })
        
        // Тест модуля test_module
        python.call('test_module.test_for_qml', [], function(result) {
            console.log("Test module result:", result)
        })
        
        // Тест статуса модулей
        python.call('test_module.get_module_status', [], function(status) {
            console.log("Module status:", JSON.stringify(status))
        })
        
        // Тест CLI подключения
        python.call('cellframe_cli.test_cli_connection', [], function(result) {
            console.log("CLI connection test:", result)
        })
        
        // Тест истории транзакций
        python.call('transaction_history.test_simple_transaction_history', [], function(result) {
            console.log("Transaction history test:", result)
        })
        
        // Тест удаленной ноды
        python.call('remote_node_client.test_remote_node_connection', [remoteNodeUrl], function(result) {
            console.log("Remote node test:", result)
        })
        
        // Тест получения кошельков и сетей от удаленной ноды (используем URL по умолчанию)
        python.call('remote_node_client.test_remote_node_wallets_and_networks', [], function(result) {
            console.log("Remote node wallets and networks test:", result)
        })
    }
    
    function testRemoteConnection() {
        console.log("Testing remote node connection to:", remoteNodeUrl)
        
        python.call('remote_node_client.test_remote_node_connection', [remoteNodeUrl], function(result) {
            console.log("Remote connection test result:", JSON.stringify(result))
            // Обновляем индикатор подключения
            if (result && typeof result === 'object' && result.success) {
                // Можно добавить визуальную индикацию успешного подключения
                console.log("Remote node connection successful to:", result.url)
            } else {
                var message = (result && result.message) ? result.message : "Unknown error"
                console.log("Remote node connection failed:", message, "URL:", result.url || remoteNodeUrl)
            }
        })
    }
    
    function reloadModules() {
        console.log("🔄 Принудительная перезагрузка Python модулей...")
        
        // Перезагружаем все модули принудительно
        python.evaluate("import importlib, sys")
        
        // Список модулей для перезагрузки
        var modules = [
            'remote_node_client',
            'cellframe_cli', 
            'transaction_parser',
            'transaction_history',
            'test_module'
        ]
        
        modules.forEach(function(moduleName) {
            console.log("🔄 Перезагружаю модуль:", moduleName)
            
            // Удаляем из кэша и перезагружаем
            python.evaluate(
                "if '" + moduleName + "' in sys.modules: " +
                "    importlib.reload(sys.modules['" + moduleName + "']); " +
                "    print('✅ Модуль " + moduleName + " перезагружен')"
            )
        })
        
        console.log("✅ Перезагрузка модулей завершена")
        console.log("🔄 Перезагружаю данные...")
        
        // Очищаем данные
        wallets = []
        networks = ["Все сети"]
        transactions = []
        selectedWallet = null
        selectedNetwork = "Все сети"
        selectedTransaction = null
        
        // Перезагружаем данные
        loadWallets()
        loadNetworks()
        
        console.log("✅ Данные перезагружены")
    }
} 