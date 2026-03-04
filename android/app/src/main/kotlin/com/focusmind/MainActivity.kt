package com.focusmind

import android.app.AppOpsManager
import android.app.usage.UsageStats
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.focusmind/usage_stats"
    private lateinit var usageStatsManager: UsageStatsManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> {
                    requestUsageStatsPermission()
                    result.success(true)
                }
                "hasPermission" -> {
                    result.success(hasUsageStatsPermission())
                }
                "getCurrentForegroundApp" -> {
                    result.success(getCurrentForegroundApp())
                }
                "getUsageStats" -> {
                    val startTime = call.argument<Long>("startTime") ?: 0L
                    val endTime = call.argument<Long>("endTime") ?: System.currentTimeMillis()
                    result.success(getUsageStats(startTime, endTime))
                }
                "getAppName" -> {
                    val packageName = call.argument<String>("packageName")
                    result.success(getAppName(packageName))
                }
                "getInstalledApps" -> {
                    result.success(getInstalledApps())
                }
                "getAppIcon" -> {
                    val packageName = call.argument<String>("packageName")
                    result.success(getAppIcon(packageName))
                }
                "startAppBlocking" -> {
                    val blockedPackages = call.argument<List<String>>("blockedPackages")
                    startAppBlocking(blockedPackages ?: emptyList())
                    result.success(true)
                }
                "stopAppBlocking" -> {
                    stopAppBlocking()
                    result.success(true)
                }
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    openAccessibilitySettings()
                    result.success(true)
                }
                "startBackgroundService" -> {
                    AppTrackingService.start(this)
                    result.success(true)
                }
                "stopBackgroundService" -> {
                    AppTrackingService.stop(this)
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Set method channel for AppBlockerService
        AppBlockerService.setMethodChannel(
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        )
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun requestUsageStatsPermission() {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
        startActivity(intent)
    }

    private fun getCurrentForegroundApp(): String? {
        val currentTime = System.currentTimeMillis()
        val stats = usageStatsManager.queryUsageStats(
            UsageStatsManager.INTERVAL_BEST,
            currentTime - 1000 * 60, // Last minute
            currentTime
        )

        if (stats.isNullOrEmpty()) return null

        // Get the most recently used app
        val sortedStats = stats.sortedByDescending { it.lastTimeUsed }
        return sortedStats.firstOrNull()?.packageName
    }

    private fun getUsageStats(startTime: Long, endTime: Long): List<Map<String, Any>> {
        val stats = usageStatsManager.queryUsageStats(
            UsageStatsManager.INTERVAL_BEST,
            startTime,
            endTime
        )

        if (stats.isNullOrEmpty()) return emptyList()

        return stats.filter { it.totalTimeInForeground > 0 }.map { stat ->
            mapOf(
                "packageName" to stat.packageName,
                "appName" to (getAppName(stat.packageName) ?: stat.packageName),
                "totalTimeInForeground" to stat.totalTimeInForeground,
                "firstTimeStamp" to stat.firstTimeStamp,
                "lastTimeStamp" to stat.lastTimeStamp,
                "lastTimeUsed" to stat.lastTimeUsed
            )
        }
    }

    private fun getAppName(packageName: String?): String? {
        if (packageName == null) return null
        
        return try {
            val appInfo = packageManager.getApplicationInfo(packageName, 0)
            packageManager.getApplicationLabel(appInfo).toString()
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }

    private fun getInstalledApps(): List<Map<String, Any>> {
        val packages = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
        
        return packages.filter { app ->
            // Filter out system apps
            (app.flags and ApplicationInfo.FLAG_SYSTEM) == 0
        }.map { app ->
            val iconBytes = try {
                getAppIconBytes(app.packageName)
            } catch (e: Exception) {
                null
            }
            
            mapOf(
                "packageName" to app.packageName,
                "appName" to packageManager.getApplicationLabel(app).toString(),
                "iconBytes" to iconBytes,
                "isSystemApp" to false
            )
        }
    }
    
    private fun getAppIcon(packageName: String?): ByteArray? {
        if (packageName == null) return null
        return getAppIconBytes(packageName)
    }
    
    private fun getAppIconBytes(packageName: String): ByteArray? {
        return try {
            val drawable = packageManager.getApplicationIcon(packageName)
            val bitmap = drawableToBitmap(drawable)
            
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }
    
    private fun drawableToBitmap(drawable: Drawable): Bitmap {
        if (drawable is BitmapDrawable) {
            return drawable.bitmap
        }
        
        val bitmap = Bitmap.createBitmap(
            drawable.intrinsicWidth.coerceAtLeast(1),
            drawable.intrinsicHeight.coerceAtLeast(1),
            Bitmap.Config.ARGB_8888
        )
        
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        
        return bitmap
    }
    
    private fun startAppBlocking(blockedPackages: List<String>) {
        AppBlockerService.setBlockedPackages(blockedPackages.toSet())
        AppBlockerService.startBlocking()
    }
    
    private fun stopAppBlocking() {
        AppBlockerService.stopBlocking()
    }
    
    private fun isAccessibilityServiceEnabled(): Boolean {
        val serviceName = "$packageName/${AppBlockerService::class.java.canonicalName}"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        )
        return enabledServices?.contains(serviceName) == true
    }
    
    private fun openAccessibilitySettings() {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
        startActivity(intent)
    }
}
