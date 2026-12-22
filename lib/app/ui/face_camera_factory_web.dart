import 'package:face_engine/face_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'face_camera.dart';
import 'face_camera_web.dart';

Widget buildFaceCamera({Key? key, required FaceEngine engine, required FrameHandler onFrame, ValueListenable<bool>? light}) =>
    WebFaceCamera(key: key, engine: engine, onFrame: onFrame, light: light);
