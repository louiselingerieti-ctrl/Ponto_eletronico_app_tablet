# Regras do R8 para o build de release do terminal.
#
# ONNX Runtime (reconhecimento facial): o código nativo procura as classes Java
# pelo nome. Sem estas regras o R8 as renomeia/remove e o app aborta ao rodar o
# modelo ("JNI DETECTED ERROR IN APPLICATION: java_class == null" em
# OrtSession.run). O plugin face_engine também leva estas regras (consumer-rules.pro);
# aqui ficam explícitas no próprio app.
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class ai.onnxruntime.** { *; }
-keepclasseswithmembernames class * { native <methods>; }
