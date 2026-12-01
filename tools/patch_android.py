import glob, os, re, sys

sys.path.insert(0, os.path.dirname(__file__))
import gen_sounds

# ---------- Gradle (desugaring for flutter_local_notifications) ----------
for name in ("build.gradle.kts", "build.gradle"):
    p = os.path.join("android", "app", name)
    if not os.path.exists(p):
        continue
    s = open(p, encoding="utf-8").read()
    if name.endswith(".kts"):
        s = s.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
        dep = '\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:1.2.2")'
    else:
        s = s.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1)
        dep = "\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:1.2.2'"
    if re.search(r"^dependencies\s*\{", s, re.M):
        s = re.sub(r"^dependencies\s*\{", lambda m: m.group(0) + dep, s, count=1, flags=re.M)
    else:
        s += "\ndependencies {" + dep + "\n}\n"
    open(p, "w", encoding="utf-8").write(s)
    break

# ---------- Manifest ----------
m = os.path.join("android", "app", "src", "main", "AndroidManifest.xml")
s = open(m, encoding="utf-8").read()
perms = """    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <uses-permission android:name="android.permission.WAKE_LOCK"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT"/>
    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>
    <uses-permission android:name="android.permission.ACCESS_NOTIFICATION_POLICY"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
"""
s = s.replace("<application", perms + "    <application", 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Study Pro"', s, count=1)
s = s.replace("<activity", '<activity android:showWhenLocked="true" android:turnScreenOn="true"', 1)
receivers = """        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    """
s = s.replace("</application>", receivers + "</application>", 1)
open(m, "w", encoding="utf-8").write(s)

# ---------- Alarm sounds (res/raw) ----------
gen_sounds.main(os.path.join("android", "app", "src", "main", "res", "raw"))

# ---------- Native Kotlin (ringtone picker, preview, settings) ----------
found = glob.glob(os.path.join("android", "app", "src", "main", "kotlin", "**", "MainActivity.kt"), recursive=True)
if not found:
    raise SystemExit("MainActivity.kt not found")
target = found[0]
old = open(target, encoding="utf-8").read()
pkg = re.search(r"^package\s+.+$", old, re.M).group(0)
new = open(os.path.join("native", "MainActivity.kt"), encoding="utf-8").read()
new = re.sub(r"^package\s+.+$", pkg, new, count=1, flags=re.M)
open(target, "w", encoding="utf-8").write(new)
print("patched OK ->", target)
