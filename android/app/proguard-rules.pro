# Flutter specific rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Flutter engine classes
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Keep Platform Channel classes
-keep class com.sanjaya.moviehub.** { *; }

# ✅ Keep Volume Controller plugin classes (fix for volume_controller package)
-keep class com.ggichure.github.volume.VolumeControllerPlugin { *; }
-keep class com.ggichure.github.volume.** { *; }

# ✅ Keep Screen Brightness plugin classes
-keep class com.github.michaelmodjj.screen_brightness.** { *; }

# ✅ Keep YouTube Player plugin classes
-keep class com.google.android.youtube.player.** { *; }
-keep class com.ytplayer.** { *; }

# ✅ Keep WebView classes
-keep class android.webkit.** { *; }
-dontwarn android.webkit.**

# ✅ Keep Cached Network Image classes
-keep class com.bumptech.glide.** { *; }
-keep class com.facebook.fresco.** { *; }
-dontwarn com.bumptech.glide.**

# ✅ Keep Share Plus classes
-keep class com.arthenica.mobileffmpeg.** { *; }

# ✅ Keep URL Launcher classes
-keep class androidx.browser.** { *; }

# ✅ Keep Provider classes
-keep class androidx.lifecycle.** { *; }

# ✅ Keep Kotlin metadata
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**
-keepclassmembers class kotlin.Metadata {
    public *;
}

# Remove debug logs in release build (optional)
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}

# Improve obfuscation
-optimizationpasses 5
-dontusemixedcaseclassnames
-dontskipnonpubliclibraryclasses
-verbose

# Keep our MainActivity class
-keep class com.sanjaya.moviehub.MainActivity { *; }
-keep class com.sanjaya.moviehub.moviehub.MainActivity { *; }

# Keep all classes in our package (if your MainActivity is in nested package)
-keep class com.sanjaya.moviehub.moviehub.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep public constructors
-keepclassmembers class * {
    public <init>(android.content.Context, android.util.AttributeSet);
}

# Keep JavaScript interface methods (for WebView)
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Fix for possible WebView issues
-keepattributes JavascriptInterface
-keepattributes *Annotation*

# Fix for possible serialization issues
-keepattributes Signature
-keepattributes SourceFile,LineNumberTable