package com.focusmind

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent
import android.content.Intent
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodChannel

class AppBlockerService : AccessibilityService() {
    companion object {
        private var blockedPackages = setOf<String>()
        private var isBlocking = false
        private var methodChannel: MethodChannel? = null
        const val CHANNEL_ID = "app_blocker_channel"
        
        fun setBlockedPackages(packages: Set<String>) {
            blockedPackages = packages
        }
        
        fun startBlocking() {
            isBlocking = true
        }
        
        fun stopBlocking() {
            isBlocking = false
        }
        
        fun setMethodChannel(channel: MethodChannel) {
            methodChannel = channel
        }
    }
    
    override fun onServiceConnected() {
        super.onServiceConnected()
        createNotificationChannel()
    }
    
    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (!isBlocking) return
        
        // Only respond to window state changes (app launches)
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            val packageName = event.packageName?.toString() ?: return
            
            // Ignore our own app
            if (packageName == applicationContext.packageName) return
            
            // Ignore system UI and launcher
            if (packageName.contains("systemui") || 
                packageName.contains("launcher") ||
                packageName.contains("settings")) {
                return
            }
            
            // Check if app is blocked
            if (blockedPackages.contains(packageName)) {
                // Vibrate to provide haptic feedback
                vibrateDevice()
                
                // Send user back to home screen
                performGlobalAction(GLOBAL_ACTION_HOME)
                
                // Get app name
                val appName = getAppName(packageName)
                
                // Show notification
                showBlockedNotification(appName)
                
                // Log distraction to Flutter
                logDistraction(packageName, appName)
            }
        }
    }
    
    private fun vibrateDevice() {
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Modern vibration API
            vibrator.vibrate(VibrationEffect.createOneShot(200, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            // Legacy vibration API
            @Suppress("DEPRECATION")
            vibrator.vibrate(200)
        }
    }
    
    override fun onInterrupt() {
        // Required override
    }
    
    private fun getAppName(packageName: String): String {
        return try {
            val pm = applicationContext.packageManager
            val appInfo = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(appInfo).toString()
        } catch (e: Exception) {
            packageName
        }
    }
    
    private fun showBlockedNotification(appName: String) {
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle("🚫 App Blocked")
            .setContentText("$appName is blocked during Focus Mode")
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText("$appName is blocked during your study session. Stay focused!"))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setVibrate(longArrayOf(0, 200, 100, 200)) // Vibration pattern
            .build()
        
        notificationManager.notify(System.currentTimeMillis().toInt(), notification)
    }
    
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "App Blocking Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications when apps are blocked during study sessions"
            }
            
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun logDistraction(packageName: String, appName: String) {
        // Send to Flutter via method channel
        methodChannel?.invokeMethod("onDistractionDetected", mapOf(
            "packageName" to packageName,
            "appName" to appName,
            "timestamp" to System.currentTimeMillis()
        ))
    }
}
