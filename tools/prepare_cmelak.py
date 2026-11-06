"""Z-37 Čmelák for the flight, hangar and deck: the Tripo image-to-model result of a photo of the yellow OK-AIX (work/tripo-props/cmelak_z37/).
blender -b --factory-startup --python tools/prepare_cmelak.py -- IN.glb OUT.glb LENGTH_M
Tripo's front looks to glTF +Z (Blender -Y): it is turned to +X. The baked propeller and spinner (the frontmost slice) are cut off, because the game spins its own blade
there; LENGTH_M is the length of the whole plane WITH the propeller. Origin: centre of the body in X/Y, lowest point on Z = 0. Textures are scaled down to 2048 px.
Prints the hub position (the game puts the spinning blade there)."""
import math, os, sys
import bpy, bmesh
from mathutils import Matrix
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, length = os.path.abspath(a[0]), os.path.abspath(a[1]), float(a[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
me = ob.data
me.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4); ob.parent = None
ys = [v.co.y for v in me.vertices]
lo, hi = min(ys), max(ys)
cut = lo + (hi - lo) * 0.10      # the frontmost tenth: propeller and spinner (the cowling starts behind it)
hub = [v.co.copy() for v in me.vertices if v.co.y < cut]
hx = sum(p.x for p in hub) / len(hub); hz = sum(p.z for p in hub) / len(hub)
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < cut], context='VERTS')
bm.to_mesh(me); bm.free()
me.transform(Matrix.Rotation(math.pi / 2, 4, 'Z'))      # Blender -Y (the nose) -> +X
vs = [v.co for v in me.vertices]
lo3 = [min(v[i] for v in vs) for i in range(3)]; hi3 = [max(v[i] for v in vs) for i in range(3)]
s = length / (hi - lo)
cx = (lo3[0] + hi3[0]) / 2; cy = (lo3[1] + hi3[1]) / 2
me.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-cx, -cy, -lo3[2])))
for p in me.polygons: p.use_smooth = True
# hub position after the same transform: the rotation maps (x, y) to (-y, x)
hub_new = ((-(cut) - cx) * s, ((hx) - cy) * s, (hz - lo3[2]) * s)
for img in bpy.data.images:
    if img.size[0] > 2048: img.scale(2048, 2048)
root = bpy.data.objects.new('Cmelak', None); bpy.context.collection.objects.link(root); ob.parent = root
bpy.ops.object.select_all(action='DESELECT'); root.select_set(True); ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_image_format='JPEG', export_jpeg_quality=90)
dims = [(hi3[i] - lo3[i]) * s for i in range(3)]
print(f'PREPARE_CMELAK size_xyz={tuple(round(x, 3) for x in dims)} hub_xyz={tuple(round(x, 3) for x in hub_new)} tris={len(me.polygons)}', flush=True)
sys.stdout.flush(); os._exit(0)
