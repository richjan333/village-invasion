#!/bin/bash
# Rebake + split every armed neighbour from its Tripo download: tools/build_aim_neighbours.sh
cd "$(dirname "$0")/.."
declare -A H=([cap]=1.72 [m3]=1.75 [scarf]=1.55 [f2]=1.63 [f3]=1.67)
declare -A N=([cap]=VillagerCapAim [m3]=VillagerM3Aim [scarf]=VillagerScarfAim [f2]=VillagerF2Aim [f3]=VillagerF3Aim)
for n in cap m3 scarf f2 f3; do
  src=$(ls work/tripo-neighbours/$n/aim/model/model.glb work/tripo-neighbours/$n/aim/model/tripo-out/*/model.glb 2>/dev/null | head -1)
  blender -b --factory-startup --python tools/rebake_neighbour_texture.py -- "$src" work/tripo-neighbours/$n/aim/rebaked.glb 2048 2>&1 | grep -E "REBAKE|rror"
  blender -b --factory-startup --python tools/split_neighbour_aim.py -- work/tripo-neighbours/$n/aim/rebaked.glb assets/tripo/neighbours/villager_${n}_aim.glb ${H[$n]} ${N[$n]} 2>&1 | grep -E "SPLIT_AIM|rror"
done
