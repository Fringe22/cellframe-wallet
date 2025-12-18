package com.cellframe.wallet;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.media.MediaScannerConnection;
import android.content.ContentResolver;
import android.database.Cursor;
import android.provider.OpenableColumns;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import java.io.InputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.File;

public class WalletExportActivity extends org.qtproject.qt.android.bindings.QtActivity {
    private static final String TAG = "WalletExportActivity";
    private static final int EXPORT_WALLET_REQUEST_CODE = 12345;
    private static final int IMPORT_WALLET_REQUEST_CODE = 12346;
    private static final int REQUEST_NOTIFICATION_PERMISSION = 1001;
    
    // Singleton instance for access from other classes
    private static WalletExportActivity sInstance = null;
    
    public static WalletExportActivity getInstance() {
        return sInstance;
    }
    
    // Native methods
    public static native void handleExportResult(String walletName, String contentUri);
    public static native void handleImportResult(String tempFilePath, String originalUri);
    public static native void handleImportError(String error);
    public static native void handleWalletConnectUri(String wcUri);
    public static native void handleBrowserDeepLink(String action, String url);
    
    // Store pending URIs until Qt is ready
    private static String pendingWcUri = null;
    private static String pendingBrowserAction = null;
    private static String pendingBrowserUrl = null;
    private static boolean qtReady = false;
    
    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        sInstance = this;
        
        // Request notification permission on Android 13+
        requestNotificationPermission();
        
        // Check if launched with deep link
        Intent intent = getIntent();
        handleDeepLink(intent);
    }
    
    /**
     * Request POST_NOTIFICATIONS permission on Android 13+
     * This is required for showing notifications
     */
    private void requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                    != PackageManager.PERMISSION_GRANTED) {
                Log.i(TAG, "Requesting POST_NOTIFICATIONS permission");
                ActivityCompat.requestPermissions(this,
                    new String[]{Manifest.permission.POST_NOTIFICATIONS},
                    REQUEST_NOTIFICATION_PERMISSION);
            } else {
                Log.i(TAG, "POST_NOTIFICATIONS permission already granted");
            }
        }
    }
    
    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        
        if (requestCode == REQUEST_NOTIFICATION_PERMISSION) {
            if (grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                Log.i(TAG, "POST_NOTIFICATIONS permission granted");
            } else {
                Log.w(TAG, "POST_NOTIFICATIONS permission denied");
            }
        }
    }
    
    @Override
    public void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        
        // Handle deep link when activity already exists
        handleDeepLink(intent);
    }
    
    private void handleDeepLink(Intent intent) {
        if (intent == null) return;
        
        String action = intent.getAction();
        Uri data = intent.getData();
        
        if (Intent.ACTION_VIEW.equals(action) && data != null) {
            String scheme = data.getScheme();
            
            if ("wc".equals(scheme)) {
                // WalletConnect URI: wc:topic@version?relay-protocol=irn&symKey=xxx
                String wcUri = data.toString();
                Log.i(TAG, "Received WalletConnect deep link: " + wcUri.substring(0, Math.min(50, wcUri.length())) + "...");
                
                if (qtReady) {
                    // Qt is ready, call native method directly
                    handleWalletConnectUri(wcUri);
                } else {
                    // Qt not ready yet, store for later
                    pendingWcUri = wcUri;
                    Log.i(TAG, "Qt not ready, storing WalletConnect URI for later");
                }
            } else if ("cellframewallet".equals(scheme)) {
                // Cellframe Wallet deep link
                // cellframewallet://browser?url=https://example.com
                // cellframewallet://browser/open?url=https://example.com
                // cellframewallet://connect?wc=xxx
                String host = data.getHost();
                String browserUrl = data.getQueryParameter("url");
                
                Log.i(TAG, "Received Cellframe deep link - host: " + host);
                
                if ("browser".equals(host)) {
                    // Open URL in browser
                    if (browserUrl != null && !browserUrl.isEmpty()) {
                        if (qtReady) {
                            handleBrowserDeepLink("open", browserUrl);
                        } else {
                            pendingBrowserAction = "open";
                            pendingBrowserUrl = browserUrl;
                            Log.i(TAG, "Qt not ready, storing browser URL for later");
                        }
                    } else {
                        // Open browser home
                        if (qtReady) {
                            handleBrowserDeepLink("home", "");
                        } else {
                            pendingBrowserAction = "home";
                            pendingBrowserUrl = "";
                        }
                    }
                } else if ("connect".equals(host)) {
                    // Connect to WalletConnect
                    String wcParam = data.getQueryParameter("wc");
                    if (wcParam != null && !wcParam.isEmpty()) {
                        if (qtReady) {
                            handleWalletConnectUri(wcParam);
                        } else {
                            pendingWcUri = wcParam;
                        }
                    }
                }
            } else if ("https".equals(scheme)) {
                // App Link from cellframe.net
                String host = data.getHost();
                if ("cellframe.net".equals(host)) {
                    String path = data.getPath();
                    if (path != null && path.startsWith("/wallet")) {
                        // Open dApp in browser
                        String dappUrl = data.toString();
                        if (qtReady) {
                            handleBrowserDeepLink("open", dappUrl);
                        } else {
                            pendingBrowserAction = "open";
                            pendingBrowserUrl = dappUrl;
                        }
                    }
                }
            }
        }
    }
    
    // Called from Qt when ready to receive deep links
    public static void setQtReady() {
        qtReady = true;
        Log.i(TAG, "Qt is ready to receive deep links");
        
        // Process pending WalletConnect URI if any
        if (pendingWcUri != null) {
            Log.i(TAG, "Processing pending WalletConnect URI");
            handleWalletConnectUri(pendingWcUri);
            pendingWcUri = null;
        }
        
        // Process pending browser action if any
        if (pendingBrowserAction != null) {
            Log.i(TAG, "Processing pending browser action: " + pendingBrowserAction);
            handleBrowserDeepLink(pendingBrowserAction, pendingBrowserUrl != null ? pendingBrowserUrl : "");
            pendingBrowserAction = null;
            pendingBrowserUrl = null;
        }
    }
    
    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        
        if (requestCode == EXPORT_WALLET_REQUEST_CODE) {
            handleExportResult(requestCode, resultCode, data);
        } else if (requestCode == IMPORT_WALLET_REQUEST_CODE) {
            handleImportResult(requestCode, resultCode, data);
        }
    }
    
    private void handleExportResult(int requestCode, int resultCode, Intent data) {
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
                Log.e(TAG, "No URI returned from export file picker");
                // Call native method with error - use empty string instead of null
                String walletName = getIntent().getStringExtra("walletName");
                if (walletName == null) {
                    walletName = "unknown";
                }
                handleExportResult(walletName, "");
            }
        } else {
            Log.w(TAG, "Export cancelled, resultCode: " + resultCode);
            // Call native method with error - use empty string instead of null
            String walletName = getIntent().getStringExtra("walletName");
            if (walletName == null) {
                walletName = "unknown";
            }
            handleExportResult(walletName, "");
        }
    }
    
    private void handleImportResult(int requestCode, int resultCode, Intent data) {
        if (resultCode == Activity.RESULT_OK && data != null) {
            Uri uri = data.getData();
            if (uri != null) {
                String originalUri = uri.toString();
                
                // Check file size before processing
                if (originalUri.startsWith("content://")) {
                    try {
                        ContentResolver resolver = getContentResolver();
                        Cursor cursor = resolver.query(uri, null, null, null, null);
                        if (cursor != null && cursor.moveToFirst()) {
                            int sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE);
                            if (sizeIndex != -1) {
                                long fileSize = cursor.getLong(sizeIndex);
                                if (fileSize == 0) {
                                    Log.w(TAG, "Warning: File shows 0 bytes in metadata, but proceeding anyway");
                                }
                            }
                            cursor.close();
                        }
                    } catch (Exception e) {
                        Log.w(TAG, "Could not check file size: " + e.getMessage());
                    }
                }
                
                // Check if it's a content URI (needs special handling on older Android)
                if (originalUri.startsWith("content://")) {
                    String tempFilePath = copyContentUriToTempFile(uri);
                    if (tempFilePath != null) {
                        handleImportResult(tempFilePath, originalUri);
                    } else {
                        Log.e(TAG, "Failed to copy content URI to temp file");
                        handleImportError("Failed to read selected file or file is empty");
                    }
                } else {
                    // For file:// URLs, pass directly
                    handleImportResult(originalUri, originalUri);
                }
            } else {
                Log.e(TAG, "No URI returned from import file picker");
                handleImportError("No file selected");
            }
        } else {
            Log.w(TAG, "Import cancelled, resultCode: " + resultCode);
            handleImportError("File selection cancelled");
        }
    }
    
    private String copyContentUriToTempFile(Uri contentUri) {
        ContentResolver resolver = getContentResolver();
        String tempFilePath = null;
        
        try {
            // Get original filename from content URI
            String originalFileName = "imported_wallet.dwallet"; // fallback
            
            // Try to get the actual filename from the content URI
            try {
                Cursor cursor = resolver.query(contentUri, null, null, null, null);
                if (cursor != null && cursor.moveToFirst()) {
                    int nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                    if (nameIndex != -1) {
                        String displayName = cursor.getString(nameIndex);
                        if (displayName != null && !displayName.isEmpty()) {
                            originalFileName = displayName;
                        }
                    }
                    cursor.close();
                }
            } catch (Exception e) {
                Log.w(TAG, "Could not get original filename from content URI: " + e.getMessage());
            }
            
            // Ensure the filename has .dwallet extension
            if (!originalFileName.toLowerCase().endsWith(".dwallet")) {
                // If it doesn't end with .dwallet, add it
                if (originalFileName.contains(".")) {
                    // Replace existing extension
                    originalFileName = originalFileName.substring(0, originalFileName.lastIndexOf('.')) + ".dwallet";
                } else {
                    // Add .dwallet extension
                    originalFileName += ".dwallet";
                }
            }
            
            // Create temporary file
            File tempDir = new File(getCacheDir(), "wallet_import");
            if (!tempDir.exists()) {
                tempDir.mkdirs();
            }
            
            File tempFile = new File(tempDir, originalFileName);
            tempFilePath = tempFile.getAbsolutePath();
            
            // Open input stream from content URI
            InputStream inputStream = resolver.openInputStream(contentUri);
            if (inputStream == null) {
                Log.e(TAG, "Failed to open input stream for content URI");
                return null;
            }
            
            // Copy to temporary file
            FileOutputStream outputStream = new FileOutputStream(tempFile);
            byte[] buffer = new byte[8192];
            int bytesRead;
            long totalBytes = 0;
            
            while ((bytesRead = inputStream.read(buffer)) != -1) {
                outputStream.write(buffer, 0, bytesRead);
                totalBytes += bytesRead;
            }
            
            inputStream.close();
            outputStream.close();
            
            // Verify file was created and has content
            if (tempFile.exists() && tempFile.length() > 0) {
                return tempFilePath;
            } else {
                Log.e(TAG, "Temp file verification failed - file missing or empty");
                return null;
            }
            
        } catch (IOException e) {
            Log.e(TAG, "Error copying content URI to temp file: " + e.getMessage());
            e.printStackTrace();
            return null;
        } catch (SecurityException e) {
            Log.e(TAG, "Security error accessing content URI: " + e.getMessage());
            e.printStackTrace();
            return null;
        }
    }
    
    // Method to launch export file picker
    public void launchExportFilePicker(String walletName) {
        try {
            // Store wallet name for later use
            getIntent().putExtra("walletName", walletName);
            
            Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("*/*");
            
            String suggestedName = walletName + ".dwallet";
            intent.putExtra(Intent.EXTRA_TITLE, suggestedName);
            
            String[] mimeTypes = {"application/octet-stream", "*/*"};
            intent.putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes);
            
            startActivityForResult(intent, EXPORT_WALLET_REQUEST_CODE);
            
        } catch (Exception e) {
            Log.e(TAG, "Error launching export file picker: " + e.getMessage());
            handleExportResult("unknown", "");
        }
    }

    // Method to launch import file picker
    public void launchImportFilePicker() {
        try {
            Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("*/*");
            
            String[] mimeTypes = {"application/octet-stream", "*/*"};
            intent.putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes);
            
            startActivityForResult(intent, IMPORT_WALLET_REQUEST_CODE);
            
        } catch (Exception e) {
            Log.e(TAG, "Error launching import file picker: " + e.getMessage());
            handleImportError("Failed to open file picker");
        }
    }
    
    private void notifyMediaScanner(String contentUri) {
        try {
            // For content URIs, we need to trigger a broadcast to update file metadata
            if (contentUri.startsWith("content://")) {
                
                // Method 1: Send broadcast to update media database
                Intent scanIntent = new Intent(Intent.ACTION_MEDIA_SCANNER_SCAN_FILE);
                scanIntent.setData(Uri.parse(contentUri));
                sendBroadcast(scanIntent);
                
                // Method 2: Try to get real file path and scan it
                tryGetRealPathAndScan(contentUri);
                
                // Method 3: Force refresh of Downloads folder after delay
                new android.os.Handler().postDelayed(new Runnable() {
                    @Override
                    public void run() {
                        forceRefreshDownloadsFolder();
                    }
                }, 1000); // Wait 1 second then refresh
                
            } else {
                // For regular file:// paths, use standard MediaScanner
                String filePath = contentUri.replace("file://", "");
                MediaScannerConnection.scanFile(this, 
                    new String[]{filePath}, 
                    new String[]{"application/octet-stream"}, 
                    new MediaScannerConnection.OnScanCompletedListener() {
                        @Override
                        public void onScanCompleted(String path, Uri uri) {
                            // File scan completed
                        }
                    });
            }
            
        } catch (Exception e) {
            Log.e(TAG, "Failed to notify MediaScanner: " + e.getMessage());
            e.printStackTrace();
        }
    }
    
    private void tryGetRealPathAndScan(String contentUri) {
        try {
            Uri uri = Uri.parse(contentUri);
            ContentResolver resolver = getContentResolver();
            
            // Try to get file size and other metadata
            Cursor cursor = resolver.query(uri, null, null, null, null);
            if (cursor != null && cursor.moveToFirst()) {
                try {
                    int sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE);
                    int nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                    
                    if (nameIndex != -1) {
                        String fileName = cursor.getString(nameIndex);
                        
                        // Try to scan common download locations
                        String[] possiblePaths = {
                            "/storage/emulated/0/Download/" + fileName,
                            "/storage/emulated/0/Downloads/" + fileName,
                            "/sdcard/Download/" + fileName,
                            "/sdcard/Downloads/" + fileName
                        };
                        
                        for (String path : possiblePaths) {
                            File file = new File(path);
                            if (file.exists()) {
                                MediaScannerConnection.scanFile(this, 
                                    new String[]{path}, 
                                    new String[]{"application/octet-stream"}, 
                                    new MediaScannerConnection.OnScanCompletedListener() {
                                        @Override
                                        public void onScanCompleted(String scannedPath, Uri scannedUri) {
                                            // File scan completed
                                        }
                                    });
                                break;
                            }
                        }
                    }
                } finally {
                    cursor.close();
                }
            }
        } catch (Exception e) {
            Log.w(TAG, "Could not get real path for content URI: " + e.getMessage());
        }
    }
    
    private void forceRefreshDownloadsFolder() {
        try {
            // Scan multiple common download folders
            String[] downloadPaths = {
                "/storage/emulated/0/Download",
                "/storage/emulated/0/Downloads",
                "/sdcard/Download", 
                "/sdcard/Downloads"
            };
            
            for (String path : downloadPaths) {
                File downloadDir = new File(path);
                if (downloadDir.exists() && downloadDir.isDirectory()) {
                    MediaScannerConnection.scanFile(this, 
                        new String[]{path}, 
                        null, 
                        new MediaScannerConnection.OnScanCompletedListener() {
                            @Override
                            public void onScanCompleted(String scannedPath, Uri scannedUri) {
                                // Directory scan completed
                            }
                        });
                }
            }
            
            // Also send a global media rescan broadcast
            Intent intent = new Intent(Intent.ACTION_MEDIA_MOUNTED);
            intent.setData(Uri.parse("file:///storage/emulated/0"));
            sendBroadcast(intent);
            
        } catch (Exception e) {
            Log.e(TAG, "Error in force refresh: " + e.getMessage());
        }
    }
    

} 