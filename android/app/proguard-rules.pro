# ---------------------------------------------------------------------------
# Release shrinking rules.
#
# AGP 9 minifies release builds with R8 in full mode. Full mode discards the
# "keep everything a library hints at" assumptions, so anything constructed by
# reflection has to be named here or it is gone by the time it is needed.
# ---------------------------------------------------------------------------

# Room builds its databases by loading "<Name>_Impl" by name and calling the
# no-argument constructor. R8 cannot see that call, so without this the
# constructor is stripped and every Room database dies at instantiation.
#
# This is what crashed the app at launch: ML Kit's model downloader pulls in
# WorkManager, whose WorkDatabase is a Room database, and WorkManager is
# started from an androidx.startup provider before any of our code runs — so
# the failure took the whole process down before the first frame.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keepclassmembers class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.room.RoomDatabase { *; }
-dontwarn androidx.room.paging.**

# WorkManager instantiates workers reflectively from a class name stored in its
# database, and reads/writes those rows through generated Room DAOs.
-keep class * extends androidx.work.ListenableWorker { <init>(...); }
-keep class androidx.work.impl.** { *; }
-keep class androidx.work.WorkerParameters { *; }

# androidx.startup discovers initializers by the class names listed in the
# merged manifest, which is another reference R8 cannot follow.
-keep class * implements androidx.startup.Initializer { <init>(); }

# ML Kit resolves its model implementations, and the Play Services modules that
# deliver them, through the dynamite/component loader rather than direct calls.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-dontwarn com.google.mlkit.**

# The text recognition models are optional dependencies; the ones for scripts
# that are not bundled are referenced but absent, which is expected.
-dontwarn com.google.android.gms.**
-keep class com.google.android.gms.common.** { *; }

# Google Mobile Ads loads its mediation and webview bridges by name.
-keep class com.google.android.gms.ads.** { *; }
-keep public class com.google.android.gms.ads.MobileAds { public *; }

# Flutter's deferred-components hooks reference Play Core even when the app
# does not use deferred components.
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
-dontwarn com.google.android.play.core.**
