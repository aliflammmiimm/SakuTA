package com.example.sakuta

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import java.util.Calendar

class SakutaReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_ENABLED, false)
        val hour = prefs.getInt(KEY_HOUR, 20)
        val minute = prefs.getInt(KEY_MINUTE, 0)

        when (intent?.action) {
            Intent.ACTION_BOOT_COMPLETED -> {
                if (enabled) {
                    scheduleNext(context, hour, minute)
                }
            }
            ACTION_DAILY_REMINDER -> {
                if (!enabled) return
                showNotification(context)
                scheduleNext(context, hour, minute)
            }
        }
    }

    private fun showNotification(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        ensureChannel(manager)

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val contentPendingIntent = PendingIntent.getActivity(context, 401, openIntent, flags)

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_sakuta)
            .setColor(0xFF7BA3C4.toInt())
            .setContentTitle("Waktunya cek jatah hari ini!")
            .setContentText("Ada pengeluaran tunai yang belum dicatat? Yuk simpan di SakuTA.")
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setContentIntent(contentPendingIntent)
            .build()

        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // Izin POST_NOTIFICATIONS belum diberikan oleh pengguna.
        }
    }

    private fun ensureChannel(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Pengingat Catat Harian",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "Pengingat harian untuk mencatat pengeluaran tunai di SakuTA"
            }
            manager.createNotificationChannel(channel)
        }
    }

    companion object {
        const val ACTION_DAILY_REMINDER = "com.example.sakuta.ACTION_DAILY_REMINDER"
        private const val CHANNEL_ID = "sakuta_daily_reminder"
        private const val NOTIFICATION_ID = 7001
        private const val REQUEST_CODE = 7002

        private const val PREFS_NAME = "sakuta_native_prefs"
        private const val KEY_ENABLED = "daily_reminder_enabled"
        private const val KEY_HOUR = "daily_reminder_hour"
        private const val KEY_MINUTE = "daily_reminder_minute"

        fun setReminder(context: Context, enabled: Boolean, hour: Int, minute: Int) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putBoolean(KEY_ENABLED, enabled)
                .putInt(KEY_HOUR, hour)
                .putInt(KEY_MINUTE, minute)
                .apply()

            if (enabled) {
                scheduleNext(context, hour, minute)
            } else {
                cancel(context)
            }
        }

        fun scheduleNext(context: Context, hour: Int, minute: Int) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pendingIntent = buildPendingIntent(context)

            val calendar = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis() + 5_000L) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.set(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent,
                )
            }
        }

        fun cancel(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(buildPendingIntent(context))
        }

        private fun buildPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, SakutaReminderReceiver::class.java).apply {
                action = ACTION_DAILY_REMINDER
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            return PendingIntent.getBroadcast(context, REQUEST_CODE, intent, flags)
        }
    }
}
