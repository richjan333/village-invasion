#!/bin/bash
# Normalize every generated neighbour (static T-pose model): tools/normalize_all_neighbours.sh
cd "$(dirname "$0")/.."
declare -A H=([cap]=1.72 [m3]=1.75 [old]=1.59 [scarf]=1.55 [f2]=1.63 [f3]=1.67)
for n in cap m3 old scarf f2 f3; do
  src=$(ls work/tripo-neighbours/$n/model/tripo-out/*/model.glb | head -1)
  blender -b --factory-startup --python tools/prepare_neighbour_tripo.py -- "$src" work/tripo-neighbours/$n/${n}_static.glb ${H[$n]} Villager_${n}_Tripo 2>&1 | grep NEIGHBOUR_TRIPO
done
