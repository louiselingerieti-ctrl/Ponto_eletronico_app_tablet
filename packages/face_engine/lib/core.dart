/// Parte PURA do motor (Dart sem Flutter): vetor do rosto, comparação 1:N,
/// regras de qualidade, prova de vida e decodificação do YuNet. Pode ser usada
/// nas camadas de domínio/aplicação de quem usa o motor. O canal nativo
/// (câmera, ONNX Runtime) fica em `face_engine.dart`.
library;

export 'src/core/alignment.dart';
export 'src/core/liveness.dart';
export 'src/core/matching.dart';
export 'src/core/metrics.dart';
export 'src/core/yunet.dart';
