# ProGuard / R8 keep rules for Manejo Certo (Android Release)

# Flutter embedding & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Home Screen Widgets (home_widget 0.11+ & AppWidgetProviders)
-keep class es.antonborri.home_widget.** { *; }
-keep class br.app.manejocerto.manejo_certo.ManejoCertoCompactWidgetProvider { *; }
-keep class br.app.manejocerto.manejo_certo.ManejoCertoExpandedWidgetProvider { *; }
-keep class br.app.manejocerto.manejo_certo.ManejoCertoWideWidgetProvider { *; }
-keep class br.app.manejocerto.manejo_certo.ManejoCertoLargeWidgetProvider { *; }
-keep class br.app.manejocerto.manejo_certo.ManejoCertoWidgetRenderer { *; }

# WorkManager (AndroidX + flutter workmanager)
-keep class androidx.work.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }

# Drift / SQLite FFI & JNI
-keep class org.sqlite.** { *; }
-keep class com.sun.jna.** { *; }
-dontwarn com.sun.jna.**

# Firebase / Google Sign-In
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.auth.** { *; }
-dontwarn com.google.android.gms.**
-dontwarn org.slf4j.**
