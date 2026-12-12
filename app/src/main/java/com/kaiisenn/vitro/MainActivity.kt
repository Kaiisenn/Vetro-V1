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
