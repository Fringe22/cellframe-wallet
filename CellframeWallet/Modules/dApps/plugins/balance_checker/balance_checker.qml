import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
// import io.thp.pyotherside 1.5  // Временно закомментировано для тестирования

Page {
    id: balanceCheckerPlugin
    
    title: "Balance Checker"
    
    property bool isLoading: false
    property var wallets: []
    property var selectedWallet: null
    property var balanceData: []
    
    // Цвета в стиле Cellframe
    readonly property color primaryColor: "#1A1B23"
    readonly property color secondaryColor: "#2A2D3A"
    readonly property color accentColor: "#00D4FF"
    readonly property color textColor: "#FFFFFF"
    readonly property color subtextColor: "#8A8A8A"
    readonly property color successColor: "#00FF94"
    readonly property color warningColor: "#FFB800"
    readonly property color errorColor: "#FF5555"
    
    // Отладочная информация
    Component.onCompleted: {
        console.log("Balance Checker Plugin loaded successfully!");
        console.log("PyOtherSide import is commented out for testing");
        // Позже добавим:
        // loadWalletList();
    }
    
    Rectangle {
        anchors.fill: parent
        color: primaryColor
        
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20
            
            // Заголовок
            Text {
                text: "Balance Checker"
                font.pixelSize: 28
                font.bold: true
                color: textColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            Text {
                text: "Проверяйте балансы ваших кошельков в реальном времени"
                font.pixelSize: 14
                color: subtextColor
                Layout.alignment: Qt.AlignHCenter
            }
            
            // Сообщение о тестировании
            Rectangle {
                Layout.fillWidth: true
                height: 100
                color: warningColor
                radius: 10
                
                Text {
                    anchors.centerIn: parent
                    text: "🔧 ТЕСТОВЫЙ РЕЖИМ\n\nPyOtherSide импорт отключен для диагностики.\nЕсли вы видите это сообщение, значит QML файл загружается правильно!"
                    font.pixelSize: 14
                    color: primaryColor
                    horizontalAlignment: Text.AlignHCenter
                }
            }
            
            // Основной контент
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 20
                
                // Левая панель - список кошельков
                Rectangle {
                    Layout.preferredWidth: 300
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: "Кошельки"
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
                        
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            
                            ListView {
                                id: walletListView
                                model: wallets
                                delegate: Rectangle {
                                    width: parent.width
                                    height: 60
                                    color: selectedWallet === modelData ? accentColor : "transparent"
                                    radius: 8
                                    
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            selectedWallet = modelData
                                            loadWalletBalance(modelData)
                                        }
                                    }
                                    
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        
                                        Rectangle {
                                            width: 40
                                            height: 40
                                            radius: 20
                                            color: accentColor
                                            
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.charAt(0).toUpperCase()
                                                font.pixelSize: 16
                                                font.bold: true
                                                color: primaryColor
                                            }
                                        }
                                        
                                        Text {
                                            text: modelData
                                            font.pixelSize: 14
                                            color: textColor
                                            Layout.fillWidth: true
                                        }
                                    }
                                }
                            }
                        }
                        
                        Button {
                            text: "Обновить список"
                            Layout.fillWidth: true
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
                            
                            onClicked: loadWalletList()
                        }
                    }
                }
                
                // Правая панель - баланс
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: secondaryColor
                    radius: 10
                    
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 15
                        
                        Text {
                            text: selectedWallet ? `Баланс: ${selectedWallet}` : "Выберите кошелек"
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
                                    text: "Загрузка..."
                                    font.pixelSize: 14
                                    color: subtextColor
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                        
                        // Данные баланса
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: !isLoading && balanceData.length > 0
                            
                            ListView {
                                model: balanceData
                                delegate: Rectangle {
                                    width: parent.width
                                    height: 80
                                    color: "transparent"
                                    
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 5
                                        color: primaryColor
                                        radius: 8
                                        
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 15
                                            
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                
                                                Text {
                                                    text: modelData.network || "Unknown Network"
                                                    font.pixelSize: 14
                                                    font.bold: true
                                                    color: accentColor
                                                }
                                                
                                                Text {
                                                    text: `${modelData.balance || "0"} ${modelData.token || "DAP"}`
                                                    font.pixelSize: 16
                                                    color: textColor
                                                }
                                            }
                                            
                                            Rectangle {
                                                width: 8
                                                height: 8
                                                radius: 4
                                                color: modelData.balance > 0 ? successColor : subtextColor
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
                            visible: !isLoading && selectedWallet && balanceData.length === 0
                            
                            ColumnLayout {
                                anchors.centerIn: parent
                                
                                Text {
                                    text: "📊"
                                    font.pixelSize: 48
                                    Layout.alignment: Qt.AlignHCenter
                                }
                                
                                Text {
                                    text: "Нет данных о балансе"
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
    
    // Python интеграция - временно закомментировано
    /*
    Python {
        id: python
        
        Component.onCompleted: {
            // Добавляем путь к модулям новой архитектуры
            addImportPath(Qt.resolvedUrl("../../../python"))
            addImportPath(Qt.resolvedUrl("../../../python/demo_apps"))
            
            // Импортируем модули
            importModule('cellframe_cli')
            importModule('parsers.wallet_parser')
            importModule('demo_apps.balance_checker')
            
            // Загружаем список кошельков при запуске
            loadWalletList()
        }
        
        onError: {
            console.error("Python error:", traceback)
        }
    }
    */
    
    // Функции для работы с данными - временно закомментировано
    function loadWalletList() {
        /*
        isLoading = true
        python.call('cellframe_cli.get_wallet_list', [], function(result) {
            isLoading = false
            if (result && result.length > 0) {
                wallets = result
            } else {
                wallets = []
            }
        })
        */
        
        // Тестовые данные для проверки UI
        wallets = ["wallet1", "wallet2", "test_wallet"]
        console.log("Loaded test wallets:", wallets)
    }
    
    function loadWalletBalance(walletName) {
        if (!walletName) return
        
        /*
        isLoading = true
        balanceData = []
        
        python.call('demo_apps.balance_checker.get_wallet_balances_for_qml', [walletName], function(result) {
            isLoading = false
            if (result && result.length > 0) {
                balanceData = result
            } else {
                balanceData = []
            }
        })
        */
        
        // Тестовые данные для проверки UI
        balanceData = [
            { network: "mileena", balance: "1000.5", token: "DAP" },
            { network: "subzero", balance: "250.0", token: "DAP" },
            { network: "backbone", balance: "0", token: "DAP" }
        ]
        console.log("Loaded test balance for", walletName, ":", balanceData)
    }
} 