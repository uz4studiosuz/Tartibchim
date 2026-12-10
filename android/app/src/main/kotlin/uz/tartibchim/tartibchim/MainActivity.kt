package uz.tartibchim.tartibchim

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tartibchim/system").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> result.success(
                        mapOf(
                            "serviceOn" to Blocker.serviceOn(this),
                            "apps" to Blocker.apps(this).toList(),
                            "enabled" to Blocker.enabled(this),
                            "until" to Blocker.until(this),
                            "limits" to Blocker.limits(this),
                            "schedOn" to Blocker.schedOn(this),
                            "schedFrom" to Blocker.schedFrom(this),
                            "schedTo" to Blocker.schedTo(this),
                            "schedApps" to Blocker.schedApps(this).toList(),
                            "softApps" to Blocker.softApps(this).toList(),
                            "softLeft" to Blocker.softLeft(this),
                            "usage" to Blocker.limits(this).keys.associateWith { Blocker.usedSeconds(this, it) },
                            "today" to Blocker.countToday(this),
                            "total" to Blocker.total(this),
                            "battery" to batteryIgnored(),
                            "sdk" to Build.VERSION.SDK_INT,
                        ),
                    )
                    "alarmSave" -> {
                        Alarm.save(
                            this,
                            call.argument<Boolean>("on") ?: false,
                            (call.argument<Number>("wake") ?: 360).toInt(),
                            (call.argument<Number>("rest") ?: 420).toInt(),
                            (call.argument<List<Number>>("days") ?: emptyList()).map { it.toInt() },
                            (call.argument<Number>("reps") ?: 10).toInt(),
                            call.argument<String>("mode") ?: "auto",
                        )
                        result.success(Alarm.next(this))
                    }
                    "alarmStatus" -> {
                        val nm = getSystemService(android.app.NotificationManager::class.java)
                        result.success(
                            mapOf(
                                "next" to Alarm.next(this),
                                "last" to Alarm.lastDismiss(this),
                                "camera" to (checkSelfPermission(android.Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED),
                                "fullScreen" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
                                "xiaomi" to Build.MANUFACTURER.equals("xiaomi", true),
                            ),
                        )
                    }
                    "alarmTest" -> {
                        val i = Intent(this, AlarmService::class.java).putExtra("test", true)
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                        result.success(null)
                    }
                    "requestCamera" -> {
                        requestPermissions(arrayOf(android.Manifest.permission.CAMERA), 41)
                        result.success(null)
                    }
                    "openFullScreen" -> {
                        if (Build.VERSION.SDK_INT >= 34) {
                            startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                        }
                        result.success(null)
                    }
                    "openAutostart" -> {
                        val tries = listOf(
                            Intent().setClassName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")),
                        )
                        for (t in tries) {
                            try { startActivity(t.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); break } catch (_: Exception) {}
                        }
                        result.success(null)
                    }
                    "save" -> {
                        val raw = call.argument<Map<String, Any>>("limits") ?: emptyMap()
                        val cfg = Blocker.Config(
                            apps = (call.argument<List<String>>("apps") ?: emptyList()).toSet(),
                            enabled = call.argument<Boolean>("enabled") ?: false,
                            until = (call.argument<Number>("until") ?: 0).toLong(),
                            limits = raw.mapValues { (it.value as Number).toInt() },
                            schedOn = call.argument<Boolean>("schedOn") ?: false,
                            schedFrom = (call.argument<Number>("schedFrom") ?: 1350).toInt(),
                            schedTo = (call.argument<Number>("schedTo") ?: 360).toInt(),
                            schedApps = (call.argument<List<String>>("schedApps") ?: emptyList()).toSet(),
                            softApps = (call.argument<List<String>>("softApps") ?: emptyList()).toSet(),
                        )
                        result.success(Blocker.save(this, cfg))
                    }
                    "apps" -> result.success(installedApps())
                    "openAccessibility" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    }
                    "openAppInfo" -> {
                        startActivity(
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        result.success(true)
                    }
                    "requestBattery" -> {
                        @Suppress("BatteryLife")
                        val i = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))
                        startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ERR", e.message, null)
            }
        }
    }

    private fun batteryIgnored(): Boolean {
        val pm = getSystemService(POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun installedApps(): List<Map<String, String>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val list = if (Build.VERSION.SDK_INT >= 33) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }
        return list
            .map { it.activityInfo.packageName to it.loadLabel(pm).toString() }
            .filter { it.first != packageName }
            .distinctBy { it.first }
            .sortedBy { it.second.lowercase() }
            .map { mapOf("pkg" to it.first, "label" to it.second) }
    }
}
