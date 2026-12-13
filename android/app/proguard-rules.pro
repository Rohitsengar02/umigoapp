# Keep classes reached from native code (JNI) or by reflection.
# WebRTC (LiveKit / flutter_webrtc)
-keep class org.webrtc.** { *; }
-keep class io.livekit.** { *; }
-keep class com.cloudwebrtc.webrtc.** { *; }
# GPUPixel live filters (native CMake library calls back into Java)
-keep class com.pixpark.gpupixel.** { *; }
-keep class com.umigo.umigo.** { *; }
# TensorFlow Lite (Umi Guard on-device NSFW check)
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**
