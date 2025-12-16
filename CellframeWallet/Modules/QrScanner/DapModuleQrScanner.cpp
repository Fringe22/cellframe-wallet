/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapModuleQrScanner.h"
#include "../DapModulesController.h"

#include <QDebug>
#include <QGuiApplication>

#ifdef CAMERA_SCANNER_ENABLED
#include <QPermissions>
#endif

static const char* LOG_TAG = "[QrScanner]";

namespace QrScanner {

DapModuleQrScanner::DapModuleQrScanner(DapModulesController* parent)
    : DapAbstractModule(parent)
{
    qInfo() << LOG_TAG << "Module created";
    
#ifdef CAMERA_SCANNER_ENABLED
    // Create barcode reader
    m_barcodeReader = new DapQrScanner::DapBarcodeReader(this);
    
    // Connect signals
    connect(m_barcodeReader, &DapQrScanner::DapBarcodeReader::barcodeFound,
            this, [this](const DapQrScanner::Barcode& barcode) {
        qInfo() << LOG_TAG << "Barcode detected:" << barcode.text().left(50);
        emit barcodeDetected(barcode.text());
    });
    
    connect(m_barcodeReader, &DapQrScanner::DapBarcodeReader::errorOccurred,
            this, &DapModuleQrScanner::errorOccurred);
    
    connect(m_barcodeReader, &DapQrScanner::DapBarcodeReader::activeChanged,
            this, &DapModuleQrScanner::scanningChanged);
    
    qInfo() << LOG_TAG << "Camera scanner enabled, DapBarcodeReader created";
#else
    qInfo() << LOG_TAG << "Camera scanner disabled (CAMERA_SCANNER_ENABLED not defined)";
#endif
}

DapModuleQrScanner::~DapModuleQrScanner()
{
    qInfo() << LOG_TAG << "Module destroyed";
}

bool DapModuleQrScanner::isCameraAvailable() const
{
#ifdef CAMERA_SCANNER_ENABLED
    return true;
#else
    return false;
#endif
}

bool DapModuleQrScanner::hasPermission() const
{
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission perm;
    auto status = qApp->checkPermission(perm);
    
    qInfo() << LOG_TAG << "Permission check - status:" << static_cast<int>(status)
            << "(0=Undetermined, 1=Granted, 2=Denied)";
    
    return (status == Qt::PermissionStatus::Granted);
#else
    return false;
#endif
}

bool DapModuleQrScanner::isScanning() const
{
#ifdef CAMERA_SCANNER_ENABLED
    if (m_barcodeReader) {
        return m_barcodeReader->isActive();
    }
#endif
    return false;
}

void DapModuleQrScanner::requestPermission()
{
    qInfo() << LOG_TAG << "Requesting camera permission...";
    
#ifdef CAMERA_SCANNER_ENABLED
    QCameraPermission perm;
    qApp->requestPermission(perm, this, [this](const QPermission& p) {
        bool granted = (p.status() == Qt::PermissionStatus::Granted);
        qInfo() << LOG_TAG << "Permission result:" << granted;
        
        emit permissionChanged();
        emit permissionResult(granted);
    });
#else
    qWarning() << LOG_TAG << "Camera not available on this platform";
    emit permissionResult(false);
#endif
}

QString DapModuleQrScanner::decodeFromFile(const QString& imagePath)
{
#ifdef CAMERA_SCANNER_ENABLED
    if (!m_barcodeReader) {
        qWarning() << LOG_TAG << "BarcodeReader not initialized";
        return QString();
    }
    
    DapQrScanner::Barcode barcode = m_barcodeReader->decodeFromFile(imagePath);
    if (barcode.isValid()) {
        qInfo() << LOG_TAG << "Decoded from file:" << barcode.text().left(50);
        return barcode.text();
    }
    qInfo() << LOG_TAG << "No barcode found in file:" << imagePath;
#else
    Q_UNUSED(imagePath)
    qWarning() << LOG_TAG << "Camera scanner not available";
#endif
    
    return QString();
}

QString DapModuleQrScanner::decodeFromImage(const QString& imagePath)
{
    return decodeFromFile(imagePath);
}

QObject* DapModuleQrScanner::barcodeReader() const
{
#ifdef CAMERA_SCANNER_ENABLED
    return m_barcodeReader;
#else
    return nullptr;
#endif
}

} // namespace QrScanner

