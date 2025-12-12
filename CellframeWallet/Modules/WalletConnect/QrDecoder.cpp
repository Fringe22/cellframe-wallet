/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

// This file is isolated to avoid conflicts between ZXing and json-c headers

#include "QrDecoder.h"
#include <QImage>
#include <QFile>
#include <QUrl>
#include <QDebug>

// ZXing headers
#include <ReadBarcode.h>

QString decodeQRFromImageFile(const QString& imagePath) {
    qInfo() << "[QrDecoder] Decoding QR from image:" << imagePath;
    
    // Convert file:// URL to local path
    QString localPath = imagePath;
    if (imagePath.startsWith("file://")) {
        QUrl url(imagePath);
        localPath = url.toLocalFile();
    }
    
    // Check file exists
    if (!QFile::exists(localPath)) {
        qWarning() << "[QrDecoder] Image file not found:" << localPath;
        return QString();
    }
    
    // Load image
    QImage image(localPath);
    if (image.isNull()) {
        qWarning() << "[QrDecoder] Failed to load image:" << localPath;
        return QString();
    }
    
    qInfo() << "[QrDecoder] Image loaded:" << image.width() << "x" << image.height();
    
    // Convert to format suitable for ZXing (grayscale or RGBX)
    QImage convertedImage = image.convertToFormat(QImage::Format_Grayscale8);
    if (convertedImage.isNull()) {
        // Fallback to RGBA
        convertedImage = image.convertToFormat(QImage::Format_RGBA8888);
    }
    
    try {
        // Create ZXing image view
        ZXing::ImageView imageView(
            convertedImage.bits(),
            convertedImage.width(),
            convertedImage.height(),
            convertedImage.format() == QImage::Format_Grayscale8 
                ? ZXing::ImageFormat::Lum 
                : ZXing::ImageFormat::RGBX
        );
        
        // Configure reader options for QR codes
        ZXing::ReaderOptions options;
        options.setFormats(ZXing::BarcodeFormat::QRCode);
        options.setTryHarder(true);
        options.setTryRotate(true);
        
        // Read barcodes
        auto barcodes = ZXing::ReadBarcodes(imageView, options);
        
        if (!barcodes.empty()) {
            QString result = QString::fromStdString(barcodes[0].text());
            qInfo() << "[QrDecoder] QR decoded successfully:" << result.left(50) << "...";
            return result;
        } else {
            qWarning() << "[QrDecoder] No QR code found in image";
            return QString();
        }
    } catch (const std::exception& e) {
        qWarning() << "[QrDecoder] ZXing error:" << e.what();
        return QString();
    }
}
