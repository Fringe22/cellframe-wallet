import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import io.thp.pyotherside 1.5

Rectangle {
    id: root
    width: 800
    height: 600
    color: "#1e1e1e"
    
    property string currentWallet: ""
    property bool isLoading: false
    
    // Заголовок
    Rectangle {
        id: header
        width: parent.width
        height: 60
        color: "#2d2d2d"
        
        Text {
            anchors.centerIn: parent
            text: "💰 Balance Checker - Проверка балансов кошельков"
            color: "#ffffff"
            font.pixelSize: 20
            font.bold: true
        }
    }
    
    // Основной контент
    ColumnLayout {
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 20
        spacing: 15
        
        // Панель управления
        RowLayout {
            Layout.fillWidth: true
            
            Button {
                id: refreshButton
                text: isLoading ? "🔄 Обновление..." : "🔄 Обновить кошельки"
                enabled: !isLoading
                
                onClicked: {
                    isLoading = true
                    walletListModel.clear()
                    statusText.text = "Загрузка списка кошельков..."
                    
                    python.call('demo_apps.balance_checker.get_wallets_for_qml', [], function(result) {
                        isLoading = false
                        if (result && result.length > 0) {
                            for (var i = 0; i < result.length; i++) {
                                walletListModel.append({
                                    "name": result[i],
                                    "isWallet": !result[i].startsWith("Ошибка")
                                })
                            }
                            statusText.text = `Найдено ${result.length} кошельков`
                        } else {
                            statusText.text = "Кошельки не найдены"
                        }
                    })
                }
            }
            
            Button {
                id: refreshBalancesButton
                text: "💰 Обновить балансы"
                enabled: !isLoading && currentWallet !== ""
                
                onClicked: {
                    if (currentWallet === "") {
                        statusText.text = "Выберите кошелек для обновления балансов"
                        return
                    }
                    
                    isLoading = true
                    balanceListModel.clear()
                    statusText.text = `Загрузка балансов для ${currentWallet}...`
                    
                    python.call('demo_apps.balance_checker.get_wallet_balances_for_qml', [currentWallet], function(result) {
                        isLoading = false
                        if (result && result.length > 0) {
                            for (var i = 0; i < result.length; i++) {
                                balanceListModel.append({
                                    "balance": result[i],
                                    "isError": result[i].startsWith("Ошибка")
                                })
                            }
                            statusText.text = `Балансы обновлены для ${currentWallet}`
                        } else {
                            statusText.text = "Балансы не найдены"
                        }
                    })
                }
            }
            
            Item {
                Layout.fillWidth: true
            }
            
            Text {
                id: statusText
                text: "Готов к работе"
                color: "#cccccc"
                font.pixelSize: 14
            }
        }
        
        // Основной контент - две колонки
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20
            
            // Левая колонка - список кошельков
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 350
                color: "#2d2d2d"
                radius: 8
                border.color: "#444444"
                border.width: 1
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 10
                    
                    Text {
                        text: "📂 Кошельки"
                        color: "#ffffff"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    
                    ListView {
                        id: walletList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: walletListModel
                        
                        delegate: Rectangle {
                            width: walletList.width
                            height: 40
                            color: mouseArea.containsMouse ? "#444444" : (model.isWallet ? "#3d3d3d" : "#5d2d2d")
                            radius: 4
                            border.color: currentWallet === model.name ? "#0078d4" : "transparent"
                            border.width: 2
                            
                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: model.name
                                color: model.isWallet ? "#ffffff" : "#ff6b6b"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                width: parent.width - 20
                            }
                            
                            MouseArea {
                                id: mouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                
                                onClicked: {
                                    if (model.isWallet) {
                                        currentWallet = model.name.split(' ')[1] // Извлекаем имя кошелька из строки "✓ wallet_name (path)"
                                        balanceListModel.clear()
                                        statusText.text = `Выбран кошелек: ${currentWallet}`
                                    }
                                }
                            }
                        }
                    }
                }
            }
            
            // Правая колонка - балансы
            Rectangle {
                Layout.fillHeight: true
                Layout.fillWidth: true
                color: "#2d2d2d"
                radius: 8
                border.color: "#444444"
                border.width: 1
                
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 15
                    spacing: 10
                    
                    Text {
                        text: currentWallet !== "" ? `💰 Балансы: ${currentWallet}` : "💰 Балансы"
                        color: "#ffffff"
                        font.pixelSize: 16
                        font.bold: true
                    }
                    
                    ListView {
                        id: balanceList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: balanceListModel
                        
                        delegate: Rectangle {
                            width: balanceList.width
                            height: 35
                            color: model.isError ? "#5d2d2d" : "#3d3d3d"
                            radius: 4
                            
                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: model.balance
                                color: model.isError ? "#ff6b6b" : "#ffffff"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                width: parent.width - 20
                            }
                        }
                    }
                    
                    // Подсказка если нет выбранного кошелька
                    Text {
                        visible: currentWallet === ""
                        Layout.fillWidth: true
                        text: "Выберите кошелек из списка слева для просмотра балансов"
                        color: "#888888"
                        font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
    
    // Модели данных
    ListModel {
        id: walletListModel
    }
    
    ListModel {
        id: balanceListModel
    }
    
    // Python интеграция
    Python {
        id: python
        
        Component.onCompleted: {
            // Добавляем путь к нашим модулям
            addImportPath(Qt.resolvedUrl("../python"))
            
            // Импортируем модуль
            importModule('demo_apps.balance_checker', function () {
                console.log("Balance Checker module imported successfully")
                statusText.text = "Модуль загружен. Нажмите 'Обновить кошельки' для начала"
                
                // Инициализируем модуль
                python.call('demo_apps.balance_checker.init_balance_checker', [], function(result) {
                    console.log("Balance checker initialized:", result)
                })
            })
        }
        
        onError: {
            console.log("Python error:", traceback)
            statusText.text = "Ошибка Python: " + traceback
        }
    }
    
    // Индикатор загрузки
    Rectangle {
        visible: isLoading
        anchors.fill: parent
        color: "#80000000"
        
        Rectangle {
            anchors.centerIn: parent
            width: 200
            height: 100
            color: "#2d2d2d"
            radius: 8
            border.color: "#444444"
            border.width: 1
            
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10
                
                Text {
                    text: "🔄"
                    color: "#ffffff"
                    font.pixelSize: 32
                    Layout.alignment: Qt.AlignHCenter
                    
                    RotationAnimation on rotation {
                        running: isLoading
                        from: 0
                        to: 360
                        duration: 2000
                        loops: Animation.Infinite
                    }
                }
                
                Text {
                    text: "Загрузка..."
                    color: "#ffffff"
                    font.pixelSize: 14
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
} 