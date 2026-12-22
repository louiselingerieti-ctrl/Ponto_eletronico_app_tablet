import 'dart:js_interop';

import 'package:face_engine/face_engine.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'selftest.dart';

/// Quadro 640×480 RGBA como o da câmera do navegador: o trecho [sx,sy,sw,sh]
/// da foto de teste (retrato da NASA, domínio público), escalado.
Future<CameraFrame> _photoFrame({required double sx, required double sy, required double sw, required double sh}) async {
  final res = await web.window.fetch('/selftest/face.jpg'.toJS).toDart;
  if (!res.ok) throw StateError('foto do autoteste: HTTP ${res.status}');
  final bitmap = await web.window.createImageBitmap(await res.blob().toDart).toDart;
  final canvas = web.HTMLCanvasElement()
    ..width = 640
    ..height = 480;
  final ctx = canvas.getContext('2d')! as web.CanvasRenderingContext2D;
  ctx.drawImage(bitmap, sx, sy, sw, sh, 0, 0, 640, 480);
  final rgba = ctx.getImageData(0, 0, 640, 480).data.toDart;
  return CameraFrame(nv21: Uint8List(0), width: 640, height: 480, rotation: 0, rgba: Uint8List.view(rgba.buffer, rgba.offsetInBytes, rgba.lengthInBytes));
}

/// Quadro de uma cor só (parede, câmera tampada): nenhum rosto.
CameraFrame _flatFrame() {
  final rgba = Uint8List(640 * 480 * 4);
  for (var i = 0; i < rgba.length; i += 4) {
    rgba[i] = 128;
    rgba[i + 1] = 128;
    rgba[i + 2] = 128;
    rgba[i + 3] = 255;
  }
  return CameraFrame(nv21: Uint8List(0), width: 640, height: 480, rotation: 0, rgba: rgba);
}

Future<void> faceChecks() async {
  final engine = FaceEngine();

  await check('detector no navegador: abre o YuNet do app', () async {
    await engine.loadDetector();
  });

  await check('detecção: foto com um rosto → 1 rosto, com os 5 pontos dentro dele', () async {
    // Rosto da foto fica em ~x 1750–2400, y 900–1750 (original 3300×4125).
    final frame = await _photoFrame(sx: 1100, sy: 500, sw: 2000, sh: 1500);
    final d = await engine.detect(frame);
    expectThat(d.uprightWidth == 640 && d.uprightHeight == 480, 'tamanho em pé ${d.uprightWidth}×${d.uprightHeight}');
    expectThat(d.faces.length == 1, 'rostos: ${d.faces.length}');
    final f = d.faces.single;
    expectThat(f.width > 120 && f.width < 400, 'largura do rosto ${f.width}');
    final l = f.landmarks;
    for (final p in [l.rightEye, l.leftEye, l.nose, l.mouthRight, l.mouthLeft]) {
      expectThat(p.x > f.left && p.x < f.left + f.width && p.y > f.top && p.y < f.top + f.height, 'ponto $p dentro do rosto');
    }
    expectThat(l.rightEye.x < l.leftEye.x && l.nose.y > l.rightEye.y && l.mouthLeft.y > l.nose.y, 'olhos, nariz e boca na ordem do OpenCV');
    expectThat(d.observations.length == 1, 'observação para a prova de vida');
  });

  await check('detecção: quadro sem rosto → nenhum', () async {
    expectThat((await engine.detect(_flatFrame())).faces.isEmpty, 'sem rosto');
  });

  await check('foto do ponto por código: JPEG de até 200 KB do quadro', () async {
    final frame = await _photoFrame(sx: 1100, sy: 500, sw: 2000, sh: 1500);
    final jpeg = await engine.jpegFromFrame(frame);
    expectThat(jpeg.length > 1000 && jpeg.length <= 200000, '${jpeg.length} bytes');
    final img = await web.window.createImageBitmap(web.Blob([jpeg.toJS].toJS, web.BlobPropertyBag(type: 'image/jpeg'))).toDart;
    expectThat(img.width == 640 && img.height == 480, 'abre como imagem ${img.width}×${img.height}');
  });

  await check('foto do ponto por código: lado maior limitado e limite de bytes respeitado', () async {
    final frame = await _photoFrame(sx: 1100, sy: 500, sw: 2000, sh: 1500);
    final small = await engine.jpegFromFrame(frame, maxSide: 320, maxBytes: 60000);
    final img = await web.window.createImageBitmap(web.Blob([small.toJS].toJS, web.BlobPropertyBag(type: 'image/jpeg'))).toDart;
    expectThat(img.width == 320 && img.height == 240 && small.length <= 60000, '${img.width}×${img.height} ${small.length} bytes');
    try {
      await engine.jpegFromFrame(frame, maxBytes: 500);
      throw StateError('aceitou foto acima do limite');
    } on PlatformException catch (e) {
      expectThat('${e.message}'.contains('jpeg_too_large'), 'erro ${e.code} ${e.message}');
    }
  });

  await check('reconhecimento facial não roda no navegador: load e embed recusados', () async {
    for (final call in [() => engine.load(SfaceModel.fp32), () => engine.embed(_flatFrame(), const FiveLandmarks(rightEye: P(1, 1), leftEye: P(2, 1), nose: P(1.5, 2), mouthRight: P(1, 3), mouthLeft: P(2, 3)))]) {
      try {
        await call();
        throw StateError('não recusou');
      } on PlatformException catch (e) {
        expectThat(e.code == 'unsupported_on_web', 'código ${e.code}');
      }
    }
  });
}
