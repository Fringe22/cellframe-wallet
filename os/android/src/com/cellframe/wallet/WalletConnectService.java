package com.cellframe.wallet;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;
import android.util.Log;
import androidx.core.app.NotificationCompat;

/**
 * Foreground Service to keep WalletConnect WebSocket connection alive
 * when the app is in background on Android.
 */
public class WalletConnectService extends Service {
    private static final String TAG = "WalletConnectService";
    private static final String CHANNEL_ID = "walletconnect_channel";
    private static final int NOTIFICATION_ID = 1001;
    
    private PowerManager.WakeLock wakeLock;
    private static WalletConnectService instance;
    private String peerName = "dApp";
    
    // Native method to check if session is still active
    public static native boolean isSessionActive();
    
    @Override
    public void onCreate() {
        super.onCreate();
        instance = this;
        Log.i(TAG, "WalletConnect service created");
        
        createNotificationChannel();
        acquireWakeLock();
    }
    
    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        Log.i(TAG, "WalletConnect service started");
        
        if (intent != null) {
            String action = intent.getAction();
            if ("STOP_SERVICE".equals(action)) {
                Log.i(TAG, "Stopping service by user request");
                stopSelf();
                return START_NOT_STICKY;
            }
            
            // Get peer name from intent
            String name = intent.getStringExtra("peerName");
            if (name != null && !name.isEmpty()) {
                peerName = name;
            }
        }
        
        // Start as foreground service with notification
        startForeground(NOTIFICATION_ID, createNotification());
        
        return START_STICKY;
    }
    
    @Override
    public void onDestroy() {
        Log.i(TAG, "WalletConnect service destroyed");
        
        releaseWakeLock();
        instance = null;
        
        super.onDestroy();
    }
    
    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
    
    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID,
                "WalletConnect",
                NotificationManager.IMPORTANCE_LOW
            );
            channel.setDescription("Keeps WalletConnect connection active");
            channel.setShowBadge(false);
            
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
                manager.createNotificationChannel(channel);
            }
        }
    }
    
    private Notification createNotification() {
        // Intent to open the app
        Intent openIntent = new Intent(this, WalletExportActivity.class);
        openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent openPendingIntent = PendingIntent.getActivity(
            this, 0, openIntent, 
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
        
        // Intent to disconnect/stop service
        Intent stopIntent = new Intent(this, WalletConnectService.class);
        stopIntent.setAction("STOP_SERVICE");
        PendingIntent stopPendingIntent = PendingIntent.getService(
            this, 0, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
        
        NotificationCompat.Builder builder = new NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("WalletConnect Active")
            .setContentText("Connected to " + peerName)
            .setSmallIcon(android.R.drawable.ic_dialog_info) // Use app icon in production
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setContentIntent(openPendingIntent)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Disconnect", stopPendingIntent);
        
        return builder.build();
    }
    
    private void acquireWakeLock() {
        try {
            PowerManager powerManager = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (powerManager != null) {
                wakeLock = powerManager.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "CellframeWallet:WalletConnectWakeLock"
                );
                wakeLock.acquire(60 * 60 * 1000L); // 1 hour max
                Log.i(TAG, "Wake lock acquired");
            }
        } catch (Exception e) {
            Log.e(TAG, "Failed to acquire wake lock: " + e.getMessage());
        }
    }
    
    private void releaseWakeLock() {
        try {
            if (wakeLock != null && wakeLock.isHeld()) {
                wakeLock.release();
                Log.i(TAG, "Wake lock released");
            }
        } catch (Exception e) {
            Log.e(TAG, "Failed to release wake lock: " + e.getMessage());
        }
    }
    
    /**
     * Update the notification with new peer name
     */
    public void updateNotification(String newPeerName) {
        peerName = newPeerName;
        NotificationManager manager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager != null) {
            manager.notify(NOTIFICATION_ID, createNotification());
        }
    }
    
    // Static methods to start/stop service from Qt
    
    public static void startService(Context context, String peerName) {
        Log.i(TAG, "Starting WalletConnect service for: " + peerName);
        
        Intent serviceIntent = new Intent(context, WalletConnectService.class);
        serviceIntent.putExtra("peerName", peerName);
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent);
        } else {
            context.startService(serviceIntent);
        }
    }
    
    public static void stopService(Context context) {
        Log.i(TAG, "Stopping WalletConnect service");
        
        Intent serviceIntent = new Intent(context, WalletConnectService.class);
        context.stopService(serviceIntent);
    }
    
    public static boolean isRunning() {
        return instance != null;
    }
}

