#!/bin/zsh
# Telefonda (Android) o'lchov o'tkazadi, har variant taxminan 25 soniya.
#
#   tool/perf/bench.sh build                      o'lchov APK'sini yig'ib o'rnatadi
#   tool/perf/bench.sh "city=gulobod" "city=karvon,scale=1.0"
#
# Sozlamalar: city, scale (moslashuvchan sifatni o'chiradi), aa, shadow=0, filter,
# cascades, shadowres, shadowdist, inflight, cap (eng ko'p kadr), seconds, warm.
set -e
root=${0:A:h:h:h}
app=com.example.chaqqon
if [[ $1 == build ]]; then
  cd $root
  flutter build apk --profile --target-platform android-arm64 -t tool/perf/bench.dart
  adb install -r build/app/outputs/flutter-apk/app-profile.apk
  exit
fi
for run in "$@"; do
  adb shell am force-stop $app
  adb logcat -c
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell am start -n $app/.MainActivity --esal dart_entrypoint_args $run >/dev/null
  timeout=${LIMIT:-60}
  clocks=()
  until adb logcat -d -s flutter | grep -qE "BENCH tugadi|Unhandled|Exception"; do
    sleep 1
    # Hech kim tegmasa, ekran o'chib qoladi.
    (( timeout % 20 )) || adb shell input keyevent KEYCODE_WAKEUP
    clocks+=$(adb shell 'echo $(cat /sys/kernel/gpu/gpu_clock)/$(cat /sys/kernel/gpu/gpu_busy)' 2>/dev/null)
    (( --timeout > 0 )) || break
  done
  echo "=== $run | $(adb shell dumpsys thermalservice | grep -m1 'Thermal Status') | GPU $clocks"
  adb logcat -d -s flutter | grep -E "BENCH|Exception|Unhandled|rror" | sed 's/^.*flutter *: //'
done
adb shell am force-stop $app
