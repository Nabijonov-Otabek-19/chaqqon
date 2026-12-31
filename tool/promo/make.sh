#!/bin/zsh
# Reklama videosi va README'dagi GIF'ni boshidan oxirigacha chiqaradi (macOS, 3-4 daqiqa).
#
#   tool/promo/make.sh [chiqish.mp4]
set -e
setopt nonomatch
root=${0:A:h:h:h}
out=${1:-$root/promo/chaqqon_cinematic.mp4}
work=$(mktemp -d)
sandbox=~/Library/Containers/com.example.chaqqon/Data/tmp
cd $root

flutter build macos --profile -t tool/promo/trailer.dart
app=$root/build/macos/Build/Products/Profile/chaqqon.app/Contents/MacOS/chaqqon
swiftc -O tool/promo/movie.swift -o $work/movie 2>/dev/null

# Ikki yarmi parallel suratga olinadi.
rm -f $sandbox/promo_*.json
SHOTS=01,02,03,04,05,06,07 $app 2>$work/a.log | $work/movie encode $work/a.mp4 &
SHOTS=08,09,10,11,12,13,14,15,16 $app 2>$work/b.log | $work/movie encode $work/b.mp4 &
wait
if grep -h XATO $work/a.log $work/b.log; then exit 1; fi

python3 tool/promo/soundtrack.py $sandbox $work/sound.wav
mkdir -p ${out:h}
$work/movie join $work/film.mp4 $work/sound.wav $work/a.mp4 $work/b.mp4
mv $work/film.mp4 $out
$work/movie gif ${out:r}.gif $out
rm -f $sandbox/promo_*.json
rm -rf $work macos/DerivedData
