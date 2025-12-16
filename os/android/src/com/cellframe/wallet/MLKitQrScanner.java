/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * Simplified QR Scanner for Android using ZXing via JNI
 * This is a lightweight wrapper that processes frames passed from C++
 * 
 * Note: ML Kit requires additional Gradle dependencies that are complex
 * to integrate with Qt's build system. This simplified version uses
 * native ZXing through C++ for QR detection.
 */
package com.cellframe.wallet;

import android.util.Log;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * QR Scanner wrapper for Android
 * 
 * This class provides a bridge between QML/C++ and native QR scanning.
 * Actual QR detection is performed in C++ using ZXing library.
 */
public class MLKitQrScanner {
    private static final String TAG = "MLKitQrScanner";
    
    // Native pointer for C++ callback
    private long nativePtr = 0;
    
    // Scanning state
    private final AtomicBoolean isScanning = new AtomicBoolean(false);
    
    // Cooldown to prevent duplicate detections
    private long lastDetectionTime = 0;
    private static final long DETECTION_COOLDOWN_MS = 1500;
    
    // Singleton instance
    private static MLKitQrScanner instance;
    
    /**
     * Get singleton instance
     */
    public static synchronized MLKitQrScanner getInstance() {
        if (instance == null) {
            instance = new MLKitQrScanner();
        }
        return instance;
    }
    
    private MLKitQrScanner() {
        Log.i(TAG, "MLKitQrScanner initialized (ZXing mode)");
    }
    
    /**
     * Set native C++ pointer for callbacks
     */
    public void setNativePtr(long ptr) {
        this.nativePtr = ptr;
        Log.i(TAG, "Native pointer set: " + ptr);
    }
    
    /**
     * Start QR code scanning
     */
    public void startScanning() {
        if (isScanning.get()) {
            Log.w(TAG, "Already scanning");
            return;
        }
        
        Log.i(TAG, "Starting QR scanning...");
        isScanning.set(true);
        lastDetectionTime = 0;
    }
    
    /**
     * Stop QR code scanning
     */
    public void stopScanning() {
        Log.i(TAG, "Stopping QR scanning...");
        isScanning.set(false);
    }
    
    /**
     * Check if scanner is in cooldown after detection
     * @return true if in cooldown period
     */
    public boolean isInCooldown() {
        long now = System.currentTimeMillis();
        return (now - lastDetectionTime) < DETECTION_COOLDOWN_MS;
    }
    
    /**
     * Called from C++ when QR code is detected
     * Manages cooldown and forwards to native callback
     */
    public void onQrDetected(String result) {
        if (!isScanning.get() || isInCooldown()) {
            return;
        }
        
        if (result != null && !result.isEmpty()) {
            lastDetectionTime = System.currentTimeMillis();
            Log.i(TAG, "QR code detected: " + result.substring(0, Math.min(50, result.length())));
            
            if (nativePtr != 0) {
                nativeOnQrDetected(nativePtr, result);
            }
        }
    }
    
    /**
     * Reset cooldown timer
     */
    public void resetCooldown() {
        lastDetectionTime = 0;
    }
    
    /**
     * Release resources
     */
    public void release() {
        Log.i(TAG, "Releasing MLKitQrScanner resources");
        stopScanning();
        nativePtr = 0;
    }
    
    /**
     * Check if scanner is currently scanning
     */
    public boolean isScanning() {
        return isScanning.get();
    }
    
    // ========== Static methods called from C++ ==========
    
    /**
     * Start scanning (called from C++ via JNI)
     */
    public static void startScanningStatic(long nativePtr) {
        getInstance().setNativePtr(nativePtr);
        getInstance().startScanning();
        Log.i(TAG, "Static startScanning called, native ptr: " + nativePtr);
    }
    
    /**
     * Stop scanning (called from C++ via JNI)
     */
    public static void stopScanningStatic() {
        getInstance().stopScanning();
    }
    
    /**
     * Check cooldown (called from C++ via JNI)
     * @return true if should skip processing
     */
    public static boolean shouldSkipFrame() {
        return !getInstance().isScanning() || getInstance().isInCooldown();
    }
    
    /**
     * Notify detection from C++ (called from C++ via JNI)
     */
    public static void notifyQrDetectedStatic(String result) {
        getInstance().onQrDetected(result);
    }
    
    // ========== Native method declarations ==========
    
    /**
     * Native callback when QR code is detected
     */
    private static native void nativeOnQrDetected(long nativePtr, String result);
    
    /**
     * Native callback when error occurs
     */
    private static native void nativeOnError(long nativePtr, String error);
}
