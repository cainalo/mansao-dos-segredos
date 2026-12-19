# Regras do R8 da Turmora (2026-12-19).
# Os plugins Flutter trazem as próprias regras de consumidor; aqui ficam
# só proteções explícitas para reflexão/JNI usados pela câmera (QR) e áudio.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
