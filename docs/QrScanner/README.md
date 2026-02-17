# QrScanner Module Documentation

Документация модуля сканирования QR-кодов для Cellframe Wallet.

## Содержание

| Документ | Описание |
|----------|----------|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Полная архитектурная схема модуля с ASCII диаграммами |
| [COMPONENTS.md](COMPONENTS.md) | Детальное описание каждого компонента и их интерфейсов |
| [PLATFORM_NOTES.md](PLATFORM_NOTES.md) | Платформенные особенности (Android, iOS, Desktop) |

## Краткий обзор

```
+=========================================================+
|                    QrScanner Module                      |
+=========================================================+
|                                                         |
|  +-------------------+       +-------------------+      |
|  |   QML Layer       |       |   Wallet UI       |      |
|  | DapQrScannerPopup |<----->| WalletConnect     |      |
|  +--------+----------+       +-------------------+      |
|           |                                             |
|           v                                             |
|  +-------------------+                                  |
|  | DapModuleQrScanner|  <-- qrScannerModule context     |
|  +--------+----------+                                  |
|           |                                             |
|           v                                             |
|  +-------------------+                                  |
|  | DapBarcodeReader  |  <-- Core processing engine      |
|  +--------+----------+                                  |
|           |                                             |
|           v                                             |
|  +-------------------+                                  |
|  | DapFrameConverter |  <-- Video/Image conversion      |
|  +--------+----------+                                  |
|           |                                             |
|           v                                             |
|  +-------------------+                                  |
|  |    ZXing-cpp      |  <-- Decoding library            |
|  +-------------------+                                  |
|                                                         |
+=========================================================+
```

## Основные возможности

- ✅ **Кроссплатформенность** - Android, iOS, Desktop
- ✅ **Real-time сканирование** - с камеры устройства
- ✅ **Декодирование из файлов** - PNG, JPG, BMP, GIF
- ✅ **Множество форматов** - QR Code, DataMatrix, Code128, EAN и др.
- ✅ **Чистый C++/Qt** - без нативного кода (Java/Objective-C)
- ✅ **QML интеграция** - использование напрямую из QML

## Быстрый старт

### QML - Использование модуля

```qml
// Проверка доступности камеры
if (qrScannerModule.cameraAvailable) {
    qrScannerPopup.open()
}

// Декодирование из файла
var text = qrScannerModule.decodeFromFile("/path/to/qr.png")
```

### C++ - Прямое декодирование

```cpp
#include <DapBarcodeReader.h>

DapQrScanner::DapBarcodeReader reader;
DapQrScanner::Barcode result = reader.decodeFromFile("/path/to/qr.png");
if (result.isValid()) {
    qDebug() << result.text();
}
```

## Структура файлов

```
cellframe-wallet/
├── CellframeWallet/Modules/QrScanner/     # Application module
│   ├── DapModuleQrScanner.h/cpp
│   └── CMakeLists.txt
│
├── cellframe-ui-sdk/qrscanner/            # Core library
│   ├── DapBarcodeReader.h/cpp
│   ├── DapFrameConverter.h/cpp
│   ├── DapBarcode.h
│   └── zxing-cpp/                         # Bundled decoding engine
│
└── docs/QrScanner/                        # This documentation
    ├── README.md
    ├── ARCHITECTURE.md
    ├── COMPONENTS.md
    └── PLATFORM_NOTES.md
```

## Зависимости

- Qt 6.x (Core, Gui, Qml, Multimedia)
- ZXing-cpp (bundled)

## Связанные модули

- **Web3** - использует QrScanner для WalletConnect pairing
- **Browser** - открытие dApp URL из QR

---

*Версия: 1.0 | Декабрь 2025*

