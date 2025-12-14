/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "QrCameraScanner.h"
#include "QrDecoder.h"

#include <QDebug>
#include <QUrl>
#include <QFile>
#include <QGuiApplication>

#ifdef Q_OS_ANDROID
#include <QCoreApplication>
#include <QJniObject>
#include <QJniEnvironment>
#include <QtCore/private/qandroidextras_p.h>
#endif

#ifdef Q_OS_IOS
#include <AVFoundation/AVFoundation.h>
#endif

// ZXing headers (isolated to avoid conflicts)
#include <ReadBarcode.h>

#define LOG_TAG "[QrCameraScanner]"

QrCameraScanner::QrCameraScanner(QObject* parent)
    : QObject(parent)
{
    qInfo() << LOG_TAG << "QrCameraScanner created";
    
    // Setup process timer for throttling frame processing
    m_processTimer = new QTimer(this);
    m_processTimer->setInterval(PROCESS_INTERVAL_MS);
    m_processTimer->setSingleShot(true);
    
    // Setup cooldown timer
    m_cooldownTimer = new QTimer(this);
    m_cooldownTimer->setInterval(COOLDOWN_MS);
    m_cooldownTimer->setSingleShot(true);
    connect(m_cooldownTimer, &QTimer::timeout, this, [this]() {
        m_detectionCooldown = false;
        qInfo() << LOG_TAG << "Detection cooldown ended";
    });
    
    // Check permission on startup
    checkPermission();
}

QrCameraScanner::~QrCameraScanner()
{
    stopScanning();
    qInfo() << LOG_TAG << "QrCameraScanner destroyed";
}

void QrCameraScanner::setVideoSink(QVideoSink* sink)
{
    if (m_videoSink == sink)
        return;
    
    // Disconnect from old sink
    if (m_videoSink) {
        disconnect(m_videoSink, &QVideoSink::videoFrameChanged, 
                   this, &QrCameraScanner::processVideoFrame);
    }
    
    m_videoSink = sink;
    
    // Connect to new sink
    if (m_videoSink && m_scanning) {
        connect(m_videoSink, &QVideoSink::videoFrameChanged,
                this, &QrCameraScanner::processVideoFrame);
    }
    
    emit videoSinkChanged();
    qInfo() << LOG_TAG << "Video sink changed:" << (sink ? "set" : "null");
}

void QrCameraScanner::setTorchEnabled(bool enabled)
{
    if (m_torchEnabled == enabled)
        return;
    
    m_torchEnabled = enabled;
    emit torchEnabledChanged();
    
    // Note: Torch control is handled in QML via Camera.torchMode
    qInfo() << LOG_TAG << "Torch enabled:" << enabled;
}

void QrCameraScanner::checkPermission()
{
#ifdef Q_OS_ANDROID
    auto result = QtAndroidPrivate::checkPermission("android.permission.CAMERA");
    m_hasPermission = (result.result() == QtAndroidPrivate::Authorized);
    qInfo() << LOG_TAG << "Android camera permission:" << m_hasPermission;
#elif defined(Q_OS_IOS)
    AVAuthorizationStatus status = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
    m_hasPermission = (status == AVAuthorizationStatusAuthorized);
    qInfo() << LOG_TAG << "iOS camera permission:" << m_hasPermission;
#else
    // Desktop - assume permission granted
    m_hasPermission = true;
#endif
    
    emit permissionChanged();
}

void QrCameraScanner::requestPermission()
{
    qInfo() << LOG_TAG << "Requesting camera permission...";
    
#ifdef Q_OS_ANDROID
    requestAndroidPermission();
#elif defined(Q_OS_IOS)
    requestIOSPermission();
#else
    // Desktop - permission always granted
    onPermissionResult(true);
#endif
}

#ifdef Q_OS_ANDROID
void QrCameraScanner::requestAndroidPermission()
{
    auto future = QtAndroidPrivate::requestPermission("android.permission.CAMERA");
    future.then([this](QtAndroidPrivate::PermissionResult result) {
        bool granted = (result == QtAndroidPrivate::Authorized);
        QMetaObject::invokeMethod(this, [this, granted]() {
            onPermissionResult(granted);
        }, Qt::QueuedConnection);
    });
}

void QrCameraScanner::openAndroidImagePicker()
{
    qInfo() << LOG_TAG << "Opening Android image picker...";
    
    QJniObject intent("android/content/Intent", "()V");
    intent.callObjectMethod("setAction", "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString("android.intent.action.PICK").object<jstring>());
    intent.callObjectMethod("setType", "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString("image/*").object<jstring>());
    
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    if (activity.isValid()) {
        // Note: For full implementation, need to handle ActivityResult
        // This is a simplified version - in production use QtAndroidPrivate::registerActivityResultListener
        activity.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", intent.object());
    } else {
        qWarning() << LOG_TAG << "Failed to get Android activity";
        emit errorOccurred(tr("Failed to open image picker"));
    }
}
#endif

#ifdef Q_OS_IOS
void QrCameraScanner::requestIOSPermission()
{
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
        QMetaObject::invokeMethod(this, [this, granted]() {
            onPermissionResult(granted);
        }, Qt::QueuedConnection);
    }];
}

void QrCameraScanner::openIOSImagePicker()
{
    qInfo() << LOG_TAG << "Opening iOS image picker...";
    // iOS image picker is handled via QML FileDialog or native UIImagePickerController
    // For now, emit signal to let QML handle it
    emit errorOccurred(tr("Use gallery button to select image"));
}
#endif

void QrCameraScanner::onPermissionResult(bool granted)
{
    qInfo() << LOG_TAG << "Permission result:" << granted;
    m_hasPermission = granted;
    emit permissionChanged();
    emit permissionRequestCompleted(granted);
    
    if (!granted) {
        emit errorOccurred(tr("Camera permission denied"));
    }
}

void QrCameraScanner::startScanning()
{
    if (m_scanning)
        return;
    
    if (!m_hasPermission) {
        qWarning() << LOG_TAG << "Cannot start scanning - no permission";
        emit errorOccurred(tr("Camera permission required"));
        return;
    }
    
    qInfo() << LOG_TAG << "Starting QR scanning...";
    m_scanning = true;
    m_lastResult.clear();
    m_detectionCooldown = false;
    
    // Connect to video sink
    if (m_videoSink) {
        connect(m_videoSink, &QVideoSink::videoFrameChanged,
                this, &QrCameraScanner::processVideoFrame);
    }
    
    emit scanningChanged();
}

void QrCameraScanner::stopScanning()
{
    if (!m_scanning)
        return;
    
    qInfo() << LOG_TAG << "Stopping QR scanning...";
    m_scanning = false;
    
    // Disconnect from video sink
    if (m_videoSink) {
        disconnect(m_videoSink, &QVideoSink::videoFrameChanged,
                   this, &QrCameraScanner::processVideoFrame);
    }
    
    m_processTimer->stop();
    m_cooldownTimer->stop();
    m_detectionCooldown = false;
    
    emit scanningChanged();
}

void QrCameraScanner::processVideoFrame(const QVideoFrame& frame)
{
    // Skip if not scanning or in cooldown
    if (!m_scanning || m_detectionCooldown)
        return;
    
    // Throttle processing
    if (m_processingFrame || m_processTimer->isActive())
        return;
    
    // Lock for thread safety
    QMutexLocker locker(&m_processMutex);
    m_processingFrame = true;
    
    // Convert frame to image
    QImage image = videoFrameToImage(frame);
    if (image.isNull()) {
        m_processingFrame = false;
        return;
    }
    
    // Detect QR code
    QString result = detectQrCode(image);
    
    if (!result.isEmpty()) {
        qInfo() << LOG_TAG << "QR code detected:" << result.left(50) << "...";
        m_lastResult = result;
        m_detectionCooldown = true;
        m_cooldownTimer->start();
        
        emit qrCodeDetected(result);
    }
    
    m_processingFrame = false;
    m_processTimer->start();
}

QImage QrCameraScanner::videoFrameToImage(const QVideoFrame& frame)
{
    if (!frame.isValid())
        return QImage();
    
    // Map frame for reading
    QVideoFrame mappedFrame = frame;
    if (!mappedFrame.map(QVideoFrame::ReadOnly))
        return QImage();
    
    // Convert to QImage
    QImage image = mappedFrame.toImage();
    mappedFrame.unmap();
    
    if (image.isNull())
        return QImage();
    
    // Convert to grayscale for better QR detection
    return image.convertToFormat(QImage::Format_Grayscale8);
}

QString QrCameraScanner::detectQrCode(const QImage& image)
{
    if (image.isNull())
        return QString();
    
    try {
        // Create ZXing image view
        ZXing::ImageView imageView(
            image.bits(),
            image.width(),
            image.height(),
            ZXing::ImageFormat::Lum
        );
        
        // Configure reader options
        ZXing::ReaderOptions options;
        options.setFormats(ZXing::BarcodeFormat::QRCode);
        options.setTryHarder(false);  // Speed over accuracy for real-time
        options.setTryRotate(false);
        
        // Read barcodes
        auto barcodes = ZXing::ReadBarcodes(imageView, options);
        
        if (!barcodes.empty()) {
            return QString::fromStdString(barcodes[0].text());
        }
    } catch (const std::exception& e) {
        qWarning() << LOG_TAG << "ZXing error:" << e.what();
    }
    
    return QString();
}

QString QrCameraScanner::decodeFromImage(const QString& imagePath)
{
    qInfo() << LOG_TAG << "Decoding QR from image:" << imagePath;
    
    // Use existing QrDecoder
    QString result = decodeQRFromImageFile(imagePath);
    
    if (!result.isEmpty()) {
        m_lastResult = result;
        emit qrCodeDetected(result);
    }
    
    return result;
}

void QrCameraScanner::openImagePicker()
{
    qInfo() << LOG_TAG << "Opening image picker...";
    
#ifdef Q_OS_ANDROID
    openAndroidImagePicker();
#elif defined(Q_OS_IOS)
    openIOSImagePicker();
#else
    // Desktop - let QML handle via FileDialog
    emit errorOccurred(tr("Use file dialog to select image"));
#endif
}

