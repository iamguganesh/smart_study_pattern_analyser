package com.focusmind

import android.app.Service
import android.content.Intent
import android.os.IBinder
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.os.Build
import androidx.core.app.NotificationCompat
import android.app.usage.UsageStatsManager
import android.app.usage.UsageStats
import android.content.Context
import kotlinx.coroutines.*
import java.util.*

/**
 * Background Foreground Service for continuous app usage tracking
 * Runs even when app is closed/minimized
 */
class AppTrackingService : Service() {
    
    private val serviceScope = CoroutineScope(Dispatchers.Default + Job())
    private var isTracking = false
    
    companion object {
        const val CHANNEL_ID = "app_tracking_channel"
        const val NOTIFICATION_ID = 1001
        
        fun start(context: Context) {
            val intent = Intent(context, AppTrackingService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun stop(context: Context) {
            val intent = Intent(context, AppTrackingService::class.java)
            context.stopService(intent)
        }
    }
    
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Start foreground service with persistent notification
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Smart Study Pattern")
            .setContentText("Tracking app usage in background")
            .setSmallIcon(android.R.drawable.ic_menu_info_details)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .build()
        
        startForeground(NOTIFICATION_ID, notification)
        
        // Start tracking
        startTracking()
        
        return START_STICKY // Restart if killed
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    override fun onDestroy() {
        super.onDestroy()
        isTracking = false
        serviceScope.cancel()
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "App Tracking Service",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Continuous app usage tracking"
            }
            
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }
    
    private fun startTracking() {
        if (isTracking) return
        isTracking = true
        
        serviceScope.launch {
            while (isTracking) {
                try {
                    trackCurrentApp()
                    delay(5000) // Check every 5 seconds
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }
    }
    
    private fun trackCurrentApp() {
        try {
            val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val endTime = System.currentTimeMillis()
            val startTime = endTime - 10000 // Last 10 seconds
            
            val usageStatsList = usageStatsManager.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                startTime,
                endTime
            )
            
            if (usageStatsList != null && usageStatsList.isNotEmpty()) {
                // Get most recently used app
                val recentApp = usageStatsList.maxByOrNull { it.lastTimeUsed }
                
                if (recentApp != null) {
                    // Send data to Flutter via MethodChannel
                    // This will be handled by MainActivity
                    sendAppUsageToFlutter(recentApp.packageName, recentApp.totalTimeInForeground)
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
    
    private fun sendAppUsageToFlutter(packageName: String, duration: Long) {
        // Store in SharedPreferences for Flutter to read
        val prefs = getSharedPreferences("app_tracking", Context.MODE_PRIVATE)
        prefs.edit().apply {
            putString("last_app", packageName)
            putLong("last_duration", duration)
            putLong("last_timestamp", System.currentTimeMillis())
            apply()
        }
    }
}
