#!/bin/bash
# Batch 8 (docs/tripo_status.md): repair plant machines, tools, milk truck, waste container. fit NAME SX SY SZ [YAW]; front-view prompts need yaw -90 (front +X -> +Z), side-view prompts (nose to the right = +X) yaw 0.
cd "$(dirname "$0")/.."
fit() {
  local n=$1; shift
  local src; src=$(ls work/tripo-props/$n/model/tripo-out/*/model.glb 2>/dev/null | tail -1)
  [ -z "$src" ] && { echo "skip $n (no model)"; return; }
  blender -b --factory-startup --python tools/prepare_uv_prop.py -- "$src" assets/tripo/story/$n.glb "$@" 2>&1 | grep UV_PROP
}
fit lathe 2.4 1.3 0.9 -90
fit milling_machine 1.3 1.9 1.1 -90
fit workbench 2.0 1.1 0.8 -90
fit forklift 2.6 2.1 1.2 90
fit wheelbarrow 1.5 0.75 0.65 90
fit crane_trolley 1.0 2.4 0.9 -90
fit milk_truck 8.0 3.0 2.5 0
fit waste_container 1.2 1.4 1.0 -90
