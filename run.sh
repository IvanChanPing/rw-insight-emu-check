#!/bin/bash
# SCRIPTLOOKUP_OK: same adb/uiautomator pattern as run 50129408382 plus uiautomator dump (used in safari26 uidrive)
# Installs the APK, opens it, gets past first-run location prompts by tapping visible buttons, records
# UI dumps + screenshots + logcat. The app's own DBG/insight trace uploads to the owner's server by itself.
mkdir -p out
PKG=com.ruivop.real_weather_recovered
adb root > out/root.txt 2>&1; sleep 3; adb wait-for-device
adb install -r -g app.apk > out/install.txt 2>&1
adb shell dumpsys package $PKG | grep -iE 'primaryCpuAbi|versionCode' > out/pkg.txt
adb emu geo fix -0.1276 51.5072 || true
adb shell settings put secure location_mode 3 || true
adb logcat -c
adb logcat -b all -v time > out/logcat.txt 2>&1 &
LP=$!
shot() { adb shell screencap -p /sdcard/s.png && adb pull /sdcard/s.png "out/shot_$1.png" > /dev/null; }
dump() { adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1; adb pull /sdcard/ui.xml "out/ui_$1.xml" > /dev/null 2>&1; }
# Tap the first node whose text or content-desc equals one of the given labels.
tap_label() {
  dump tmp
  for label in "$@"; do
    b=$(grep -oE "(text|content-desc)=\"$label\"[^>]*bounds=\"\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]\"" out/ui_tmp.xml | head -1 | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]')
    if [ -n "$b" ]; then
      read x1 y1 x2 y2 <<< "$(echo "$b" | tr -d '[]' | tr ',' ' ' | sed 's/\]\[/ /')"
      set -- $(echo "$b" | grep -oE '[0-9]+')
      adb shell input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 ))
      echo "tapped '$label' at $b" >> out/taps.txt
      return 0
    fi
  done
  echo "no match for: $*" >> out/taps.txt
  return 1
}
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > out/launch.txt 2>&1
sleep 25; shot 01_launch; dump 01_launch
for i in 1 2 3 4 5 6; do
  tap_label "Turn on" "While using the app" "Only this time" "Allow" "OK" "Continue" "Use current location" "Current location" "Got it" "Next" "Done" || true
  sleep 8
done
shot 02_after_prompts; dump 02_after_prompts
sleep 60; shot 03_t60; dump 03_t60
sleep 60; shot 04_t120; dump 04_t120
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >> out/launch.txt 2>&1
sleep 60; shot 05_relaunch; dump 05_relaunch
adb shell ls -laR /data/data/$PKG/shared_prefs /data/data/$PKG/no_backup > out/app-files.txt 2>&1
adb shell "grep -o 'name=\"[^\"]*\"' /data/data/$PKG/shared_prefs/*.xml" > out/pref-keys.txt 2>&1
kill $LP
grep -iE 'Firebase|AppCheck|DBG/insight|GenAi|aicore|FATAL|AndroidRuntime|Exception' out/logcat.txt > out/logcat-filtered.txt
wc -l out/logcat.txt out/logcat-filtered.txt
