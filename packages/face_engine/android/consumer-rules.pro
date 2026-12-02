# ONNX Runtime: o código nativo (libonnxruntime.so / JNI) procura as classes Java
# pelo NOME (FindClass) ao criar tensores e resultados. Se o R8 do build de
# release renomear ou remover essas classes, a busca devolve null e o Android
# aborta o app ("JNI DETECTED ERROR IN APPLICATION: java_class == null",
# CRASH_NATIVE status 6) — visto num celular de teste com a 0.3.3.
# Estas regras viajam com o plugin para o app que o usa.
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class ai.onnxruntime.** { *; }
-keepclasseswithmembernames class * { native <methods>; }
