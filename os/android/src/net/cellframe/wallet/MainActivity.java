package net.cellframe.wallet;

// import org.qtproject.qt6.android.bindings.QtActivity;
import android.app.Activity;
import android.os.Bundle;
import android.util.Log;

import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.content.Context;
import android.content.BroadcastReceiver;
import android.content.IntentFilter;
import android.app.Activity;
import android.Manifest;

import android.content.ComponentName;
import android.content.Intent;
import android.content.ServiceConnection;
import android.os.Bundle;
import android.os.IBinder;
import android.os.RemoteException;


public class MainActivity extends Activity  {

    // Tag for logging
    private static final String TAG = "CellframeWallet";

    public void onCreate(final Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Log.d(TAG, "MainActivity created.");
        // Initialize your GUI or other necessary components here (if needed)
    }

    protected void onDestroy() {
        super.onDestroy();
        // Clean up any resources when the activity is destroyed (if needed)
    }

    // Method to get the path of external files directory
    public String getExtFilesDir() {
        return getExternalFilesDir(null).getPath();
    }
}
