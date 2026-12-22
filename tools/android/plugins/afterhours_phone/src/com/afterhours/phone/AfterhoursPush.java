package com.afterhours.phone;

import android.Manifest;
import android.app.Activity;
import android.app.NotificationManager;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;

import com.google.android.gms.tasks.OnCompleteListener;
import com.google.android.gms.tasks.Task;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * AfterhoursPush (HUB-005, PHN-009, D-1180, D-1279): push notifications through Firebase Cloud Messaging.
 * Contract (game/net/push_client.gd, docs/ops/push.md):
 *   setup(appId, apiKey, projectId, senderId) → true once Firebase is ready (values from google-services.json,
 *                                               written into game/core/firebase_config.gd by CI; not secrets)
 *   requestPermission() → emits permission_result(granted)   (Android 13+ asks the player; older phones: settings)
 *   getToken()          → emits token_ready(token, error)    exactly once per call
 * Pushes are shown by Android while the app is closed (FCM "notification" messages). They never carry message text.
 * Nothing here reads contacts, location or anything else on the phone.
 */
public class AfterhoursPush extends GodotPlugin {
    static final int ASK_NOTIFY = 7312;

    private FirebaseApp app;

    public AfterhoursPush(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "AfterhoursPush";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("permission_result", Boolean.class));
        s.add(new SignalInfo("token_ready", String.class, String.class));
        return s;
    }

    @UsedByGodot
    public int version() {
        return 1;
    }

    /** Starts Firebase with our project's public app values. Safe to call again. */
    @UsedByGodot
    public boolean setup(String appId, String apiKey, String projectId, String senderId) {
        if (app != null) return true;
        Context c = getContext();
        if (c == null || appId.isEmpty() || apiKey.isEmpty() || projectId.isEmpty() || senderId.isEmpty()) {
            return false;
        }
        try {
            List<FirebaseApp> apps = FirebaseApp.getApps(c);
            for (FirebaseApp a : apps) {
                if (FirebaseApp.DEFAULT_APP_NAME.equals(a.getName())) {
                    app = a;
                    return true;
                }
            }
            FirebaseOptions options = new FirebaseOptions.Builder()
                    .setApplicationId(appId)
                    .setApiKey(apiKey)
                    .setProjectId(projectId)
                    .setGcmSenderId(senderId)
                    .build();
            // FirebaseMessaging works with the default app only, so this becomes the default app.
            app = FirebaseApp.initializeApp(c, options);
            return app != null;
        } catch (RuntimeException e) {
            return false;
        }
    }

    /** True when a notification would actually show (permission given and notifications not switched off). */
    @UsedByGodot
    public boolean canNotify() {
        Context c = getContext();
        if (c == null) return false;
        if (Build.VERSION.SDK_INT >= 33
                && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            return false;
        }
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        return nm != null && nm.areNotificationsEnabled();
    }

    /** Android 13+: shows Android's "Allow notifications?" question. Answers with permission_result. */
    @UsedByGodot
    public void requestPermission() {
        final Activity a = getActivity();
        if (a == null) {
            emitSignal("permission_result", false);
            return;
        }
        if (Build.VERSION.SDK_INT < 33 || canNotify()) {
            emitSignal("permission_result", canNotify());
            return;
        }
        runOnUiThread(() -> a.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, ASK_NOTIFY));
    }

    @Override
    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        if (requestCode != ASK_NOTIFY) return;
        boolean granted = grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED;
        emitSignal("permission_result", granted);
    }

    /** Asks Firebase for this phone's push token. Error codes: "not_setup", "failed" (the game shows its own text). */
    @UsedByGodot
    public void getToken() {
        if (app == null) {
            emitSignal("token_ready", "", "not_setup");
            return;
        }
        try {
            FirebaseMessaging.getInstance().getToken().addOnCompleteListener(new OnCompleteListener<String>() {
                @Override
                public void onComplete(Task<String> task) {
                    String token = task.isSuccessful() ? task.getResult() : null;
                    if (token == null || token.isEmpty()) {
                        emitSignal("token_ready", "", "failed");
                    } else {
                        emitSignal("token_ready", token, "");
                    }
                }
            });
        } catch (RuntimeException e) {
            emitSignal("token_ready", "", "failed");
        }
    }
}
