import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    width: 600
    height: 400
    color: "#1A1B23"
    
    property string walletName: "default"
    property string networkName: "backbone"
    property bool isLoading: false
    property string balanceInfo: ""
    property string errorMessage: ""
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20
        
        // Заголовок
        Text {
            text: "Balance Checker (QProcess)"
            font.pixelSize: 24
            font.bold: true
            color: "#FFFFFF"
            Layout.alignment: Qt.AlignHCenter
        }
        
        // Настройки
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            
            Text {
                text: "Wallet:"
                color: "#FFFFFF"
                font.pixelSize: 14
            }
            
            TextField {
                id: walletField
                text: root.walletName
                placeholderText: "Enter wallet name"
                Layout.fillWidth: true
                onTextChanged: root.walletName = text
            }
            
            Text {
                text: "Network:"
                color: "#FFFFFF"
                font.pixelSize: 14
            }
            
            TextField {
                id: networkField
                text: root.networkName
                placeholderText: "Enter network name"
                Layout.preferredWidth: 120
                onTextChanged: root.networkName = text
            }
        }
        
        // Кнопка получения баланса
        Button {
            text: isLoading ? "Loading..." : "Get Balance"
            enabled: !isLoading
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 200
            
            onClicked: {
                getBalance()
            }
        }
        
        // Результат
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            
            Rectangle {
                width: parent.width
                height: Math.max(parent.height, balanceText.contentHeight + 40)
                color: "#2A2D3A"
                radius: 10
                border.color: errorMessage ? "#FF4444" : "#4A4D5A"
                border.width: 1
                
                Text {
                    id: balanceText
                    anchors.fill: parent
                    anchors.margins: 20
                    text: {
                        if (isLoading) {
                            return "Loading balance information..."
                        } else if (errorMessage) {
                            return "Error: " + errorMessage
                        } else if (balanceInfo) {
                            return balanceInfo
                        } else {
                            return "Click 'Get Balance' to check wallet balance"
                        }
                    }
                    color: errorMessage ? "#FF4444" : "#FFFFFF"
                    font.pixelSize: 14
                    font.family: "Consolas, monospace"
                    wrapMode: Text.WordWrap
                }
            }
        }
        
        // Статус
        Text {
            text: "Status: " + (isLoading ? "Loading..." : "Ready")
            color: "#888888"
            font.pixelSize: 12
            Layout.alignment: Qt.AlignHCenter
        }
    }
    
    function getBalance() {
        if (isLoading) return
        
        isLoading = true
        errorMessage = ""
        balanceInfo = ""
        
        // Симуляция вызова через QProcess
        // В реальной реализации здесь будет вызов C++ компонента
        simulateQProcessCall()
    }
    
    function simulateQProcessCall() {
        // Это симуляция того, как будет работать QProcess
        // В реальной реализации это будет вызов C++ компонента
        
        var timer = Qt.createQmlObject("import QtQuick 2.15; Timer {}", root)
        timer.interval = 2000 // 2 секунды симуляции
        timer.repeat = false
        
        timer.triggered.connect(function() {
            // Симуляция успешного ответа
            var mockResponse = {
                "success": true,
                "wallet_name": walletName,
                "network": networkName,
                "balance": "1,234.56 DAP",
                "tokens": [
                    {"symbol": "DAP", "balance": "1,234.56"},
                    {"symbol": "mDAP", "balance": "567.89"}
                ],
                "address": "mABC123...XYZ789",
                "timestamp": new Date().toISOString()
            }
            
            // Форматирование результата
            var formattedResult = "Wallet Information:\n"
            formattedResult += "==================\n\n"
            formattedResult += "Wallet Name: " + mockResponse.wallet_name + "\n"
            formattedResult += "Network: " + mockResponse.network + "\n"
            formattedResult += "Address: " + mockResponse.address + "\n"
            formattedResult += "Last Updated: " + mockResponse.timestamp + "\n\n"
            formattedResult += "Balances:\n"
            formattedResult += "---------\n"
            
            for (var i = 0; i < mockResponse.tokens.length; i++) {
                var token = mockResponse.tokens[i]
                formattedResult += token.symbol + ": " + token.balance + "\n"
            }
            
            balanceInfo = formattedResult
            isLoading = false
            
            timer.destroy()
        })
        
        timer.start()
        
        // Симуляция возможной ошибки (10% шанс)
        if (Math.random() < 0.1) {
            timer.stop()
            errorMessage = "Connection timeout or CLI error"
            isLoading = false
            timer.destroy()
        }
    }
    
    Component.onCompleted: {
        console.log("Balance Checker (QProcess version) loaded")
        console.log("This version uses QProcess instead of PyOtherSide")
        console.log("Compatible with statically linked Qt")
    }
} 