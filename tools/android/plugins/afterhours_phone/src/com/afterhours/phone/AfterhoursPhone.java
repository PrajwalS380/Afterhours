package com.afterhours.phone;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * AfterhoursPhone (DATE-012, D-1208): phone features the game asks for by name.
 * Today: a local reminder for the date check-in ("Are you okay?") that shows even while the app is closed.
 * The reminder lives only on this phone (AlarmManager). Nothing goes to a server; no location is read.
 * Called from GDScript through Engine.get_singleton("AfterhoursPhone") (game/social/phone_reminders.gd).
 */
public class AfterhoursPhone extends GodotPlugin {
    static final int ASK_NOTIFY = 7311;

    public AfterhoursPhone(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "AfterhoursPhone";
    }

    /** Version of this plugin's method list, so the game can tell an old plugin from a new one. */
    @UsedByGodot
    public int version() {
        return 1;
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
        return nm != null && (Build.VERSION.SDK_INT < 24 || nm.areNotificationsEnabled());
    }

    /** Shows Android's own "Allow notifications?" question (Android 13+). Does nothing on older phones. */
    @UsedByGodot
    public void askNotify() {
        final Activity a = getActivity();
        if (a == null || Build.VERSION.SDK_INT < 33) return;
        runOnUiThread(() -> a.requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, ASK_NOTIFY));
    }

    /**
     * Schedules reminder `id` at `atUnixS` (seconds). Replaces an earlier reminder with the same id.
     * Uses an inexact, battery-friendly alarm: Android may deliver it a few minutes late in deep sleep,
     * which is fine for a check-in (the in-app card is the main path). Returns false if it could not be set.
     */
    @UsedByGodot
    public boolean scheduleReminder(int id, long atUnixS, String title, String body) {
        Context c = getContext();
        if (c == null) return false;
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return false;
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atUnixS * 1000L, pending(c, id, title, body));
        return true;
    }

    /** Cancels reminder `id` (and removes it from the notification shade if it is showing). */
    @UsedByGodot
    public void cancelReminder(int id) {
        Context c = getContext();
        if (c == null) return;
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        if (am != null) am.cancel(pending(c, id, "", ""));
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) nm.cancel(id);
    }

    static PendingIntent pending(Context c, int id, String title, String body) {
        Intent i = new Intent(c, ReminderReceiver.class);
        i.putExtra(ReminderReceiver.ID, id);
        i.putExtra(ReminderReceiver.TITLE, title);
        i.putExtra(ReminderReceiver.BODY, body);
        return PendingIntent.getBroadcast(c, id, i, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }
}
