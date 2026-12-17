# Preservar as pontes de comunicação do WebView do Flutter
-keepattributes *Annotation*,EnclosingMethod,Signature,InnerClasses

-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugin.editing.** { *; }
-keep class io.flutter.plugin.common.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }

-keep class com.pichillilorenzo.flutter_inappwebview.** { *; }

-keep class android.webkit.** { *; }

# Impede que o ProGuard quebre as chamadas do JavaScriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}