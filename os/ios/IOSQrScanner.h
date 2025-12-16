/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * iOS Vision Framework based QR Scanner for high-performance QR code detection
 */

#ifndef IOSQRSCANNER_H
#define IOSQRSCANNER_H

#ifdef Q_OS_IOS

#include <functional>
#include <string>

// Callback function types
typedef void (*QrDetectedCallback)(const char* result, void* userData);
typedef void (*QrErrorCallback)(const char* error, void* userData);

// C functions called from Qt C++ code
extern "C" {
    /**
     * @brief Initialize the iOS QR scanner
     * @param onDetected Callback when QR code is detected
     * @param onError Callback when error occurs
     * @param userData User data passed to callbacks (typically 'this' pointer)
     */
    void initIOSQrScanner(QrDetectedCallback onDetected, QrErrorCallback onError, void* userData);
    
    /**
     * @brief Start QR code scanning
     * @return true if scanning started successfully
     */
    bool startIOSQrScanning();
    
    /**
     * @brief Stop QR code scanning
     */
    void stopIOSQrScanning();
    
    /**
     * @brief Process a single frame for QR detection
     * This is used when QML passes frames via grabToImage
     * @param imageData Raw image data (RGBA or grayscale)
     * @param width Image width
     * @param height Image height
     * @param bytesPerRow Bytes per row (stride)
     * @param isGrayscale true if grayscale, false if RGBA
     */
    void processIOSQrFrame(const unsigned char* imageData, int width, int height, 
                           int bytesPerRow, bool isGrayscale);
    
    /**
     * @brief Release iOS QR scanner resources
     */
    void releaseIOSQrScanner();
    
    /**
     * @brief Check if scanner is currently scanning
     */
    bool isIOSQrScannerScanning();
    
    /**
     * @brief Decode QR from image file (for gallery selection)
     * @param imagePath Path to image file
     * @return Decoded QR content or empty string
     */
    const char* decodeIOSQrFromImage(const char* imagePath);
}

#endif // Q_OS_IOS

#endif // IOSQRSCANNER_H

