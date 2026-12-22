import 'dart:js_interop';

import 'package:face_engine/face_engine.dart';
import 'package:ponto_terminal/app/ui/web_camera_source.dart';
import 'package:web/web.dart' as web;

import 'selftest.dart';

/// getUserMedia falso que recusa como o navegador recusa (DOMException com nome).
GetUserMedia _refusing(String name) => (_) => JSPromise<web.MediaStream>(((JSFunction resolve, JSFunction reject) {
      reject.callAsFunction(null, web.DOMException('recusado no teste', name));
    }).toJS).toDart;

Future<void> cameraChecks() async {
  await check('câmera negada: "Permita o uso da câmera no navegador."', () async {
    final s = WebCameraSource(getUserMedia: _refusing('NotAllowedError'));
    try {
      await s.open();
      throw StateError('abriu');
    } on CameraOpenFailure catch (f) {
      expectThat(f.name == 'NotAllowedError' && f.message == 'Permita o uso da câmera no navegador.', '${f.name}: ${f.message}');
    }
    expectThat(!s.isOpen, 'não ficou aberta');
  });

  await check('câmera sem aparelho: "Câmera indisponível (NotFoundError)."', () async {
    try {
      await WebCameraSource(getUserMedia: _refusing('NotFoundError')).open();
      throw StateError('abriu');
    } on CameraOpenFailure catch (f) {
      expectThat(f.message == 'Câmera indisponível (NotFoundError).', f.message);
    }
  });

  // A câmera falsa do Chrome (--use-fake-device-for-media-stream) só existe no Chrome do autoteste.
  if (!web.window.navigator.userAgent.contains('Chrome')) return;
  await check('câmera de verdade (falsa do Chrome): quadros RGBA de até 640 px que o detector aceita', () async {
    final s = WebCameraSource();
    await s.open();
    try {
      CameraFrame? f;
      for (var i = 0; i < 50 && f == null; i++) {
        f = s.grab();
        if (f == null) await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expectThat(f != null, 'chegou quadro');
      expectThat(f!.rotation == 0 && f.nv21.isEmpty && f.width <= 640 && f.height <= 640 && f.width > 0, '${f.width}×${f.height}');
      expectThat(f.rgba!.length == f.width * f.height * 4, 'RGBA completo');
      final d = await FaceEngine().detect(f);
      expectThat(d.uprightWidth == f.width, 'detector rodou (${d.faces.length} rostos)');
      final jpeg = await FaceEngine().jpegFromFrame(f);
      expectThat(jpeg[0] == 0xFF && jpeg[1] == 0xD8, 'foto do quadro');
    } finally {
      s.close();
    }
    expectThat(!s.isOpen, 'fechou');
    final tracks = (s.video.srcObject as web.MediaStream?)?.getTracks().toDart ?? const [];
    expectThat(tracks.isEmpty, 'câmera solta (luz da câmera apaga)');
  });
}
