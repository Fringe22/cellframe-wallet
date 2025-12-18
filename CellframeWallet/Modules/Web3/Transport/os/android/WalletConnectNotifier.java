/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

package com.cellframe.wallet;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;
import android.util.Log;
import android.view.WindowManager;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;

/**
 * Cross-platform notification handler for WalletConnect approval requests
 * 
 * Creates high-priority notifications that:
 * - Show as heads-up notifications
 * - Play sound and vibrate
 * - Bring app to foreground when tapped
 * - Show even when device is locked (on lock screen)
 */
public class WalletConnectNotifier {
    private static final String TAG = "WalletConnectNotifier";
    
    // Notification channels
    public static final String CHANNEL_APPROVAL = "approval_channel";
    public static final String CHANNEL_PROPOSAL = "proposal_channel";
    public static final String CHANNEL_GENERAL = "general_channel";
    
    // Notification IDs
    private static final int NOTIFICATION_ID_APPROVAL = 2001;
    private static final int NOTIFICATION_ID_PROPOSAL = 2002;
    private static final int NOTIFICATION_ID_GENERAL = 2003;
    
    private static boolean channelsCreated = false;
    
    /**
     * Initialize notification channels (required for Android 8.0+)
     */
    public static void createNotificationChannels(Context context) {
        if (channelsCreated) return;
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager manager = context.getSystemService(NotificationManager.class);
            if (manager == null) return;
            
            // Approval channel - highest priority
            NotificationChannel approvalChannel = new NotificationChannel(
                CHANNEL_APPROVAL,
                "Transaction Approvals",
                NotificationManager.IMPORTANCE_HIGH
            );
            approvalChannel.setDescription("Notifications for transaction approval requests");
            approvalChannel.enableLights(true);
            approvalChannel.setLightColor(Color.BLUE);
            approvalChannel.enableVibration(true);
            approvalChannel.setVibrationPattern(new long[]{0, 500, 200, 500});
            approvalChannel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            approvalChannel.setBypassDnd(true);
            
            // Set sound
            Uri soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            AudioAttributes audioAttributes = new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build();
            approvalChannel.setSound(soundUri, audioAttributes);
            
            manager.createNotificationChannel(approvalChannel);
            
            // Proposal channel - high priority
            NotificationChannel proposalChannel = new NotificationChannel(
                CHANNEL_PROPOSAL,
                "Connection Requests",
                NotificationManager.IMPORTANCE_HIGH
            );
            proposalChannel.setDescription("Notifications for dApp connection requests");
            proposalChannel.enableLights(true);
            proposalChannel.setLightColor(Color.GREEN);
            proposalChannel.enableVibration(true);
            proposalChannel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            manager.createNotificationChannel(proposalChannel);
            
            // General channel - default priority
            NotificationChannel generalChannel = new NotificationChannel(
                CHANNEL_GENERAL,
                "General Notifications",
                NotificationManager.IMPORTANCE_DEFAULT
            );
            generalChannel.setDescription("General wallet notifications");
            manager.createNotificationChannel(generalChannel);
            
            channelsCreated = true;
            Log.i(TAG, "Notification channels created");
        }
    }
    
    /**
     * Show a notification
     * 
     * @param context Application context
     * @param title Notification title
     * @param message Notification message
     * @param channelId Channel ID (approval_channel, proposal_channel, general_channel)
     * @param highPriority If true, shows as heads-up notification
     */
    public static void showNotification(Context context, String title, String message, 
                                         String channelId, boolean highPriority) {
        try {
            createNotificationChannels(context);
            
            // Intent to open app when notification is tapped
            Intent openIntent = new Intent(context, WalletExportActivity.class);
            openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | 
                               Intent.FLAG_ACTIVITY_CLEAR_TOP |
                               Intent.FLAG_ACTIVITY_SINGLE_TOP);
            openIntent.putExtra("fromNotification", true);
            openIntent.putExtra("channelId", channelId);
            
            PendingIntent pendingIntent = PendingIntent.getActivity(
                context, 
                (int) System.currentTimeMillis(), // Unique request code
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );
            
            // Build notification
            NotificationCompat.Builder builder = new NotificationCompat.Builder(context, channelId)
                .setContentTitle(title)
                .setContentText(message)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(message))
                .setSmallIcon(android.R.drawable.ic_dialog_info) // TODO: Use app icon
                .setContentIntent(pendingIntent)
                .setAutoCancel(true)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC);
            
            if (highPriority) {
                builder.setPriority(NotificationCompat.PRIORITY_HIGH)
                       .setCategory(NotificationCompat.CATEGORY_ALARM)
                       .setDefaults(NotificationCompat.DEFAULT_ALL);
                
                // Add full-screen intent for lock screen
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    builder.setFullScreenIntent(pendingIntent, true);
                }
            } else {
                builder.setPriority(NotificationCompat.PRIORITY_DEFAULT);
            }
            
            // Determine notification ID based on channel
            int notificationId;
            switch (channelId) {
                case CHANNEL_APPROVAL:
                    notificationId = NOTIFICATION_ID_APPROVAL;
                    break;
                case CHANNEL_PROPOSAL:
                    notificationId = NOTIFICATION_ID_PROPOSAL;
                    break;
                default:
                    notificationId = NOTIFICATION_ID_GENERAL;
            }
            
            // Show notification
            NotificationManagerCompat notificationManager = NotificationManagerCompat.from(context);
            notificationManager.notify(notificationId, builder.build());
            
            Log.i(TAG, "Notification shown: " + title + " (channel: " + channelId + ")");
            
            // Vibrate for high priority notifications
            if (highPriority) {
                vibrate(context);
            }
            
        } catch (Exception e) {
            Log.e(TAG, "Failed to show notification: " + e.getMessage());
            e.printStackTrace();
        }
    }
    
    /**
     * Show approval required notification
     */
    public static void showApprovalNotification(Context context, String dAppName, 
                                                 String method, String requestId) {
        String title = "Approval Required";
        String message = dAppName + " requests approval for '" + method + "'";
        showNotification(context, title, message, CHANNEL_APPROVAL, true);
    }
    
    /**
     * Show session proposal notification
     */
    public static void showProposalNotification(Context context, String dAppName, 
                                                 String dAppUrl, String proposalId) {
        String title = "Connection Request";
        String message = dAppName + " wants to connect\n" + dAppUrl;
        showNotification(context, title, message, CHANNEL_PROPOSAL, true);
    }
    
    /**
     * Bring app to foreground
     */
    public static void bringToForeground(Context context) {
        try {
            Intent intent = new Intent(context, WalletExportActivity.class);
            intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | 
                           Intent.FLAG_ACTIVITY_REORDER_TO_FRONT |
                           Intent.FLAG_ACTIVITY_SINGLE_TOP);
            intent.putExtra("bringToForeground", true);
            context.startActivity(intent);
            
            Log.i(TAG, "Bring to foreground requested");
        } catch (Exception e) {
            Log.e(TAG, "Failed to bring to foreground: " + e.getMessage());
        }
    }
    
    /**
     * Vibrate the device
     */
    private static void vibrate(Context context) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                VibratorManager vibratorManager = 
                    (VibratorManager) context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE);
                if (vibratorManager != null) {
                    Vibrator vibrator = vibratorManager.getDefaultVibrator();
                    vibrator.vibrate(VibrationEffect.createOneShot(500, VibrationEffect.DEFAULT_AMPLITUDE));
                }
            } else {
                Vibrator vibrator = (Vibrator) context.getSystemService(Context.VIBRATOR_SERVICE);
                if (vibrator != null && vibrator.hasVibrator()) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator.vibrate(VibrationEffect.createOneShot(500, VibrationEffect.DEFAULT_AMPLITUDE));
                    } else {
                        vibrator.vibrate(500);
                    }
                }
            }
        } catch (Exception e) {
            Log.w(TAG, "Vibration failed: " + e.getMessage());
        }
    }
    
    /**
     * Cancel all notifications
     */
    public static void cancelAll(Context context) {
        NotificationManagerCompat notificationManager = NotificationManagerCompat.from(context);
        notificationManager.cancelAll();
        Log.i(TAG, "All notifications cancelled");
    }
    
    /**
     * Cancel specific notification by channel
     */
    public static void cancelByChannel(Context context, String channelId) {
        NotificationManagerCompat notificationManager = NotificationManagerCompat.from(context);
        
        int notificationId;
        switch (channelId) {
            case CHANNEL_APPROVAL:
                notificationId = NOTIFICATION_ID_APPROVAL;
                break;
            case CHANNEL_PROPOSAL:
                notificationId = NOTIFICATION_ID_PROPOSAL;
                break;
            default:
                notificationId = NOTIFICATION_ID_GENERAL;
        }
        
        notificationManager.cancel(notificationId);
    }
    
    /**
     * Check if notification permission is granted (Android 13+)
     */
    public static boolean hasNotificationPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return NotificationManagerCompat.from(context).areNotificationsEnabled();
        }
        return true;
    }
}

