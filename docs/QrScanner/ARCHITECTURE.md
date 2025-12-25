# QrScanner Module - Архитектура

## Обзор

QrScanner - это кроссплатформенный модуль для сканирования QR-кодов и штрих-кодов в Cellframe Wallet. Модуль использует библиотеку **ZXing-cpp** для декодирования и **Qt Multimedia** для работы с камерой.

## Общая архитектурная схема

```
+=========================================================================+
|                           QML LAYER (UI)                                 |
+=========================================================================+
|                                                                          |
|  +------------------------+          +------------------------------+    |
|  | DapQrScannerPopup.qml |          | DapWalletConnectContent.qml   |    |
|  |------------------------|          |------------------------------|    |
|  | - Camera preview       |          | - URL input                  |    |
|  | - Scan frame overlay   |          | - Scan button                |    |
|  | - Gallery picker       |          | - File picker fallback       |    |
|  | - Permission UI        |          +------------------------------+    |
|  +-----------+------------+                       |                      |
|              |                                    |                      |
|              | onQrCodeScanned(uri)               | qrScannerModule.     |
|              |                                    |   decodeFromFile()   |
|              v                                    v                      |
|  +-----------------------------------------------------------------+    |
|  |                    qrScannerModule (Context Property)           |    |
|  +-----------------------------------------------------------------+    |
|                                                                          |
+=========================================================================+
                                    |
                                    | Q_INVOKABLE methods
                                    | signals/slots
                                    v
+=========================================================================+
|                         C++ MODULE LAYER                                 |
+=========================================================================+
|                                                                          |
|  Namespace: QrScanner::                                                  |
|  +------------------------------------------------------------------+   |
|  |                    DapModuleQrScanner                            |   |
|  |------------------------------------------------------------------|   |
|  | Properties:                                                      |   |
|  |   - cameraAvailable : bool                                       |   |
|  |   - hasPermission   : bool                                       |   |
|  |   - scanning        : bool                                       |   |
|  |                                                                  |   |
|  | Methods:                                                         |   |
|  |   - requestPermission()                                          |   |
|  |   - decodeFromFile(imagePath) -> QString                         |   |
|  |   - decodeFromImage(imagePath) -> QString                        |   |
|  |   - barcodeReader() -> QObject*                                  |   |
|  |                                                                  |   |
|  | Signals:                                                         |   |
|  |   - permissionChanged()                                          |   |
|  |   - permissionResult(granted)                                    |   |
|  |   - barcodeDetected(text)                                        |   |
|  |   - scanningChanged()                                            |   |
|  |   - errorOccurred(error)                                         |   |
|  +------------------------------------------------------------------+   |
|                                    |                                     |
|                                    | owns                                 |
|                                    v                                     |
+=========================================================================+
|                       DAP-QRSCANNER LIBRARY                              |
+=========================================================================+
|                                                                          |
|  Namespace: DapQrScanner::                                               |
|                                                                          |
|  +------------------------------------------------------------------+   |
|  |                      DapBarcodeReader                            |   |
|  |------------------------------------------------------------------|   |
|  | QML_ELEMENT (can be used directly in QML)                        |   |
|  |                                                                  |   |
|  | Properties:                                                      |   |
|  |   - videoSink     : QVideoSink*  (connect to VideoOutput)        |   |
|  |   - formats       : int          (barcode types bitmask)         |   |
|  |   - tryHarder     : bool         (deeper analysis)               |   |
|  |   - tryRotate     : bool         (check rotations)               |   |
|  |   - tryInvert     : bool         (inverted QR codes)             |   |
|  |   - tryDownscale  : bool         (for hi-res cameras)            |   |
|  |   - active        : bool         (scanning state)                |   |
|  |   - cooldownMs    : int          (delay after detection)         |   |
|  |                                                                  |   |
|  | Methods:                                                         |   |
|  |   - decodeFromFile(path) -> Barcode                              |   |
|  |   - decodeFromImage(QImage) -> Barcode                           |   |
|  |   - decodeFromVariant(QVariant) -> Barcode                       |   |
|  |   - processFrame(QVideoFrame) -> Barcode                         |   |
|  |                                                                  |   |
|  | Signals:                                                         |   |
|  |   - barcodeFound(Barcode)                                        |   |
|  |   - scanFailed()                                                 |   |
|  |   - errorOccurred(error)                                         |   |
|  +------------------------------------------------------------------+   |
|              |                                      |                    |
|              | uses                                 | uses               |
|              v                                      v                    |
|  +------------------------+         +--------------------------------+  |
|  |    FrameConverter      |         |         Barcode (Q_GADGET)     |  |
|  |------------------------|         |--------------------------------|  |
|  | Static methods:        |         | - isValid   : bool             |  |
|  | - convert(QVideoFrame) |         | - text      : QString          |  |
|  |     -> FrameData       |         | - bytes     : QByteArray       |  |
|  | - toImageView(data)    |         | - format    : BarcodeFormat    |  |
|  |     -> ZXing::ImageView|         | - formatName: QString          |  |
|  | - readBarcodes(frame)  |         | - contentType: ContentType     |  |
|  |     -> ZXing::Barcodes |         | - position  : Position         |  |
|  | - readBarcodes(image)  |         +--------------------------------+  |
|  +------------------------+                                              |
|                                                                          |
+=========================================================================+
                                    |
                                    | links against
                                    v
+=========================================================================+
|                        ZXING-CPP LIBRARY                                 |
+=========================================================================+
|                                                                          |
|  Core decoding engine (bundled as submodule)                            |
|                                                                          |
|  Supported formats:                                                      |
|  +-------------------+-------------------+-------------------+           |
|  | QRCode           | DataMatrix        | Code128           |           |
|  | MicroQRCode      | Aztec             | Code39            |           |
|  | RMQRCode         | PDF417            | Code93            |           |
|  | MaxiCode         | EAN-8             | ITF               |           |
|  |                  | EAN-13            | Codabar           |           |
|  |                  | UPC-A             | DataBar           |           |
|  |                  | UPC-E             |                   |           |
|  +-------------------+-------------------+-------------------+           |
|                                                                          |
+=========================================================================+
```

## Иерархия компонентов

```
+---------------------------+
|   DapModulesController    |
|  (Application Controller) |
+-------------+-------------+
              |
              | creates & registers
              v
+---------------------------+
|   DapModuleQrScanner      |
| (qrScannerModule context) |
+-------------+-------------+
              |
              | owns
              v
+---------------------------+
|    DapBarcodeReader       |
| (Core processing engine)  |
+-------------+-------------+
              |
              | uses
              v
+---------------------------+
|    DapFrameConverter      |
| (Video/Image conversion)  |
+-------------+-------------+
              |
              | calls
              v
+---------------------------+
|    ZXing::ReadBarcodes    |
|   (Decoding algorithm)    |
+---------------------------+
```

## Потоки данных

### 1. Сканирование с камеры (Real-time)

```
                    CAMERA SCANNING FLOW
                    ====================

   [Camera]                                    [VideoOutput]
      |                                              |
      | CaptureSession                               |
      +--------------------------------------------->|
                                                     |
                                                     | videoSink
                                                     v
+-----------------------------------------------------+
|                  QML: DapQrScannerPopup              |
+-----------------------------------------------------+
|                                                     |
|   Timer (frameGrabTimer, 200ms interval)            |
|            |                                        |
|            v                                        |
|   videoOutput.grabToImage()                         |
|            |                                        |
|            | result.image (QVariant)                |
|            v                                        |
|   qrScannerModule.barcodeReader()                   |
|            .decodeFromVariant(image)                |
|            |                                        |
+-----------------------------------------------------+
             |
             v
+-----------------------------------------------------+
|              C++: DapBarcodeReader                  |
+-----------------------------------------------------+
|                                                     |
|   decodeFromVariant(QVariant imageVariant)          |
|            |                                        |
|            | QVariant -> QImage                     |
|            v                                        |
|   decodeFromImage(QImage)                           |
|            |                                        |
|            | Configure ReaderOptions:               |
|            |   - tryHarder = true                   |
|            |   - tryRotate = true                   |
|            |   - tryInvert = true                   |
|            |   - tryDownscale = true                |
|            v                                        |
+-----------------------------------------------------+
             |
             v
+-----------------------------------------------------+
|             C++: FrameConverter                     |
+-----------------------------------------------------+
|                                                     |
|   readBarcodes(QImage, ReaderOptions)               |
|            |                                        |
|            | imageFormatFromQImage()                |
|            |   ARGB32 -> ZXing::BGRA                |
|            |   RGB888 -> ZXing::RGB                 |
|            |   etc.                                 |
|            v                                        |
|   ZXing::ImageView(bits, w, h, format, stride)      |
|            |                                        |
+-----------------------------------------------------+
             |
             v
+-----------------------------------------------------+
|            ZXing::ReadBarcodes                      |
+-----------------------------------------------------+
|                                                     |
|   [Detection Algorithm]                             |
|     1. Binarization (GlobalHistogram/Hybrid)        |
|     2. Pattern finding                              |
|     3. Grid sampling                                |
|     4. Reed-Solomon error correction                |
|     5. Data decoding                                |
|            |                                        |
|            v                                        |
|   return ZXing::Barcodes                            |
|                                                     |
+-----------------------------------------------------+
             |
             v
+-----------------------------------------------------+
|           Result Processing                         |
+-----------------------------------------------------+
|                                                     |
|   Barcode result(std::move(zxingBarcode))           |
|            |                                        |
|            | emit barcodeFound(result)              |
|            v                                        |
|   DapModuleQrScanner::barcodeDetected(text)         |
|            |                                        |
|            v                                        |
|   QML: handleQrDetected(uri)                        |
|            |                                        |
|            v                                        |
|   emit qrCodeScanned(uri) -> WalletConnect          |
|                                                     |
+-----------------------------------------------------+
```

### 2. Декодирование из файла

```
                    FILE DECODE FLOW
                    ================

   [FileDialog]                     [User selects file]
        |                                    |
        | selectedFile                       |
        v                                    v
+--------------------------------------------------------+
|                    QML Layer                           |
+--------------------------------------------------------+
|                                                        |
|   qrScannerModule.decodeFromFile(selectedFile)         |
|                                                        |
+--------------------------------------------------------+
                          |
                          v
+--------------------------------------------------------+
|           DapModuleQrScanner::decodeFromFile           |
+--------------------------------------------------------+
|                                                        |
|   1. Validate m_barcodeReader exists                   |
|   2. Call m_barcodeReader->decodeFromFile(path)        |
|   3. Check barcode.isValid()                           |
|   4. Return barcode.text()                             |
|                                                        |
+--------------------------------------------------------+
                          |
                          v
+--------------------------------------------------------+
|            DapBarcodeReader::decodeFromFile            |
+--------------------------------------------------------+
|                                                        |
|   1. Handle file:// URL conversion                     |
|      imagePath.startsWith("file://")                   |
|        ? QUrl(imagePath).toLocalFile()                 |
|        : imagePath                                     |
|                                                        |
|   2. Validate file exists                              |
|      if (!QFile::exists(localPath))                    |
|          emit errorOccurred("File not found")          |
|                                                        |
|   3. Load image                                        |
|      QImage image(localPath)                           |
|                                                        |
|   4. Call decodeFromImage(image)                       |
|                                                        |
+--------------------------------------------------------+
                          |
                          v
+--------------------------------------------------------+
|           DapBarcodeReader::decodeFromImage            |
+--------------------------------------------------------+
|                                                        |
|   Configure thorough options:                          |
|     options.setTryHarder(true)                         |
|     options.setTryRotate(true)                         |
|     options.setTryInvert(true)                         |
|     options.setTryDownscale(true)                      |
|                                                        |
|   FrameConverter::readBarcodes(image, options)         |
|                                                        |
+--------------------------------------------------------+
                          |
                          v
+--------------------------------------------------------+
|              FrameConverter::readBarcodes              |
+--------------------------------------------------------+
|                                                        |
|   imageFormatFromQImage(image)                         |
|        |                                               |
|        +---> Format_ARGB32      -> BGRA (LE) / ARGB    |
|        +---> Format_RGB888      -> RGB                 |
|        +---> Format_RGBA8888    -> RGBA                |
|        +---> Format_Grayscale8  -> Lum                 |
|        +---> Premultiplied      -> Convert to Gray8    |
|                                                        |
|   ZXing::ImageView -> ZXing::ReadBarcodes(iv, opts)    |
|                                                        |
+--------------------------------------------------------+
                          |
                          v
+--------------------------------------------------------+
|               Return Barcode result                    |
+--------------------------------------------------------+
```

### 3. Управление разрешениями

```
                 PERMISSION FLOW
                 ===============

+------------------------------------------------------+
|            QML: DapQrScannerPopup                    |
+------------------------------------------------------+
|                                                      |
|   onOpened: checkAndRequestPermission()              |
|                                                      |
|   function checkAndRequestPermission() {             |
|       // 1. Check module availability                |
|       if (qrScannerModule === undefined) return      |
|                                                      |
|       // 2. Check camera availability                |
|       if (!qrScannerModule.cameraAvailable) {        |
|           hasPermission = false                      |
|           return                                     |
|       }                                              |
|                                                      |
|       // 3. Check current permission                 |
|       if (qrScannerModule.hasPermission) {           |
|           startScanning()                            |
|       } else {                                       |
|           qrScannerModule.requestPermission()        |
|       }                                              |
|   }                                                  |
|                                                      |
|   Connections {                                      |
|       target: qrScannerModule                        |
|       onPermissionResult: (granted) => {             |
|           hasPermission = granted                    |
|           if (granted) startScanning()              |
|       }                                              |
|   }                                                  |
|                                                      |
+------------------------------------------------------+
                        |
                        v
+------------------------------------------------------+
|        DapModuleQrScanner::requestPermission         |
+------------------------------------------------------+
|                                                      |
|   #ifdef CAMERA_SCANNER_ENABLED                      |
|                                                      |
|   QCameraPermission perm;                            |
|   qApp->requestPermission(perm, this, [](QPermission& p) {
|       bool granted = (p.status() == Granted);        |
|       emit permissionChanged();                      |
|       emit permissionResult(granted);                |
|   });                                                |
|                                                      |
|   #else                                              |
|       emit permissionResult(false);                  |
|   #endif                                             |
|                                                      |
+------------------------------------------------------+
```

## Структура файлов

```
cellframe-wallet/
├── CellframeWallet/
│   ├── Modules/
│   │   └── QrScanner/
│   │       ├── CMakeLists.txt           # Module build config
│   │       ├── DapModuleQrScanner.h     # Module header
│   │       └── DapModuleQrScanner.cpp   # Module implementation
│   │
│   └── GUI/
│       ├── commonComponents/
│       │   ├── DapQrScannerPopup.qml    # Camera scanner popup
│       │   └── DapWalletConnectContent.qml
│       │
│       └── horizontalMode/forms/WalletConnect/
│           └── DapQrScannerPopup.qml    # Horizontal mode variant
│
└── cellframe-ui-sdk/
    └── qrscanner/
        ├── CMakeLists.txt               # Library build config
        ├── README.md                    # Library documentation
        ├── DapBarcode.h                 # Result type definitions
        ├── DapBarcodeReader.h           # Main reader component
        ├── DapBarcodeReader.cpp         # Reader implementation
        ├── DapFrameConverter.h          # Frame/image conversion
        ├── DapFrameConverter.cpp        # Converter implementation
        │
        └── zxing-cpp/                   # ZXing submodule
            ├── CMakeLists.txt
            ├── zxing.cmake
            └── core/
                └── src/
                    ├── ReadBarcode.h/cpp
                    ├── qrcode/          # QR Code decoder
                    ├── datamatrix/      # DataMatrix decoder
                    ├── aztec/           # Aztec decoder
                    ├── pdf417/          # PDF417 decoder
                    ├── oned/            # 1D barcode decoders
                    └── maxicode/        # MaxiCode decoder
```

## Платформенные особенности

### Android

```
                    ANDROID FRAME CAPTURE
                    =====================

   Problem: Android camera often uses GPU texture format
            (Format_SamplerExternalOES) that cannot be
            read on CPU.

   Solution: Use QML grabToImage() to render GPU texture
             to CPU-accessible QImage.

+------------------+     +------------------+
|  Camera (GPU)    |     | VideoOutput     |
|  NV21/YUV420     |     | (renders frame) |
+--------+---------+     +--------+--------+
         |                        |
         | OpenGL texture         | grabToImage()
         |                        |
         v                        v
+------------------+     +------------------+
| SamplerExternal  |     | QImage (CPU)    |
| OES (GPU only)   |     | ARGB32 format   |
+------------------+     +--------+--------+
         |                        |
         | Cannot read!           | Can process!
         X                        v
                         +------------------+
                         | DapBarcodeReader |
                         | decodeFromVariant|
                         +------------------+

   Timing:
     - Timer interval: 200ms (5 fps)
     - Camera init delay: 500ms
     - Detection cooldown: 1500ms
```

### iOS

```
                    iOS CONFIGURATION
                    =================

   Required Info.plist entries:
   +------------------------------------------+
   | NSCameraUsageDescription                 |
   | "Camera access needed to scan QR codes"  |
   +------------------------------------------+

   Permission flow:
   +------------------+     +------------------+
   | Qt6 QCamera     |---->| iOS AVCapture    |
   | Permission API  |     | Authorization    |
   +------------------+     +------------------+
                                    |
                                    v
                           +------------------+
                           | System Alert     |
                           | "Allow camera?"  |
                           +------------------+

   Safe area handling in QML:
   +------------------------------------------+
   | height: 60 + (iOS ? 44 : 0)  // notch   |
   | bottomMargin: iOS ? 50 : 32  // home bar|
   +------------------------------------------+
```

### Desktop

```
                    DESKTOP BEHAVIOR
                    ================

   +------------------+     +------------------+
   | Camera available |     | Camera unavailable|
   +--------+---------+     +--------+---------+
            |                        |
            v                        v
   +------------------+     +------------------+
   | DapQrScanner-   |     | FileDialog       |
   | Popup.qml       |     | (qrFileDialog)   |
   +------------------+     +------------------+
            |                        |
            v                        v
   +------------------+     +------------------+
   | Camera preview   |     | Select image    |
   | + Gallery button |     | file picker     |
   +------------------+     +------------------+
```

## Конфигурация сборки

### CMake зависимости

```
                    BUILD DEPENDENCIES
                    ==================

+------------------------------------------------------------------+
|                       dap-module-qrscanner                        |
+------------------------------------------------------------------+
                               |
        +----------------------+----------------------+
        |                      |                      |
        v                      v                      v
+--------------+     +--------------+     +--------------------+
| Qt6::Core   |     | Qt6::Qml    |     | Qt6::Multimedia   |
+--------------+     +--------------+     +--------------------+
                               |
                               v
+------------------------------------------------------------------+
|                        dap-qrscanner                              |
+------------------------------------------------------------------+
        |                      |                      |
        v                      v                      v
+--------------+     +--------------+     +--------------+
| Qt6::Core   |     | Qt6::Gui    |     | ZXing::ZXing |
+--------------+     +--------------+     +--------------+

   Compile definitions:
   +------------------------------------------+
   | CAMERA_SCANNER_ENABLED                   |
   |   Enables camera-related code paths      |
   |   (permission handling, QCameraPermission)|
   +------------------------------------------+
   | DAP_QRSCANNER_MULTIMEDIA                 |
   |   Indicates Qt Multimedia is available   |
   +------------------------------------------+
```

## Сигналы и события

```
                    SIGNAL FLOW
                    ===========

+------------------+
| DapBarcodeReader |
+--------+---------+
         |
         | barcodeFound(Barcode)
         | errorOccurred(QString)
         | activeChanged()
         v
+-------------------+
| DapModuleQrScanner|
+---------+---------+
          |
          | barcodeDetected(QString text)
          | permissionResult(bool granted)
          | permissionChanged()
          | scanningChanged()
          | errorOccurred(QString error)
          v
+-------------------+
|   QML Layer       |
+-------------------+
          |
          | Connections { target: qrScannerModule }
          |   onBarcodeDetected: handleQrDetected()
          |   onPermissionResult: update UI
          v
+-------------------+
| Parent Component  |
| (WalletConnect)   |
+-------------------+
          |
          | qrCodeScanned(uri)
          v
+-------------------+
| Business Logic    |
| (web3Module.pair) |
+-------------------+
```

## Обработка видеоформатов

```
                    VIDEO FORMAT CONVERSION
                    =======================

+------------------------------------------------------------------+
|                  FrameConverter::convert()                        |
+------------------------------------------------------------------+

   YUV Planar Formats (extract Y plane = grayscale):
   +------------------+------------------+------------------+
   | YUV420P         | NV12             | NV21             |
   | YUV422P         | YV12             | IMC1/2/3/4       |
   +------------------+------------------+------------------+
                               |
                               v
                    ZXing::ImageFormat::Lum

   RGB Formats (direct mapping):
   +------------------+------------------+------------------+
   | ARGB8888        |  BGRA8888        | RGBA8888         |
   |   -> BGRA (LE)  |    -> RGBA (LE)  |   -> RGBA        |
   |   -> ARGB (BE)  |    -> ABGR (BE)  |                  |
   +------------------+------------------+------------------+

   Packed YUV Formats (stride extraction):
   +------------------+------------------+
   | YUYV            | UYVY             |
   |   pixelStride=2 |   pixelStride=2  |
   |   pixelOffset=0 |   pixelOffset=1  |
   +------------------+------------------+

   GPU Textures (not supported for CPU processing):
   +------------------+------------------+
   | SamplerExternal | SamplerRect      |
   | OES (Android)   |                  |
   +------------------+------------------+
            |
            X Cannot process on CPU!
            |
            v
   Use grabToImage() in QML as workaround
```

## Оптимизации производительности

```
                    PERFORMANCE OPTIMIZATIONS
                    =========================

1. Single-threaded processing:
   +------------------------------------------+
   | QThreadPool with maxThreadCount = 1      |
   | Prevents race conditions on frame data   |
   +------------------------------------------+

2. Frame skipping when busy:
   +------------------------------------------+
   | if (activeThreadCount >= maxThreadCount) |
   |     return; // Skip frame                |
   +------------------------------------------+

3. Cooldown after detection:
   +------------------------------------------+
   | Default: 1500ms                          |
   | Prevents duplicate detections            |
   +------------------------------------------+

4. Real-time vs File options:
   +------------------------------------------+
   | Real-time:           | File decoding:    |
   | tryHarder = false    | tryHarder = true  |
   | tryRotate = false    | tryRotate = true  |
   | Faster, less CPU     | Thorough analysis |
   +------------------------------------------+

5. Early termination:
   +------------------------------------------+
   | setMaxNumberOfSymbols(1)                 |
   | Stop after first detection               |
   +------------------------------------------+
```

## Использование

### QML - Сканирование с камеры

```qml
import QtMultimedia
import DapQrScanner 1.0

Camera { id: camera; active: true }
CaptureSession { camera: camera; videoOutput: videoOutput }
VideoOutput { id: videoOutput }

DapBarcodeReader {
    videoSink: videoOutput.videoSink
    formats: DapQrScanner.QRCode
    cooldownMs: 2000
    
    onBarcodeFound: (barcode) => {
        console.log("Detected:", barcode.text)
    }
}
```

### QML - Сканирование из файла

```qml
FileDialog {
    onAccepted: {
        var result = qrScannerModule.decodeFromFile(selectedFile)
        if (result.startsWith("wc:")) {
            // WalletConnect URI
        }
    }
}
```

### C++ - Прямое использование

```cpp
#include <DapBarcodeReader.h>
#include <DapFrameConverter.h>

QImage image("/path/to/qr.png");
ZXing::ReaderOptions options;
options.setFormats(ZXing::BarcodeFormat::QRCode);

auto barcodes = DapQrScanner::FrameConverter::readBarcodes(image, options);
if (!barcodes.empty()) {
    QString text = QString::fromStdString(barcodes[0].text());
}
```

---

*Документация создана: Декабрь 2025*
*Версия модуля: 1.0*

