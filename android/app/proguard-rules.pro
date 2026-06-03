# Keep TensorFlow Lite GPU delegate classes
-keep class org.tensorflow.lite.gpu.** { *; }
-keep interface org.tensorflow.lite.gpu.** { *; }

# Keep TensorFlow Lite core classes
-keep class org.tensorflow.lite.** { *; }
-keep interface org.tensorflow.lite.** { *; }

# Suppress missing GPU delegate factory class warnings from R8
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}
