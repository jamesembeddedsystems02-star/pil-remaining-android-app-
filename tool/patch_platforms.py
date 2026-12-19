#!/usr/bin/env python3
"""Applies the app's native settings to freshly generated android/ and ios/
folders (`flutter create --platforms=android,ios .`). Safe to run repeatedly.

Android: app label, notification permissions and receivers, core library
desugaring (required by flutter_local_notifications).
iOS: display name.
"""
import pathlib
import re
import sys

APP_NAME = "Pills Remaining"
DESUGAR = "com.android.tools:desugar_jdk_libs:2.1.4"
root = pathlib.Path(__file__).resolve().parent.parent


def patch_manifest():
    path = root / "android/app/src/main/AndroidManifest.xml"
    if not path.exists():
        return
    text = path.read_text()
    text = re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text, count=1)
    if "POST_NOTIFICATIONS" not in text:
        perms = (
            '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n'
            '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n'
        )
        text = text.replace("    <application", perms + "    <application", 1)
    if "ScheduledNotificationReceiver" not in text:
        receivers = (
            '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />\n'
            '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
            "            <intent-filter>\n"
            '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
            '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
            '                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>\n'
            '                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>\n'
            "            </intent-filter>\n"
            "        </receiver>\n"
        )
        text = text.replace("    </application>", receivers + "    </application>", 1)
    path.write_text(text)
    print("patched", path.relative_to(root))


def patch_gradle():
    kts = root / "android/app/build.gradle.kts"
    groovy = root / "android/app/build.gradle"
    if kts.exists():
        path, flag, dep = (
            kts,
            "isCoreLibraryDesugaringEnabled = true",
            f'dependencies {{\n    coreLibraryDesugaring("{DESUGAR}")\n}}\n',
        )
    elif groovy.exists():
        path, flag, dep = (
            groovy,
            "coreLibraryDesugaringEnabled true",
            f"dependencies {{\n    coreLibraryDesugaring '{DESUGAR}'\n}}\n",
        )
    else:
        return
    text = path.read_text()
    if "oreLibraryDesugaringEnabled" not in text:
        new, n = re.subn(r"compileOptions\s*\{", lambda m: m.group(0) + "\n        " + flag, text, count=1)
        if n == 0:
            sys.exit(f"compileOptions block not found in {path}")
        text = new
    if "desugar_jdk_libs" not in text:
        text = text.rstrip("\n") + "\n\n" + dep
    path.write_text(text)
    print("patched", path.relative_to(root))


def patch_ios():
    path = root / "ios/Runner/Info.plist"
    if not path.exists():
        return
    text = path.read_text()
    text = re.sub(
        r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
        lambda m: m.group(1) + APP_NAME + m.group(2),
        text,
        count=1,
    )
    path.write_text(text)
    print("patched", path.relative_to(root))


patch_manifest()
patch_gradle()
patch_ios()
