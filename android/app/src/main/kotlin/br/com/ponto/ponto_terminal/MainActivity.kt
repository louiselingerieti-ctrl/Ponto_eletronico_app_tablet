package br.com.ponto.ponto_terminal

import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }

    private companion object {
        const val CLOCK_CHANNEL = "br.com.ponto.terminal/clock"
    }
}
