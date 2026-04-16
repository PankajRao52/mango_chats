-keep class **.zego.** { *; }
-keep class **.zpush.** { *; }
-keep class im.zego.zegoexpress.** { *; }
-keep class org.webrtc.** { *; }
-keep class zego.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Flutter Wrapper rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

-dontwarn io.flutter.embedding.**
-dontwarn com.google.android.play.core.**
-dontwarn org.webrtc.**
-ignorewarnings
