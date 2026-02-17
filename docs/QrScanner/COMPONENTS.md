# QrScanner - Описание компонентов

## 1. DapModuleQrScanner (Module Layer)

**Файлы:** `CellframeWallet/Modules/QrScanner/DapModuleQrScanner.h/cpp`

**Назначение:** Высокоуровневый модуль приложения, обеспечивающий интеграцию QR-сканера с остальными модулями Cellframe Wallet.

### Интерфейс

```cpp
namespace QrScanner {

class DapModuleQrScanner : public DapAbstractModule {
    Q_OBJECT
    
    // === Properties ===
    Q_PROPERTY(bool cameraAvailable READ isCameraAvailable CONSTANT)
    Q_PROPERTY(bool hasPermission READ hasPermission NOTIFY permissionChanged)
    Q_PROPERTY(bool scanning READ isScanning NOTIFY scanningChanged)
    
    // === Public Methods ===
    Q_INVOKABLE bool isCameraAvailable() const;
    Q_INVOKABLE bool hasPermission() const;
    Q_INVOKABLE bool isScanning() const;
    Q_INVOKABLE void requestPermission();
    Q_INVOKABLE QString decodeFromFile(const QString& imagePath);
    Q_INVOKABLE QString decodeFromImage(const QString& imagePath);
    Q_INVOKABLE QObject* barcodeReader() const;
    
    // === Signals ===
    void permissionChanged();
    void permissionResult(bool granted);
    void barcodeDetected(const QString& text);
    void scanningChanged();
    void errorOccurred(const QString& error);
};

}
```

### Ключевые особенности

1. **Conditional Compilation:** Камера включается через `CAMERA_SCANNER_ENABLED`
2. **Permission Handling:** Использует Qt6 QCameraPermission API
3. **Signal Forwarding:** Пробрасывает сигналы от DapBarcodeReader

### Регистрация в системе

```cpp
// DapModulesController.cpp
addModule("qrScannerModule", new QrScanner::DapModuleQrScanner(this));
```

---

## 2. DapBarcodeReader (Core Processing)

**Файлы:** `cellframe-ui-sdk/qrscanner/DapBarcodeReader.h/cpp`

**Назначение:** Основной компонент обработки видеопотока и изображений, выполняющий распознавание штрих-кодов.

### Интерфейс

```cpp
namespace DapQrScanner {

class DapBarcodeReader : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_NAMED_ELEMENT(DapBarcodeReader)
    
    // === Video Input ===
    Q_PROPERTY(QVideoSink* videoSink READ videoSink WRITE setVideoSink 
               NOTIFY videoSinkChanged)
    
    // === Detection Options ===
    Q_PROPERTY(int formats READ formats WRITE setFormats NOTIFY formatsChanged)
    Q_PROPERTY(bool tryHarder READ tryHarder WRITE setTryHarder NOTIFY tryHarderChanged)
    Q_PROPERTY(bool tryRotate READ tryRotate WRITE setTryRotate NOTIFY tryRotateChanged)
    Q_PROPERTY(bool tryInvert READ tryInvert WRITE setTryInvert NOTIFY tryInvertChanged)
    Q_PROPERTY(bool tryDownscale READ tryDownscale WRITE setTryDownscale 
               NOTIFY tryDownscaleChanged)
    
    // === State ===
    Q_PROPERTY(bool active READ isActive WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(int cooldownMs READ cooldownMs WRITE setCooldownMs NOTIFY cooldownMsChanged)
    Q_PROPERTY(int lastDetectionTime READ lastDetectionTime 
               NOTIFY lastDetectionTimeChanged)
    
    // === Methods ===
    Barcode decodeFromFile(const QString& imagePath);
    Barcode decodeFromImage(const QImage& image);
    Q_INVOKABLE Barcode decodeFromVariant(const QVariant& imageVariant);
    Barcode processFrame(const QVideoFrame& frame);
    
    // === Signals ===
    void barcodeFound(const DapQrScanner::Barcode& barcode);
    void scanFailed();
    void errorOccurred(const QString& error);
};

}
```

### Механизм обработки кадров

```
+-----------------------------------------------------------+
|                    Frame Processing                        |
+-----------------------------------------------------------+

1. Video frame received (videoFrameChanged signal)
           |
           v
+-------------------+     +-------------------+
| Check conditions  |---->| Skip if:          |
|                   |     | - !active         |
|                   |     | - inCooldown      |
|                   |     | - threadPool busy |
+-------------------+     +-------------------+
           |
           | conditions OK
           v
+-------------------+
| processFrameAsync |
+-------------------+
           |
           | QThreadPool.start()
           v
+-------------------+
| Background thread |
| FrameConverter::  |
| readBarcodes()    |
+-------------------+
           |
           | result
           v
+-------------------+
| QMetaObject::     |
| invokeMethod      |
| (Qt::Queued)      |
+-------------------+
           |
           v
+-------------------+
| Main thread:      |
| emit barcodeFound |
| start cooldown    |
+-------------------+
```

### Настройки распознавания

| Параметр | По умолчанию | Описание |
|----------|--------------|----------|
| `formats` | QRCode | Битовая маска форматов |
| `tryHarder` | false | Глубокий анализ (медленнее) |
| `tryRotate` | false | Проверка поворотов |
| `tryInvert` | true | Инвертированные QR |
| `tryDownscale` | true | Масштабирование для HD камер |
| `cooldownMs` | 1500 | Задержка после детекции |

---

## 3. FrameConverter (Video/Image Conversion)

**Файлы:** `cellframe-ui-sdk/qrscanner/DapFrameConverter.h/cpp`

**Назначение:** Конвертация видеокадров и изображений в формат, понятный ZXing.

### Интерфейс

```cpp
namespace DapQrScanner {

class FrameConverter {
public:
    struct FrameData {
        const uint8_t* data = nullptr;
        int width = 0;
        int height = 0;
        int bytesPerLine = 0;
        ZXing::ImageFormat format = ZXing::ImageFormat::None;
        int pixelStride = 0;    // For packed formats
        int pixelOffset = 0;    // Luminance offset
        bool valid = false;
    };
    
    static FrameData convert(const QVideoFrame& frame);
    static ZXing::ImageView toImageView(const FrameData& data);
    static ZXing::Barcodes readBarcodes(const QVideoFrame& frame,
                                        const ZXing::ReaderOptions& options = {});
    static ZXing::Barcodes readBarcodes(const QImage& image,
                                        const ZXing::ReaderOptions& options = {});
};

}
```

### Поддерживаемые форматы

```
+-------------------------------------------------------------+
|                   VIDEO FRAME FORMATS                        |
+-------------------------------------------------------------+

YUV Planar (extract Y plane -> Grayscale):
+---------------+---------------+---------------+
| YUV420P      | NV12          | NV21          |
| YUV422P      | YV12          | IMC1-4        |
+---------------+---------------+---------------+
              Output: ZXing::ImageFormat::Lum

RGB/RGBA (direct mapping):
+---------------+---------------+---------------+
| ARGB8888     | BGRA8888      | RGBA8888      |
| -> BGRA (LE) | -> RGBA (LE)  | -> RGBA       |
| -> ARGB (BE) | -> ABGR (BE)  |               |
+---------------+---------------+---------------+

Packed YUV (stride-based extraction):
+---------------+---------------+
| YUYV         | UYVY          |
| stride=2     | stride=2      |
| offset=0     | offset=1      |
+---------------+---------------+
              Output: ZXing::ImageFormat::Lum

+-------------------------------------------------------------+
|                   QIMAGE FORMATS                             |
+-------------------------------------------------------------+

+---------------+---------------+---------------+
| ARGB32       | RGB888        | RGBA8888      |
| RGB32        | Grayscale8    | RGBX8888      |
+---------------+---------------+---------------+

Unsupported -> Convert to Grayscale8:
+---------------+---------------+
| Premultiplied | Indexed8      |
| ARGB32_Pre   | ...           |
+---------------+---------------+
```

---

## 4. Barcode (Result Type)

**Файл:** `cellframe-ui-sdk/qrscanner/DapBarcode.h`

**Назначение:** Контейнер результата распознавания с метаданными.

### Интерфейс

```cpp
namespace DapQrScanner {

Q_NAMESPACE

enum class BarcodeFormat {
    None            = 0,
    QRCode          = (1 << 13),
    DataMatrix      = (1 << 7),
    Aztec           = (1 << 0),
    PDF417          = (1 << 12),
    Code128         = (1 << 4),
    Code39          = (1 << 2),
    EAN13           = (1 << 9),
    // ... и другие
    
    LinearCodes = Codabar | Code39 | Code93 | Code128 | EAN8 | EAN13 | ...,
    MatrixCodes = Aztec | DataMatrix | MaxiCode | PDF417 | QRCode | ...
};
Q_ENUM_NS(BarcodeFormat)

enum class ContentType { 
    Text, Binary, Mixed, GS1, ISO15434, UnknownECI 
};
Q_ENUM_NS(ContentType)

class Position {
    Q_GADGET
    Q_PROPERTY(QPoint topLeft READ topLeft CONSTANT)
    Q_PROPERTY(QPoint topRight READ topRight CONSTANT)
    Q_PROPERTY(QPoint bottomRight READ bottomRight CONSTANT)
    Q_PROPERTY(QPoint bottomLeft READ bottomLeft CONSTANT)
    // ... getters
};

class Barcode {
    Q_GADGET
    Q_PROPERTY(bool isValid READ isValid CONSTANT)
    Q_PROPERTY(QString text READ text CONSTANT)
    Q_PROPERTY(QByteArray bytes READ bytes CONSTANT)
    Q_PROPERTY(DapQrScanner::BarcodeFormat format READ format CONSTANT)
    Q_PROPERTY(QString formatName READ formatName CONSTANT)
    Q_PROPERTY(DapQrScanner::ContentType contentType READ contentType CONSTANT)
    Q_PROPERTY(QString contentTypeName READ contentTypeName CONSTANT)
    Q_PROPERTY(DapQrScanner::Position position READ position CONSTANT)
    
    // Constructor from ZXing result
    explicit Barcode(ZXing::Barcode&& zxBarcode);
};

}
```

### Использование в QML

```qml
DapBarcodeReader {
    onBarcodeFound: (barcode) => {
        if (barcode.isValid) {
            console.log("Format:", barcode.formatName)  // "QRCode"
            console.log("Text:", barcode.text)          // "wc:..."
            console.log("Position:", barcode.position.topLeft)
        }
    }
}
```

---

## 5. DapQrScannerPopup (QML UI)

**Файлы:** 
- `GUI/commonComponents/DapQrScannerPopup.qml`
- `GUI/horizontalMode/forms/WalletConnect/DapQrScannerPopup.qml`

**Назначение:** Полноэкранный popup с камерой для сканирования QR.

### Структура

```
+------------------------------------------------------------------+
|                    DapQrScannerPopup                              |
+------------------------------------------------------------------+

+------------------------------------------------------------------+
| TOP BAR (60px + iOS safe area)                                   |
|  [X Close]           "Scan QR Code"                              |
+------------------------------------------------------------------+
|                                                                  |
|                                                                  |
|                    CAMERA PREVIEW                                |
|                    (VideoOutput)                                 |
|                                                                  |
|        +----------------------------------------+                |
|        |                                        |                |
|        |      SCAN FRAME (70% of min dim)       |                |
|        |      - Corner decorations              |                |
|        |      - Animated scan line              |                |
|        |                                        |                |
|        +----------------------------------------+                |
|                                                                  |
|        "Point camera at WalletConnect QR code"                   |
|                                                                  |
+------------------------------------------------------------------+
| BOTTOM BAR (150px + iOS safe area)                               |
|                                                                  |
|  [ Choose from Gallery ]  (blue button)                          |
|  [ Cancel ]               (transparent button)                   |
|                                                                  |
+------------------------------------------------------------------+

OVERLAYS:
+------------------------------------------------------------------+
| NO PERMISSION VIEW (when permissionRequested && !hasPermission)  |
|                                                                  |
|  [QR Icon]                                                       |
|  "Camera Permission Required"                                    |
|  "Please allow camera access..."                                 |
|  [ Open Settings ]                                               |
|  [ Choose from Gallery Instead ]                                 |
+------------------------------------------------------------------+

+------------------------------------------------------------------+
| SUCCESS OVERLAY (when QR detected)                               |
|                                                                  |
|  [Green checkmark circle]                                        |
|  "QR Code Detected!"                                             |
|                                                                  |
+------------------------------------------------------------------+
```

### Ключевые функции

```javascript
// Проверка и запрос разрешений
function checkAndRequestPermission() {
    if (qrScannerModule.cameraAvailable) {
        if (qrScannerModule.hasPermission) {
            startScanning();
        } else {
            qrScannerModule.requestPermission();
        }
    }
}

// Запуск сканирования
function startScanning() {
    cameraActive = true;
    scanStartDelay.start();  // 500ms delay for camera init
}

// Периодический захват кадров (workaround для Android GPU textures)
Timer {
    id: frameGrabTimer
    interval: 200  // 5 fps
    repeat: true
    onTriggered: {
        if (cameraActive && !isCapturing) {
            captureFrame();
        }
    }
}

function captureFrame() {
    videoOutput.grabToImage(function(result) {
        if (result && result.image) {
            processGrabbedImage(result.image);
        }
    });
}

function processGrabbedImage(image) {
    var reader = qrScannerModule.barcodeReader();
    var barcode = reader.decodeFromVariant(image);
    if (barcode && barcode.isValid) {
        handleQrDetected(barcode.text);
    }
}
```

### Сигналы

```qml
signal qrCodeScanned(string uri)  // Успешное сканирование
signal cancelled()                 // Отмена пользователем
```

---

## 6. ZXing-cpp (Decoding Engine)

**Путь:** `cellframe-ui-sdk/qrscanner/zxing-cpp/`

**Назначение:** Библиотека распознавания штрих-кодов (submodule).

### Ключевые компоненты

```
zxing-cpp/
└── core/src/
    ├── ReadBarcode.h/cpp      # Main API
    ├── ReaderOptions.h        # Configuration
    ├── Barcode.h/cpp          # Result type
    │
    ├── qrcode/                # QR Code decoder
    │   ├── QRReader.h/cpp
    │   ├── QRDecoder.h/cpp
    │   └── QRDetector.h/cpp
    │
    ├── datamatrix/            # DataMatrix
    ├── aztec/                  # Aztec
    ├── pdf417/                 # PDF417
    ├── maxicode/               # MaxiCode
    │
    └── oned/                   # 1D barcodes
        ├── Code128Reader.h/cpp
        ├── Code39Reader.h/cpp
        ├── EAN13Reader.h/cpp
        └── ...
```

### Конфигурация CMake

```cmake
# zxing.cmake
set(BUILD_WRITERS OFF CACHE BOOL "" FORCE)  # Не нужна генерация
set(BUILD_READERS ON CACHE BOOL "" FORCE)   # Только чтение
set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(BUILD_UNIT_TESTS OFF CACHE BOOL "" FORCE)
```

---

## Таблица взаимодействия компонентов

```
+---------------------+---------------------+---------------------+
| Component           | Depends On          | Used By             |
+---------------------+---------------------+---------------------+
| DapModuleQrScanner  | DapBarcodeReader    | QML (context prop)  |
|                     | Qt6::Permissions    | DapModulesController|
+---------------------+---------------------+---------------------+
| DapBarcodeReader    | FrameConverter      | DapModuleQrScanner  |
|                     | ZXing               | QML (QML_ELEMENT)   |
|                     | QThreadPool         |                     |
+---------------------+---------------------+---------------------+
| FrameConverter      | ZXing               | DapBarcodeReader    |
|                     | Qt6::Multimedia     |                     |
+---------------------+---------------------+---------------------+
| Barcode             | ZXing               | DapBarcodeReader    |
|                     |                     | QML (Q_GADGET)      |
+---------------------+---------------------+---------------------+
| DapQrScannerPopup   | qrScannerModule     | DapWalletConnect-   |
|                     | Qt Multimedia       |   Content.qml       |
+---------------------+---------------------+---------------------+
| ZXing               | -                   | FrameConverter      |
|                     |                     | DapBarcodeReader    |
+---------------------+---------------------+---------------------+
```

---

*Документация создана: Декабрь 2025*

