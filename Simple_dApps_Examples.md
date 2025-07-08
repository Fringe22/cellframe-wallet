# 🧪 Простые dApps для тестирования системы Cellframe Wallet

## Обзор

Эти простые dApps предназначены для проверки работы системы плагинов в Cellframe Wallet. Они минимальны по функциональности, но демонстрируют основные возможности системы.

## 🎯 Критерии простых dApps

- **Время разработки:** 2-4 часа
- **Сложность:** Минимальная
- **Зависимости:** Только базовые QML компоненты
- **Функциональность:** Одна основная функция
- **Размер:** < 100 строк кода

## 📱 Простые dApps для тестирования

### 1. 🎨 Color Theme Switcher
**Описание:** Простой переключатель цветовых тем

**Функции:**
- Переключение между 2-3 предустановленными темами
- Сохранение выбранной темы
- Визуальная демонстрация изменений

**Сложность:** ⭐ (Очень просто)
**Время разработки:** 1-2 часа

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: themeSwitcher
    
    property var themes: [
        { name: "Dark", background: "#1a1a1a", text: "#ffffff" },
        { name: "Light", background: "#ffffff", text: "#000000" },
        { name: "Blue", background: "#1e3a8a", text: "#ffffff" }
    ]
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Theme Switcher")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        Repeater {
            model: themes
            
            Button {
                Layout.fillWidth: true
                Layout.preferredHeight: 50 * guiApp.scaleFactor
                
                background: Rectangle {
                    color: modelData.background
                    radius: 8
                }
                
                Text {
                    anchors.centerIn: parent
                    text: modelData.name
                    color: modelData.text
                    font: mainFont.dapFont.medium14
                }
                
                onClicked: {
                    // Применение темы
                    console.log("Theme selected:", modelData.name)
                }
            }
        }
    }
}
```

### 2. 📊 Simple Counter
**Описание:** Простой счетчик с базовыми операциями

**Функции:**
- Увеличение/уменьшение счетчика
- Сброс счетчика
- Сохранение значения

**Сложность:** ⭐ (Очень просто)
**Время разработки:** 1 час

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: simpleCounter
    
    property int count: 0
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Simple Counter")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: count.toString()
            font: mainFont.dapFont.bold24
            color: currTheme.white
        }
        
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16 * guiApp.scaleFactor
            
            Button {
                text: "-"
                onClicked: count--
                Layout.preferredWidth: 60 * guiApp.scaleFactor
                Layout.preferredHeight: 40 * guiApp.scaleFactor
            }
            
            Button {
                text: "+"
                onClicked: count++
                Layout.preferredWidth: 60 * guiApp.scaleFactor
                Layout.preferredHeight: 40 * guiApp.scaleFactor
            }
        }
        
        Button {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Reset")
            onClicked: count = 0
            Layout.preferredWidth: 100 * guiApp.scaleFactor
            Layout.preferredHeight: 40 * guiApp.scaleFactor
        }
    }
}
```

### 3. 📝 Simple Notes
**Описание:** Простое приложение для заметок

**Функции:**
- Создание текстовых заметок
- Сохранение в локальное хранилище
- Просмотр списка заметок

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 2-3 часа

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: simpleNotes
    
    property var notes: []
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Simple Notes")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        TextArea {
            id: noteInput
            Layout.fillWidth: true
            Layout.preferredHeight: 100 * guiApp.scaleFactor
            placeholderText: qsTr("Enter your note...")
        }
        
        Button {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Add Note")
            onClicked: {
                if (noteInput.text.trim() !== "") {
                    notes.push(noteInput.text)
                    noteInput.text = ""
                }
            }
        }
        
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: notes
            
            delegate: Rectangle {
                width: parent.width
                height: 60 * guiApp.scaleFactor
                color: currTheme.secondaryBackground
                radius: 8
                
                Text {
                    anchors.fill: parent
                    anchors.margins: 8 * guiApp.scaleFactor
                    text: modelData
                    color: currTheme.white
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
```

### 4. 🎲 Random Number Generator
**Описание:** Генератор случайных чисел

**Функции:**
- Генерация случайного числа в заданном диапазоне
- Настройка минимального и максимального значения
- История последних чисел

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 2 часа

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: randomGenerator
    
    property int minValue: 1
    property int maxValue: 100
    property var history: []
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Random Generator")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        RowLayout {
            Layout.fillWidth: true
            
            TextField {
                id: minInput
                placeholderText: "Min"
                text: minValue.toString()
                Layout.fillWidth: true
            }
            
            Text {
                text: "-"
                color: currTheme.white
            }
            
            TextField {
                id: maxInput
                placeholderText: "Max"
                text: maxValue.toString()
                Layout.fillWidth: true
            }
        }
        
        Button {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Generate")
            onClicked: {
                minValue = parseInt(minInput.text) || 1
                maxValue = parseInt(maxInput.text) || 100
                let random = Math.floor(Math.random() * (maxValue - minValue + 1)) + minValue
                history.unshift(random)
                if (history.length > 10) history.pop()
            }
        }
        
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: history
            
            delegate: Text {
                text: "Generated: " + modelData
                color: currTheme.white
                font: mainFont.dapFont.medium14
                Layout.fillWidth: true
            }
        }
    }
}
```

### 5. ⏰ Simple Timer
**Описание:** Простой таймер обратного отсчета

**Функции:**
- Установка времени в минутах
- Запуск/остановка таймера
- Уведомление по окончании

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 2-3 часа

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: simpleTimer
    
    property int timeLeft: 0
    property bool isRunning: false
    
    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            if (timeLeft > 0) {
                timeLeft--
            } else {
                isRunning = false
                stop()
            }
        }
    }
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Simple Timer")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        TextField {
            id: timeInput
            placeholderText: qsTr("Minutes")
            text: "5"
            Layout.fillWidth: true
        }
        
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Math.floor(timeLeft / 60) + ":" + (timeLeft % 60).toString().padStart(2, '0')
            font: mainFont.dapFont.bold24
            color: currTheme.white
        }
        
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 16 * guiApp.scaleFactor
            
            Button {
                text: isRunning ? qsTr("Stop") : qsTr("Start")
                onClicked: {
                    if (!isRunning) {
                        timeLeft = parseInt(timeInput.text) * 60
                        isRunning = true
                        countdownTimer.start()
                    } else {
                        isRunning = false
                        countdownTimer.stop()
                    }
                }
            }
            
            Button {
                text: qsTr("Reset")
                onClicked: {
                    timeLeft = 0
                    isRunning = false
                    countdownTimer.stop()
                }
            }
        }
    }
}
```

### 6. 🎨 Color Picker
**Описание:** Простой выбор цвета

**Функции:**
- Выбор цвета из предустановленной палитры
- Отображение выбранного цвета
- Копирование hex-кода цвета

**Сложность:** ⭐ (Очень просто)
**Время разработки:** 1-2 часа

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: colorPicker
    
    property string selectedColor: "#ff0000"
    
    property var colors: [
        "#ff0000", "#00ff00", "#0000ff", "#ffff00", 
        "#ff00ff", "#00ffff", "#ff8800", "#8800ff"
    ]
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        spacing: 16 * guiApp.scaleFactor
        
        Text {
            text: qsTr("Color Picker")
            font: mainFont.dapFont.bold18
            color: currTheme.white
        }
        
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 200 * guiApp.scaleFactor
            Layout.preferredHeight: 100 * guiApp.scaleFactor
            color: selectedColor
            radius: 8
            border.color: currTheme.white
            border.width: 2
        }
        
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: selectedColor
            color: currTheme.white
            font: mainFont.dapFont.medium14
        }
        
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            rowSpacing: 8 * guiApp.scaleFactor
            columnSpacing: 8 * guiApp.scaleFactor
            
            Repeater {
                model: colors
                
                Rectangle {
                    Layout.preferredWidth: 60 * guiApp.scaleFactor
                    Layout.preferredHeight: 60 * guiApp.scaleFactor
                    color: modelData
                    radius: 8
                    border.color: currTheme.white
                    border.width: selectedColor === modelData ? 3 : 1
                    
                    MouseArea {
                        anchors.fill: parent
                        onClicked: selectedColor = modelData
                    }
                }
            }
        }
    }
}
```

## 🚀 Рекомендации по реализации

### Порядок разработки:

1. **Color Theme Switcher** - самый простой, для проверки базовой работы
2. **Simple Counter** - проверка состояния и событий
3. **Random Number Generator** - работа с пользовательским вводом
4. **Simple Notes** - работа с данными и списками
5. **Simple Timer** - работа с таймерами и асинхронностью
6. **Color Picker** - работа с визуальными компонентами

### Тестирование:

1. **Установка плагина** - проверка загрузки из ZIP
2. **Активация/деактивация** - проверка управления состоянием
3. **Интеграция с UI** - проверка отображения в кошельке
4. **Сохранение данных** - проверка персистентности
5. **Удаление плагина** - проверка очистки

### Структура тестового плагина:

```
TestPlugin.zip
├── TestPlugin.qml          # Основной файл
├── manifest.json          # Метаданные
└── README.md             # Описание для тестирования
```

## 📋 Чек-лист тестирования

- [ ] Плагин загружается без ошибок
- [ ] Плагин отображается в списке dApps
- [ ] Плагин активируется/деактивируется
- [ ] UI плагина корректно отображается
- [ ] Функциональность плагина работает
- [ ] Данные сохраняются между сессиями
- [ ] Плагин корректно удаляется
- [ ] Нет конфликтов с основным приложением

Эти простые dApps идеально подходят для проверки работы системы плагинов и могут быть реализованы за короткое время! 