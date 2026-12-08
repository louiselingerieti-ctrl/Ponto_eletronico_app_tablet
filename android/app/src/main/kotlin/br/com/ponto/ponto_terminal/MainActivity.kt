package br.com.ponto.ponto_terminal

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.SystemClock
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import android.util.Base64
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.PrintWriter
import java.io.StringWriter
import java.math.BigInteger
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val keyWorker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        installCrashRecorder()
        // Manter a tela ligada enquanto o terminal estiver aberto (botão na tela de ponto).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_CHANNEL)
            .setMethodCallHandler { call, result ->
                val on = call.arguments as? Boolean ?: false
                when (call.method) {
                    "setKeepOn" -> runOnUiThread {
                        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    // Luz na hora da foto: brilho máximo só nesta janela; false volta ao do sistema.
                    "setBoost" -> runOnUiThread {
                        window.attributes = window.attributes.apply {
                            screenBrightness = if (on) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
                            else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                        }
                    }
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(null)
            }
        // Atualização do app: pasta dos APKs, permissão "instalar apps desconhecidos"
        // e a tela "Instalar?" do Android (a pessoa confirma).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "dir" -> result.success(File(filesDir, UPDATES_DIR).apply { mkdirs() }.absolutePath)
                        "freeBytes" -> result.success(StatFs(filesDir.absolutePath).availableBytes)
                        "canInstall" -> result.success(
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                packageManager.canRequestPackageInstalls()
                            } else {
                                // Android 7: chave global "Fontes desconhecidas".
                                @Suppress("DEPRECATION")
                                Settings.Secure.getInt(contentResolver, Settings.Secure.INSTALL_NON_MARKET_APPS, 0) == 1
                            }
                        )
                        "openSettings" -> {
                            val specific = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                            } else {
                                null
                            }
                            // Algumas ROMs não têm a tela específica: cai na de segurança.
                            val intent = specific?.takeIf { it.resolveActivity(packageManager) != null }
                                ?: Intent(Settings.ACTION_SECURITY_SETTINGS)
                            startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                            result.success(null)
                        }
                        "install" -> {
                            val dir = File(filesDir, UPDATES_DIR).canonicalFile
                            val apk = File(call.argument<String>("path") ?: error("path ausente")).canonicalFile
                            // Só APK da pasta de atualizações.
                            if (apk.parentFile != dir || !apk.name.endsWith(".apk") || !apk.isFile) error("arquivo inválido")
                            val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
                            startActivity(
                                Intent(Intent.ACTION_VIEW)
                                    .setDataAndType(uri, "application/vnd.android.package-archive")
                                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                            )
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("UPDATE_ERROR", e.javaClass.simpleName, null)
                }
            }
        // Diagnóstico do último fechamento anormal (o app não tem acesso ao logcat):
        // o motivo que o Android guardou e, em erro Java/Kotlin, a pilha gravada antes de fechar.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DIAGNOSTICS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "lastExit") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    result.success(lastAbnormalExit())
                } catch (e: Throwable) {
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CLOCK_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                // Lidos em sequência imediata para que civil e monotônico
                // descrevam o mesmo instante.
                val wallMs = System.currentTimeMillis()
                val elapsedMs = SystemClock.elapsedRealtime()
                // BOOT_COUNT existe desde a API 24; -1 = indisponível.
                val bootCount = Settings.Global.getInt(
                    contentResolver, Settings.Global.BOOT_COUNT, -1
                )
                result.success(
                    mapOf(
                        "wallMs" to wallMs,
                        "elapsedRealtimeMs" to elapsedMs,
                        "bootCount" to bootCount,
                    )
                )
            }

        // Chave do terminal no Android Keystore: EC P-256, só assinatura, não
        // exportável. A privada nunca sai daqui; o Dart recebe só a pública e
        // as assinaturas. Operações de chave fora da thread de UI (StrongBox é lento).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KEY_CHANNEL)
            .setMethodCallHandler { call, result ->
                keyWorker.execute {
                    try {
                        val value: Any = when (call.method) {
                            "ensure" -> ensureKey()
                            "sign" -> sign(call.argument<ByteArray>("data") ?: error("data ausente"))
                            // Modelo e versão do Android, para o portal identificar o aparelho.
                            "platform" -> mapOf("model" to "${Build.MANUFACTURER} ${Build.MODEL}".trim(), "sdkInt" to Build.VERSION.SDK_INT)
                            else -> {
                                main.post { result.notImplemented() }
                                return@execute
                            }
                        }
                        main.post { result.success(value) }
                    } catch (e: Exception) {
                        // Só o tipo do erro: nada de material de chave em mensagem.
                        main.post { result.error("KEY_ERROR", e.javaClass.simpleName, null) }
                    }
                }
            }
    }

    /**
     * Grava a pilha de um erro Java/Kotlin não tratado (qualquer thread) num arquivo
     * privado do app antes de deixar o Android fechar o processo. Só o tipo, a mensagem
     * e a pilha do erro: nenhum dado de imagem, rosto ou pessoa passa por aqui.
     */
    private fun installCrashRecorder() {
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        if (previous is CrashRecorder) return
        Thread.setDefaultUncaughtExceptionHandler(CrashRecorder(File(filesDir, CRASH_FILE), previous))
    }

    private class CrashRecorder(private val file: File, private val previous: Thread.UncaughtExceptionHandler?) : Thread.UncaughtExceptionHandler {
        override fun uncaughtException(t: Thread, e: Throwable) {
            try {
                val stack = StringWriter().also { e.printStackTrace(PrintWriter(it)) }.toString()
                file.writeText("${System.currentTimeMillis()}\n${t.name}\n${stack.take(6000)}")
            } catch (_: Throwable) {
            }
            previous?.uncaughtException(t, e)
        }
    }

    /** O fechamento anormal mais recente (Android 11+), com a pilha Java se houver. null = nenhum. */
    private fun lastAbnormalExit(): Map<String, Any?>? {
        val crashFile = File(filesDir, CRASH_FILE)
        val javaCrash = if (crashFile.exists()) crashFile.readText() else null
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return javaCrash?.let { mapOf("atMs" to it.lineSequence().first().toLongOrNull(), "reason" to "CRASH", "description" to null, "status" to null, "javaStack" to it) }
        }
        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val abnormal = setOf(
            ApplicationExitInfo.REASON_CRASH,
            ApplicationExitInfo.REASON_CRASH_NATIVE,
            ApplicationExitInfo.REASON_ANR,
            ApplicationExitInfo.REASON_LOW_MEMORY,
            ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE,
            ApplicationExitInfo.REASON_SIGNALED,
            ApplicationExitInfo.REASON_INITIALIZATION_FAILURE,
        )
        val last = am.getHistoricalProcessExitReasons(packageName, 0, 5).firstOrNull() ?: return null
        if (last.reason !in abnormal) return null
        val reason = when (last.reason) {
            ApplicationExitInfo.REASON_CRASH -> "CRASH"
            ApplicationExitInfo.REASON_CRASH_NATIVE -> "CRASH_NATIVE"
            ApplicationExitInfo.REASON_ANR -> "ANR"
            ApplicationExitInfo.REASON_LOW_MEMORY -> "LOW_MEMORY"
            ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "EXCESSIVE_RESOURCE_USAGE"
            ApplicationExitInfo.REASON_SIGNALED -> "SIGNALED"
            else -> "INITIALIZATION_FAILURE"
        }
        // Pilha Java só se for do mesmo fechamento (gravada até 1 min antes do registro do Android).
        val javaAt = javaCrash?.lineSequence()?.first()?.toLongOrNull()
        val sameCrash = javaAt != null && last.timestamp - javaAt in 0..60_000
        // Etapa do motor facial em andamento quando o processo morreu (face_engine).
        val stepFile = File(filesDir, STEP_FILE)
        val step = if (stepFile.exists()) stepFile.readText().take(200) else null
        return mapOf(
            "atMs" to last.timestamp,
            "reason" to reason,
            "description" to last.description,
            "status" to last.status,
            "pssKb" to last.pss,
            "rssKb" to last.rss,
            "javaStack" to if (sameCrash) javaCrash else null,
            "engineStep" to step,
            "nativeTrace" to if (last.reason == ApplicationExitInfo.REASON_CRASH_NATIVE) nativeTraceSummary(last) else null,
        )
    }

    /**
     * Linhas legíveis do relatório de aborto nativo (tombstone, Android 12+). O
     * relatório vem em protobuf: em vez de decodificar tudo, pega os trechos de
     * texto que identificam a falha (mensagem de aborto, bibliotecas .so e funções
     * da pilha). Registradores e memória (binários) ficam de fora.
     */
    private fun nativeTraceSummary(info: ApplicationExitInfo): String? {
        val bytes = try {
            info.traceInputStream?.use { it.readBytes() } ?: return null
        } catch (_: Throwable) {
            return null
        }
        val runs = mutableListOf<String>()
        val current = StringBuilder()
        for (b in bytes) {
            val c = b.toInt() and 0xff
            if (c in 0x20..0x7e) {
                current.append(c.toChar())
            } else {
                if (current.length >= 6) runs.add(current.toString())
                current.setLength(0)
            }
        }
        if (current.length >= 6) runs.add(current.toString())
        val interesting = runs.filter { r ->
            r.contains(".so") || r.contains("abort", ignoreCase = true) || r.contains("Abort message", ignoreCase = true) ||
                r.contains("onnx", ignoreCase = true) || r.contains("ort::") || r.contains("Ort") || r.contains("terminate") ||
                r.contains("exception", ignoreCase = true) || r.contains("FORTIFY") || r.contains("JNI") || r.contains("signal")
        }.distinct()
        return interesting.take(30).joinToString("\n").take(3000)
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance(ANDROID_KEYSTORE).apply { load(null) }

    private fun generate(strongBox: Boolean) {
        val spec = KeyGenParameterSpec.Builder(KEY_ALIAS, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .apply { if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) setIsStrongBoxBacked(true) }
            .build()
        KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, ANDROID_KEYSTORE).apply {
            initialize(spec)
            generateKeyPair()
        }
    }

    private fun ensureKey(): Map<String, Any> {
        val ks = keyStore()
        if (!ks.containsAlias(KEY_ALIAS)) {
            try {
                generate(strongBox = true)
            } catch (e: Exception) {
                // Sem StrongBox (ou falha nele): chave no TEE.
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && e !is StrongBoxUnavailableException) {
                    ks.deleteEntry(KEY_ALIAS)
                }
                generate(strongBox = false)
            }
        }
        val pub = ks.getCertificate(KEY_ALIAS).publicKey as ECPublicKey
        val private = ks.getKey(KEY_ALIAS, null) as PrivateKey
        val info = KeyFactory.getInstance(private.algorithm, ANDROID_KEYSTORE).getKeySpec(private, KeyInfo::class.java)
        val hardware = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            info.securityLevel == KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT ||
                info.securityLevel == KeyProperties.SECURITY_LEVEL_STRONGBOX
        } else {
            @Suppress("DEPRECATION")
            info.isInsideSecureHardware
        }
        return mapOf("x" to b64(fixed32(pub.w.affineX)), "y" to b64(fixed32(pub.w.affineY)), "hardwareBacked" to hardware)
    }

    /** Assinatura em DER; o Dart converte para r‖s. */
    private fun sign(data: ByteArray): ByteArray {
        val private = keyStore().getKey(KEY_ALIAS, null) as? PrivateKey ?: error("chave ausente")
        return Signature.getInstance("SHA256withECDSA").run {
            initSign(private)
            update(data)
            sign()
        }
    }

    /** Coordenada P-256 sem sinal, exatamente 32 bytes (big-endian). */
    private fun fixed32(v: BigInteger): ByteArray {
        val raw = v.toByteArray()
        val out = ByteArray(32)
        val src = if (raw.size > 32) raw.copyOfRange(raw.size - 32, raw.size) else raw
        System.arraycopy(src, 0, out, 32 - src.size, src.size)
        return out
    }

    private fun b64(bytes: ByteArray): String = Base64.encodeToString(bytes, Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)

    private companion object {
        const val CLOCK_CHANNEL = "br.com.ponto.terminal/clock"
        const val KEY_CHANNEL = "br.com.ponto.terminal/device_key"
        const val DIAGNOSTICS_CHANNEL = "br.com.ponto.terminal/diagnostics"
        const val SCREEN_CHANNEL = "br.com.ponto.terminal/screen"
        const val UPDATE_CHANNEL = "br.com.ponto.terminal/update"
        const val UPDATES_DIR = "updates"
        const val CRASH_FILE = "last_crash.txt"
        /** Gravado pelo plugin face_engine (FaceEnginePlugin.STEP_FILE). */
        const val STEP_FILE = "face_engine_step.txt"
        const val ANDROID_KEYSTORE = "AndroidKeyStore"
        const val KEY_ALIAS = "ponto.device_key.v1"
    }
}
