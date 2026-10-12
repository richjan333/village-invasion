#!/bin/bash
# Records a gameplay video with Godot's Movie Maker (fixed 30 fps, deterministic, slower than real time) and converts it to mp4.
# usage: tools/record.sh <out.mp4> <seconds> [godot args after --, e.g. --skipintro --autoplay --god --cheat...]
# example: tools/record.sh /tmp/clip.mp4 20 --skipintro --autoplay --god --shot-x=100
out=${1:?out.mp4}; secs=${2:?seconds}; shift 2
frames=$((secs * 30))
avi="${out%.mp4}.avi"
godot --path "$(dirname "$0")/.." --write-movie "$avi" --fixed-fps 30 --disable-vsync --quit-after "$frames" -- "$@" > /dev/null 2>&1
ffmpeg -y -loglevel error -i "$avi" -c:v libx264 -crf 23 -pix_fmt yuv420p "$out" && rm -f "$avi"
echo "$out"
