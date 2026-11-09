#!/bin/bash
# Kája's house interior (docs/tripo_status.md, batch 7). fit NAME SX SY SZ [YAW] — sizes = the old assets/models/NAME.glb (final Godot metres, 0 = keep proportion); Tripo's front looks +X, yaw -90 turns it to +Z (the camera).
cd "$(dirname "$0")/.."
fit() {
  local n=$1; shift
  local src; src=$(ls work/tripo-props/$n/model/tripo-out/*/model.glb 2>/dev/null | tail -1)
  [ -z "$src" ] && { echo "skip $n (no model)"; return; }
  blender -b --factory-startup --python tools/prepare_uv_prop.py -- "$src" assets/tripo/story/$n.glb "$@" 2>&1 | grep UV_PROP
}
# the Committee-room props double as home props (same name as the old model; --legacy-uv restores the old ones)
alias_fit() {
  local n=$1; local from=$2; shift; shift
  blender -b --factory-startup --python tools/prepare_uv_prop.py -- assets/tripo/uv/$from.glb assets/tripo/story/$n.glb "$@" 2>&1 | grep UV_PROP
}
alias_fit crt uv_crt 0 0.62 0
alias_fit radio uv_radio 0.5 0 0
alias_fit floorlamp uv_floorlamp 0 1.85 0
alias_fit plant uv_plant 0 1.3 0
alias_fit coatrack uv_coatrack 0 1.8 0
alias_fit chandelier uv_chandelier 1.1 0 0
fit bed 2.44 1.21 1.34 -90
fit wardrobe 1.30 2.09 0.67 -90
fit nightstand 0.63 1.03 0.55 -90
fit desk 1.50 1.24 0.70 -90
fit chair 0.45 0.99 0.45 -90
fit fridge 0.90 1.92 0.84 -90
fit kitchen 2.15 2.70 0.81 -90
fit sofa 2.06 0.98 0.88 -90
fit sofa_cs 2.18 0.96 0.88 -90
fit tvstand 1.30 0.60 0.52 -90
fit coffeetable 1.14 0.50 0.64 -90
fit wallunit 3.71 1.9 0.55 -90      # Tripo makes it low and wide (raw 1:0.4:0.23); a 2nd generation came out as a side view, so v1 is kept
fit bunkbed 2.13 1.75 1.15 -90
fit kidsdesk 1.50 1.30 0.70 -90
fit wallshelf 1.30 0.40 0.22 -90
fit guitar 0.36 1.51 0.09 -90
fit amp 0.64 0.60 0.33 -90
fit boombox 0.87 0.73 0.35 -90
fit phonetable 0.62 0.86 0.36 -90
