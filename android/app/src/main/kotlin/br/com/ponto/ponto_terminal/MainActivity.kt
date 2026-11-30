package br.com.ponto.ponto_terminal

import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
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
        const val ANDROID_KEYSTORE = "AndroidKeyStore"
        const val KEY_ALIAS = "ponto.device_key.v1"
    }
}
