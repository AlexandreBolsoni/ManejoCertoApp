package br.app.manejocerto.manejo_certo

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Canal nativo de autoatualizacao Android (`br.app.manejocerto/app_update`):
 * - Le a versao instalada diretamente do PackageManager (`versionName`/`versionCode`);
 * - Verifica SHA-256 do APK baixado em thread de fundo;
 * - Checa e abre a permissao "Instalar apps desconhecidos" apenas para este pacote;
 * - Recusa APK de outro pacote, de outra assinatura ou mais antigo que o instalado;
 * - Dispara o instalador oficial do Android via FileProvider isolado em `cacheDir/apk_updates/`.
 */
class AppUpdateChannel(private val context: Context) : MethodChannel.MethodCallHandler {
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledVersion" -> handleGetInstalledVersion(result)
            "canRequestPackageInstalls" -> handleCanRequestPackageInstalls(result)
            "openInstallPermissionSettings" -> handleOpenInstallSettings(result)
            "verifySha256" -> handleVerifySha256(call, result)
            "installApk" -> handleInstallApk(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleGetInstalledVersion(result: MethodChannel.Result) {
        try {
            val pm = context.packageManager
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(
                    context.packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(context.packageName, 0)
            }
            result.success(
                mapOf(
                    "versionName" to (info.versionName ?: "0.0.0"),
                    "versionCode" to versionCodeOf(info),
                ),
            )
        } catch (e: Exception) {
            result.error("VERSION_ERROR", e.message, null)
        }
    }

    private fun handleCanRequestPackageInstalls(result: MethodChannel.Result) {
        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
        result.success(allowed)
    }

    private fun handleOpenInstallSettings(result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${context.packageName}"),
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("SETTINGS_ERROR", e.message, null)
        }
    }

    private fun handleVerifySha256(call: MethodCall, result: MethodChannel.Result) {
        val filePath = call.argument<String>("filePath")
        val expectedHex = call.argument<String>("expectedSha256")?.trim()?.lowercase()
        if (filePath.isNullOrBlank() || expectedHex.isNullOrBlank()) {
            result.success(false)
            return
        }
        val file = resolveAllowedApkFile(filePath)
        if (file == null || !file.exists()) {
            result.success(false)
            return
        }
        ioExecutor.execute {
            val matches = try {
                val digest = MessageDigest.getInstance("SHA-256")
                val buffer = ByteArray(64 * 1024)
                FileInputStream(file).use { input ->
                    while (true) {
                        val read = input.read(buffer)
                        if (read <= 0) break
                        digest.update(buffer, 0, read)
                    }
                }
                val computed = digest.digest().joinToString("") { "%02x".format(it) }
                computed == expectedHex
            } catch (_: Exception) {
                false
            }
            mainHandler.post { result.success(matches) }
        }
    }

    private fun handleInstallApk(call: MethodCall, result: MethodChannel.Result) {
        val filePath = call.argument<String>("filePath")
        if (filePath.isNullOrBlank()) {
            result.error("INVALID_PATH", "Caminho do APK vazio.", null)
            return
        }
        val file = resolveAllowedApkFile(filePath)
        if (file == null || !file.exists()) {
            result.error("FILE_NOT_FOUND", "Arquivo APK nao encontrado no cache de atualizacao.", null)
            return
        }
        // Conferir a assinatura le o APK inteiro, entao fica fora da thread principal.
        ioExecutor.execute {
            val trusted = try {
                isTrustedUpdate(file)
            } catch (_: Exception) {
                false
            }
            mainHandler.post {
                if (trusted) {
                    launchInstaller(file, result)
                } else {
                    file.delete()
                    result.error("UNTRUSTED_APK", "O APK baixado nao e uma atualizacao oficial.", null)
                }
            }
        }
    }

    /// O instalador do Android so compara assinaturas quando o pacote e o mesmo. Sem esta
    /// checagem, um APK trocado no servidor poderia ser oferecido como um aplicativo novo.
    private fun isTrustedUpdate(file: File): Boolean {
        val pm = context.packageManager
        val candidate = pm.getPackageArchiveInfo(file.path, SIGNATURE_FLAGS) ?: return false
        val installed = pm.getPackageInfo(context.packageName, SIGNATURE_FLAGS)
        if (candidate.packageName != context.packageName) return false
        if (versionCodeOf(candidate) < versionCodeOf(installed)) return false
        val expected = signersOf(installed)
        return expected.isNotEmpty() && signersOf(candidate) == expected
    }

    private fun versionCodeOf(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }

    @Suppress("DEPRECATION")
    private fun signersOf(info: PackageInfo): Set<Signature> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signers = info.signingInfo?.apkContentsSigners
            if (!signers.isNullOrEmpty()) return signers.toSet()
        }
        return info.signatures?.toSet() ?: emptySet()
    }

    private fun launchInstaller(file: File, result: MethodChannel.Result) {
        try {
            val authority = "${context.packageName}.apkupdate.fileprovider"
            val contentUri = FileProvider.getUriForFile(context, authority, file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_ERROR", e.message, null)
        }
    }

    /// Garante que apenas arquivos dentro de `<cacheDir>/apk_updates/` possam ser lidos ou instalados.
    private fun resolveAllowedApkFile(rawPath: String): File? {
        return try {
            val allowedDir = File(context.cacheDir, "apk_updates").canonicalFile
            val candidate = File(rawPath).canonicalFile
            if (candidate.path.startsWith(allowedDir.path + File.separator) &&
                candidate.name.endsWith(".apk", ignoreCase = true)
            ) {
                candidate
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    fun dispose() {
        ioExecutor.shutdownNow()
    }

    private companion object {
        // O Android 9 so le a assinatura de um arquivo com a opcao antiga, por isso as duas.
        @Suppress("DEPRECATION")
        val SIGNATURE_FLAGS: Int =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
            } else {
                PackageManager.GET_SIGNATURES
            }
    }
}
