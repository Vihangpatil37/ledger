# Flutter embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.chailedger.android_app.** { *; }

# Keep Android AppWidgetProvider & BroadcastReceiver
-keep class com.chailedger.android_app.LedgerWidgetProvider { *; }

# Keep sqlite3 / Drift FFI & JNI bindings
-keep class eu.simonbinder.sqlite3.** { *; }
-keepclassmembers class * {
    @androidx.annotation.Keep *;
}

# Keep flutter_secure_storage & Tink crypto classes
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }

# Keep flutter_contacts plugin classes
-keep class co.quis.flutter_contacts.** { *; }
-keep class com.flutter.contacts.** { *; }

-dontwarn java.lang.invoke.StringConcatFactory
-dontwarn com.google.errorprone.annotations.**
-dontwarn com.google.android.play.core.**
