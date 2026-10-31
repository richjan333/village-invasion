# Sculpted cars: Skoda 120-style notchback (car_teal) and Trabant 601-style (car_pink).
# Body = one lofted shell per car (side profile as a height/width spline) + glass, lamps, bumpers, wheels with real tyres.
#   blender -b --python tools/make_cars.py
import bpy, bmesh, math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, loft, blob, box, strand, cyl, empty, clear, join
from mathutils import Vector

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models"))
ONLY = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()

def export(root, name):
    if ONLY and name not in ONLY:
        return
    bpy.ops.object.select_all(action="DESELECT")
    st = [root]
    while st:
        o = st.pop(); o.select_set(True); st.extend(o.children)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
    print("exported", name)

GLASS = mat("cglass2", "#26334f", rough=0.04, metal=0.7)
CHROME = mat("chrome2", "#d6dae2", rough=0.12, metal=1.0)
RUBBER = mat("tyre", "#17171a", rough=0.9)
BLACKP = mat("blackplastic", "#1a1a1e", rough=0.6)
HEAD = mat("headlamp2", "#ffe9b0", rough=0.1, em=2.2)
TAIL = mat("taillamp2", "#d02020", rough=0.2, em=1.4)
AMBER = mat("amberlamp", "#ff9a20", rough=0.2, em=1.6)
RIM = mat("steelrim", "#8f97a6", rough=0.35, metal=0.9)
DARKM = mat("darkunder", "#0e0e12", rough=0.9)
PLATE = mat("plate2", "#f0ece0", rough=0.6)

def body_shell(name, prof, B, parent, length, width):
    """prof: list of (x, z_bottom, z_top, half_width) stations along the car (front +X). Builds a lofted shell with a flat floor."""
    ctrl = []
    for (x, zb, zt, hw, ex) in prof:
        zc = (zb + zt) / 2
        ctrl.append((x, 0, zc, 0.0, 0.0))
    # a section-by-section loft along X using super-ellipse sections in the YZ plane
    ctrl = [(x, 0.0, (zb + zt) / 2, (zt - zb) / 2, hw, ex) for (x, zb, zt, hw, ex) in prof]
    return loft(name, ctrl, [B], rings=40, segs=40, parent=parent, ref=(0, 0, 1), perim=2.2, jitter=0.0)

def wheel(root, x, y, r=0.31, w=0.22):
    s = 1 if y > 0 else -1
    cyl("tyre", (x, y, r), r, w, RUBBER, axis="y", seg=28, parent=root)
    cyl("tyrewall", (x, y + s * w * 0.46, r), r * 0.78, 0.02, RUBBER, axis="y", seg=28, parent=root)
    cyl("rim", (x, y + s * w * 0.5, r), r * 0.62, 0.025, RIM, axis="y", seg=24, parent=root)
    cyl("cap", (x, y + s * w * 0.53, r), r * 0.26, 0.03, CHROME, axis="y", seg=16, parent=root)
    for k in range(5):
        a = k * 2 * math.pi / 5
        blob("bolt", (x + math.cos(a) * r * 0.17, y + s * w * 0.55, r + math.sin(a) * r * 0.17), (0.01, 0.008, 0.01), CHROME, 6, parent=root)
    cyl("arch", (x, y - s * 0.03, r), r * 1.18, 0.1, DARKM, axis="y", seg=24, parent=root)

def build_skoda(name, paint_hex):
    clear()
    paint = L.fabric("plate", paint_hex, "#ffffff", paint_hex, 1.0, rough=0.22, metal=0.55)
    paint = mat("paint_" + name, paint_hex, rough=0.22, metal=0.55)
    root = empty(name)
    # lower body (floor to beltline) and cabin as separate smooth shells
    prof = [(-1.86, 0.28, 0.52, 0.62, 2.8), (-1.78, 0.26, 0.82, 0.78, 2.6), (-1.55, 0.25, 0.97, 0.84, 2.5), (-0.9, 0.25, 1.0, 0.87, 2.7), (0.2, 0.25, 0.98, 0.87, 2.7),
            (1.0, 0.25, 0.9, 0.86, 2.6), (1.55, 0.27, 0.82, 0.82, 2.5), (1.82, 0.3, 0.68, 0.7, 2.6), (1.9, 0.34, 0.56, 0.58, 2.8)]
    body_shell("lower", prof, paint, root, 3.8, 1.7)
    cab = [(-1.12, 0.9, 1.0, 0.46, 2.3), (-1.02, 0.9, 1.22, 0.64, 2.3), (-0.8, 0.9, 1.43, 0.7, 3.2), (-0.2, 0.9, 1.47, 0.7, 3.4), (0.3, 0.9, 1.44, 0.7, 3.2), (0.62, 0.9, 1.25, 0.64, 2.3), (0.7, 0.9, 1.0, 0.5, 2.3)]
    body_shell("cabin", cab, paint, root, 1.9, 1.44)
    # glass: slightly proud of the cabin sides, windshield, rear window
    for sy in (-1, 1):
        box("sideglass", (-0.22, sy * 0.695, 1.2), (0.5, 0.012, 0.15), GLASS, 0.01, parent=root)
        box("pillar", (-0.18, sy * 0.7, 1.2), (0.03, 0.016, 0.16), DARKM, 0.004, parent=root)
        box("rocker", (0.0, sy * 0.88, 0.3), (1.55, 0.01, 0.045), BLACKP, 0.005, parent=root)
        box("handle", (0.3, sy * 0.88, 0.77), (0.08, 0.012, 0.016), CHROME, 0.004, parent=root)
        box("handle", (-0.52, sy * 0.88, 0.77), (0.08, 0.012, 0.016), CHROME, 0.004, parent=root)
        box("doorline", (0.5, sy * 0.875, 0.65), (0.006, 0.005, 0.28), DARKM, 0.002, parent=root)
        box("doorline", (-0.84, sy * 0.875, 0.65), (0.006, 0.005, 0.28), DARKM, 0.002, parent=root)
        box("mirror", (0.56, sy * 0.88, 1.0), (0.05, 0.05, 0.035), BLACKP, 0.012, parent=root)
        blob("headlamp", (1.86, sy * 0.58, 0.67), (0.05, 0.13, 0.085), HEAD, 12, parent=root)
        box("headrim", (1.855, sy * 0.58, 0.67), (0.012, 0.15, 0.1), CHROME, 0.01, parent=root)
        box("indicator", (1.84, sy * 0.78, 0.55), (0.02, 0.06, 0.035), AMBER, 0.006, parent=root)
        box("tail", (-1.87, sy * 0.62, 0.72), (0.02, 0.17, 0.07), TAIL, 0.008, parent=root)
        box("tailind", (-1.87, sy * 0.62, 0.6), (0.02, 0.17, 0.03), AMBER, 0.005, parent=root)
        box("bumpend", (1.92, sy * 0.78, 0.37), (0.06, 0.07, 0.07), BLACKP, 0.02, parent=root)
        box("bumpendB", (-1.92, sy * 0.78, 0.37), (0.06, 0.07, 0.07), BLACKP, 0.02, parent=root)
    wsx = cab[-1][0]
    loft("windshield", [(0.6, 0, 1.0, 0.0, 0.0), (0.7, 0.0, 1.14, 0.2, 0.6, 2.2), (0.9, 0.0, 1.32, 0.04, 0.58, 2.2)], [GLASS], rings=8, segs=20, parent=root, ref=(0, 0, 1)) if False else None
    box("windshield", (0.64, 0, 1.16), (0.01, 0.5, 0.17), GLASS, 0.01, rot=(0, 0.95, 0), parent=root)
    box("rearglass", (-1.0, 0, 1.17), (0.01, 0.46, 0.16), GLASS, 0.01, rot=(0, -1.0, 0), parent=root)
    # nose, bumpers, plates, grille
    box("bumperF", (1.92, 0, 0.38), (0.05, 0.86, 0.075), BLACKP, 0.03, parent=root)
    box("bumperB", (-1.92, 0, 0.38), (0.05, 0.86, 0.075), BLACKP, 0.03, parent=root)
    box("grille", (1.9, 0, 0.62), (0.015, 0.34, 0.075), DARKM, 0.006, parent=root)
    for k in range(3):
        box("slat", (1.912, 0, 0.58 + k * 0.045), (0.004, 0.32, 0.007), CHROME, 0.002, parent=root)
    box("badge", (1.915, 0, 0.74), (0.006, 0.05, 0.022), mat("badge_r", "#c8222a", rough=0.3), 0.003, parent=root)
    box("plateF", (1.95, 0, 0.35), (0.008, 0.22, 0.05), PLATE, 0.003, parent=root)
    box("plateB", (-1.94, 0, 0.46), (0.008, 0.22, 0.05), PLATE, 0.003, parent=root)
    box("exhaust", (-1.9, -0.56, 0.2), (0.08, 0.035, 0.035), CHROME, 0.015, parent=root)
    
    strand("antenna", [(-0.92, 0.62, 1.32), (-0.92, 0.62, 1.8)], 0.007, 0.003, CHROME, parent=root, segs=5, rings=6)
    for x in (-1.2, 1.2):
        for sy in (-0.8, 0.8):
            wheel(root, x, sy, 0.31, 0.22)
    export(root, name)

def build_trabant(name, paint_hex, police=False):
    clear()
    paint = mat("paint_" + name, paint_hex, rough=0.3, metal=0.45)
    root = empty(name)
    prof = [(-1.78, 0.28, 0.55, 0.62, 2.6), (-1.7, 0.26, 0.9, 0.78, 2.5), (-1.3, 0.25, 0.98, 0.84, 2.6), (0.0, 0.25, 1.0, 0.86, 2.7), (1.0, 0.25, 0.94, 0.85, 2.6),
            (1.55, 0.26, 0.86, 0.82, 2.5), (1.76, 0.3, 0.7, 0.72, 2.5), (1.84, 0.34, 0.58, 0.6, 2.7)]
    body_shell("lower", prof, paint, root, 3.6, 1.7)
    cab = [(-1.3, 0.9, 1.0, 0.5, 2.6), (-1.22, 0.9, 1.3, 0.66, 2.6), (-1.0, 0.9, 1.5, 0.71, 3.5), (-0.3, 0.9, 1.54, 0.72, 3.8), (0.3, 0.9, 1.5, 0.71, 3.5), (0.64, 0.9, 1.3, 0.66, 2.6), (0.7, 0.9, 1.0, 0.52, 2.6)]
    body_shell("cabin", cab, paint, root, 2.0, 1.46)
    for sy in (-1, 1):
        box("sideglass", (-0.32, sy * 0.715, 1.23), (0.62, 0.012, 0.19), GLASS, 0.01, parent=root)
        box("pillar", (-0.55, sy * 0.72, 1.23), (0.03, 0.016, 0.2), paint, 0.004, parent=root)
        box("pillar", (0.12, sy * 0.72, 1.23), (0.03, 0.016, 0.2), paint, 0.004, parent=root)
        box("chromestrip", (0.0, sy * 0.87, 0.5), (1.55, 0.006, 0.014), CHROME, 0.003, parent=root)
        box("handle", (0.4, sy * 0.87, 0.82), (0.07, 0.012, 0.016), CHROME, 0.004, parent=root)
        box("mirror", (0.55, sy * 0.88, 1.06), (0.04, 0.05, 0.04), CHROME, 0.012, parent=root)
        cyl("headlamp", (1.77, sy * 0.54, 0.72), 0.095, 0.06, HEAD, axis="x", seg=22, parent=root)
        cyl("headrim", (1.75, sy * 0.54, 0.72), 0.115, 0.05, CHROME, axis="x", seg=22, parent=root)
        box("indicator", (1.78, sy * 0.78, 0.5), (0.015, 0.05, 0.035), AMBER, 0.006, parent=root)
        box("tail", (-1.8, sy * 0.6, 0.74), (0.015, 0.11, 0.09), TAIL, 0.008, parent=root)
        box("overrider", (1.9, sy * 0.42, 0.38), (0.04, 0.025, 0.1), CHROME, 0.012, parent=root)
        box("overriderB", (-1.88, sy * 0.42, 0.38), (0.04, 0.025, 0.1), CHROME, 0.012, parent=root)
    box("windshield", (0.7, 0, 1.25), (0.01, 0.56, 0.2), GLASS, 0.01, rot=(0, 0.42, 0), parent=root)
    box("rearglass", (-1.33, 0, 1.25), (0.01, 0.52, 0.19), GLASS, 0.01, rot=(0, -0.4, 0), parent=root)
    box("bumperF", (1.84, 0, 0.4), (0.03, 0.88, 0.04), CHROME, 0.015, parent=root)
    box("bumperB", (-1.84, 0, 0.4), (0.03, 0.88, 0.04), CHROME, 0.015, parent=root)
    box("grille", (1.82, 0, 0.6), (0.01, 0.25, 0.055), DARKM, 0.004, parent=root)
    box("badge", (1.83, 0, 0.78), (0.006, 0.1, 0.02), CHROME, 0.003, parent=root)
    box("plateB", (-1.82, 0, 0.52), (0.008, 0.22, 0.05), PLATE, 0.003, parent=root)
    box("exhaust", (-1.86, -0.46, 0.22), (0.08, 0.035, 0.035), CHROME, 0.015, parent=root)
    if police:
        # Veřejná bezpečnost: white car, blue stripe along the flanks and a blue beacon on the roof
        stripe = mat("vb_blue", "#1d3f9a", rough=0.35)
        for sy in (-1, 1):
            box("vbstripe", (0.0, sy * 0.876, 0.66), (1.55, 0.006, 0.055), stripe, 0.003, parent=root)
        box("vbbonnet", (1.2, 0, 0.93), (0.27, 0.25, 0.006), stripe, 0.003, parent=root)
        box("beaconbase", (-0.3, 0, 1.575), (0.17, 0.06, 0.015), BLACKP, 0.01, parent=root)
        cyl("Beacon", (-0.3, 0, 1.64), 0.07, 0.14, mat("vb_beacon", "#2a5cff", rough=0.15, em=2.5), axis="z", seg=16, parent=root)
    else:
        box("roofrack", (-0.35, 0, 1.57), (0.5, 0.4, 0.015), mat("roofbox_m", "#2a2a30", rough=0.5), 0.006, parent=root)
    for x in (-1.15, 1.15):
        for sy in (-0.8, 0.8):
            wheel(root, x, sy, 0.3, 0.2)
    export(root, name)

for fn, name, col in ((build_skoda, "car_teal", "#3fb5b0"), (build_trabant, "car_pink", "#d96aa0"), (lambda n, c: build_trabant(n, c, True), "car_vb", "#ecebe4")):
    if not ONLY or name in ONLY:
        fn(name, col)
print("CARS DONE")
