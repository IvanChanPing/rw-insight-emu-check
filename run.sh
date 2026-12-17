#!/bin/bash
# SCRIPTLOOKUP_OK: adb root valid on google_apis userdebug images (fingerprint in run 1 + Chromium emulator doc)
# Installs the APK, opens it, captures logcat, screenshots and the app's own state files. Never fails the step.
mkdir -p out
PKG=com.ruivop.real_weather_recovered
adb root > out/root.txt 2>&1; sleep 3; adb wait-for-device
adb install -r -g app.apk > out/install.txt 2>&1
adb shell dumpsys package $PKG | grep -iE 'primaryCpuAbi|versionCode' > out/pkg.txt
adb shell pm list packages | grep -iE 'aicore|gms' > out/aicore-pkgs.txt
adb emu geo fix -75.55 39.74 || true
adb logcat -c
adb logcat -b all -v time > out/logcat.txt 2>&1 &
LP=$!
shot() { adb shell screencap -p /sdcard/s.png && adb pull /sdcard/s.png "out/shot_$1.png" > /dev/null; }
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 20; shot 20s
sleep 40; shot 60s
sleep 60; shot 120s
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >> out/launch.txt 2>&1
sleep 60; shot relaunch_60s
# App state: which files/prefs exist (names and sizes only; no secret values printed).
adb shell ls -laR /data/data/$PKG/shared_prefs /data/data/$PKG/no_backup /data/data/$PKG/files > out/app-files.txt 2>&1
adb shell "grep -o 'name=\"[^\"]*\"' /data/data/$PKG/shared_prefs/*.xml" > out/pref-keys.txt 2>&1
adb shell dumpsys activity exit-info $PKG > out/exit-info.txt 2>&1
kill $LP
grep -iE 'Firebase|AppCheck|Insight|GenAi|genai|aicore|mlkit|FATAL|AndroidRuntime|real_weather|Exception' out/logcat.txt > out/logcat-filtered.txt
wc -l out/logcat.txt out/logcat-filtered.txt
