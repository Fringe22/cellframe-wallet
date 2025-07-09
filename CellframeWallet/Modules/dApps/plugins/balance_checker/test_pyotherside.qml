import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    width: 600
    height: 400
    color: "#1A1B23"
    
    Column {
        anchors.centerIn: parent
        spacing: 20
        
        Text {
            text: "PyOtherSide Test"
            font.pixelSize: 24
            font.bold: true
            color: "#FFFFFF"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        
        Rectangle {
            width: 400
            height: 100
            color: "#2A2D3A"
            radius: 10
            
            Text {
                anchors.centerIn: parent
                text: "Этап 1: Загрузка базового QML - ✅ Успешно"
                font.pixelSize: 16
                color: "#00FF94"
            }
        }
        
        Rectangle {
            width: 400
            height: 100
            color: "#2A2D3A"
            radius: 10
            
            Text {
                anchors.centerIn: parent
                text: testPyOtherSide ? "Этап 2: PyOtherSide - ✅ Успешно" : "Этап 2: PyOtherSide - ❌ Ошибка"
                font.pixelSize: 16
                color: testPyOtherSide ? "#00FF94" : "#FF5555"
            }
        }
        
        Button {
            text: "Тест PyOtherSide"
            anchors.horizontalCenter: parent.horizontalCenter
            onClicked: {
                console.log("Testing PyOtherSide...")
                testPyOtherSide = true
                // Пробуем импортировать PyOtherSide
                try {
                    // Этот код будет выполнен только если PyOtherSide доступен
                    pyothersideTest.importModule('sys')
                    pyothersideTest.call('sys.version', [], function(result) {
                        console.log("Python version:", result)
                        pythonVersion = result
                    })
                } catch (e) {
                    console.error("PyOtherSide error:", e)
                    testPyOtherSide = false
                }
            }
        }
    }
    
    property bool testPyOtherSide: false
    property string pythonVersion: "Unknown"
    
    Component.onCompleted: {
        console.log("Test QML loaded successfully!")
        console.log("If you see this message, basic QML loading works.")
    }
} 