package com.kaiisenn.vitro.data.profiler

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.os.BatteryManager
import android.os.Build
import android.view.Display
import android.view.WindowManager

enum class DeviceTier(val title: String, val renderScale: Float, val description: String) {
    TIER_1("Tier 1 · Low-end", 0.75f, "Efisiensi tinggi · animasi minimal"),
    TIER_2("Tier 2 · Mid-range", 0.85f, "Render seimbang · refresh rate maksimal"),
    TIER_3("Tier 3 · Flagship", 1.0f, "Performa penuh · skala native")
}

data class DeviceProfile(
    val chipset: String,
    val totalRamGb: Float,
    val availableRamGb: Float,
    val currentRefreshRate: Float,
    val maxRefreshRate: Float,
    val batteryTemperatureC: Float,
    val tier: DeviceTier
)

object DeviceProfiler {
    fun read(context: Context): DeviceProfile {
        val memoryInfo = ActivityManager.MemoryInfo()
        (context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(memoryInfo)
        val totalRam = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN) {
            memoryInfo.totalMem / 1024f / 1024f / 1024f
        } else {
            4f
        }
        val availableRam = memoryInfo.availMem / 1024f / 1024f / 1024f
        val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.display ?: windowManager.defaultDisplay
        } else {
            windowManager.defaultDisplay
        }
        val maxRefresh = display.supportedModes.maxOfOrNull(Display.Mode::getRefreshRate)
            ?: display.refreshRate
        val currentRefresh = display.refreshRate
        val batteryIntent = context.registerReceiver(null, android.content.IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val temperature = (batteryIntent?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0) / 10f
        val chipset = identifyChipset()
        val tier = when {
            totalRam <= 4f -> DeviceTier.TIER_1
            totalRam >= 12f -> DeviceTier.TIER_3
            else -> DeviceTier.TIER_2
        }
        return DeviceProfile(chipset, totalRam, availableRam, currentRefresh, maxRefresh, temperature, tier)
    }

    private fun identifyChipset(): String {
        val soc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) Build.SOC_MODEL else ""
        val hardware = Build.HARDWARE.orEmpty()
        val source = listOf(soc, hardware, Build.MANUFACTURER.orEmpty()).joinToString(" ").trim()
        val lower = source.lowercase()
        val family = when {
            "mediatek" in lower || "mt" in lower || "dimensity" in lower || "helio" in lower -> "MediaTek"
            "qcom" in lower || "qualcomm" in lower || "snapdragon" in lower -> "Snapdragon"
            "exynos" in lower -> "Exynos"
            "unisoc" in lower || "ums" in lower || "sc986" in lower -> "Unisoc"
            else -> null
        }
        if (!soc.isNullOrBlank() && soc != "unknown") {
            return when {
                family != null && !soc.contains(family, ignoreCase = true) -> "$family $soc"
                else -> soc
            }
        }
        return when {
            family != null -> "$family · $hardware"
            else -> "${Build.MANUFACTURER} · $hardware"
        }.trim(' ', '·')
    }
}
