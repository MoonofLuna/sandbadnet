# Keep the Xray/V2Ray plugin's JNI-facing classes and Gson-serialized models intact.
-keep class libv2ray.** { *; }
-keep class go.** { *; }
-keep class com.v2ray.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn org.conscrypt.**
-dontwarn org.bouncycastle.**
-dontwarn org.openjsse.**
