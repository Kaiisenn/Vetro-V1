#!/usr/bin/env bash
set -euo pipefail

mkdir -p app/src/main/java/com/kaiisenn/vitro/data/profiler \
  app/src/main/java/com/kaiisenn/vitro/data/shizuku \
  app/src/main/java/com/kaiisenn/vitro/data/tweak \
  app/src/main/java/com/kaiisenn/vitro/service \
  app/src/main/java/com/kaiisenn/vitro/ui/components \
  app/src/main/java/com/kaiisenn/vitro/ui/theme \
  app/src/main/res/values \
  .github/workflows \
  gradle

cat << 'EOF' > settings.gradle.kts
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "Vitro"
include(":app")
EOF

cat << 'EOF' > build.gradle.kts
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.compose) apply false
}
EOF

cat << 'EOF' > gradle/libs.versions.toml
[versions]
agp = "8.7.3"
kotlin = "2.0.21"
compose-bom = "2024.12.01"
activity-compose = "1.9.3"
core-ktx = "1.15.0"
lifecycle = "2.8.7"
shizuku = "13.1.5"

[libraries]
androidx-core-ktx = { module = "androidx.core:core-ktx", version.ref = "core-ktx" }
androidx-activity-compose = { module = "androidx.activity:activity-compose", version.ref = "activity-compose" }
androidx-lifecycle-runtime-ktx = { module = "androidx.lifecycle:lifecycle-runtime-ktx", version.ref = "lifecycle" }
androidx-lifecycle-runtime-compose = { module = "androidx.lifecycle:lifecycle-runtime-compose", version.ref = "lifecycle" }
androidx-compose-bom = { module = "androidx.compose:compose-bom", version.ref = "compose-bom" }
androidx-compose-ui = { module = "androidx.compose.ui:ui" }
androidx-compose-ui-graphics = { module = "androidx.compose.ui:ui-graphics" }
androidx-compose-ui-tooling-preview = { module = "androidx.compose.ui:ui-tooling-preview" }
androidx-compose-material3 = { module = "androidx.compose.material3:material3" }
androidx-compose-material-icons-extended = { module = "androidx.compose.material:material-icons-extended" }
androidx-compose-ui-tooling = { module = "androidx.compose.ui:ui-tooling" }
shizuku-api = { module = "dev.rikka.shizuku:api", version.ref = "shizuku" }
shizuku-provider = { module = "dev.rikka.shizuku:provider", version.ref = "shizuku" }

[plugins]
android-application = { id = "com.android.application", version.ref = "agp" }
kotlin-android = { id = "org.jetbrains.kotlin.android", version.ref = "kotlin" }
kotlin-compose = { id = "org.jetbrains.kotlin.plugin.compose", version.ref = "kotlin" }
EOF

cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx3g -Dfile.encoding=UTF-8
org.gradle.parallel=true
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF

cat << 'EOF' > app/build.gradle.kts
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

android {
    namespace = "com.kaiisenn.vitro"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.kaiisenn.vitro"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }

    buildFeatures {
        compose = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons.extended)
    implementation(libs.shizuku.api)
    implementation(libs.shizuku.provider)
    debugImplementation(libs.androidx.compose.ui.tooling)
}
EOF

cat << 'EOF' > app/src/main/AndroidManifest.xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" />

    <application
        android:allowBackup="false"
        android:label="Vitro"
        android:supportsRtl="true"
        android:theme="@style/Theme.Vitro">
        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".service.ThermalGuardService"
            android:exported="false"
            android:foregroundServiceType="specialUse">
            <property
                android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                android:value="Monitors device battery temperature and applies the user's selected performance profile." />
        </service>

        <provider
            android:name="rikka.shizuku.ShizukuProvider"
            android:authorities="${applicationId}.shizuku"
            android:exported="true"
            android:multiprocess="false"
            android:permission="android.permission.INTERACT_ACROSS_USERS_FULL" />
    </application>
</manifest>
EOF

cat << 'EOF' > app/src/main/res/values/styles.xml
<resources>
    <style name="Theme.Vitro" parent="android:style/Theme.Material.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:colorAccent">#71E8F4</item>
        <item name="android:windowLightStatusBar">false</item>
        <item name="android:statusBarColor">#050507</item>
        <item name="android:navigationBarColor">#050507</item>
        <item name="android:windowActionModeOverlay">true</item>
    </style>
</resources>
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/data/shizuku/ShizukuManager.kt
package com.kaiisenn.vitro.data.shizuku

import android.content.Context
import android.content.pm.PackageManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import rikka.shizuku.Shizuku

data class CommandResult(val exitCode: Int, val stdout: String, val stderr: String) {
    val isSuccess: Boolean get() = exitCode == 0
}

sealed interface ShizukuStatus {
    data object NotInstalled : ShizukuStatus
    data object BinderDead : ShizukuStatus
    data object PermissionRequired : ShizukuStatus
    data object Connected : ShizukuStatus
}

object ShizukuManager {
    private const val REQUEST_CODE = 7201

    private val _status = kotlinx.coroutines.flow.MutableStateFlow<ShizukuStatus>(ShizukuStatus.NotInstalled)
    val status: kotlinx.coroutines.flow.StateFlow<ShizukuStatus> = _status
    @Volatile
    private var appContext: Context? = null

    private val binderReceivedListener = Shizuku.OnBinderReceivedListener { refreshStatus() }
    private val binderDeadListener = Shizuku.OnBinderDeadListener { _status.value = ShizukuStatus.BinderDead }
    private val permissionResultListener =
        Shizuku.OnRequestPermissionResultListener { requestCode, _ ->
            if (requestCode == REQUEST_CODE) refreshStatus()
        }

    fun start(context: Context) {
        appContext = context.applicationContext
        Shizuku.addBinderReceivedListenerSticky(binderReceivedListener)
        Shizuku.addBinderDeadListener(binderDeadListener)
        Shizuku.addRequestPermissionResultListener(permissionResultListener)
        refreshStatus()
    }

    fun stop() {
        Shizuku.removeBinderReceivedListener(binderReceivedListener)
        Shizuku.removeBinderDeadListener(binderDeadListener)
        Shizuku.removeRequestPermissionResultListener(permissionResultListener)
    }

    fun requestPermission() {
        try {
            if (!Shizuku.pingBinder()) {
                refreshStatus()
            } else if (Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED) {
                _status.value = ShizukuStatus.Connected
            } else {
                Shizuku.requestPermission(REQUEST_CODE)
            }
        } catch (_: IllegalStateException) {
            _status.value = ShizukuStatus.BinderDead
        }
    }

    fun refreshStatus() {
        _status.value = when {
            !isShizukuInstalled() -> ShizukuStatus.NotInstalled
            !Shizuku.pingBinder() -> ShizukuStatus.BinderDead
            Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED ->
                ShizukuStatus.Connected
            else -> ShizukuStatus.PermissionRequired
        }
    }

    private fun isShizukuInstalled(): Boolean {
        val context = appContext ?: return false
        return try {
            context.packageManager.getPackageInfo("moe.shizuku.privileged.api", 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    suspend fun runShellCommand(command: String): CommandResult = withContext(Dispatchers.IO) {
        if (_status.value != ShizukuStatus.Connected) {
            return@withContext CommandResult(1, "", "Shizuku permission is not granted")
        }
        try {
            val method = Shizuku::class.java.getDeclaredMethod(
                "newProcess",
                Array<String>::class.java,
                Array<String>::class.java,
                String::class.java
            ).apply { isAccessible = true }
            val process = method.invoke(
                null,
                *arrayOf<Any?>(arrayOf("sh", "-c", command), null, null)
            ) as? Process ?: error("Shizuku returned an invalid process")
            val stdout = process.inputStream.bufferedReader().use { it.readText() }
            val stderr = process.errorStream.bufferedReader().use { it.readText() }
            val exitCode = process.waitFor()
            CommandResult(exitCode, stdout, stderr)
        } catch (exception: Exception) {
            CommandResult(1, "", exception.message ?: exception.javaClass.simpleName)
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/data/profiler/DeviceProfiler.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/data/tweak/TweakEngine.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/service/ThermalGuardService.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/ui/theme/Color.kt
package com.kaiisenn.vitro.ui.theme

import androidx.compose.ui.graphics.Color

val Amoled = Color(0xFF050507)
val Glass = Color(0xFF11151B)
val Cyan = Color(0xFF71E8F4)
val Indigo = Color(0xFF8790FF)
val Muted = Color(0xFF9BA5B2)
val Danger = Color(0xFFFF7A86)
val Success = Color(0xFF7DE6BF)
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/ui/theme/Theme.kt
package com.kaiisenn.vitro.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable

private val VitroColors = darkColorScheme(
    primary = Cyan,
    secondary = Indigo,
    background = Amoled,
    surface = Glass,
    onPrimary = Amoled,
    onBackground = androidx.compose.ui.graphics.Color.White,
    onSurface = androidx.compose.ui.graphics.Color.White
)

@Composable
fun VitroTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = VitroColors, content = content)
}
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/ui/components/LiquidGlassComponents.kt
package com.kaiisenn.vitro.ui.components

import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.kaiisenn.vitro.ui.theme.Cyan

@Composable
fun LiquidGlassCard(
    modifier: Modifier = Modifier,
    contentPadding: Dp = 16.dp,
    onClick: (() -> Unit)? = null,
    content: @Composable BoxScope.() -> Unit
) {
    val shape = RoundedCornerShape(24.dp)
    val interaction = remember { MutableInteractionSource() }
    Box(
        modifier = modifier
            .clip(shape)
            .background(
                Brush.linearGradient(
                    listOf(Color(0xCC171B22), Color(0x9910141A), Color(0xAA0A0C10))
                )
            )
            .border(
                1.dp,
                Brush.linearGradient(
                    listOf(Color(0x997DEBFA), Color(0x443D4E5E), Color.Transparent)
                ),
                shape
            )
            .then(if (onClick != null) Modifier.clickable(interactionSource = interaction, indication = null, onClick = onClick) else Modifier)
            .padding(contentPadding),
        content = content
    )
}

@Composable
fun GlassAction(
    selected: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
    content: @Composable BoxScope.() -> Unit
) {
    val scale by animateFloatAsState(
        targetValue = if (selected) 1.02f else 1f,
        animationSpec = spring(dampingRatio = 0.78f, stiffness = 420f),
        label = "glassScale"
    )
    Box(
        modifier = modifier
            .scale(scale)
            .clip(RoundedCornerShape(18.dp))
            .background(if (selected) Color(0x332DE3F3) else MaterialTheme.colorScheme.surface.copy(alpha = 0.55f))
            .border(1.dp, if (selected) Cyan.copy(alpha = 0.75f) else Color.White.copy(alpha = 0.10f), RoundedCornerShape(18.dp))
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 11.dp),
        content = content
    )
}
EOF

cat << 'EOF' > app/src/main/java/com/kaiisenn/vitro/MainActivity.kt
package com.kaiisenn.vitro

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.DeviceThermostat
import androidx.compose.material.icons.rounded.Memory
import androidx.compose.material.icons.rounded.Speed
import androidx.compose.material.icons.rounded.Tune
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.painter.BitmapPainter
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.graphics.drawable.toBitmap
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.kaiisenn.vitro.data.profiler.DeviceProfile
import com.kaiisenn.vitro.data.profiler.DeviceProfiler
import com.kaiisenn.vitro.data.shizuku.ShizukuManager
import com.kaiisenn.vitro.data.shizuku.ShizukuStatus
import com.kaiisenn.vitro.data.tweak.PerformanceMode
import com.kaiisenn.vitro.data.tweak.TweakEngine
import com.kaiisenn.vitro.service.ThermalGuardService
import com.kaiisenn.vitro.ui.components.GlassAction
import com.kaiisenn.vitro.ui.components.LiquidGlassCard
import com.kaiisenn.vitro.ui.theme.Amoled
import com.kaiisenn.vitro.ui.theme.Cyan
import com.kaiisenn.vitro.ui.theme.Danger
import com.kaiisenn.vitro.ui.theme.Indigo
import com.kaiisenn.vitro.ui.theme.Muted
import com.kaiisenn.vitro.ui.theme.Success
import com.kaiisenn.vitro.ui.theme.VitroTheme
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

data class InstalledApp(val name: String, val packageName: String, val icon: android.graphics.drawable.Drawable)

class MainActivity : ComponentActivity() {
    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setStatusBarColor(android.graphics.Color.rgb(5, 5, 7))
        window.setNavigationBarColor(android.graphics.Color.rgb(5, 5, 7))
        val maximumRefreshRate = windowManager.defaultDisplay.supportedModes
            .maxOfOrNull { it.refreshRate } ?: windowManager.defaultDisplay.refreshRate
        window.attributes = window.attributes.apply { preferredRefreshRate = maximumRefreshRate }
        if (Build.VERSION.SDK_INT >= 33) {
            notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
        ShizukuManager.start(applicationContext)
        setContent { VitroTheme { MainScreen() } }
    }

    override fun onDestroy() {
        ShizukuManager.stop()
        super.onDestroy()
    }
}

@Composable
private fun MainScreen() {
    val context = LocalContext.current
    val shizuku by ShizukuManager.status.collectAsStateWithLifecycle()
    var profile by remember { mutableStateOf<DeviceProfile?>(null) }
    var mode by remember { mutableStateOf(PerformanceMode.BALANCED) }
    var lockHz by remember { mutableStateOf(false) }
    var oemGuard by remember { mutableStateOf(false) }
    var thermalGuard by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    val apps = remember {
        runCatching {
            context.packageManager.getInstalledApplications(0)
                .filter { app ->
                    val isUserApp = app.flags and ApplicationInfo.FLAG_SYSTEM == 0
                    val isGame = app.category == ApplicationInfo.CATEGORY_GAME
                    app.packageName != context.packageName && (isUserApp || isGame)
                }
                .map { app ->
                    InstalledApp(
                        context.packageManager.getApplicationLabel(app).toString(),
                        app.packageName,
                        context.packageManager.getApplicationIcon(app.packageName)
                    )
                }
                .sortedBy { it.name.lowercase() }
        }.getOrDefault(emptyList())
    }

    LaunchedEffect(Unit) {
        while (true) {
            profile = DeviceProfiler.read(context)
            ShizukuManager.refreshStatus()
            delay(10_000)
        }
    }

    Box(
        Modifier
            .fillMaxSize()
            .background(Amoled)
    ) {
        Box(
            Modifier
                .fillMaxWidth()
                .height(360.dp)
                .background(
                    Brush.radialGradient(
                        colors = listOf(Color(0x332CCFE3), Color(0x151A3D79), Color.Transparent),
                        radius = 620f
                    )
                )
        )
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = androidx.compose.foundation.layout.PaddingValues(start = 20.dp, end = 20.dp, top = 26.dp, bottom = 36.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item {
                Header(shizuku, onClick = { ShizukuManager.requestPermission() })
            }
            item {
                profile?.let { TelemetryCard(it) } ?: LoadingCard()
            }
            item {
                ModeCard(mode, profile, onSelect = { selected ->
                    mode = selected
                    context.getSharedPreferences("vitro", Activity.MODE_PRIVATE)
                        .edit().putString("mode", selected.name).apply()
                    profile?.let { current ->
                        kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main).launch {
                            val result = TweakEngine.applyMode(selected, current, apps.map { it.packageName })
                            message = if (result.isSuccess) "Profil ${selected.title} diterapkan" else result.stderr.ifBlank { "Izin Shizuku diperlukan" }
                        }
                    }
                })
            }
            item {
                profile?.let {
                    ToggleCard(
                        profile = it,
                        lockHz = lockHz,
                        oemGuard = oemGuard,
                        thermalGuard = thermalGuard,
                        onLockHz = { enabled ->
                            lockHz = enabled
                            if (enabled) {
                                context.getSharedPreferences("vitro", Activity.MODE_PRIVATE).edit()
                                    .putFloat("max_refresh_rate", it.maxRefreshRate)
                                    .apply()
                                kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main).launch {
                                    val result = TweakEngine.lockMaxRefresh(it)
                                    message = resultFeedback(result, "Refresh rate ${it.maxRefreshRate.toInt()} Hz dikunci")
                                }
                            }
                        },
                        onOemGuard = { enabled ->
                            oemGuard = enabled
                            context.getSharedPreferences("vitro", Activity.MODE_PRIVATE).edit()
                                .putBoolean("oem_guard", enabled)
                                .putFloat("max_refresh_rate", it.maxRefreshRate)
                                .apply()
                            val serviceIntent = Intent(context, ThermalGuardService::class.java)
                            if (enabled || thermalGuard) {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(serviceIntent)
                                else context.startService(serviceIntent)
                            } else {
                                context.stopService(serviceIntent)
                            }
                        },
                        onThermalGuard = { enabled ->
                            thermalGuard = enabled
                            context.getSharedPreferences("vitro", Activity.MODE_PRIVATE).edit()
                                .putBoolean("thermal_guard", enabled)
                                .apply()
                            val serviceIntent = Intent(context, ThermalGuardService::class.java)
                            if (enabled || oemGuard) {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(serviceIntent)
                                else context.startService(serviceIntent)
                            } else {
                                context.stopService(serviceIntent)
                            }
                        },
                        onCompile = { packageName ->
                            kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main).launch {
                                val result = TweakEngine.compileApp(packageName)
                                message = resultFeedback(result, "ART speed-profile selesai untuk $packageName")
                            }
                        },
                        apps = apps
                    )
                }
            }
            if (message != null) {
                item {
                    Text(
                        text = message.orEmpty(),
                        color = if (message.orEmpty().contains("diterapkan") || message.orEmpty().contains("selesai")) Success else Muted,
                        fontSize = 13.sp,
                        modifier = Modifier.padding(horizontal = 4.dp)
                    )
                }
            }
        }
    }
}

private fun resultFeedback(result: com.kaiisenn.vitro.data.shizuku.CommandResult, success: String): String =
    if (result.isSuccess) success else result.stderr.ifBlank { "Perintah gagal (${result.exitCode}); pastikan Shizuku terhubung" }

@Composable
private fun Header(status: ShizukuStatus, onClick: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.weight(1f)) {
            Text("VITRO", color = Color.White, fontSize = 28.sp, fontWeight = FontWeight.Bold, letterSpacing = 3.sp)
            Text("PURE LIQUID GLASS ENGINE", color = Muted, fontSize = 10.sp, letterSpacing = 1.5.sp)
        }
        val connected = status == ShizukuStatus.Connected
        TextButton(
            onClick = onClick,
            colors = ButtonDefaults.textButtonColors(contentColor = if (connected) Success else Cyan)
        ) {
            Box(Modifier.size(7.dp).background(if (connected) Success else Danger, CircleShape))
            Spacer(Modifier.width(7.dp))
            Text(
                when (status) {
                    ShizukuStatus.Connected -> "SHIZUKU"
                    ShizukuStatus.PermissionRequired -> "IZINKAN"
                    ShizukuStatus.BinderDead -> "TERPUTUS"
                    ShizukuStatus.NotInstalled -> "BELUM AKTIF"
                },
                fontSize = 10.sp,
                fontWeight = FontWeight.Bold
            )
        }
    }
}

@Composable
private fun LoadingCard() {
    LiquidGlassCard(Modifier.fillMaxWidth()) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            CircularProgressIndicator(Modifier.size(20.dp), color = Cyan, strokeWidth = 2.dp)
            Spacer(Modifier.width(12.dp))
            Text("Membaca spesifikasi perangkat…", color = Muted)
        }
    }
}

@Composable
private fun TelemetryCard(profile: DeviceProfile) {
    LiquidGlassCard(Modifier.fillMaxWidth(), contentPadding = 18.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(profile.chipset, color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                    Text("${profile.currentRefreshRate.toInt()} Hz aktif · maks ${profile.maxRefreshRate.toInt()} Hz", color = Muted, fontSize = 12.sp)
                }
                Text(profile.tier.title, color = Cyan, fontSize = 11.sp, fontWeight = FontWeight.Bold)
            }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Rounded.Memory, contentDescription = null, tint = Cyan, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text("RAM", color = Muted, fontSize = 12.sp)
                Spacer(Modifier.weight(1f))
                Text("${profile.availableRamGb.format(1)} / ${profile.totalRamGb.format(1)} GB bebas", color = Color.White, fontSize = 12.sp)
            }
            androidx.compose.material3.LinearProgressIndicator(
                progress = { (profile.availableRamGb / profile.totalRamGb.coerceAtLeast(1f)).coerceIn(0f, 1f) },
                modifier = Modifier.fillMaxWidth().height(4.dp),
                color = Cyan,
                trackColor = Color.White.copy(alpha = 0.08f)
            )
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Rounded.DeviceThermostat, contentDescription = null, tint = temperatureColor(profile.batteryTemperatureC))
                Spacer(Modifier.width(8.dp))
                Text("Suhu baterai", color = Muted, fontSize = 12.sp)
                Spacer(Modifier.weight(1f))
                Text("${profile.batteryTemperatureC.format(1)}°C", color = temperatureColor(profile.batteryTemperatureC), fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

@Composable
private fun ModeCard(
    selected: PerformanceMode,
    profile: DeviceProfile?,
    onSelect: (PerformanceMode) -> Unit
) {
    LiquidGlassCard(Modifier.fillMaxWidth(), contentPadding = 16.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("PERFORMANCE PROFILE", color = Muted, fontSize = 10.sp, letterSpacing = 1.5.sp)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                PerformanceMode.entries.forEach { mode ->
                    GlassAction(
                        selected == mode,
                        Modifier.weight(1f),
                        onClick = { onSelect(mode) }
                    ) {
                        Text(mode.title, color = if (selected == mode) Cyan else Color.White, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
            Text(
                text = when (selected) {
                    PerformanceMode.ECO -> "Animasi ${selected.animationScale}x · hemat daya · render ${selected.renderScale}x"
                    PerformanceMode.BALANCED -> "Animasi ${selected.animationScale}x · thermal seimbang · render ${profile?.tier?.renderScale ?: selected.renderScale}x"
                    PerformanceMode.BEAST -> "Performa penuh · animasi ${selected.animationScale}x · render ${profile?.tier?.renderScale ?: selected.renderScale}x"
                },
                color = Muted,
                fontSize = 11.sp
            )
        }
    }
}

@Composable
private fun ToggleCard(
    profile: DeviceProfile,
    lockHz: Boolean,
    oemGuard: Boolean,
    thermalGuard: Boolean,
    onLockHz: (Boolean) -> Unit,
    onOemGuard: (Boolean) -> Unit,
    onThermalGuard: (Boolean) -> Unit,
    onCompile: (String) -> Unit,
    apps: List<InstalledApp>
) {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        LiquidGlassCard(Modifier.fillMaxWidth(), contentPadding = 16.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                ToggleRow("Lock Max Hz", "${profile.maxRefreshRate.toInt()} Hz", lockHz, onLockHz)
                ToggleRow("OEM Game Space Guard", "Terapkan ulang refresh rate", oemGuard, onOemGuard)
                ToggleRow("Thermal Guard", "Turunkan Beast pada 43°C", thermalGuard, onThermalGuard)
            }
        }
        LiquidGlassCard(Modifier.fillMaxWidth(), contentPadding = 14.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Rounded.Bolt, contentDescription = null, tint = Cyan)
                    Spacer(Modifier.width(8.dp))
                    Column(Modifier.weight(1f)) {
                        Text("ART Speed Compile", color = Color.White, fontWeight = FontWeight.SemiBold)
                        Text("Kurangi stutter pada aplikasi pilihan", color = Muted, fontSize = 11.sp)
                    }
                }
                if (apps.isEmpty()) {
                    Text("Tidak ada aplikasi pengguna yang ditemukan", color = Muted, fontSize = 12.sp)
                } else {
                    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        apps.take(16).forEach { app ->
                            TextButton(onClick = { onCompile(app.packageName) }) {
                                Text(app.name.take(14), color = Cyan, fontSize = 11.sp)
                            }
                        }
                    }
                }
            }
        }
        Text("GAME & APLIKASI", color = Muted, fontSize = 11.sp, letterSpacing = 1.4.sp)
        if (apps.isEmpty()) {
            LiquidGlassCard(Modifier.fillMaxWidth()) {
                Text("Aplikasi terpasang tidak tersedia.", color = Muted)
            }
        } else {
            apps.forEach { app ->
                GameAppRow(app)
            }
        }
    }
}

@Composable
private fun ToggleRow(title: String, subtitle: String, checked: Boolean, onCheckedChange: (Boolean) -> Unit) {
    Row(
        Modifier.fillMaxWidth().padding(vertical = 5.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(Modifier.weight(1f)) {
            Text(title, color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Medium)
            Text(subtitle, color = Muted, fontSize = 10.sp)
        }
        Switch(checked = checked, onCheckedChange = onCheckedChange)
    }
}

@Composable
private fun GameAppRow(app: InstalledApp) {
    var scale by remember(app.packageName) { mutableFloatStateOf(0.85f) }
    LiquidGlassCard(Modifier.fillMaxWidth(), contentPadding = 12.dp) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            val painter = remember(app.packageName) {
                BitmapPainter(app.icon.toBitmap(width = 96, height = 96).asImageBitmap())
            }
            Image(painter, contentDescription = app.name, modifier = Modifier.size(38.dp))
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                Text(app.name, color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Medium, maxLines = 1)
                Text(app.packageName, color = Muted, fontSize = 9.sp, maxLines = 1)
            }
            listOf(0.70f, 0.85f, 1.0f).forEach { value ->
                TextButton(
                    onClick = {
                        scale = value
                        kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main).launch {
                            TweakEngine.applyGameScale(app.packageName, value)
                        }
                    },
                    contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 4.dp, vertical = 0.dp)
                ) {
                    Text(
                        "${(value * 100).toInt()}",
                        color = if (scale == value) Cyan else Muted,
                        fontSize = 10.sp,
                        fontWeight = if (scale == value) FontWeight.Bold else FontWeight.Normal
                    )
                }
            }
        }
    }
}

private fun Float.format(digits: Int): String = "%.${digits}f".format(this)

private fun temperatureColor(temperature: Float): Color = when {
    temperature >= 43f -> Danger
    temperature >= 38f -> Color(0xFFFFC56E)
    else -> Success
}
EOF

cat << 'EOF' > .github/workflows/build-apk.yml
name: Build debug APK

on:
  push:
    branches: [main]
  pull_request:
  workflow_dispatch:

jobs:
  assemble-debug:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - name: Install Android 35 platform
        run: |
          SDKMANAGER="$(find "${ANDROID_HOME:-/usr/local/lib/android/sdk}/cmdline-tools" -type f -name sdkmanager -print -quit)"
          test -n "$SDKMANAGER"
          yes | "$SDKMANAGER" --licenses
          "$SDKMANAGER" "platforms;android-35" "build-tools;35.0.0"

      - name: Install Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: "8.9"

      - name: Generate Gradle wrapper
        run: gradle wrapper --gradle-version 8.9

      - name: Assemble debug APK
        run: ./gradlew assembleDebug

      - name: Upload APK artifact
        uses: actions/upload-artifact@v4
        with:
          name: vitro-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
          if-no-files-found: error
EOF

echo "Vitro Android project files generated."
