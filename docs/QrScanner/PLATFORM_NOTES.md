# QrScanner - Платформенные особенности

## Android

### GPU Textures Problem

На Android камера часто использует GPU-текстуры (`Format_SamplerExternalOES`), которые невозможно читать напрямую на CPU.

```
+-------------------+
| Camera Output     |
| (OpenGL texture)  |
+--------+----------+
         |
         v
+-------------------+
| SamplerExternal-  |
| OES Format        |
+--------+----------+
         |
         X  frame.bits(0) returns nullptr!
         |
         v
+-------------------+
| Solution:         |
| grabToImage()     |
+--------+----------+
         |
         v
+-------------------+
| CPU-accessible    |
| QImage            |
+-------------------+
```

### Решение

В QML используется `VideoOutput.grabToImage()` вместо прямого доступа к кадрам:

```qml
Timer {
    id: frameGrabTimer
    interval: 200  // 5 fps
    repeat: true
    onTriggered: {
        videoOutput.grabToImage(function(result) {
            if (result && result.image) {
                var barcode = reader.decodeFromVariant(result.image);
            }
        });
    }
}
```

### Особенности разрешений

```
+-------------------------------------------+
| Android Permission Flow                    |
+-------------------------------------------+

  1. Qt6 QCameraPermission
           |
           v
  2. Android PermissionController
           |
           v
  3. System Dialog "Allow camera?"
           |
    +------+------+
    |             |
    v             v
  Granted      Denied
    |             |
    v             v
  Start      Show "Open Settings"
  Camera     or Gallery fallback
```

### AndroidManifest.xml

```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-feature android:name="android.hardware.camera" android:required="false"/>
```

---

## iOS

### Info.plist Requirements

```xml
<key>NSCameraUsageDescription</key>
<string>Camera is used to scan QR codes for WalletConnect and other dApps</string>
```

### Safe Area Handling

```qml
// Top bar with notch compensation
Rectangle {
    height: 60 * scaleFactor + (Qt.platform.os === "ios" ? 44 : 0)
    
    RowLayout {
        anchors.topMargin: Qt.platform.os === "ios" ? 44 : 0
        // ...
    }
}

// Bottom bar with home indicator
Rectangle {
    height: 150 * scaleFactor + (Qt.platform.os === "ios" ? 34 : 0)
    
    ColumnLayout {
        anchors.bottomMargin: Qt.platform.os === "ios" ? 50 : 32 * scaleFactor
    }
}
```

### Открытие настроек

```qml
MouseArea {
    onClicked: {
        if (Qt.platform.os === "ios") {
            Qt.openUrlExternally("app-settings:")
        }
    }
}
```

---

## Desktop (macOS, Windows, Linux)

### Поведение без камеры

```
+-------------------------------------------+
| Desktop Fallback Flow                      |
+-------------------------------------------+

  hasCamera = qrScannerModule.cameraAvailable
           |
    +------+------+
    |             |
    v             v
  true          false
    |             |
    v             v
  Open QR      Open File
  Scanner      Dialog
  Popup        directly
```

### Fallback на File Dialog

```qml
Button {
    onClicked: {
        var hasCamera = qrScannerModule.cameraAvailable
        if (hasCamera) {
            qrScannerPopup.open()
        } else {
            qrFileDialog.open()  // FileDialog fallback
        }
    }
}
```

---

## Сравнение платформ

```
+-------------+------------------+------------------+------------------+
| Feature     | Android          | iOS              | Desktop          |
+-------------+------------------+------------------+------------------+
| Camera      | Yes (GPU tex)    | Yes              | Optional         |
| Frame       | grabToImage()    | videoSink direct | videoSink direct |
| Access      |                  | (usually works)  |                  |
+-------------+------------------+------------------+------------------+
| Permission  | Runtime request  | Runtime request  | Usually auto     |
| API         | QCameraPermission| QCameraPermission| granted          |
+-------------+------------------+------------------+------------------+
| Settings    | Re-request       | app-settings:    | N/A              |
| Link        | permission       | URL scheme       |                  |
+-------------+------------------+------------------+------------------+
| Safe Area   | None             | Notch (44pt)     | None             |
|             |                  | Home (34pt)      |                  |
+-------------+------------------+------------------+------------------+
| File Decode | Always works     | Always works     | Always works     |
+-------------+------------------+------------------+------------------+
| Video       | NV21, YUV420P,   | NV12, BGRA       | Various          |
| Formats     | GPU textures     |                  |                  |
+-------------+------------------+------------------+------------------+
```

---

## Conditional Compilation

### CAMERA_SCANNER_ENABLED

```cpp
// DapModuleQrScanner.cpp

bool DapModuleQrScanner::isCameraAvailable() const
{
#ifdef CAMERA_SCANNER_ENABLED
    return true;
#else
    return false;
#endif
}

void DapModuleQrScanner::requestPermission()
{
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission perm;
    qApp->requestPermission(perm, this, [this](const QPermission& p) {
        bool granted = (p.status() == Qt::PermissionStatus::Granted);
        emit permissionChanged();
        emit permissionResult(granted);
    });
#else
    emit permissionResult(false);
#endif
}
```

### CMake configuration

```cmake
# QrScanner/CMakeLists.txt
target_compile_definitions(dap-module-qrscanner PUBLIC 
    CAMERA_SCANNER_ENABLED
)

# dap-qrscanner/CMakeLists.txt
find_package(Qt6 COMPONENTS Multimedia)
if(Qt6Multimedia_FOUND)
    target_compile_definitions(dap-qrscanner PUBLIC DAP_QRSCANNER_MULTIMEDIA)
endif()
```

---

## Оптимизации

### Android-specific

1. **Frame rate limiting** - 5 fps достаточно для QR detection
2. **No toImage() fallback** - падает на многих устройствах
3. **GPU texture detection** - пропускаем unsupported форматы

```cpp
// DapFrameConverter.cpp
if (pixelFormat == QVideoFrameFormat::Format_SamplerExternalOES ||
    pixelFormat == QVideoFrameFormat::Format_SamplerRect) {
    // Cannot process GPU textures on CPU - skip
    return {};
}
```

### iOS-specific

1. **Auto-focus on near** - `Camera.FocusModeAutoNear`
2. **Proper safe areas** - учитываем notch и home indicator

### Desktop-specific

1. **Thorough options for file decoding** - нет ограничений по времени
2. **Optional camera** - работает и без камеры

---

## Troubleshooting

### Android: "Cannot map video frame"

**Причина:** GPU texture format  
**Решение:** Используется grabToImage() вместо frame.bits()

### Android: QR не распознается

**Причина:** grabToImage() может давать искаженное изображение  
**Решение:** Не указывать размер в grabToImage(), сохранять aspect ratio

```qml
// WRONG - distorts image
videoOutput.grabToImage(callback, Qt.size(300, 300))

// CORRECT - preserves aspect ratio
videoOutput.grabToImage(callback)
```

### iOS: Permission denied после первого запроса

**Причина:** iOS кэширует решение пользователя  
**Решение:** Направить в Settings app

```qml
Qt.openUrlExternally("app-settings:")
```

### Desktop: Camera not detected

**Причина:** Qt Multimedia не скомпилирован с поддержкой камеры  
**Решение:** Использовать file dialog fallback

---

## Рекомендации по производительности

```
+-------------------------------------------+
| Real-time Scanning                        |
+-------------------------------------------+
| Setting         | Value     | Reason     |
+-----------------+-----------+------------+
| tryHarder       | false     | Speed      |
| tryRotate       | false     | Speed      |
| tryInvert       | true      | Dark QRs   |
| tryDownscale    | true      | HD cameras |
| cooldownMs      | 1500      | No dupes   |
| frameInterval   | 200ms     | 5 fps      |
+-----------------+-----------+------------+

+-------------------------------------------+
| File Decoding                             |
+-------------------------------------------+
| Setting         | Value     | Reason     |
+-----------------+-----------+------------+
| tryHarder       | true      | Accuracy   |
| tryRotate       | true      | Any angle  |
| tryInvert       | true      | Dark QRs   |
| tryDownscale    | true      | Large imgs |
+-----------------+-----------+------------+
```

---

*Документация создана: Декабрь 2025*

