package com.cellframe.wallet;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.util.Log;
import android.media.MediaScannerConnection;

public class WalletExportActivity extends org.qtproject.qt.android.bindings.QtActivity {
    private static final String TAG = "WalletExportActivity";
    private static final int EXPORT_WALLET_REQUEST_CODE = 12345;
    
    // Native method to handle export result
    public static native void handleExportResult(String walletName, String contentUri);
    
    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        
        if (requestCode == EXPORT_WALLET_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                Uri uri = data.getData();
                if (uri != null) {
                    String contentUri = uri.toString();
                    
                    // Get wallet name from intent extras
                    String walletName = getIntent().getStringExtra("walletName");
                    if (walletName == null) {
                        walletName = "unknown"; // fallback
                    }
                    
                    // Call native method to handle the export
                    handleExportResult(walletName, contentUri);
                    
                    // Notify MediaScanner to update file list
                    notifyMediaScanner(contentUri);
                } else {
                    Log.e(TAG, "No URI returned from file picker");
                }
            }
        }
    }
    
    private void notifyMediaScanner(String contentUri) {
        try {
            // For Content URIs, we can't directly scan the file
            // But we can trigger a general media scan
            MediaScannerConnection.scanFile(this, 
                new String[]{"/storage/emulated/0/Download"}, 
                null, 
                new MediaScannerConnection.OnScanCompletedListener() {
                    @Override
                    public void onScanCompleted(String path, Uri uri) {
                        Log.d(TAG, "Media scan completed for: " + path);
                    }
                });
        } catch (Exception e) {
            Log.e(TAG, "Failed to notify MediaScanner: " + e.getMessage());
        }
    }
} 