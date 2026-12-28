package com.sidhant.watersort;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.annotation.NonNull;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

public final class StoragePermissionHelper {
    public static final int REQ_STORAGE_PERMISSION = 1042;

    private StoragePermissionHelper() {}

    public static boolean hasOfflineBackupPermission(@NonNull Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return true;
        }
        return ContextCompat.checkSelfPermission(
                context, Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED;
    }

    public static void requestOfflineBackupPermission(@NonNull Activity activity) {
        if (hasOfflineBackupPermission(activity)) return;
        ActivityCompat.requestPermissions(
                activity,
                new String[]{Manifest.permission.WRITE_EXTERNAL_STORAGE},
                REQ_STORAGE_PERMISSION
        );
    }

    public static boolean shouldShowRationale(@NonNull Activity activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) return false;
        return ActivityCompat.shouldShowRequestPermissionRationale(
                activity, Manifest.permission.WRITE_EXTERNAL_STORAGE);
    }
}
