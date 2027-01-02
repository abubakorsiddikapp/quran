#!/usr/bin/env python3
"""`flutter create` এর পরে চালান: অ্যান্ড্রয়েড প্রজেক্টে দরকারি সেটিংস বসায়।
ENV: APP_ID (যেমন com.siddik.quran), APP_NAME, ADMOB_APP_ID (ঐচ্ছিক, না দিলে টেস্ট আইডি)
"""
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
APP_ID = os.environ.get("APP_ID", "com.example.noorquran")
APP_NAME = os.environ.get("APP_NAME", "কুরআন - হাদিস")
ADMOB = os.environ.get("ADMOB_APP_ID", "ca-app-pub-3940256099942544~3347511713")  # Google test ID


def patch_manifest():
    p = ANDROID / "app/src/main/AndroidManifest.xml"
    x = p.read_text(encoding="utf-8")

    perms = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_COARSE_LOCATION",
        "android.permission.ACCESS_FINE_LOCATION",
        "android.permission.POST_NOTIFICATIONS",
        "android.permission.SCHEDULE_EXACT_ALARM",
        "android.permission.RECEIVE_BOOT_COMPLETED",
        "android.permission.VIBRATE",
        "android.permission.WAKE_LOCK",
        "android.permission.FOREGROUND_SERVICE",
        "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
    ]
    add = "".join(f'    <uses-permission android:name="{n}"/>\n' for n in perms if n not in x)
    if add:
        x = re.sub(r"(<manifest[^>]*>\s*)", lambda m: m.group(1) + "\n" + add, x, count=1)

    x = re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', x, count=1)

    if "com.ryanheise.audioservice.AudioService" not in x:
        audio = (
            '        <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true" tools:ignore="Instantiatable">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.media.browse.MediaBrowserService"/>\n'
            '            </intent-filter>\n'
            '        </service>\n'
            '        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true" tools:ignore="Instantiatable">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.intent.action.MEDIA_BUTTON"/>\n'
            '            </intent-filter>\n'
            '        </receiver>\n'
        )
        if "xmlns:tools" not in x:
            x = x.replace("<manifest ", '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
        x = re.sub(r"(<application[^>]*>\s*)", lambda m: m.group(1) + "\n" + audio, x, count=1)

    if "com.google.android.gms.ads.APPLICATION_ID" not in x:
        meta = f'        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{ADMOB}"/>\n'
        receivers = (
            '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>\n'
            '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
            '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
            '                <action android:name="android.intent.action.TIME_SET"/>\n'
            '                <action android:name="android.intent.action.TIMEZONE_CHANGED"/>\n'
            '                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>\n'
            '                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>\n'
            '            </intent-filter>\n'
            '        </receiver>\n'
        )
        x = re.sub(r"(<application[^>]*>\s*)", lambda m: m.group(1) + "\n" + meta + receivers, x, count=1)
    if "default_notification_channel_id" not in x:
        meta2 = '        <meta-data android:name="com.google.firebase.messaging.default_notification_channel_id" android:value="notices"/>\n'
        x = re.sub(r"(<application[^>]*>\s*)", lambda m: m.group(1) + "\n" + meta2, x, count=1)
    p.write_text(x, encoding="utf-8")
    print("manifest patched")


PROGUARD = """-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keep class com.ryanheise.** { *; }
-keep class com.siddik.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn com.google.android.play.core.**
-dontwarn javax.annotation.**
-dontwarn org.conscrypt.**
"""


def patch_adhan_raw():
    """assets/adhan/ এর আজান ফাইল নোটিফিকেশন শব্দের জন্য res/raw এ কপি করে (adhan.mp3, adhan_fajr.mp3)।"""
    dst = ANDROID / "app/src/main/res/raw"
    for name in ("adhan.mp3", "adhan_fajr.mp3"):
        src = ROOT / "assets/adhan" / name
        if not src.exists():
            print(name, "নেই — সাধারণ নোটিফিকেশন শব্দ ব্যবহার হবে")
            continue
        dst.mkdir(parents=True, exist_ok=True)
        (dst / name).write_bytes(src.read_bytes())
        print(name, "→ res/raw")
    # রিলিজ বিল্ডে রিসোর্স-শ্রিঙ্কার নামে-খোঁজা raw ফাইল মুছে না ফেলে সেজন্য keep.xml
    if dst.exists():
        (dst / "keep.xml").write_text(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@raw/adhan,@raw/adhan_fajr" tools:shrinkMode="strict" />\n',
            encoding="utf-8")


def patch_adhan_native():
    """আজান ফোরগ্রাউন্ড সার্ভিস (Kotlin) বসায়: ম্যানিফেস্ট এন্ট্রি + MainActivity তে 'noor/adhan' চ্যানেল।"""
    acts = list((ANDROID / "app/src/main").rglob("MainActivity.kt"))
    if not acts:
        print("MainActivity.kt নেই — আজান সার্ভিস বসানো হয়নি")
        return
    act = acts[0]
    t = act.read_text(encoding="utf-8")
    m = re.search(r"^package\s+([\w.]+)", t, re.M)
    pkg = m.group(1) if m else APP_ID
    for f in (ROOT / "tool/native").glob("*.kt"):
        (act.parent / f.name).write_text(f.read_text(encoding="utf-8").replace("__PKG__", pkg), encoding="utf-8")
    if "noor/adhan" not in t:
        t = t.replace("import com.ryanheise.audioservice.AudioServiceActivity",
                      "import com.ryanheise.audioservice.AudioServiceActivity\nimport io.flutter.embedding.engine.FlutterEngine\nimport io.flutter.plugin.common.MethodChannel", 1)
        body = (
            "{\n    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {\n"
            "        super.configureFlutterEngine(flutterEngine)\n"
            '        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noor/adhan")\n'
            "            .setMethodCallHandler { call, result -> AdhanScheduler.handle(this, call, result) }\n"
            "    }\n}"
        )
        t, n = re.subn(r"(class MainActivity\s*:\s*AudioServiceActivity\(\))\s*(\{\s*\})?", lambda mm: mm.group(1) + " " + body, t, count=1)
        if n == 0:
            print("MainActivity প্যাচ হয়নি")
        act.write_text(t, encoding="utf-8")
    mf = ANDROID / "app/src/main/AndroidManifest.xml"
    x = mf.read_text(encoding="utf-8")
    if "AdhanService" not in x:
        comp = (
            '        <service android:name=".AdhanService" android:exported="false" android:foregroundServiceType="mediaPlayback"/>\n'
            '        <receiver android:name=".AdhanReceiver" android:exported="false"/>\n'
            '        <receiver android:name=".SurahAlarmReceiver" android:exported="false"/>\n'
            '        <receiver android:name=".AdhanBootReceiver" android:exported="true">\n'
            '            <intent-filter>\n'
            '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
            '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
            '                <action android:name="android.intent.action.TIME_SET"/>\n'
            '                <action android:name="android.intent.action.TIMEZONE_CHANGED"/>\n'
            '            </intent-filter>\n'
            '        </receiver>\n'
        )
        x = re.sub(r"(<application[^>]*>\s*)", lambda mm: mm.group(1) + "\n" + comp, x, count=1)
        mf.write_text(x, encoding="utf-8")
    print("adhan native service patched, package", pkg)


def patch_main_activity():
    """just_audio_background: MainActivity কে AudioServiceActivity বানানো (নোটিফিকেশন কন্ট্রোলের জন্য)।"""
    for f in (ANDROID / "app/src/main").rglob("MainActivity.*"):
        t = f.read_text(encoding="utf-8")
        if "AudioServiceActivity" in t:
            return
        if f.suffix == ".kt":
            t = t.replace("import io.flutter.embedding.android.FlutterActivity", "import com.ryanheise.audioservice.AudioServiceActivity")
            t = t.replace(": FlutterActivity()", ": AudioServiceActivity()")
        elif f.suffix == ".java":
            t = t.replace("import io.flutter.embedding.android.FlutterActivity;", "import com.ryanheise.audioservice.AudioServiceActivity;")
            t = t.replace("extends FlutterActivity", "extends AudioServiceActivity")
        f.write_text(t, encoding="utf-8")
        print(f.name, "patched")
        return


def patch_gradle():
    kts = ANDROID / "app/build.gradle.kts"
    groovy = ANDROID / "app/build.gradle"
    if kts.exists():
        g = kts.read_text(encoding="utf-8")
        g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", g)
        g = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{APP_ID}"', g)
        if "isCoreLibraryDesugaringEnabled" not in g:
            g = re.sub(r"(compileOptions\s*\{)", r"\1\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        if "coreLibraryDesugaring(" not in g:
            if re.search(r"^dependencies\s*\{", g, re.M):
                g = re.sub(r"^(dependencies\s*\{)", r'\1\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")', g, count=1, flags=re.M)
            else:
                g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
        if os.environ.get("CM_KEYSTORE_PATH") and "storeFile" not in g:
            sign = (
                "    signingConfigs {\n"
                '        create("release") {\n'
                '            storeFile = file(System.getenv("CM_KEYSTORE_PATH"))\n'
                '            storePassword = System.getenv("CM_KEYSTORE_PASSWORD")\n'
                '            keyAlias = System.getenv("CM_KEY_ALIAS")\n'
                '            keyPassword = System.getenv("CM_KEY_PASSWORD")\n'
                "        }\n"
                "    }\n"
            )
            g = re.sub(r"(\n\s*buildTypes\s*\{)", "\n" + sign + r"\1", g, count=1)
            g = g.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
        if "isMinifyEnabled" not in g:
            rel = ('\n            isMinifyEnabled = true\n            isShrinkResources = true\n'
                   '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")')
            g = re.sub(r"(\n\s*release\s*\{)", lambda m: m.group(1) + rel, g, count=1)
        (ANDROID / "app/proguard-rules.pro").write_text(PROGUARD, encoding="utf-8")
        kts.write_text(g, encoding="utf-8")
        print("build.gradle.kts patched")
    elif groovy.exists():
        g = groovy.read_text(encoding="utf-8")
        g = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", g)
        g = re.sub(r'applicationId\s+"[^"]*"', f'applicationId "{APP_ID}"', g)
        if "coreLibraryDesugaringEnabled" not in g:
            g = re.sub(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", g, count=1)
        if "coreLibraryDesugaring '" not in g and 'coreLibraryDesugaring "' not in g:
            g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
        if os.environ.get("CM_KEYSTORE_PATH") and "storeFile" not in g:
            sign = (
                "    signingConfigs {\n        release {\n"
                "            storeFile file(System.getenv('CM_KEYSTORE_PATH'))\n"
                "            storePassword System.getenv('CM_KEYSTORE_PASSWORD')\n"
                "            keyAlias System.getenv('CM_KEY_ALIAS')\n"
                "            keyPassword System.getenv('CM_KEY_PASSWORD')\n"
                "        }\n    }\n"
            )
            g = re.sub(r"(\n\s*buildTypes\s*\{)", "\n" + sign + r"\1", g, count=1)
            g = g.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.release")
        if "minifyEnabled" not in g:
            g = re.sub(r"(\n\s*release\s*\{)", r"\1\n            minifyEnabled false\n            shrinkResources false", g, count=1)
        groovy.write_text(g, encoding="utf-8")
        print("build.gradle patched")
    else:
        sys.exit("android/app/build.gradle(.kts) পাওয়া যায়নি — আগে `flutter create` চালান")


KTS_BLOCK = """// --- patched: সব প্লাগইনকে নতুন compileSdk এ কম্পাইল করানো ---
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital") || name.startsWith("lintAnalyze") || name.startsWith("lintReport")) {
            enabled = false
        }
    }
    val forceSdk = Action<Project> {
        val ext = extensions.findByName("android")
        if (ext != null) {
            try {
                ext.javaClass.getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType).invoke(ext, 36)
            } catch (e: Exception) {
                println("compileSdk override skipped for " + name)
            }
        }
    }
    if (state.executed) forceSdk.execute(this) else afterEvaluate(forceSdk)
}
// --- end patch ---

"""

GROOVY_BLOCK = """// --- patched: সব প্লাগইনকে নতুন compileSdk এ কম্পাইল করানো ---
subprojects {
    tasks.configureEach { t ->
        if (t.name.startsWith('lintVital') || t.name.startsWith('lintAnalyze') || t.name.startsWith('lintReport')) {
            t.enabled = false
        }
    }
    def forceSdk = { p ->
        if (p.hasProperty('android')) {
            p.android.compileSdkVersion 36
        }
    }
    if (project.state.executed) { forceSdk(project) } else { afterEvaluate { forceSdk(it) } }
}
// --- end patch ---

"""


def patch_root_gradle():
    kts = ANDROID / "build.gradle.kts"
    groovy = ANDROID / "build.gradle"
    for f, block in ((kts, KTS_BLOCK), (groovy, GROOVY_BLOCK)):
        if f.exists():
            text = f.read_text(encoding="utf-8")
            if "patched: সব প্লাগইনকে" in text:
                return
            f.write_text(block + text, encoding="utf-8")
            print(f.name, "patched")
            return
    sys.exit("android/build.gradle(.kts) পাওয়া যায়নি")


if __name__ == "__main__":
    patch_manifest()
    patch_adhan_raw()
    patch_main_activity()
    patch_adhan_native()
    patch_gradle()
    patch_root_gradle()
