package com.afterhours.phone;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

/**
 * Shows a reminder notification when its alarm goes off (DATE-012). Tapping it opens the game,
 * where the "Are you okay?" card is waiting. The text is plain and discreet: it never names a date or a person.
 */
public class ReminderReceiver extends BroadcastReceiver {
    static final String ID = "afterhours_id";
    static final String TITLE = "afterhours_title";
    static final String BODY = "afterhours_body";
    static final String CHANNEL = "afterhours_check_in";

    @Override
    public void onReceive(Context c, Intent intent) {
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;
        int id = intent.getIntExtra(ID, 1);
        String title = intent.getStringExtra(TITLE);
        String body = intent.getStringExtra(BODY);
        if (title == null || title.isEmpty()) title = "AFTERHOURS";
        if (body == null) body = "";

        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel ch = new NotificationChannel(CHANNEL, "Safety check-in", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("The \"Are you okay?\" reminder you set before a date.");
            nm.createNotificationChannel(ch);
            b = new Notification.Builder(c, CHANNEL);
        } else {
            b = new Notification.Builder(c).setPriority(Notification.PRIORITY_HIGH);
        }
        b.setSmallIcon(c.getApplicationInfo().icon)
                .setContentTitle(title)
                .setContentText(body)
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_REMINDER)
                .setVisibility(Notification.VISIBILITY_PRIVATE);
        Intent open = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (open != null) {
            open.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            b.setContentIntent(PendingIntent.getActivity(c, id, open,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        }
        try {
            nm.notify(id, b.build());
        } catch (SecurityException e) {
            // Notifications not allowed on this phone: the in-app card still shows when the game opens.
        }
    }
}
