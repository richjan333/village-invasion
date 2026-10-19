# Bakes the socket offset of the carbine Evidence 58 into assets/models/carbine_e58.glb: the root "Carbine" node is moved by CARB_SHIFT
# (same constant as in tools/kaja_refine.py) so the pistol grip and hand-guard land in Kaja's carbine fists (WeaponSocket/CarbineHands).
# usage: blender -b --python tools/carbine_e58_offset.py -- <in.glb> <out.glb> [dx dy dz]
import bpy, sys
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["assets/models/carbine_e58.glb", "assets/models/carbine_e58.glb"]
SRC, OUT = argv[0], argv[1]
SHIFT = Vector([float(v) for v in argv[2:5]]) if len(argv) >= 5 else Vector((-0.02, 0.0, 0.0))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
roots = [o for o in bpy.data.objects if o.parent is None]
assert len(roots) == 1 and roots[0].name == "Carbine", [o.name for o in roots]
root = roots[0]
root.location = SHIFT
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
print("CARBINE OFFSET", tuple(SHIFT), "->", OUT)
