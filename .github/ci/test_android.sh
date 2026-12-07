#!/usr/bin/env bash
set -euo pipefail
out=$(mktemp -d)
jar="$ANDROID_HOME/platforms/android-35/android.jar"
d8=$(find "$ANDROID_HOME/build-tools" -name d8 -type f | sort -V | tail -n 1)
mkdir -p "$out/classes" "$out/dex"
javac --release 8 -classpath "$jar" -d "$out/classes" src/io/memoedu/usbmicpriority/*.java tests/io/memoedu/usbmicpriority/RoutingControllerTest.java
mapfile -d '' classes < <(find "$out/classes" -name '*.class' -print0)
"$d8" --min-api 33 --lib "$jar" --output "$out/dex" "${classes[@]}"
adb push "$out/dex/classes.dex" /data/local/tmp/usb-pr-test.dex
adb shell 'chmod 444 /data/local/tmp/usb-pr-test.dex'
adb shell 'CLASSPATH=/data/local/tmp/usb-pr-test.dex app_process /system/bin io.memoedu.usbmicpriority.RoutingControllerTest'
adb shell 'CLASSPATH=/data/local/tmp/usb-pr-test.dex app_process /system/bin io.memoedu.usbmicpriority.Main status' > "$out/status.json"
python3 -c "import json,sys; s=json.load(open(sys.argv[1])); assert s['state']=='NOT_STARTED' and s['processAlive'] is False and s['recoveryRequired'] is False" "$out/status.json"
