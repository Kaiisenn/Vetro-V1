package com.kaiisenn.vitro.service

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.kaiisenn.vitro.data.profiler.DeviceProfiler
import com.kaiisenn.vitro.data.shizuku.ShizukuManager
import com.kaiisenn.vitro.data.tweak.PerformanceMode
import com.kaiisenn.vitro.data.tweak.TweakEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class ThermalGuardService : Service() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val channelId = "vitro_thermal_guard"

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, notification("Thermal Guard aktif · memantau suhu"))
        serviceScope.launch {
            while (isActive) {
                val temperature = DeviceProfiler.read(this@ThermalGuardService).batteryTemperatureC
                val preferences = getSharedPreferences("vitro", MODE_PRIVATE)
                val mode = preferences.getString("mode", PerformanceMode.BALANCED.name)
                val thermalGuardEnabled = preferences.getBoolean("thermal_guard", false)
                if (thermalGuardEnabled && temperature >= 43f && mode == PerformanceMode.BEAST.name) {
                    if (ShizukuManager.status.value == com.kaiisenn.vitro.data.shizuku.ShizukuStatus.Connected) {
                        val profile = DeviceProfiler.read(this@ThermalGuardService)
                        TweakEngine.applyMode(PerformanceMode.BALANCED, profile)
                        preferences.edit().putString("mode", PerformanceMode.BALANCED.name).apply()
                    }
                    updateNotification("Suhu ${temperature}°C · profil diturunkan ke Balanced")
                } else {
                    updateNotification(
                        if (thermalGuardEnabled) "Thermal Guard aktif · suhu ${temperature}°C"
                        else "OEM Game Space Guard aktif"
                    )
                }
                TweakEngine.maintainRefreshLock(this@ThermalGuardService)
                delay(15_000)
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onDestroy() {
        serviceScope.cancel()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(channelId, "Vitro Thermal Guard", NotificationManager.IMPORTANCE_LOW)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    private fun notification(message: String): Notification =
        NotificationCompat.Builder(this, channelId)
            .setSmallIcon(android.R.drawable.ic_lock_idle_charging)
            .setContentTitle("Vitro")
            .setContentText(message)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()

    private fun updateNotification(message: String) {
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification(message))
    }

    companion object {
        private const val NOTIFICATION_ID = 43
    }
}
