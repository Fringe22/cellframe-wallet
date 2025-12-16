/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * ML Kit based QR Scanner for high-performance QR code detection on Android
 */
package com.cellframe.wallet;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.ImageFormat;
import android.util.Log;
import android.util.Size;

import androidx.annotation.NonNull;
import androidx.annotation.OptIn;
import androidx.camera.core.Camera;
import androidx.camera.core.CameraSelector;
import androidx.camera.core.ExperimentalGetImage;
import androidx.camera.core.ImageAnalysis;
import androidx.camera.core.ImageProxy;
import androidx.camera.core.Preview;
import androidx.camera.lifecycle.ProcessCameraProvider;
import androidx.core.content.ContextCompat;
import androidx.lifecycle.LifecycleOwner;

import com.google.common.util.concurrent.ListenableFuture;
import com.google.mlkit.vision.barcode.BarcodeScanner;
import com.google.mlkit.vision.barcode.BarcodeScannerOptions;
import com.google.mlkit.vision.barcode.BarcodeScanning;
import com.google.mlkit.vision.barcode.common.Barcode;
import com.google.mlkit.vision.common.InputImage;

import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * High-performance QR code scanner using Google ML Kit
 * 
 * Performance characteristics:
 * - 10-50ms per frame analysis
 * - Optimized for mobile GPU
 * - Works directly with CameraX without CPU copying
 */
public class MLKitQrScanner {
    private static final String TAG = "MLKitQrScanner";
    
    // Native pointer for C++ callback
    private long nativePtr = 0;
    
    // ML Kit barcode scanner
    private BarcodeScanner barcodeScanner;
    
    // CameraX components
    private ProcessCameraProvider cameraProvider;
    private Camera camera;
    private Preview preview;
    private ImageAnalysis imageAnalysis;
    
    // Processing state
    private final AtomicBoolean isProcessing = new AtomicBoolean(false);
    private final AtomicBoolean isScanning = new AtomicBoolean(false);
    private ExecutorService analysisExecutor;
    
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
        // Initialize ML Kit barcode scanner with QR code format only
        BarcodeScannerOptions options = new BarcodeScannerOptions.Builder()
                .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                .build();
        
        barcodeScanner = BarcodeScanning.getClient(options);
        analysisExecutor = Executors.newSingleThreadExecutor();
        
        Log.i(TAG, "MLKitQrScanner initialized");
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
     * 
     * @param context Application context
     * @param lifecycleOwner Lifecycle owner for CameraX binding
     */
    public void startScanning(Context context, LifecycleOwner lifecycleOwner) {
        if (isScanning.get()) {
            Log.w(TAG, "Already scanning");
            return;
        }
        
        Log.i(TAG, "Starting QR scanning...");
        isScanning.set(true);
        
        ListenableFuture<ProcessCameraProvider> cameraProviderFuture = 
                ProcessCameraProvider.getInstance(context);
        
        cameraProviderFuture.addListener(() -> {
            try {
                cameraProvider = cameraProviderFuture.get();
                bindCameraUseCases(context, lifecycleOwner);
            } catch (ExecutionException | InterruptedException e) {
                Log.e(TAG, "Failed to get camera provider", e);
                notifyError("Failed to initialize camera: " + e.getMessage());
            }
        }, ContextCompat.getMainExecutor(context));
    }
    
    /**
     * Stop QR code scanning
     */
    public void stopScanning() {
        Log.i(TAG, "Stopping QR scanning...");
        isScanning.set(false);
        
        if (cameraProvider != null) {
            cameraProvider.unbindAll();
        }
    }
    
    /**
     * Analyze a single frame from QML VideoOutput
     * This method is called from C++/QML when frame grabbing
     * 
     * @param imageData Raw image bytes (NV21 or YUV420)
     * @param width Image width
     * @param height Image height
     * @param format Image format (android.graphics.ImageFormat)
     */
    public void analyzeFrame(byte[] imageData, int width, int height, int format) {
        if (!isScanning.get() || isProcessing.get()) {
            return;
        }
        
        // Check cooldown
        long now = System.currentTimeMillis();
        if (now - lastDetectionTime < DETECTION_COOLDOWN_MS) {
            return;
        }
        
        isProcessing.set(true);
        
        try {
            InputImage image = InputImage.fromByteArray(
                    imageData,
                    width,
                    height,
                    0, // rotation
                    format == 0 ? InputImage.IMAGE_FORMAT_NV21 : InputImage.IMAGE_FORMAT_YV12
            );
            
            barcodeScanner.process(image)
                    .addOnSuccessListener(barcodes -> {
                        if (!barcodes.isEmpty()) {
                            Barcode barcode = barcodes.get(0);
                            String value = barcode.getRawValue();
                            if (value != null && !value.isEmpty()) {
                                lastDetectionTime = System.currentTimeMillis();
                                Log.i(TAG, "QR code detected: " + value.substring(0, Math.min(50, value.length())));
                                notifyQrDetected(value);
                            }
                        }
                        isProcessing.set(false);
                    })
                    .addOnFailureListener(e -> {
                        Log.e(TAG, "Failed to process frame", e);
                        isProcessing.set(false);
                    });
        } catch (Exception e) {
            Log.e(TAG, "Error creating InputImage", e);
            isProcessing.set(false);
        }
    }
    
    /**
     * Bind CameraX use cases for scanning
     */
    private void bindCameraUseCases(Context context, LifecycleOwner lifecycleOwner) {
        // Preview use case
        preview = new Preview.Builder()
                .setTargetResolution(new Size(1280, 720))
                .build();
        
        // Image analysis use case
        imageAnalysis = new ImageAnalysis.Builder()
                .setTargetResolution(new Size(1280, 720))
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build();
        
        imageAnalysis.setAnalyzer(analysisExecutor, new QrCodeAnalyzer());
        
        // Select back camera
        CameraSelector cameraSelector = CameraSelector.DEFAULT_BACK_CAMERA;
        
        try {
            // Unbind existing use cases
            cameraProvider.unbindAll();
            
            // Bind use cases to camera
            camera = cameraProvider.bindToLifecycle(
                    lifecycleOwner,
                    cameraSelector,
                    preview,
                    imageAnalysis
            );
            
            Log.i(TAG, "Camera use cases bound successfully");
            
        } catch (Exception e) {
            Log.e(TAG, "Failed to bind camera use cases", e);
            notifyError("Camera binding failed: " + e.getMessage());
        }
    }
    
    /**
     * Image analyzer class for CameraX
     */
    private class QrCodeAnalyzer implements ImageAnalysis.Analyzer {
        @Override
        @OptIn(markerClass = ExperimentalGetImage.class)
        public void analyze(@NonNull ImageProxy imageProxy) {
            if (!isScanning.get() || isProcessing.get()) {
                imageProxy.close();
                return;
            }
            
            // Check cooldown
            long now = System.currentTimeMillis();
            if (now - lastDetectionTime < DETECTION_COOLDOWN_MS) {
                imageProxy.close();
                return;
            }
            
            android.media.Image mediaImage = imageProxy.getImage();
            if (mediaImage == null) {
                imageProxy.close();
                return;
            }
            
            isProcessing.set(true);
            
            InputImage image = InputImage.fromMediaImage(
                    mediaImage, 
                    imageProxy.getImageInfo().getRotationDegrees()
            );
            
            barcodeScanner.process(image)
                    .addOnSuccessListener(barcodes -> {
                        if (!barcodes.isEmpty()) {
                            Barcode barcode = barcodes.get(0);
                            String value = barcode.getRawValue();
                            if (value != null && !value.isEmpty()) {
                                lastDetectionTime = System.currentTimeMillis();
                                Log.i(TAG, "QR detected: " + value.substring(0, Math.min(50, value.length())));
                                notifyQrDetected(value);
                            }
                        }
                        isProcessing.set(false);
                        imageProxy.close();
                    })
                    .addOnFailureListener(e -> {
                        Log.e(TAG, "ML Kit processing failed", e);
                        isProcessing.set(false);
                        imageProxy.close();
                    });
        }
    }
    
    /**
     * Notify C++ about detected QR code
     */
    private void notifyQrDetected(String result) {
        if (nativePtr != 0) {
            nativeOnQrDetected(nativePtr, result);
        }
    }
    
    /**
     * Notify C++ about error
     */
    private void notifyError(String error) {
        if (nativePtr != 0) {
            nativeOnError(nativePtr, error);
        }
    }
    
    /**
     * Release resources
     */
    public void release() {
        Log.i(TAG, "Releasing MLKitQrScanner resources");
        stopScanning();
        
        if (barcodeScanner != null) {
            barcodeScanner.close();
        }
        
        if (analysisExecutor != null) {
            analysisExecutor.shutdown();
        }
        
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
        // Note: actual camera start requires Activity context - will be handled by Qt
        Log.i(TAG, "Static startScanning called, native ptr: " + nativePtr);
    }
    
    /**
     * Stop scanning (called from C++ via JNI)
     */
    public static void stopScanningStatic() {
        getInstance().stopScanning();
    }
    
    /**
     * Analyze a frame (called from C++ via JNI)
     */
    public static void analyzeFrameStatic(byte[] data, int width, int height, int format) {
        getInstance().analyzeFrame(data, width, height, format);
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

