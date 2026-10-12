# Side-cast iterations: blender -b --factory-startup --python tools/side_cast/run.py -- [--write] name1 name2 ...
# Each name has a module tools/side_cast/<name>.py with ITERATIONS = [iter1, ..., iter5] (functions taking no arguments
# and editing the scene in place, returning a one-line Czech note). Starts from the committed baseline (BASE_REV),
# exports and renders after every iteration into SCRATCH/<name>/. --write also writes assets/models/<name>.glb.
import bpy, importlib, json, os, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as C

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
WRITE = "--write" in ARGS
NAMES = [a for a in ARGS if not a.startswith("--")]
SCRATCH = os.environ.get("SIDE_SCRATCH") or os.path.join(os.environ.get("PAPERCLIP_RUN_SCRATCH_DIR") or "/tmp", "side_cast")


def roots():
    return [o for o in bpy.context.scene.objects if o.parent is None and o.type != "CAMERA" and o.name != "snapcam"]


def report(name, stage, base_empties):
    meshes = C.mesh_objects()
    tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
    lo, hi = C.bounds(meshes)
    missing = sorted(n for n in base_empties if n not in bpy.data.objects)
    print(f"CHECK {name} {stage}: meshes {len(meshes)} tris {tris} bounds {tuple(round(v, 3) for v in lo)} {tuple(round(v, 3) for v in hi)} missing_pivots {missing}")
    return missing


def run(name):
    mod = importlib.import_module(name)
    out = os.path.join(SCRATCH, name)
    os.makedirs(out, exist_ok=True)
    base = C.baseline(getattr(mod, "BASE", name), SCRATCH)
    C.load(base)
    base_empties = [o.name for o in bpy.context.scene.objects if o.type == "EMPTY"]
    C.snapshot("00_base", out)
    notes = []
    report(name, "base", base_empties)
    for k, fn in enumerate(mod.ITERATIONS, 1):
        t0 = time.time()
        note = fn()
        notes.append(note)
        print(f"ITER {name} {k}: {note} ({time.time() - t0:.1f}s)")
        C.export(f"{name}_{k:02d}", roots(), out_dir=out)
        C.snapshot(f"{k:02d}", out)
        report(name, f"iter{k}", base_empties)
    with open(os.path.join(out, "notes.json"), "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=1)
    if WRITE:
        path = C.export(name, roots())
        print("WROTE", path, os.path.getsize(path))


for n in NAMES:
    run(n)
