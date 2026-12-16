package com.amiros.amir_os

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Locale
import org.json.JSONObject

/**
 * AMIR OS Android host.
 *
 * Exposes three channels:
 *   com.amiros.amir_os/apps    — query / search / launch installed apps
 *   com.amiros.amir_os/alarms  — real AlarmManager reminders + notifications
 *   com.amiros.amir_os/system  — launcher role helpers
 *
 * Package visibility uses a `<queries>` element (never QUERY_ALL_PACKAGES),
 * so no unnecessary permission is requested.
 */
class MainActivity : FlutterActivity() {

    private val appsChannel = "com.amiros.amir_os/apps"
    private val alarmsChannel = "com.amiros.amir_os/alarms"
    private val systemChannel = "com.amiros.amir_os/system"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        createReminderChannel()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(true)
                    "getInstalledApps" -> result.success(getInstalledApps())
                    "launchApp" -> {
                        val pkg = call.arguments as? String
                        if (pkg.isNullOrEmpty()) {
                            result.success(false)
                        } else {
                            result.success(launchApp(pkg))
                        }
                    }
                    "openAppInfo" -> {
                        val pkg = call.arguments as? String
                        if (pkg.isNullOrEmpty()) result.success(false)
                        else result.success(openAppInfo(pkg))
                    }
                    "uninstallApp" -> {
                        val pkg = call.arguments as? String
                        if (pkg.isNullOrEmpty()) result.success(false)
                        else result.success(uninstallApp(pkg))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, systemChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isDefaultLauncher" -> result.success(isDefaultLauncher())
                    "openHomeSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "openDefaultLauncherSettings" -> {
                        result.success(openDefaultLauncherSettings())
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, alarmsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args == null) {
                            result.error("bad_args", "missing payload", null)
                        } else {
                            result.success(scheduleAlarm(args))
                        }
                    }
                    "cancel" -> {
                        val id = call.arguments as? Int
                        if (id == null) result.success(false)
                        else result.success(cancelAlarm(id))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // ------------------------------------------------------- app drawer

    private fun launcherIntent(): Intent =
        Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)

    private fun getInstalledApps(): List<Map<String, Any?>> {
        val pm = packageManager
        val resolveInfos: List<ResolveInfo> = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(
                    launcherIntent(),
                    PackageManager.ResolveInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(launcherIntent(), 0)
            }
        } catch (e: SecurityException) {
            emptyList()
        }

        val seen = HashSet<String>()
        val out = ArrayList<HashMap<String, Any?>>()

        for (info in resolveInfos) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == packageName) continue
            if (!seen.add(pkg)) continue

            val label = try {
                info.loadLabel(pm)?.toString()?.trim().orEmpty()
            } catch (e: Exception) {
                ""
            }
            if (label.isEmpty()) continue

            val iconB64 = try {
                drawableToBase64(info.loadIcon(pm))
            } catch (e: Exception) {
                null
            }

            val item = HashMap<String, Any?>()
            item["packageName"] = pkg
            item["label"] = label
            item["launchable"] = true
            if (iconB64 != null) item["icon"] = iconB64
            out.add(item)
        }

        out.sortBy { (it["label"] as? String)?.lowercase(Locale.ROOT) ?: "" }
        return out
    }

    private fun drawableToBase64(drawable: Drawable?): String? {
        val bitmap = drawableToBitmap(drawable) ?: return null
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
        return android.util.Base64.encodeToString(
            stream.toByteArray(),
            android.util.Base64.NO_WRAP
        )
    }

    private fun drawableToBitmap(drawable: Drawable?): Bitmap? {
        if (drawable == null) return null
        if (drawable is BitmapDrawable) {
            drawable.bitmap?.let { return it }
        }
        val width = drawable.intrinsicWidth.takeIf { it > 0 } ?: 96
        val height = drawable.intrinsicHeight.takeIf { it > 0 } ?: 96
        return try {
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bitmap
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Opens the system "App info" screen for [pkg]. Launchers surface this on
     * a long-press; it is the only honest way to reach permissions, storage
     * and force-stop without shipping a permissions UI of our own.
     */
    private fun openAppInfo(pkg: String): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = android.net.Uri.parse("package:$pkg")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Hands the uninstall confirmation to the system. An ordinary app cannot
     * remove another package itself — asking Android to do it is the correct
     * behaviour, not a limitation to work around.
     */
    private fun uninstallApp(pkg: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_DELETE, android.net.Uri.parse("package:$pkg")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun launchApp(pkg: String): Boolean {
        return try {
            val intent = packageManager.getLaunchIntentForPackage(pkg)
            if (intent == null) false
            else {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                true
            }
        } catch (e: Exception) {
            false
        }
    }

    // -------------------------------------------------- launcher role

    private fun isDefaultLauncher(): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val resolve = packageManager.resolveActivity(intent, 0)
            resolve?.activityInfo?.packageName == packageName
        } catch (e: Exception) {
            false
        }
    }

    private fun openDefaultLauncherSettings(): Boolean {
        return try {
            // The Home settings screen is where the user picks the default
            // launcher on every Android version we support. This is used
            // instead of the role-management API so the app compiles against
            // any SDK level.
            startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
            true
        } catch (e: Exception) {
            false
        }
    }

    // -------------------------------------------------------- alarms

    private fun createReminderChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_REMINDERS,
                "یادآورها",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "یادآورهای کارها و رویدادهای AMIR OS"
                enableVibration(true)
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    private fun canScheduleExact(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(AlarmManager::class.java)
            return am.canScheduleExactAlarms()
        }
        return true
    }

    private fun scheduleAlarm(args: Map<*, *>): Boolean {
        val id = (args["id"] as? Number)?.toInt() ?: return false
        val title = args["title"] as? String ?: "AMIR OS"
        val body = args["body"] as? String ?: ""
        val atMillis = (args["at"] as? Number)?.toLong() ?: return false

        val am = getSystemService(AlarmManager::class.java)
        val intent = Intent(this, AlarmReceiver::class.java).apply {
            putExtra(EXTRA_ID, id)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pending = PendingIntent.getBroadcast(this, id, intent, flags)

        val triggerAt = if (atMillis > System.currentTimeMillis()) {
            atMillis
        } else {
            // Past times fall back to "now + 1s" so an immediate test works.
            System.currentTimeMillis() + 1000L
        }

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                if (canScheduleExact()) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                } else {
                    // Exact alarms denied by the user: fall back to inexact and
                    // tell the caller so the UI can say so honestly.
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                }
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAt, pending)
            }
            persistAlarm(id, title, body, triggerAt)
            canScheduleExact()
        } catch (e: SecurityException) {
            try {
                am.set(AlarmManager.RTC_WAKEUP, triggerAt, pending)
                persistAlarm(id, title, body, triggerAt)
            } catch (e2: Exception) {
                // ignore — the in-app reminder list still shows the item
            }
            false
        } catch (e: Exception) {
            false
        }
    }

    private fun cancelAlarm(id: Int): Boolean {
        return try {
            val am = getSystemService(AlarmManager::class.java)
            val intent = Intent(this, AlarmReceiver::class.java)
            val flags =
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val pending = PendingIntent.getBroadcast(this, id, intent, flags)
            am.cancel(pending)
            pending.cancel()
            forgetAlarm(id)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun persistAlarm(id: Int, title: String, body: String, at: Long) {
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(KEY_ALARMS, "{}") ?: "{}"
        val obj = JSONObject(json)
        val entry = JSONObject().apply {
            put("title", title)
            put("body", body)
            put("at", at)
        }
        obj.put(id.toString(), entry)
        prefs.edit().putString(KEY_ALARMS, obj.toString()).apply()
    }

    private fun forgetAlarm(id: Int) {
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(KEY_ALARMS, "{}") ?: "{}"
        val obj = JSONObject(json)
        obj.remove(id.toString())
        prefs.edit().putString(KEY_ALARMS, obj.toString()).apply()
    }

    companion object {
        const val CHANNEL_REMINDERS = "amir_os_reminders"
        const val EXTRA_ID = "amir.id"
        const val EXTRA_TITLE = "amir.title"
        const val EXTRA_BODY = "amir.body"
        const val PREFS = "amir_os_alarms"
        const val KEY_ALARMS = "pending"
    }
}

/**
 * Fires when an AlarmManager reminder comes due and posts a real system
 * notification (respecting POST_NOTIFICATIONS and channel importance).
 */
class AlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(MainActivity.EXTRA_ID, 0)
        val title = intent.getStringExtra(MainActivity.EXTRA_TITLE) ?: "AMIR OS"
        val body = intent.getStringExtra(MainActivity.EXTRA_BODY) ?: ""

        // Forget it first so a reboot does not resurrect a fired alarm.
        val prefs = context.getSharedPreferences(MainActivity.PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(MainActivity.KEY_ALARMS, "{}") ?: "{}"
        try {
            val obj = JSONObject(json)
            obj.remove(id.toString())
            prefs.edit().putString(MainActivity.KEY_ALARMS, obj.toString()).apply()
        } catch (e: Exception) {
            // ignore
        }

        val openApp = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        val contentIntent = PendingIntent.getActivity(
            context,
            id,
            openApp ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, MainActivity.CHANNEL_REMINDERS)
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS)
                    == android.content.pm.PackageManager.PERMISSION_GRANTED
                ) {
                    NotificationManagerCompat.from(context).notify(id, notification)
                }
            } else {
                NotificationManagerCompat.from(context).notify(id, notification)
            }
        } catch (e: SecurityException) {
            // Notifications denied — nothing to do, honest no-op.
        }
    }
}

/**
 * Restores pending alarms after a device reboot (alarms do not survive it).
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_LOCKED_BOOT_COMPLETED
        ) return

        val prefs = context.getSharedPreferences(MainActivity.PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(MainActivity.KEY_ALARMS, "{}") ?: "{}"
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        try {
            val obj = JSONObject(json)
            val now = System.currentTimeMillis()
            for (key in obj.keys()) {
                val entry = obj.getJSONObject(key)
                val at = entry.optLong("at", 0L)
                if (at <= now) continue
                val id = key.toIntOrNull() ?: continue
                val i = Intent(context, AlarmReceiver::class.java).apply {
                    putExtra(MainActivity.EXTRA_ID, id)
                    putExtra(MainActivity.EXTRA_TITLE, entry.optString("title"))
                    putExtra(MainActivity.EXTRA_BODY, entry.optString("body"))
                }
                val pending = PendingIntent.getBroadcast(
                    context, id, i,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                    } else {
                        am.set(AlarmManager.RTC_WAKEUP, at, pending)
                    }
                } catch (e: SecurityException) {
                    am.set(AlarmManager.RTC_WAKEUP, at, pending)
                }
            }
        } catch (e: Exception) {
            // ignore malformed store
        }
    }
}
