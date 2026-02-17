/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * QR Scanner Module - Cross-platform barcode/QR code scanning
 * 
 * This module provides:
 * - Real-time camera QR scanning via DapBarcodeReader
 * - Image file QR decoding
 * - Camera permission handling
 * - Platform-independent API
 */

#ifndef DAP_MODULE_QRSCANNER_H
#define DAP_MODULE_QRSCANNER_H

#include "../DapAbstractModule.h"
#include <QObject>
#include <QString>

// Always include DapBarcodeReader for file decoding support
#include "DapBarcodeReader.h"

#ifdef CAMERA_SCANNER_ENABLED
#include <QPermissions>
#endif

class DapModulesController;

namespace QrScanner {

/**
 * @brief QR Scanner Module
 * 
 * Provides QR/barcode scanning functionality for the application.
 * Can be used by any other module (Web3, Wallet, etc.) that needs
 * to scan QR codes.
 */
class DapModuleQrScanner : public DapAbstractModule {
    Q_OBJECT
    
    // Properties for QML
    Q_PROPERTY(bool cameraAvailable READ isCameraAvailable CONSTANT)
    Q_PROPERTY(bool hasPermission READ hasPermission NOTIFY permissionChanged)
    Q_PROPERTY(bool scanning READ isScanning NOTIFY scanningChanged)

public:
    explicit DapModuleQrScanner(DapModulesController* parent = nullptr);
    ~DapModuleQrScanner() override;
    
    /**
     * @brief Check if camera scanning is available on this platform
     */
    Q_INVOKABLE bool isCameraAvailable() const;
    
    /**
     * @brief Check if camera permission is granted
     */
    Q_INVOKABLE bool hasPermission() const;
    
    /**
     * @brief Check if currently scanning
     */
    Q_INVOKABLE bool isScanning() const;
    
    /**
     * @brief Request camera permission
     */
    Q_INVOKABLE void requestPermission();
    
    /**
     * @brief Decode QR code from image file
     * @param imagePath Path to image (file:// URL or local path)
     * @return Decoded text or empty string
     */
    Q_INVOKABLE QString decodeFromFile(const QString& imagePath);
    
    /**
     * @brief Decode QR code from image (for real-time use)
     * Same as decodeFromFile but named for clarity
     */
    Q_INVOKABLE QString decodeFromImage(const QString& imagePath);
    
    /**
     * @brief Get the barcode reader instance for QML binding
     * Use with VideoOutput.videoSink for real-time camera scanning
     */
    Q_INVOKABLE QObject* barcodeReader() const;

signals:
    /**
     * @brief Emitted when permission state changes
     */
    void permissionChanged();
    
    /**
     * @brief Emitted when permission request completes
     * @param granted true if permission was granted
     */
    void permissionResult(bool granted);
    
    /**
     * @brief Emitted when a barcode/QR is detected
     * @param text Decoded text content
     */
    void barcodeDetected(const QString& text);
    
    /**
     * @brief Emitted when scanning state changes
     */
    void scanningChanged();
    
    /**
     * @brief Emitted on error
     * @param error Error message
     */
    void errorOccurred(const QString& error);

private:
    // Always available for file decoding
    DapQrScanner::DapBarcodeReader* m_barcodeReader = nullptr;
};

} // namespace QrScanner

#endif // DAP_MODULE_QRSCANNER_H

