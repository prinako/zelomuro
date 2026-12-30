# Keep Zelomuro application entry points, services, and Pigeon DTOs/APIs intact.
-keep class online.prinako.zelomuro.** { *; }

# Keep Flutter embedding plugin registrant.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Strip verbose, debug, and info Android Log calls in release builds to prevent
# accidental leakage of sensitive local diagnostics.
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
