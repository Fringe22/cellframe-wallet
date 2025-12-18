/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */
package com.cellframe.wallet;

import android.app.Activity;
import android.os.Build;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.WebSettings;
import android.webkit.WebView;

/**
 * Helper class to configure WebView settings for QtWebView
 * Allows mixed content (HTTP requests from HTTPS pages) for localhost
 */
public class WebViewHelper {
    private static final String TAG = "WebViewHelper";

    /**
     * Configure all WebViews in the activity to allow mixed content
     * This is needed for dApps loaded via HTTPS to communicate with
     * the wallet's local HTTP server on localhost:8045
     */
    public static void configureMixedContent(Activity activity) {
        if (activity == null) {
            Log.e(TAG, "Activity is null");
            return;
        }

        activity.runOnUiThread(() -> {
            try {
                View rootView = activity.getWindow().getDecorView().getRootView();
                configureWebViewsRecursively(rootView);
                Log.i(TAG, "Mixed content configuration complete");
            } catch (Exception e) {
                Log.e(TAG, "Error configuring mixed content: " + e.getMessage());
            }
        });
    }

    /**
     * Recursively find and configure all WebViews in the view hierarchy
     */
    private static void configureWebViewsRecursively(View view) {
        if (view instanceof WebView) {
            configureWebView((WebView) view);
        }

        if (view instanceof ViewGroup) {
            ViewGroup viewGroup = (ViewGroup) view;
            for (int i = 0; i < viewGroup.getChildCount(); i++) {
                configureWebViewsRecursively(viewGroup.getChildAt(i));
            }
        }
    }

    /**
     * Configure a single WebView to allow mixed content and other necessary settings
     */
    private static void configureWebView(WebView webView) {
        try {
            WebSettings settings = webView.getSettings();
            
            // Allow mixed content (HTTP from HTTPS)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                settings.setMixedContentMode(WebSettings.MIXED_CONTENT_ALWAYS_ALLOW);
                Log.i(TAG, "Mixed content mode set to ALWAYS_ALLOW");
            }
            
            // Enable JavaScript (should already be enabled by QtWebView)
            settings.setJavaScriptEnabled(true);
            
            // Allow file access for local resources
            settings.setAllowFileAccess(true);
            settings.setAllowContentAccess(true);
            
            // DOM storage for web apps
            settings.setDomStorageEnabled(true);
            
            // Database storage
            settings.setDatabaseEnabled(true);
            
            Log.i(TAG, "WebView configured successfully");
        } catch (Exception e) {
            Log.e(TAG, "Error configuring WebView: " + e.getMessage());
        }
    }

    /**
     * Called from Qt/JNI when WebView is created
     * Should be called after QtWebView loads content
     */
    public static void onWebViewCreated(Activity activity) {
        // Delay configuration to ensure WebView is fully initialized
        if (activity != null) {
            activity.getWindow().getDecorView().postDelayed(() -> {
                configureMixedContent(activity);
            }, 500);
        }
    }
}

