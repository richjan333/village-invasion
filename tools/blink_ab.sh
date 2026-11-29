cd /home/deck/projekty/village-invasion
# R1 blink hunt: records 300 frames walking in the fields with the given flag and counts the blinks (tools/blink_detect.py). Usage: tools/blink_ab.sh "" --no-fx-bloom
S=${S:-/tmp/blink}; mkdir -p $S
for fl in "$@"; do
  rm -rf $S/ab; mkdir -p $S/ab
  timeout 300 godot --path . --write-movie $S/ab/f.png --fixed-fps 30 --disable-vsync --quit-after 300 -- --start=fields --nospawn --god --perfprobe=walk --perf-walk=1 --perf-warm=1 --perf-secs=100 $fl > /dev/null 2>&1
  pkill -f "write-movie $S/ab" 2>/dev/null
  echo "$fl: $(python3 tools/blink_detect.py $S/ab 140 | head -1)"
done
echo AB_END
