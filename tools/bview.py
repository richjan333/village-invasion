# Helpers executed inside the shared Blender session (via tools/bsend.py): own scene, workbench renders from several angles.
import bpy, math, sys, importlib, os
from mathutils import Vector
TOOLS = "/mnt/disk3/ai/projekty/richard/tools"
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

def work_scene(name="KajaWork"):
    scn = bpy.data.scenes.get(name) or bpy.data.scenes.new(name)
    wm = bpy.context.window_manager
    if wm.windows:
        wm.windows[0].scene = scn
    bpy.context.window.scene = scn if bpy.context.window else None
    return scn

def load_modules(reload=True):
    import charlib
    charlib.MAT_PREFIX = "kj_"
    if reload:
        importlib.reload(charlib)
        charlib.MAT_PREFIX = "kj_"
    import make_characters as mc
    if reload:
        importlib.reload(mc)
    mc.ONLY = {"__none__"}        # never write .glb from the session
    return charlib, mc

def render(path, loc, target, lens=50, size=(900, 900), ortho=None, color_type="TEXTURE"):
    scn = bpy.context.scene
    for m in bpy.data.materials:           # workbench shows diffuse_color: mirror the Principled base colour
        if m.use_nodes and m.node_tree:
            b = m.node_tree.nodes.get("Principled BSDF")
            if b and not any(n.type == "TEX_IMAGE" for n in m.node_tree.nodes):
                c = b.inputs["Base Color"].default_value
                m.diffuse_color = (c[0], c[1], c[2], 1.0)
    cam = bpy.data.objects.get("kj_cam")
    if cam is None:
        cam = bpy.data.objects.new("kj_cam", bpy.data.cameras.new("kj_cam"))
        scn.collection.objects.link(cam)
    scn.camera = cam
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    cam.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        cam.data.ortho_scale = ortho
    scn.render.engine = "BLENDER_WORKBENCH"
    sh = scn.display.shading
    sh.light = "STUDIO"
    sh.color_type = color_type
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_shadows = True
    sh.show_object_outline = True
    scn.render.resolution_x, scn.render.resolution_y = size
    scn.render.filepath = path
    scn.render.film_transparent = False
    scn.world = bpy.data.worlds.get("kj_world") or bpy.data.worlds.new("kj_world")
    scn.world.color = (0.55, 0.55, 0.6)
    bpy.ops.render.render(write_still=True)
    return path
