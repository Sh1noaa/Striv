# Keep Flutter embedding and plugin classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep flutter_local_notifications & GSON/JSON models used by scheduled alarms
-keep class com.dexterous.** { *; }
-keepattributes *Annotation*
-keepclassmembers class * {
    @androidx.annotation.Keep <methods>;
    @androidx.annotation.Keep <fields>;
    @androidx.annotation.Keep <init>(...);
}
-keep class com.google.gson.** { *; }
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# Keep file_picker, share_plus, url_launcher, wakelock_plus
-keep class dev.fluttercommunity.** { *; }
-keep class com.mr.flutter.plugin.** { *; }
-dontwarn com.google.android.play.core.**
-dontwarn java.lang.invoke.StringConcatFactory
-dontwarn javax.annotation.**
