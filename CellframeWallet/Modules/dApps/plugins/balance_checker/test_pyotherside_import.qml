import QtQuick 2.15
import QtQuick.Controls 2.15
import io.thp.pyotherside 1.5

Rectangle {
    width: 600
    height: 400
    color: "#1A1B23"
    
    Column {
        anchors.centerIn: parent
        spacing: 20
        
        Text {
            text: "PyOtherSide Import Test"
            font.pixelSize: 24
            font.bold: true
            color: "#FFFFFF"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        
        Rectangle {
            width: 500
            height: 100
            color: "#2A2D3A"
            radius: 10
            
            Text {
                anchors.centerIn: parent
                text: "✅ PyOtherSide импортирован успешно!"
                font.pixelSize: 16
                color: "#00FF94"
            }
        }
        
        Rectangle {
            width: 500
            height: 100
            color: "#2A2D3A"
            radius: 10
            
            Text {
                anchors.centerIn: parent
                text: pythonReady ? "✅ Python готов к работе" : "⏳ Инициализация Python..."
                font.pixelSize: 16
                color: pythonReady ? "#00FF94" : "#FFB800"
            }
        }
        
        Rectangle {
            width: 500
            height: 100
            color: "#2A2D3A"
            radius: 10
            
            Text {
                anchors.centerIn: parent
                text: `Python версия: ${pythonVersion}`
                font.pixelSize: 14
                color: "#FFFFFF"
            }
        }
        
        Button {
            text: "Проверить Python"
            anchors.horizontalCenter: parent.horizontalCenter
            onClicked: {
                console.log("Checking Python...")
                python.call('sys.version', [], function(result) {
                    console.log("Python version:", result)
                    pythonVersion = result
                })
            }
        }
    }
    
    property bool pythonReady: false
    property string pythonVersion: "Загрузка..."
    
    Python {
        id: python
        
        Component.onCompleted: {
            console.log("PyOtherSide Component.onCompleted")
            importModule('sys')
            importModule('os')
            
            // Проверяем Python
            call('sys.version', [], function(result) {
                console.log("Python version:", result)
                pythonVersion = result
                pythonReady = true
            })
            
            // Проверяем переменные окружения
            call('os.environ.get', ['PYTHONHOME', 'Not set'], function(result) {
                console.log("PYTHONHOME:", result)
            })
            
            call('os.environ.get', ['PYTHONPATH', 'Not set'], function(result) {
                console.log("PYTHONPATH:", result)
            })
        }
        
        onError: {
            console.error("Python error:", traceback)
            pythonVersion = "Ошибка: " + traceback
        }
        
        onReceived: {
            console.log("Python received:", data)
        }
    }
    
    Component.onCompleted: {
        console.log("PyOtherSide import test loaded successfully!")
        console.log("If you see this message, PyOtherSide import works.")
    }
} 