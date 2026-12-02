package br.com.ponto.face_engine

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.YuvImage
import java.io.ByteArrayOutputStream
import java.nio.FloatBuffer
import java.util.concurrent.Executors
import kotlin.math.sqrt

/**
 * Os dois modelos rodam aqui, no ONNX Runtime (MIT), sem rede:
 *  - YuNet (OpenCV Zoo, MIT): acha o rosto e os 5 pontos. Entrada FIXA
 *    1×3×640×640, BGR, 0–255 (igual ao `blobFromImage` do `FaceDetectorYN`).
 *    O quadro em pé é encaixado no quadrado com escala uniforme; a sobra fica
 *    preta embaixo e à direita (como o `padWithDivisor` do OpenCV). Só as
 *    células acima do limiar voltam para o Dart, que decodifica e faz o NMS.
 *  - SFace (OpenCV Zoo, Apache-2.0): vetor de 128 números. Entrada 1×3×112×112,
 *    RGB, 0–255. O recorte alinhado sai direto do quadro NV21.
 * Nenhuma imagem é gravada nem sai daqui.
 */
class FaceEnginePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private lateinit var assets: FlutterPlugin.FlutterAssets
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val env: OrtEnvironment by lazy { OrtEnvironment.getEnvironment() }
    private var session: OrtSession? = null
    private var inputName: String = "data"
    private var detector: OrtSession? = null
    private var detectorInput: String = "input"
    private val detectorBuffer = FloatArray(3 * DET * DET) // reaproveitado a cada quadro

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        assets = binding.flutterAssets
        channel = MethodChannel(binding.binaryMessenger, "br.com.ponto/face_engine")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        worker.execute { closeAll() }
    }

    /**
     * Rastro da etapa em andamento, num arquivo privado do app (filesDir/face_engine_step.txt).
     * Se o processo morrer dentro do código nativo, o app mostra na abertura seguinte
     * em qual chamada parou. Só o nome da chamada e a hora: nenhum dado de imagem.
     * A detecção (vários quadros por segundo) só é anotada quando muda de etapa.
     */
    private var lastStep: String? = null

    private fun step(text: String) {
        if (text == lastStep) return
        lastStep = text
        try {
            java.io.File(context.filesDir, STEP_FILE).writeText("${System.currentTimeMillis()} $text")
        } catch (_: Throwable) {
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        worker.execute {
            step("${call.method} em andamento")
            try {
                val value: Any? = when (call.method) {
                    "load" -> load(call.argument<String>("asset") ?: error("asset ausente"))
                    "loadDetector" -> loadDetector(call.argument<String>("asset") ?: error("asset ausente"))
                    "detect" -> detect(call)
                    "embed" -> embed(call)
                    "jpegFromFrame" -> jpegFromFrame(call)
                    "close" -> { closeAll(); null }
                    else -> { main.post { result.notImplemented() }; return@execute }
                }
                // detect não marca "ok" (seria uma gravação por quadro); as demais marcam.
                if (call.method != "detect") step("${call.method} ok")
                main.post { result.success(value) }
            } catch (e: Throwable) {
                // Throwable, não só Exception: falta de memória (OutOfMemoryError) ou erro do
                // ONNX Runtime aqui derrubaria o app inteiro. Vira erro para o Dart, que mostra
                // "Tente de novo". Só o tipo e a mensagem; nunca dados da imagem.
                step("${call.method} falhou: ${e.javaClass.simpleName}: ${e.message?.take(300)}")
                main.post { result.error("FACE_ENGINE", "${e.javaClass.simpleName}: ${e.message}", null) }
            }
        }
    }

    private fun closeAll() {
        session?.close(); session = null
        detector?.close(); detector = null
    }

    private fun open(asset: String, conservative: Boolean = false): OrtSession {
        val bytes = context.assets.open(assets.getAssetFilePathByName(asset)).use { it.readBytes() }
        val opts = OrtSession.SessionOptions().apply {
            if (conservative) {
                // SFace: um aparelho de teste abortou (SIGABRT, crash nativo) ao rodar o modelo.
                // Otimização básica e uma thread evitam os kernels fundidos e o pool de
                // threads do ONNX Runtime, as causas mais comuns desse aborto em ARM. O vetor
                // é o mesmo (só muda como o grafo é executado); 1 rosto por vez é rápido assim.
                setIntraOpNumThreads(1)
                setInterOpNumThreads(1)
                setOptimizationLevel(OrtSession.SessionOptions.OptLevel.BASIC_OPT)
            } else {
                setIntraOpNumThreads(Runtime.getRuntime().availableProcessors().coerceIn(1, 4))
                setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
            }
        }
        return env.createSession(bytes, opts)
    }

    private fun load(asset: String): Map<String, Any> {
        session?.close()
        val s = open(asset, conservative = true)
        session = s
        // SFace oficial: entrada "data" (1×3×112×112), saída "fc1" (1×128), conferido no ONNX Runtime.
        inputName = if ("data" in s.inputNames) "data" else s.inputNames.first()
        return mapOf("input" to inputName, "outputs" to s.outputNames.toList())
    }

    private fun loadDetector(asset: String): Map<String, Any> {
        detector?.close()
        detector = null
        val s = open(asset)
        val missing = OUTPUTS.filter { it !in s.outputNames }
        if (missing.isNotEmpty()) {
            s.close()
            error("modelo não é o YuNet 2023mar (faltam saídas $missing)")
        }
        detector = s
        detectorInput = s.inputNames.first()
        return mapOf("input" to detectorInput, "outputs" to s.outputNames.toList())
    }

    // ------------------------------------------------------------------ foto do ponto por código
    /**
     * JPEG do quadro em pé, lado maior ≤ maxSide. Baixa a qualidade de 10 em 10
     * (até 40) até caber em maxBytes; se ainda não couber, erro. Nada é gravado
     * aqui: os bytes voltam para o Dart, que guarda a foto no banco cifrado.
     */
    private fun jpegFromFrame(call: MethodCall): ByteArray {
        val f = frameOf(call)
        val maxSide = call.argument<Int>("maxSide") ?: 640
        val quality = (call.argument<Int>("quality") ?: 70).coerceIn(40, 95)
        val maxBytes = call.argument<Int>("maxBytes") ?: 200_000
        require(maxSide in 64..4096) { "maxSide inválido" }

        val raw = ByteArrayOutputStream()
        YuvImage(f.nv21, ImageFormat.NV21, f.w, f.h, null).compressToJpeg(Rect(0, 0, f.w, f.h), 95, raw)
        val decoded = BitmapFactory.decodeByteArray(raw.toByteArray(), 0, raw.size()) ?: error("quadro ilegível")
        val scale = minOf(1.0f, maxSide.toFloat() / maxOf(f.uw, f.uh))
        val m = Matrix().apply {
            postRotate(f.rotation.toFloat())
            postScale(scale, scale)
        }
        val upright = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, m, true)
        if (upright !== decoded) decoded.recycle()
        try {
            var q = quality
            while (true) {
                val out = ByteArrayOutputStream()
                upright.compress(Bitmap.CompressFormat.JPEG, q, out)
                if (out.size() <= maxBytes) return out.toByteArray()
                if (q <= 40) error("jpeg_too_large")
                q = maxOf(40, q - 10)
            }
        } finally {
            upright.recycle()
        }
    }

    private class Frame(val nv21: ByteArray, val w: Int, val h: Int, val rotation: Int) {
        /** Tamanho da imagem em pé. */
        val uw get() = if (rotation == 90 || rotation == 270) h else w
        val uh get() = if (rotation == 90 || rotation == 270) w else h
    }

    private fun frameOf(call: MethodCall): Frame {
        val nv21 = call.argument<ByteArray>("nv21") ?: error("nv21 ausente")
        val w = call.argument<Int>("width") ?: error("width ausente")
        val h = call.argument<Int>("height") ?: error("height ausente")
        val rotation = call.argument<Int>("rotation") ?: 0
        require(w > 0 && h > 0) { "tamanho inválido" }
        require(nv21.size >= w * h * 3 / 2) { "quadro NV21 incompleto" }
        require(rotation in setOf(0, 90, 180, 270)) { "rotação inválida" }
        return Frame(nv21, w, h, rotation)
    }

    // ------------------------------------------------------------------ YuNet
    private fun detect(call: MethodCall): Map<String, Any> {
        val t0 = SystemClock.elapsedRealtime()
        val s = detector ?: error("detector não carregado")
        val f = frameOf(call)
        val threshold = (call.argument<Double>("scoreThreshold") ?: 0.9).toFloat()
        val uw = f.uw
        val uh = f.uh
        val scale = DET.toDouble() / maxOf(uw, uh)

        // Encaixe no quadrado 640×640 (BGR, CHW). Centro de pixel como o resize bilinear do OpenCV.
        val buf = detectorBuffer
        buf.fill(0f)
        val plane = DET * DET
        val fw = minOf(DET, Math.round(uw * scale).toInt())
        val fh = minOf(DET, Math.round(uh * scale).toInt())
        for (v in 0 until fh) {
            val y = ((v + 0.5) / scale - 0.5).coerceIn(0.0, uh - 1.0)
            for (u in 0 until fw) {
                val x = ((u + 0.5) / scale - 0.5).coerceIn(0.0, uw - 1.0)
                writePixel(f, x, y, buf, v * DET + u, plane, bgr = true)
            }
        }
        val t1 = SystemClock.elapsedRealtime()

        val cells = ArrayList<Float>()
        OnnxTensor.createTensor(env, FloatBuffer.wrap(buf), longArrayOf(1, 3, DET.toLong(), DET.toLong())).use { input ->
            s.run(mapOf(detectorInput to input)).use { out ->
                fun tensor(name: String): FloatBuffer = (out.get(name).get() as OnnxTensor).floatBuffer
                for ((i, stride) in STRIDES.withIndex()) {
                    val cols = DET / stride
                    val n = cols * (DET / stride)
                    val cls = tensor(OUTPUTS[i])
                    val obj = tensor(OUTPUTS[3 + i])
                    val bbox = tensor(OUTPUTS[6 + i])
                    val kps = tensor(OUTPUTS[9 + i])
                    for (idx in 0 until n) {
                        val c = cls.get(idx)
                        val o = obj.get(idx)
                        if (sqrt(c.coerceIn(0f, 1f) * o.coerceIn(0f, 1f)) < threshold) continue
                        cells.add(stride.toFloat()); cells.add((idx / cols).toFloat()); cells.add((idx % cols).toFloat())
                        cells.add(c); cells.add(o)
                        for (k in 0 until 4) cells.add(bbox.get(idx * 4 + k))
                        for (k in 0 until 10) cells.add(kps.get(idx * 10 + k))
                    }
                }
            }
        }
        val t2 = SystemClock.elapsedRealtime()
        return mapOf(
            "cells" to cells.toFloatArray(), "scale" to scale, "width" to uw, "height" to uh,
            "inferenceMs" to (t2 - t1), "totalMs" to (t2 - t0),
        )
    }

    // ------------------------------------------------------------------ SFace
    private fun embed(call: MethodCall): Map<String, Any> {
        val t0 = SystemClock.elapsedRealtime()
        val s = session ?: error("modelo não carregado")
        val f = frameOf(call)
        val m = call.argument<DoubleArray>("matrix") ?: error("matrix ausente")

        val input = alignedRgb(f, m)
        val t1 = SystemClock.elapsedRealtime()
        val vector = OnnxTensor.createTensor(env, FloatBuffer.wrap(input), longArrayOf(1, 3, SIZE.toLong(), SIZE.toLong())).use { tensor ->
            s.run(mapOf(inputName to tensor)).use { out ->
                @Suppress("UNCHECKED_CAST")
                val raw = out[0].value as Array<FloatArray>
                raw[0].copyOf()
            }
        }
        val t2 = SystemClock.elapsedRealtime()
        return mapOf("vector" to vector, "inferenceMs" to (t2 - t1), "totalMs" to (t2 - t0))
    }

    /** Recorte 112×112 RGB (CHW, 0–255) a partir do quadro NV21 do sensor. */
    private fun alignedRgb(f: Frame, m: DoubleArray): FloatArray {
        // m: imagem em pé → recorte. Inversa: recorte → imagem em pé.
        val (a, b, c, d, e) = m
        val ff = m[5]
        val det = a * e - b * d
        require(kotlin.math.abs(det) > 1e-9) { "alinhamento degenerado" }
        val ia = e / det; val ib = -b / det; val ic = (b * ff - c * e) / det
        val id = -d / det; val ie = a / det; val iff = (c * d - a * ff) / det

        val out = FloatArray(3 * SIZE * SIZE) // fora do quadro: preto (borderValue 0)
        val plane = SIZE * SIZE
        for (v in 0 until SIZE) {
            for (u in 0 until SIZE) {
                // centro do pixel de saída, como o warpAffine do OpenCV (coordenadas inteiras)
                val x = ia * u + ib * v + ic
                val y = id * u + ie * v + iff
                if (x < 0 || y < 0 || x > f.uw - 1 || y > f.uh - 1) continue
                writePixel(f, x, y, out, v * SIZE + u, plane, bgr = false)
            }
        }
        return out
    }

    /**
     * Amostra o ponto (x, y) da imagem EM PÉ no quadro do sensor e grava o pixel
     * em [out] (CHW). [bgr] = ordem do YuNet; senão RGB (SFace).
     */
    private fun writePixel(f: Frame, x: Double, y: Double, out: FloatArray, idx: Int, plane: Int, bgr: Boolean) {
        val w = f.w
        val h = f.h
        // imagem em pé → quadro do sensor (desfaz a rotação)
        val rx: Double
        val ry: Double
        when (f.rotation) {
            90 -> { rx = y; ry = h - 1 - x }
            180 -> { rx = w - 1 - x; ry = h - 1 - y }
            270 -> { rx = w - 1 - y; ry = x }
            else -> { rx = x; ry = y }
        }
        val yy = bilinearY(f.nv21, w, h, rx, ry)
        val cx = (rx.toInt() / 2) * 2
        val cy = ry.toInt() / 2
        val uvIndex = w * h + cy * w + cx
        val vv = (f.nv21[uvIndex].toInt() and 0xFF) - 128.0
        val uu = (f.nv21[uvIndex + 1].toInt() and 0xFF) - 128.0
        // BT.601, faixa limitada (padrão das câmeras Android)
        val yc = 1.164 * (yy - 16.0)
        val r = clamp(yc + 1.596 * vv)
        val g = clamp(yc - 0.392 * uu - 0.813 * vv)
        val b = clamp(yc + 2.017 * uu)
        out[idx] = if (bgr) b else r
        out[plane + idx] = g
        out[2 * plane + idx] = if (bgr) r else b
    }

    private fun bilinearY(nv21: ByteArray, w: Int, h: Int, x: Double, y: Double): Double {
        val x0 = x.toInt()
        val y0 = y.toInt()
        val x1 = minOf(x0 + 1, w - 1)
        val y1 = minOf(y0 + 1, h - 1)
        val fx = x - x0
        val fy = y - y0
        fun p(px: Int, py: Int) = (nv21[py * w + px].toInt() and 0xFF).toDouble()
        val top = p(x0, y0) * (1 - fx) + p(x1, y0) * fx
        val bottom = p(x0, y1) * (1 - fx) + p(x1, y1) * fx
        return top * (1 - fy) + bottom * fy
    }

    private fun clamp(v: Double): Float = v.coerceIn(0.0, 255.0).toFloat()

    private companion object {
        const val SIZE = 112
        const val DET = 640
        /** Lido pela MainActivity do app no aviso de fechamento anormal. */
        const val STEP_FILE = "face_engine_step.txt"
        val STRIDES = intArrayOf(8, 16, 32)
        val OUTPUTS = listOf("cls_8", "cls_16", "cls_32", "obj_8", "obj_16", "obj_32", "bbox_8", "bbox_16", "bbox_32", "kps_8", "kps_16", "kps_32")
    }
}
