package br.app.manejocerto.manejo_certo

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Diagnostico nativo de restricoes de animacao do Android:
 * le PowerManager.isPowerSaveMode e as escalas de animacao globais
 * (ANIMATOR_DURATION_SCALE, TRANSITION_ANIMATION_SCALE, WINDOW_ANIMATION_SCALE)
 * para explicar ao usuario exatamente o que esta limitando as animacoes
 * (mesmo quando "Remover animacoes" na Acessibilidade parece desligado).
 */
class SystemDiagnosticsChannel(
    private val context: Context,
) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getAnimationDiagnostics" -> {
                result.success(readAnimationDiagnostics())
            }
            "openSystemSettings" -> {
                val target = call.argument<String>("target") ?: "accessibility"
                result.success(openSystemSettings(target))
            }
            else -> result.notImplemented()
        }
    }

    private fun readAnimationDiagnostics(): Map<String, Any> {
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val isPowerSaveMode = powerManager?.isPowerSaveMode ?: false
        val resolver = context.contentResolver

        val animatorScale = runCatching {
            Settings.Global.getFloat(resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1.0f)
        }.getOrDefault(1.0f)
        val transitionScale = runCatching {
            Settings.Global.getFloat(resolver, Settings.Global.TRANSITION_ANIMATION_SCALE, 1.0f)
        }.getOrDefault(1.0f)
        val windowScale = runCatching {
            Settings.Global.getFloat(resolver, Settings.Global.WINDOW_ANIMATION_SCALE, 1.0f)
        }.getOrDefault(1.0f)

        return mapOf(
            "isPowerSaveMode" to isPowerSaveMode,
            "animatorDurationScale" to animatorScale.toDouble(),
            "transitionAnimationScale" to transitionScale.toDouble(),
            "windowAnimationScale" to windowScale.toDouble(),
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    private fun openSystemSettings(target: String): Boolean {
        val actions = when (target) {
            "battery" -> listOf(
                Settings.ACTION_BATTERY_SAVER_SETTINGS,
                Settings.ACTION_SETTINGS,
            )
            "developer" -> listOf(
                Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS,
                Settings.ACTION_ACCESSIBILITY_SETTINGS,
                Settings.ACTION_SETTINGS,
            )
            else -> listOf(
                Settings.ACTION_ACCESSIBILITY_SETTINGS,
                Settings.ACTION_SETTINGS,
            )
        }

        for (action in actions) {
            val intent = Intent(action).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val started = runCatching {
                context.startActivity(intent)
                true
            }.getOrDefault(false)
            if (started) return true
        }
        return false
    }
}
