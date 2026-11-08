#!/bin/bash
# Fits the batch-6 Tripo props (work/tripo-props/NAME/model/...) to game sizes (see docs/tripo_status.md, batch 6): NAME SX SY SZ (0 = keep proportion) [YAW] [ORIGIN]
cd "$(dirname "$0")/.."
fit() {
  local n=$1; shift
  local src; src=$(ls work/tripo-props/$n/model/tripo-out/*/model.glb 2>/dev/null | tail -1)
  [ -z "$src" ] && { echo "skip $n (no model)"; return; }
  blender -b --factory-startup --python tools/prepare_uv_prop.py -- "$src" assets/tripo/story/$n.glb "$@" 2>&1 | grep UV_PROP
}
fit rock_a 0 1.0 0
fit rock_b 0 1.0 0
fit rock_moss 0 2.0 0
fit stump 0 0.8 0
fit log 4.0 0 0
fit fern 0 1.0 0
fit water_tower 0 20 0
fit silo 6.5 13 5.8
fit trailer 5.5 0 0 90
fit round_bale 0 1.4 0
fit windsock 0 5 0
fit cargo_robot 0 2.2 0
fit cleaning_robot 0 0.35 0
fit camera_drone 0 0.8 0
fit stasis_pod 0 3.0 0
fit centrifuge 0 1.8 0
fit holo_table 0 1.6 0
fit terminal 0 1.4 0
