# Настройка PyOtherSide для Cellframe Wallet

## Проблема
При использовании плагинов dApps возникает ошибка:
```
module "io.thp.pyotherside" is not installed
```

## Решение

### Вариант 1: MSYS2 (рекомендуется для разработчиков)

1. **Установите MSYS2** (если не установлен):
   ```bash
   # Скачайте с https://www.msys2.org/
   # Установите в C:\msys64\
   ```

2. **Установите Qt6 и PyOtherSide**:
   ```bash
   # Откройте MSYS2 MINGW64 терминал
   pacman -S mingw-w64-x86_64-qt6-base
   pacman -S mingw-w64-x86_64-qt6-declarative
   pacman -S mingw-w64-x86_64-pyotherside
   pacman -S mingw-w64-x86_64-python
   ```

3. **Проверьте установку**:
   ```bash
   ls /mingw64/share/qt6/qml/io/thp/pyotherside/
   # Должны быть файлы: plugins.qmltypes, qmldir, libpyothersideplugin.dll
   ```

### Вариант 2: Официальная Qt + Conda

1. **Установите Anaconda/Miniconda**:
   ```bash
   # Скачайте с https://www.anaconda.com/
   ```

2. **Создайте окружение с PyOtherSide**:
   ```bash
   conda create -n cellframe python=3.11
   conda activate cellframe
   conda install -c conda-forge pyotherside
   ```

3. **Скомпилируйте PyOtherSide для вашей Qt**:
   ```bash
   # Скачайте исходники PyOtherSide
   git clone https://github.com/thp/pyotherside.git
   cd pyotherside
   qmake
   make
   make install
   ```

### Вариант 3: Ручная сборка PyOtherSide

1. **Скачайте исходники**:
   ```bash
   git clone https://github.com/thp/pyotherside.git
   cd pyotherside
   ```

2. **Соберите**:
   ```bash
   qmake
   make
   ```

3. **Скопируйте файлы в Qt**:
   ```
   Скопируйте содержимое build/ в:
   C:\Qt\6.6.0\mingw_64\qml\io\thp\pyotherside\
   ```

## Проверка работы

### Автоматическая проверка
Cellframe Wallet автоматически ищет PyOtherSide в следующих местах:
- `C:/msys64/mingw64/` (MSYS2)
- `C:/Qt/6.6.0/mingw_64/` (Официальная Qt)
- `C:/ProgramData/Anaconda3/` (Anaconda)
- `C:/Python312/` (Python.org)

### Ручная проверка
1. **Создайте тестовый QML файл**:
   ```qml
   import QtQuick 2.15
   import io.thp.pyotherside 1.5
   
   Rectangle {
       Python {
           Component.onCompleted: {
               console.log("PyOtherSide works!")
           }
       }
   }
   ```

2. **Запустите тест**:
   ```bash
   cd CellframeWallet/Modules/dApps/test
   mkdir build && cd build
   qmake ..
   make
   ./test
   ```

## Логи отладки

При запуске Cellframe Wallet проверьте логи:
```
PyOtherSide configured:
  PYTHONHOME: C:/msys64/mingw64
  PYTHONPATH: C:/msys64/mingw64/lib/python3.12
  QML paths: ["C:/msys64/mingw64/share/qt6/qml"]
```

Если видите ошибки:
```
PyOtherSideConfig: No Python installation found
Failed to configure PyOtherSide - dApps plugins may not work properly
```

Значит нужно установить PyOtherSide в одном из поддерживаемых мест.

## Переменные окружения

Можно задать вручную:
```bash
set PYTHONHOME=C:\msys64\mingw64
set PYTHONPATH=C:\msys64\mingw64\lib\python3.12
set PYTHONEXECUTABLE=C:\msys64\mingw64\bin\python.exe
```

## Устранение проблем

### "No module named 'pyotherside'"
```bash
# Установите в Python
pip install pyotherside
```

### "Plugin not found"
Убедитесь что файлы существуют:
- `plugins.qmltypes`
- `qmldir` 
- `libpyothersideplugin.dll` (Windows)
- `libpyothersideplugin.so` (Linux)

### "Python not found"
Убедитесь что Python установлен и добавлен в PATH:
```bash
python --version
```

## Альтернативные пути

Если стандартные пути не работают, добавьте свой в:
`CellframeWallet/Modules/dApps/pyotherside_config.h`

```cpp
QStringList possiblePaths = {
    // Ваш путь
    "C:/MyQt/qml",
    // Существующие пути...
};
```

## Статус поддержки

- ✅ Windows 10/11 с MSYS2
- ✅ Windows 10/11 с официальной Qt
- ✅ Linux (через пакетный менеджер)
- ✅ macOS (через Homebrew)
- ❓ Windows с Qt Creator от JetBrains
- ❓ Windows с vcpkg

## Полезные ссылки

- [PyOtherSide GitHub](https://github.com/thp/pyotherside)
- [PyOtherSide Documentation](https://pyotherside.readthedocs.io/)
- [MSYS2 Official Site](https://www.msys2.org/)
- [Qt Official Downloads](https://www.qt.io/download)

---

**После настройки PyOtherSide перезапустите Cellframe Wallet для применения изменений!** 