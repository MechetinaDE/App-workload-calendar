package ru.ritm.workloadcalendar

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

private const val CHANNEL_ID = "ritm_calendar_reminders"
private const val METHOD_CHANNEL = "ru.ritm.calendar/local"
private const val NOTIFICATION_PERMISSION_REQUEST = 4142

class MainActivity : FlutterActivity() {
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        createNotificationChannel(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences("ritm_local", Context.MODE_PRIVATE)
            when (call.method) {
                "read" -> result.success(prefs.getString("planner_state", null))
                "write" -> {
                    val saved = prefs.edit().putString("planner_state", call.argument<String>("value") ?: "{}").commit()
                    if (saved) result.success(null) else result.error("storage_error", "Не удалось записать локальные данные", null)
                }
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT < 33 || checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        permissionResult = result
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_PERMISSION_REQUEST)
                    }
                }
                "canScheduleExactAlarms" -> {
                    val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                    result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                            alarmManager.canScheduleExactAlarms()
                    )
                }
                "requestExactAlarmPermission" -> {
                    val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                        alarmManager.canScheduleExactAlarms()
                    ) {
                        result.success(null)
                    } else {
                        try {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                            result.success(null)
                        } catch (exception: Exception) {
                            result.error(
                                "exact_alarm_settings",
                                "Не удалось открыть настройки точных напоминаний",
                                exception.message
                            )
                        }
                    }
                }
                "schedule" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val at = call.argument<Long>("at") ?: 0L
                    val title = call.argument<String>("title") ?: "Напоминание"
                    val body = call.argument<String>("body") ?: "Событие скоро начнётся"
                    scheduleReminder(this, id, at, title, body)
                    val reminders = readReminders(prefs)
                    reminders.put(id.toString(), JSONObject().put("id", id).put("at", at).put("title", title).put("body", body))
                    prefs.edit().putString("reminders", reminders.toString()).apply()
                    result.success(null)
                }
                "cancel" -> {
                    val id = call.argument<Int>("id") ?: 0
                    cancelReminder(this, id)
                    val reminders = readReminders(prefs)
                    reminders.remove(id.toString())
                    prefs.edit().putString("reminders", reminders.toString()).apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFICATION_PERMISSION_REQUEST) {
            permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permissionResult = null
        }
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        val title = intent.getStringExtra("title") ?: "Напоминание"
        val body = intent.getStringExtra("body") ?: "Событие скоро начнётся"
        showReminder(context, id, title, body)
    }
}

class ReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != "android.intent.action.MY_PACKAGE_REPLACED") return
        val prefs = context.getSharedPreferences("ritm_local", Context.MODE_PRIVATE)
        val reminders = readReminders(prefs)
        val now = System.currentTimeMillis()
        val keys = reminders.keys()
        while (keys.hasNext()) {
            val item = reminders.optJSONObject(keys.next()) ?: continue
            val id = item.optInt("id")
            val at = item.optLong("at")
            if (at <= now) continue
            scheduleReminder(context, id, at, item.optString("title"), item.optString("body"))
        }
    }
}

private fun readReminders(prefs: android.content.SharedPreferences): JSONObject = try {
    JSONObject(prefs.getString("reminders", "{}") ?: "{}")
} catch (_: Exception) { JSONObject() }

private fun createNotificationChannel(context: Context) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(NotificationChannel(CHANNEL_ID, "Напоминания календаря", NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = "Напоминания о событиях и задачах"
        })
    }
}

private fun scheduleReminder(context: Context, id: Int, at: Long, title: String, body: String) {
    if (at <= System.currentTimeMillis()) return
    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    val pending = reminderPendingIntent(context, id, title, body)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        if (alarmManager.canScheduleExactAlarms()) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        } else {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
        }
    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
        alarmManager.setExact(AlarmManager.RTC_WAKEUP, at, pending)
    } else {
        alarmManager.set(AlarmManager.RTC_WAKEUP, at, pending)
    }
}

private fun cancelReminder(context: Context, id: Int) {
    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    alarmManager.cancel(reminderPendingIntent(context, id, "", ""))
}

private fun reminderPendingIntent(context: Context, id: Int, title: String, body: String): PendingIntent {
    val intent = Intent(context, ReminderReceiver::class.java).putExtra("id", id).putExtra("title", title).putExtra("body", body)
    return PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
}

private fun showReminder(context: Context, id: Int, title: String, body: String) {
    if (Build.VERSION.SDK_INT >= 33 && context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
    createNotificationChannel(context)
    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(context, CHANNEL_ID) else Notification.Builder(context)
    val notification = builder.setSmallIcon(android.R.drawable.ic_popup_reminder).setContentTitle(title).setContentText(body).setAutoCancel(true).build()
    (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(id, notification)
}
