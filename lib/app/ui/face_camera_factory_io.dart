import 'package:face_engine/face_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'face_camera.dart';

Widget buildFaceCamera({Key? key, required FaceEngine engine, required FrameHandler onFrame, ValueListenable<bool>? light}) =>
    FaceCamera(key: key, engine: engine, onFrame: onFrame, light: light);
