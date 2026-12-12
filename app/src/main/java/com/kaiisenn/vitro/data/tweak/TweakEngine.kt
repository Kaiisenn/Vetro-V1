package com.kaiisenn.vitro.data.tweak

import android.content.Context
import com.kaiisenn.vitro.data.profiler.DeviceProfile
import com.kaiisenn.vitro.data.profiler.DeviceTier
import com.kaiisenn.vitro.data.shizuku.CommandResult
import com.kaiisenn.vitro.data.shizuku.ShizukuManager

enum class PerformanceMode(val title: String, val animationScale: Float, val renderScale: Float) {
    ECO("Eco", 0f, 0.75f),
    BALANCED("Balanced", 0.5f, 0.85f),
    BEAST("Beast", 1f, 1f)
}

object TweakEngine {
    private val animationSettings = listOf(
        "window_animation_scale",
        "transition_animation_scale",
        "animator_duration_scale"
    )

    suspend fun applyMode(
        mode: PerformanceMode,
        profile: DeviceProfile,
        packageNames: List<String> = emptyList()
    ): CommandResult {
        val commands = mutableListOf<String>()
        val animationScale = if (profile.tier == DeviceTier.TIER_1) 0f else mode.animationScale
        animationSettings.forEach { key ->
            commands += "settings put global $key $animationScale"
        }
        commands += when (mode) {
            PerformanceMode.ECO -> "settings put global low_power 1"
            PerformanceMode.BALANCED -> "settings put global low_power 0"
            PerformanceMode.BEAST -> "settings put global low_power 0"
        }
        if (profile.tier == DeviceTier.TIER_3) {
            packageNames.filter { it.matches(Regex("[A-Za-z0-9_.]+")) }.forEach { packageName ->
                val gameMode = if (mode == PerformanceMode.BEAST) "performance" else "standard"
                commands += "cmd game mode $gameMode $packageName"
            }
        }
        if (profile.tier == DeviceTier.TIER_1) {
            commands += "settings put global background_process_limit 2"
        } else {
            commands += "settings put global background_process_limit -1"
        }
        if (profile.tier == DeviceTier.TIER_2) {
            commands += "settings put global peak_refresh_rate ${profile.maxRefreshRate.toInt()}"
            commands += "settings put system peak_refresh_rate ${profile.maxRefreshRate}"
            commands += "settings put system min_refresh_rate ${profile.maxRefreshRate}"
        }
        return run(commands)
    }

    suspend fun lockMaxRefresh(profile: DeviceProfile): CommandResult {
        val hz = profile.maxRefreshRate.coerceAtLeast(60f)
        return run(
            listOf(
                "settings put system peak_refresh_rate $hz",
                "settings put system min_refresh_rate $hz"
            )
        )
    }

    suspend fun applyGameScale(packageName: String, scale: Float): CommandResult {
        if (!packageName.matches(Regex("[A-Za-z0-9_.]+"))) {
            return CommandResult(1, "", "Invalid package name")
        }
        val factor = when (scale) {
            0.70f -> "0.70"
            0.85f -> "0.85"
            1.0f -> "1.0"
            else -> return CommandResult(1, "", "Unsupported render scale")
        }
        return run(
            listOf(
                "cmd game downscale $packageName $factor",
                "device_config put game_overlay $packageName mode=2,downscaleFactor=$factor"
            ).joinToString(" || ")
        )
    }

    suspend fun compileApp(packageName: String): CommandResult {
        if (!packageName.matches(Regex("[A-Za-z0-9_.]+"))) {
            return CommandResult(1, "", "Invalid package name")
        }
        return ShizukuManager.runShellCommand("cmd package compile -m speed-profile -f $packageName")
    }

    suspend fun maintainRefreshLock(context: Context) {
        val preferences = context.getSharedPreferences("vitro", Context.MODE_PRIVATE)
        if (!preferences.getBoolean("oem_guard", false)) return
        val hz = preferences.getFloat("max_refresh_rate", 60f)
        run(
            listOf(
                "settings put system peak_refresh_rate $hz",
                "settings put system min_refresh_rate $hz"
            )
        )
    }

    private suspend fun run(commands: List<String>): CommandResult =
        ShizukuManager.runShellCommand(commands.joinToString(" && "))

    private suspend fun run(command: String): CommandResult =
        ShizukuManager.runShellCommand(command)
}
