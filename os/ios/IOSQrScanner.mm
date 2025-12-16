/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * iOS Vision Framework based QR Scanner implementation
 * Uses Apple Vision framework for high-performance QR code detection
 */

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <Vision/Vision.h>
#import <CoreImage/CoreImage.h>

#include "IOSQrScanner.h"
#include <QtCore/QDebug>

#define LOG_TAG "[IOSQrScanner]"

// ==================== State Management ====================

// Callbacks
static QrDetectedCallback g_onDetected = nullptr;
static QrErrorCallback g_onError = nullptr;
static void* g_userData = nullptr;

// Scanning state
static BOOL g_isScanning = NO;
static BOOL g_isProcessing = NO;
static NSTimeInterval g_lastDetectionTime = 0;
static const NSTimeInterval DETECTION_COOLDOWN = 1.5; // 1.5 seconds cooldown

// Vision request
static VNDetectBarcodesRequest* g_barcodeRequest = nil;

// Result buffer for decodeFromImage
static char g_resultBuffer[4096];

// ==================== Helper Functions ====================

/**
 * Notify C++ about detected QR code
 */
static void notifyQrDetected(NSString* result) {
    if (g_onDetected && result && [result length] > 0) {
        const char* cStr = [result UTF8String];
        if (cStr) {
            g_onDetected(cStr, g_userData);
        }
    }
}

/**
 * Notify C++ about error
 */
static void notifyError(NSString* error) {
    if (g_onError && error) {
        const char* cStr = [error UTF8String];
        if (cStr) {
            g_onError(cStr, g_userData);
        }
    }
}

/**
 * Process Vision request results
 */
static void processVisionResults(VNRequest* request, NSError* error) {
    if (error) {
        NSLog(@"%s Vision error: %@", LOG_TAG, error.localizedDescription);
        g_isProcessing = NO;
        return;
    }
    
    NSArray* results = request.results;
    if (!results || [results count] == 0) {
        g_isProcessing = NO;
        return;
    }
    
    // Check cooldown
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - g_lastDetectionTime < DETECTION_COOLDOWN) {
        g_isProcessing = NO;
        return;
    }
    
    // Find first QR code
    for (VNBarcodeObservation* observation in results) {
        if ([observation isKindOfClass:[VNBarcodeObservation class]]) {
            // Check if it's a QR code
            if (observation.symbology == VNBarcodeSymbologyQR) {
                NSString* payload = observation.payloadStringValue;
                if (payload && [payload length] > 0) {
                    g_lastDetectionTime = now;
                    NSLog(@"%s QR detected: %@", LOG_TAG, 
                          [payload substringToIndex:MIN(50, [payload length])]);
                    notifyQrDetected(payload);
                    break;
                }
            }
        }
    }
    
    g_isProcessing = NO;
}

// ==================== Public API Implementation ====================

extern "C" void initIOSQrScanner(QrDetectedCallback onDetected, QrErrorCallback onError, void* userData) {
    NSLog(@"%s Initializing iOS QR Scanner", LOG_TAG);
    
    g_onDetected = onDetected;
    g_onError = onError;
    g_userData = userData;
    
    // Create Vision barcode request
    if (g_barcodeRequest == nil) {
        g_barcodeRequest = [[VNDetectBarcodesRequest alloc] initWithCompletionHandler:^(VNRequest* request, NSError* error) {
            processVisionResults(request, error);
        }];
        
        // Configure for QR codes only for better performance
        if (@available(iOS 15.0, *)) {
            g_barcodeRequest.symbologies = @[VNBarcodeSymbologyQR];
        } else {
            // For older iOS, we'll filter results in the handler
        }
    }
    
    NSLog(@"%s iOS QR Scanner initialized successfully", LOG_TAG);
}

extern "C" bool startIOSQrScanning() {
    NSLog(@"%s Starting QR scanning", LOG_TAG);
    
    if (g_isScanning) {
        NSLog(@"%s Already scanning", LOG_TAG);
        return true;
    }
    
    g_isScanning = YES;
    g_lastDetectionTime = 0;
    
    NSLog(@"%s QR scanning started", LOG_TAG);
    return true;
}

extern "C" void stopIOSQrScanning() {
    NSLog(@"%s Stopping QR scanning", LOG_TAG);
    g_isScanning = NO;
}

extern "C" void processIOSQrFrame(const unsigned char* imageData, int width, int height, 
                                   int bytesPerRow, bool isGrayscale) {
    if (!g_isScanning || g_isProcessing) {
        return;
    }
    
    // Check cooldown early
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - g_lastDetectionTime < DETECTION_COOLDOWN) {
        return;
    }
    
    g_isProcessing = YES;
    
    @autoreleasepool {
        @try {
            CGColorSpaceRef colorSpace;
            CGBitmapInfo bitmapInfo;
            size_t bitsPerComponent = 8;
            
            if (isGrayscale) {
                colorSpace = CGColorSpaceCreateDeviceGray();
                bitmapInfo = kCGImageAlphaNone;
            } else {
                // Assume RGBA
                colorSpace = CGColorSpaceCreateDeviceRGB();
                bitmapInfo = kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big;
            }
            
            // Create CGImage from raw data
            CGDataProviderRef provider = CGDataProviderCreateWithData(
                NULL, 
                imageData, 
                bytesPerRow * height, 
                NULL
            );
            
            size_t bitsPerPixel = isGrayscale ? 8 : 32;
            
            CGImageRef cgImage = CGImageCreate(
                width,
                height,
                bitsPerComponent,
                bitsPerPixel,
                bytesPerRow,
                colorSpace,
                bitmapInfo,
                provider,
                NULL,
                false,
                kCGRenderingIntentDefault
            );
            
            CGDataProviderRelease(provider);
            CGColorSpaceRelease(colorSpace);
            
            if (cgImage == NULL) {
                NSLog(@"%s Failed to create CGImage", LOG_TAG);
                g_isProcessing = NO;
                return;
            }
            
            // Create Vision request handler
            VNImageRequestHandler* handler = [[VNImageRequestHandler alloc] 
                initWithCGImage:cgImage 
                options:@{}];
            
            CGImageRelease(cgImage);
            
            // Perform request
            NSError* error = nil;
            BOOL success = [handler performRequests:@[g_barcodeRequest] error:&error];
            
            if (!success && error) {
                NSLog(@"%s Vision request failed: %@", LOG_TAG, error.localizedDescription);
                g_isProcessing = NO;
            }
            // Note: g_isProcessing is set to NO in processVisionResults callback
            
        } @catch (NSException* exception) {
            NSLog(@"%s Exception in processIOSQrFrame: %@", LOG_TAG, exception.reason);
            g_isProcessing = NO;
        }
    }
}

extern "C" void releaseIOSQrScanner() {
    NSLog(@"%s Releasing iOS QR Scanner", LOG_TAG);
    
    stopIOSQrScanning();
    
    g_barcodeRequest = nil;
    g_onDetected = nullptr;
    g_onError = nullptr;
    g_userData = nullptr;
    
    NSLog(@"%s iOS QR Scanner released", LOG_TAG);
}

extern "C" bool isIOSQrScannerScanning() {
    return g_isScanning;
}

extern "C" const char* decodeIOSQrFromImage(const char* imagePath) {
    g_resultBuffer[0] = '\0';
    
    if (!imagePath) {
        return g_resultBuffer;
    }
    
    NSLog(@"%s Decoding QR from image: %s", LOG_TAG, imagePath);
    
    @autoreleasepool {
        @try {
            NSString* path = [NSString stringWithUTF8String:imagePath];
            
            // Handle file:// URLs
            if ([path hasPrefix:@"file://"]) {
                NSURL* url = [NSURL URLWithString:path];
                path = [url path];
            }
            
            // Load image
            UIImage* image = [UIImage imageWithContentsOfFile:path];
            if (!image) {
                NSLog(@"%s Failed to load image from: %@", LOG_TAG, path);
                return g_resultBuffer;
            }
            
            CGImageRef cgImage = [image CGImage];
            if (!cgImage) {
                NSLog(@"%s Failed to get CGImage", LOG_TAG);
                return g_resultBuffer;
            }
            
            // Create synchronous barcode detection request
            __block NSString* detectedPayload = nil;
            
            VNDetectBarcodesRequest* request = [[VNDetectBarcodesRequest alloc] 
                initWithCompletionHandler:^(VNRequest* req, NSError* error) {
                    if (error) {
                        NSLog(@"%s Vision error: %@", LOG_TAG, error.localizedDescription);
                        return;
                    }
                    
                    for (VNBarcodeObservation* observation in req.results) {
                        if ([observation isKindOfClass:[VNBarcodeObservation class]]) {
                            if (observation.symbology == VNBarcodeSymbologyQR) {
                                detectedPayload = observation.payloadStringValue;
                                break;
                            }
                        }
                    }
                }];
            
            // Configure for QR codes
            if (@available(iOS 15.0, *)) {
                request.symbologies = @[VNBarcodeSymbologyQR];
            }
            
            // Perform request synchronously
            VNImageRequestHandler* handler = [[VNImageRequestHandler alloc] 
                initWithCGImage:cgImage 
                options:@{}];
            
            NSError* error = nil;
            [handler performRequests:@[request] error:&error];
            
            if (error) {
                NSLog(@"%s Vision request error: %@", LOG_TAG, error.localizedDescription);
                return g_resultBuffer;
            }
            
            // Copy result to buffer
            if (detectedPayload && [detectedPayload length] > 0) {
                const char* cStr = [detectedPayload UTF8String];
                if (cStr) {
                    strncpy(g_resultBuffer, cStr, sizeof(g_resultBuffer) - 1);
                    g_resultBuffer[sizeof(g_resultBuffer) - 1] = '\0';
                    NSLog(@"%s QR decoded: %@", LOG_TAG, 
                          [detectedPayload substringToIndex:MIN(50, [detectedPayload length])]);
                }
            } else {
                NSLog(@"%s No QR code found in image", LOG_TAG);
            }
            
        } @catch (NSException* exception) {
            NSLog(@"%s Exception in decodeIOSQrFromImage: %@", LOG_TAG, exception.reason);
        }
    }
    
    return g_resultBuffer;
}

