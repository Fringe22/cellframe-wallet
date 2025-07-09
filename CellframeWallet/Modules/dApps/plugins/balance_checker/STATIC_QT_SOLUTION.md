# Решение проблемы со статически связанным Qt

## Проблема
```
Cannot load 'C:/msys64/mingw64/share/qt6/qml/io/thp/pyotherside/pyothersideplugin.dll' into a statically linked Qt library.
```

Cellframe Wallet использует статически связанный Qt, который не может загружать динамические QML плагины.

## Варианты решения

### Вариант 1: Использовать QProcess для Python (Рекомендуется)
Вместо PyOtherSide использовать QProcess для запуска Python скриптов:

```cpp
// В C++ коде
QProcess pythonProcess;
pythonProcess.start("python", QStringList() << "script.py");
pythonProcess.waitForFinished();
QString result = pythonProcess.readAllStandardOutput();
```

### Вариант 2: Встроить Python интерпретатор
Использовать Python C API напрямую:

```cpp
#include <Python.h>
// Инициализация Python
Py_Initialize();
// Выполнение Python кода
PyRun_SimpleString("print('Hello from Python')");
// Завершение
Py_Finalize();
```

### Вариант 3: Пересобрать Qt динамически
Пересобрать Cellframe Wallet с динамически связанным Qt - сложно и может повлиять на распространение.

### Вариант 4: Использовать HTTP API
Создать Python веб-сервер и общаться через HTTP:

```python
# Python сервер
from flask import Flask, jsonify
app = Flask(__name__)

@app.route('/wallet/balance')
def get_balance():
    # Логика получения баланса
    return jsonify({"balance": "1000"})

app.run(port=8080)
```

```qml
// QML код
XMLHttpRequest {
    url: "http://localhost:8080/wallet/balance"
    onReadyStateChanged: {
        if (readyState === XMLHttpRequest.DONE) {
            var response = JSON.parse(responseText);
            // Обработка ответа
        }
    }
}
```

## Рекомендуемое решение: QProcess + JSON

### Преимущества:
- ✅ Работает со статически связанным Qt
- ✅ Простая реализация
- ✅ Надежная передача данных
- ✅ Легко отлаживать

### Недостатки:
- ❌ Медленнее чем PyOtherSide
- ❌ Нужно запускать процесс для каждого вызова
- ❌ Больше потребление ресурсов

## Реализация QProcess решения

### 1. C++ компонент для QML
```cpp
class PythonBridge : public QObject {
    Q_OBJECT
public slots:
    void callPython(const QString& script, const QStringList& args);
signals:
    void pythonResult(const QString& result);
    void pythonError(const QString& error);
};
```

### 2. QML интерфейс
```qml
PythonBridge {
    id: pythonBridge
    onPythonResult: {
        console.log("Python result:", result);
        // Обработка результата
    }
    onPythonError: {
        console.log("Python error:", error);
    }
}

Button {
    text: "Call Python"
    onClicked: {
        pythonBridge.callPython("get_balance.py", ["--wallet", "test"]);
    }
}
```

### 3. Python скрипт
```python
import sys
import json
import subprocess

def get_balance(wallet_name):
    # Вызов cellframe-node-cli
    result = subprocess.run([
        "cellframe-node-cli", "wallet", "info", 
        "-w", wallet_name, "-net", "backbone"
    ], capture_output=True, text=True)
    
    # Парсинг результата
    if result.returncode == 0:
        return {"success": True, "balance": "1000 DAP"}
    else:
        return {"success": False, "error": result.stderr}

if __name__ == "__main__":
    wallet_name = sys.argv[1] if len(sys.argv) > 1 else "default"
    result = get_balance(wallet_name)
    print(json.dumps(result))
```

## Следующие шаги

1. **Немедленное решение**: Реализовать QProcess мост
2. **Долгосрочное**: Рассмотреть переход на динамический Qt
3. **Альтернатива**: HTTP API для сложных операций

## Совместимость

| Решение | Статический Qt | Производительность | Сложность |
|---------|---------------|-------------------|-----------|
| QProcess | ✅ | ⚠️ | ✅ |
| Python C API | ✅ | ✅ | ❌ |
| HTTP API | ✅ | ⚠️ | ⚠️ |
| PyOtherSide | ❌ | ✅ | ✅ | 