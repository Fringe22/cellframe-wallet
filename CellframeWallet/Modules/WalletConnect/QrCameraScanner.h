/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef QR_CAMERA_SCANNER_H
#define QR_CAMERA_SCANNER_H

#include <QObject>
#include <QQmlEngine>
#include <QString>
#include <QImage>
#include <QTimer>
#include <QMutex>

#ifdef CAMERA_SCANNER_ENABLED
#include <QVideoSink>
#include <QVideoFrame>
#endif

#ifdef Q_OS_ANDROID
#include <QJniObject>
#endif

/**
 * @brief QR Code Camera Scanner for mobile platforms
 * 
 * Provides real-time QR code scanning from camera feed.
 * Uses ZXing-cpp for QR code detection.
 * On desktop platforms, camera functionality is disabled.
 */
class QrCameraScanner : public QObject {
    Q_OBJECT
    QML_ELEMENT
    
    Q_PROPERTY(bool scanning READ isScanning NOTIFY scanningChanged)
    Q_PROPERTY(bool hasPermission READ hasPermission NOTIFY permissionChanged)
    Q_PROPERTY(QString lastResult READ lastResult NOTIFY qrCodeDetected)
    Q_PROPERTY(bool cameraEnabled READ isCameraEnabled CONSTANT)
#ifdef CAMERA_SCANNER_ENABLED
    Q_PROPERTY(QVideoSink* videoSink READ videoSink WRITE setVideoSink NOTIFY videoSinkChanged)
    Q_PROPERTY(bool torchEnabled READ isTorchEnabled WRITE setTorchEnabled NOTIFY torchEnabledChanged)
#endif

public:
    explicit QrCameraScanner(QObject* parent = nullptr);
    ~QrCameraScanner() override;
    
    /**
     * @brief Check if currently scanning
     */
    bool isScanning() const { return m_scanning; }
    
    /**
     * @brief Check if camera permission is granted
     */
    bool hasPermission() const { return m_hasPermission; }
    
    /**
     * @brief Get the last detected QR code result
     */
    QString lastResult() const { return m_lastResult; }
    
    /**
     * @brief Check if camera functionality is available on this platform
     */
#ifdef CAMERA_SCANNER_ENABLED
    bool isCameraEnabled() const { return true; }
#else
    bool isCameraEnabled() const { return false; }
#endif

#ifdef CAMERA_SCANNER_ENABLED
    /**
     * @brief Get the video sink for camera preview
     */
    QVideoSink* videoSink() const { return m_videoSink; }
    
    /**
     * @brief Set the video sink for camera preview
     */
    void setVideoSink(QVideoSink* sink);
    
    /**
     * @brief Check if torch/flashlight is enabled
     */
    bool isTorchEnabled() const { return m_torchEnabled; }
    
    /**
     * @brief Enable/disable torch/flashlight
     */
    void setTorchEnabled(bool enabled);
#endif

public slots:
    /**
     * @brief Request camera permission (runtime)
     */
    Q_INVOKABLE void requestPermission();
    
    /**
     * @brief Start scanning for QR codes
     */
    Q_INVOKABLE void startScanning();
    
    /**
     * @brief Stop scanning
     */
    Q_INVOKABLE void stopScanning();
    
    /**
     * @brief Decode QR code from image file (gallery)
     * @param imagePath Path to image file (file:// URL or local path)
     * @return Decoded QR content or empty string on failure
     */
    Q_INVOKABLE QString decodeFromImage(const QString& imagePath);
    
    /**
     * @brief Open native image picker for gallery selection
     */
    Q_INVOKABLE void openImagePicker();

signals:
    /**
     * @brief Emitted when scanning state changes
     */
    void scanningChanged();
    
    /**
     * @brief Emitted when permission state changes
     */
    void permissionChanged();
    
    /**
     * @brief Emitted when a QR code is detected
     * @param result The decoded QR code content
     */
    void qrCodeDetected(const QString& result);
    
#ifdef CAMERA_SCANNER_ENABLED
    /**
     * @brief Emitted when video sink changes
     */
    void videoSinkChanged();
    
    /**
     * @brief Emitted when torch state changes
     */
    void torchEnabledChanged();
#endif
    
    /**
     * @brief Emitted when an error occurs
     * @param error Error message
     */
    void errorOccurred(const QString& error);
    
    /**
     * @brief Emitted when image is selected from gallery
     * @param imagePath Path to the selected image
     */
    void imageSelected(const QString& imagePath);
    
    /**
     * @brief Emitted when permission request completes
     * @param granted Whether permission was granted
     */
    void permissionRequestCompleted(bool granted);

private slots:
#ifdef CAMERA_SCANNER_ENABLED
    void processVideoFrame(const QVideoFrame& frame);
#endif
    void onPermissionResult(bool granted);

private:
#ifdef CAMERA_SCANNER_ENABLED
    /**
     * @brief Convert QVideoFrame to QImage for processing
     */
    QImage videoFrameToImage(const QVideoFrame& frame);
    
    /**
     * @brief Process image and detect QR code using ZXing
     */
    QString detectQrCode(const QImage& image);
#endif
    
    /**
     * @brief Check camera permission on current platform
     */
    void checkPermission();
    
#ifdef Q_OS_ANDROID
    /**
     * @brief Request Android runtime permission
     */
    void requestAndroidPermission();
    
    /**
     * @brief Open Android image picker
     */
    void openAndroidImagePicker();
#endif

#ifdef Q_OS_IOS
    /**
     * @brief Request iOS camera permission
     */
    void requestIOSPermission();
    
    /**
     * @brief Open iOS image picker
     */
    void openIOSImagePicker();
#endif
    
#ifdef CAMERA_SCANNER_ENABLED
    QVideoSink* m_videoSink = nullptr;
    bool m_torchEnabled = false;
    
    // Throttle frame processing
    QTimer* m_processTimer = nullptr;
    bool m_processingFrame = false;
    QMutex m_processMutex;
    
    // Cooldown after successful detection
    bool m_detectionCooldown = false;
    QTimer* m_cooldownTimer = nullptr;
    
    static constexpr int PROCESS_INTERVAL_MS = 100;  // Process every 100ms
    static constexpr int COOLDOWN_MS = 2000;         // 2 second cooldown after detection
#endif
    
    bool m_scanning = false;
    bool m_hasPermission = false;
    QString m_lastResult;
};

#endif // QR_CAMERA_SCANNER_H

