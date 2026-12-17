#!/bin/bash
# Installs the APK, opens it, captures logcat + screenshots. Never fails the step.
mkdir -p out
PKG=com.ruivop.real_weather_recovered
adb install -r -g app.apk > out/install.txt 2>&1
adb shell dumpsys package $PKG | grep -iE 'primaryCpuAbi|versionCode' > out/pkg.txt
adb emu geo fix -75.55 39.74 || true
adb logcat -c
adb logcat -v time > out/logcat.txt 2>&1 &
LP=$!
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
for t in 20 60 120; do
  sleep $(( t == 20 ? 20 : 40 ))
  adb exec-out screencap -p > out/shot_${t}s.png
done
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >> out/launch.txt 2>&1
sleep 60
adb exec-out screencap -p > out/shot_relaunch_60s.png
adb shell dumpsys activity exit-info $PKG > out/exit-info.txt 2>&1
kill $LP
grep -iE 'Firebase|AppCheck|WeatherInsight|GenAi|genai|aicore|mlkit|FATAL|AndroidRuntime|real_weather' out/logcat.txt > out/logcat-filtered.txt
wc -l out/logcat.txt out/logcat-filtered.txt
