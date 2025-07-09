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
                height: 80
                color: secondaryColor
                radius: 10
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 15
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
            // Добавляем путь к модулям новой архитектуры
            addImportPath(Qt.resolvedUrl("../../../python"))
            addImportPath(Qt.resolvedUrl("../../../python/demo_apps"))
            
            // Импортируем модули
            importModule('cellframe_cli')
            importModule('parsers.transaction_parser')
            importModule('demo_apps.transaction_history')
            
            // Загружаем данные при запуске
            loadWallets()
            loadNetworks()
        }
        
        onError: {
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
        python.call('cellframe_cli.get_wallet_list', [], function(result) {
            if (result && result.length > 0) {
                wallets = result
            }
        })
    }
    
    function loadNetworks() {
        python.call('cellframe_cli.get_networks', [], function(result) {
            if (result && result.length > 0) {
                networks = ["Все сети"].concat(result)
            }
        })
    }
    
    function loadTransactions() {
        if (!selectedWallet) return
        
        isLoading = true
        transactions = []
        selectedTransaction = null
        
        const network = selectedNetwork === "Все сети" ? null : selectedNetwork
        
        python.call('demo_apps.transaction_history.get_wallet_transactions_for_qml', [selectedWallet, network], function(result) {
            isLoading = false
            if (result && result.length > 0) {
                transactions = result
            }
        })
    }
} 