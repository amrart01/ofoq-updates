#!/bin/bash
# تشغيل حقيقي على أندرويد: وقت الفتح، الصور، الأخطاء، الذاكرة
P=app.ofoq.adhkar; O=out; mkdir -p $O; A="adb shell"
echo "RES api $($A getprop ro.build.version.sdk) webview $($A dumpsys package com.google.android.webview com.android.webview com.android.chrome | grep -m3 versionName | tr -d '\r' | tr '\n' ' ') ram $($A cat /proc/meminfo | head -1 | tr -d '\r')"
adb install -r -g ${1:-Ofoq.apk} | tail -1
for r in cold1 cold2; do
 $A am force-stop $P; adb logcat -c; $A am start -W -n $P/.MainActivity | grep -E "TotalTime" | tr -d '\r' | sed "s/^/RES $r /"
 for t in 1 2 3 5 8 12 20; do sleep $([ $t -lt 3 ] && echo 1 || ([ $t = 3 ] && echo 1 || ([ $t = 5 ] && echo 2 || ([ $t = 20 ] && echo 8 || echo 3)))); adb exec-out screencap -p > $O/${r}_$t.png; echo "RES $r $t size $(stat -c %s $O/${r}_$t.png)"; [ $r = cold2 ] && [ $t = 8 ] && break; done
 adb logcat -d -v time > $O/$r.log; grep -E "CONSOLE|FATAL|AndroidRuntime|render process|Renderer|lowmemory|ANR|Displayed $P|OutOfMemory|Skipped|chromium" $O/$r.log | grep -v "Finished compiling" | cut -c1-260 | head -30 | sed "s/^/RES L /"
done
$A dumpsys meminfo $P | grep -E "TOTAL|Graphics|Native Heap|WebView" | head -6 | sed 's/^/RES M /'
$A ps -A 2>/dev/null | grep -iE "sandboxed|webview" | sed 's/^/RES PS /' | cut -c1-160
