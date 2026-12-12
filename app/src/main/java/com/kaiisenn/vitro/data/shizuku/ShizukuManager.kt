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
