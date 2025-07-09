import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Page {
    id: tokenViewerPlugin
    
    title: "Token Viewer"
    
    property bool isLoading: false
    property var networks: []
    property var tokens: []
    property var selectedNetwork: null
    property var selectedToken: null
    property var tokenInfo: null
    property string searchText: ""
    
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
                text: "Token Viewer"
                font.pixelSize: 28
                font.bold: true
                color: textColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            Text {
                text: "Исследуйте токены различных сетей Cellframe"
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
                            displayText: selectedNetwork || "Выберите сеть"
                            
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
                                if (currentText !== selectedNetwork) {
                                    selectedNetwork = currentText
                                    loadTokens(currentText)
                                }
                            }
                        }
                    }
                    
                    // Поиск токенов
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        
                        Text {
                            text: "Поиск:"
                            font.pixelSize: 14
                            color: textColor
                        }
                        
                        TextField {
                            id: searchField
                            Layout.fillWidth: true
                            placeholderText: "Введите название токена..."
                            
                            background: Rectangle {
                                color: primaryColor
                                radius: 8
                                border.color: accentColor
                                border.width: 1
                            }
                            
                            color: textColor
                            placeholderTextColor: subtextColor
                            
                            onTextChanged: {
                                searchText = text
                                filterTokens()
                            }
                        }
                    }
                    
                    // Кнопка обновления
                    Button {
                        text: "Обновить"
                        enabled: !isLoading
                        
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
                        
                        onClicked: {
                            if (selectedNetwork) {
                                loadTokens(selectedNetwork)
                            }
                        }
                    }
                }
            }
            
            // Основной контент
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 20
                
                // Левая панель - список токенов
                Rectangle {
                    Layout.preferredWidth: 400
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: "Токены"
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
                                    text: "Загрузка токенов..."
                                    font.pixelSize: 14
                                    color: subtextColor
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                        
                        // Список токенов
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: !isLoading
                            
                            ListView {
                                id: tokenListView
                                model: tokens
                                delegate: Rectangle {
                                    width: parent.width
                                    height: 80
                                    color: selectedToken === modelData ? accentColor : "transparent"
                                    radius: 8
                                    
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            selectedToken = modelData
                                            loadTokenInfo(modelData)
                                        }
                                    }
                                    
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        
                                        Rectangle {
                                            width: 50
                                            height: 50
                                            radius: 8
                                            color: Qt.darker(accentColor, 1.5)
                                            
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.substring(0, 2).toUpperCase()
                                                font.pixelSize: 16
                                                font.bold: true
                                                color: textColor
                                            }
                                        }
                                        
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            
                                            Text {
                                                text: modelData
                                                font.pixelSize: 14
                                                font.bold: true
                                                color: textColor
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            
                                            Text {
                                                text: selectedNetwork || "Unknown Network"
                                                font.pixelSize: 12
                                                color: subtextColor
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                
                // Правая панель - информация о токене
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: selectedToken ? `Информация о токене: ${selectedToken}` : "Выберите токен"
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
                        
                        // Информация о токене
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: tokenInfo !== null
                            
                            ColumnLayout {
                                width: parent.width
                                spacing: 15
                                
                                // Основная информация
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 150
                                    color: primaryColor
                                    radius: 8
                                    
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 15
                                        
                                        Text {
                                            text: "Основная информация"
                                            font.pixelSize: 16
                                            font.bold: true
                                            color: accentColor
                                        }
                                        
                                        GridLayout {
                                            columns: 2
                                            columnSpacing: 20
                                            rowSpacing: 10
                                            
                                            Text {
                                                text: "Символ:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: tokenInfo ? (tokenInfo.symbol || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                            
                                            Text {
                                                text: "Эмиссия:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: tokenInfo ? (tokenInfo.emission || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                            
                                            Text {
                                                text: "Точность:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: tokenInfo ? (tokenInfo.decimals || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
                                            }
                                        }
                                    }
                                }
                                
                                // Статистика токена
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 100
                                    color: primaryColor
                                    radius: 8
                                    
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 15
                                        
                                        Text {
                                            text: "Статистика"
                                            font.pixelSize: 16
                                            font.bold: true
                                            color: accentColor
                                        }
                                        
                                        GridLayout {
                                            columns: 2
                                            columnSpacing: 20
                                            rowSpacing: 10
                                            
                                            Text {
                                                text: "Общий объем:"
                                                font.pixelSize: 14
                                                color: subtextColor
                                            }
                                            
                                            Text {
                                                text: tokenInfo ? (tokenInfo.total_supply || "N/A") : "N/A"
                                                font.pixelSize: 14
                                                color: textColor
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
                            visible: !selectedToken
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                
                                Text {
                                    text: "🪙"
                                    font.pixelSize: 48
                                    Layout.alignment: Qt.AlignHCenter
                                }
                                
                                Text {
                                    text: "Выберите токен для просмотра информации"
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
            importModule('parsers.token_parser')
            importModule('demo_apps.token_viewer')
            
            // Загружаем список сетей при запуске
            loadNetworks()
        }
        
        onError: {
            console.error("Python error:", traceback)
        }
    }
    
    // Функции для работы с данными
    function loadNetworks() {
        isLoading = true
        python.call('cellframe_cli.get_networks', [], function(result) {
            isLoading = false
            if (result && result.length > 0) {
                networks = result
                // Выбираем первую сеть по умолчанию
                if (networks.length > 0) {
                    selectedNetwork = networks[0]
                    networkCombo.currentIndex = 0
                    loadTokens(selectedNetwork)
                }
            }
        })
    }
    
    function loadTokens(network) {
        if (!network) return
        
        isLoading = true
        tokens = []
        selectedToken = null
        tokenInfo = null
        
        python.call('demo_apps.token_viewer.get_network_tokens_for_qml', [network], function(result) {
            isLoading = false
            if (result && result.length > 0) {
                tokens = result
                filterTokens()
            }
        })
    }
    
    function loadTokenInfo(token) {
        if (!token || !selectedNetwork) return
        
        python.call('demo_apps.token_viewer.get_token_info_for_qml', [selectedNetwork, token], function(result) {
            if (result) {
                tokenInfo = result
            }
        })
    }
    
    function filterTokens() {
        // Здесь можно добавить фильтрацию по searchText
        // Пока просто обновляем список
        tokenListView.model = tokens
    }
} 