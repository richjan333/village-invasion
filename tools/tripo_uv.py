"""Tripo assets of the Central Committee briefing (scripts/uv_scene.gd): three rigged officials and the main room props.
python3 tools/tripo_uv.py NAME [image|model|rig|all]
image: officials are redrawn from the Milan pose image (same vinyl style), props are drawn from text (5 cr). model: v3.1 image-to-model (30 cr).
rig: officials only, Tripo biped skeleton (mixamo bone names). Output under work/tripo-uv/NAME/."""
import glob, json, subprocess, sys, time
from pathlib import Path

STYLE = ("Cute polished rounded 3D animated movie style, matte vinyl collectible figure look, chunky readable forms, 1970s office. "
         "Plain light gray background, even studio lighting, no text, no letters, no logos, nothing else in the picture, centered with generous margins, suitable for 3D reconstruction.")
APOSE = ("He stands straight in a neutral A-pose for rigging: facing the camera directly from the front, arms hanging straight down and held slightly away "
         "from the body with a clear gap between arms and torso, open relaxed hands, legs straight and slightly apart, both shoes fully visible, neutral calm face, eyes open.")
OFFICIALS = {
    "uv_chair": "a portly stern elderly committee chairman: big round belly, jowly face, thick gray hair combed straight back, bushy gray eyebrows, heavy black horn-rimmed glasses, "
                "dark charcoal blue double-breasted suit, white shirt, dark red tie, black polished shoes",
    "uv_secretary": "a thin tall middle-aged office bureaucrat, committee secretary: narrow face, dark brown slicked hair with a sharp side parting, thin pencil moustache, small round wire glasses, "
                    "boxy medium gray suit, white shirt, dark red tie, brown shoes",
    "uv_commander": "a tall slim alien ship commander bureaucrat: lilac pale violet skin, a big smooth head with two huge glossy black almond eyes with a faint cyan glint, tiny nose, thin mouth, "
                    "a navy blue peaked officer cap with a small gold badge, a long dark purple-plum knee-length officer coat with a row of gold buttons and wide gold epaulettes, dark indigo trousers, black boots",
    "uv_operator": "a stocky middle-aged airfield air traffic controller with a drooping moustache and tired eyes: a big black over-ear radio headset with a small microphone boom, a dark olive flat cap, "
                   "a khaki-green work jacket with a bright yellow-orange reflective safety vest over it, grey work trousers, brown leather boots",
    "uv_writer": "a strict middle-aged female minute-taker: auburn red-brown hair pulled up into a tight bun, no glasses, pearl necklace, red lipstick, "
                 "burgundy two-piece skirt suit jacket over a cream white blouse with a bow collar, knee-length burgundy skirt, beige stockings, dark brown low-heeled shoes",
}
PROP_VIEW = "Seen from a front three-quarter view slightly from above."
PROPS = {
    "uv_table": ("a very long straight 1970s conference table, three times as long as it is deep, dark walnut wood, the whole top covered with a green felt cloth, "
                 "ONE single continuous green felt top, no seams, no cabinets, no drawers and no doors; a plain flat solid wooden front modesty panel running the full length down to the floor, a thick wooden slab leg at each end, empty top with nothing on it", 7.9),
    "uv_chairseat": ("a 1970s office armchair with a tall padded back upholstered in dark brown leatherette with brass upholstery nails, dark wooden armrests and four straight wooden legs, empty", 1.25),
    "uv_projector": ("a 1970s gray metal slide projector with a round chrome lens at the front, cooling vents and a slide tray, standing on top of a slim tall black metal projector stand with four legs", 1.85),
    "uv_typewriter": ("a 1970s gray-green portable mechanical typewriter with round keys, a black platen roller and a sheet of white paper standing in it", 0.5),
    "uv_chandelier": ("an old-fashioned hanging brass chandelier with five curved arms each holding a frosted white glass tulip lamp shade, short brass rod on top, seen from the side", 1.0),
    "uv_loudspeaker": ("an old gray metal horn loudspeaker of a public radio broadcast system, a wide round trumpet horn on a short wall bracket", 0.7),
    "uv_door": ("a single padded office door leaf (no frame, no wall) upholstered with dark brown leatherette in a diamond pattern of brass upholstery nails, a brass lever handle, seen from the front", 2.22),
    "uv_crt": ("a small 1970s portable CRT television with a rounded gray plastic case, a curved glass screen, two knobs and a pair of rabbit-ear antennas on top", 0.5),
    "uv_phone": ("a 1970s office rotary dial telephone in cream beige with a curly cord and a handset resting on the cradle", 0.3),
    "uv_radio": ("a 1960s tabletop tube radio with a wooden case, a round fabric speaker grille, a lit tuning dial and two round knobs", 0.3),
    "uv_bookshelf": ("a tall 1970s wooden office bookcase with four shelves full of colorful books and binders, closed back, seen from the front", 2.2),
    "uv_coatrack": ("a tall wooden standing coat rack with curved hooks, a gray overcoat and a brown felt hat hanging on it, round heavy base", 1.9),
    "uv_plant": ("a large potted rubber plant with glossy dark green leaves in a round brown ceramic pot", 1.4),
    "uv_floorlamp": ("a 1970s standing floor lamp with a slim brass pole, a round heavy black base and a cone shaped cream fabric lampshade", 1.9),
    "uv_trashbin": ("a small round gray metal office wastebasket with a ribbed rim, empty", 0.6),
    "uv_clock": ("a round 1970s office wall clock with a thin black rim and a plain white face with black hour marks, the clock has NO hands at all, seen straight from the front", 0.8),
}

def run(name, *args):
    for attempt in range(60):  # the generation pool is shared: wait and retry on 429 (exit code 9)
        r = subprocess.run(["python3", "tools/run_tripo.py", *args, "--yes", "--no-open", "--json", "--quiet"], capture_output=True, text=True)
        if r.returncode != 9:
            break
        time.sleep(30)
    if r.returncode:
        sys.exit(f"{name}: tripo failed: {r.stdout[-400:]} {r.stderr[-400:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])

def main():
    name = sys.argv[1]
    stage = sys.argv[2] if len(sys.argv) > 2 else "all"
    out = Path(f"work/tripo-uv/{name}"); out.mkdir(parents=True, exist_ok=True)
    state_path = out / "result.json"
    state = json.loads(state_path.read_text()) if state_path.exists() else {}
    if stage in ("image", "all"):
        if name in OFFICIALS:
            prompt = (f"Replace the character in this image with a completely different character: {OFFICIALS[name]}. Keep exactly the same 3D render style, materials, "
                      f"lighting and background as this image, but a new person, new clothes, new pose. {APOSE} No hat, nothing in the hands. {STYLE}")
            img = run(name, "generate", "image-to-image", "docs/reference/uv_style_milan.png", "--name", f"{name}-img", "-p", "model_version=seedream_v5",
                      "--prompt", prompt, "-o", str(out / "img"))
        else:
            img = run(name, "generate", "text-to-image", f"A single isolated {PROPS[name][0]}. {PROP_VIEW} {STYLE}", "--name", f"{name}-img", "-o", str(out / "img"))
        state["image"] = img
        state_path.write_text(json.dumps(state, indent=1))
        print(name, "image", img["task_id"], img["credits_consumed"], flush=True)
    if stage in ("model", "all"):
        src = sorted(glob.glob(str(out / "img/tripo-out/*/generated_image.png")) + glob.glob(str(out / "img/*/generated_image.png")))
        assert src, f"{name}: no image yet"
        md = run(name, "generate", "image-to-model", src[-1], "--name", f"{name}-model", "-p", "model_version=v3.1-20260211",
                 "-p", f"face_limit={20000 if name in OFFICIALS else 12000}", "-p", "texture=true", "-p", "pbr=true", "-p", "export_uv=true",
                 "--timeout", "900", "-o", str(out / "model"))
        state["model"] = md
        state_path.write_text(json.dumps(state, indent=1))
        print(name, "model", md["task_id"], md["credits_consumed"], md.get("model_file"), flush=True)
    if stage in ("rig", "all") and name in OFFICIALS:
        rg = run(name, "anim", "rig", state["model"]["task_id"], "--rig-type", "biped", "--spec", "mixamo", "--out-format", "glb", "--name", f"{name}-rig",
                 "--timeout", "900", "-o", str(out / "rig"))
        state["rig"] = rg
        state_path.write_text(json.dumps(state, indent=1))
        print(name, "rig", rg["task_id"], rg["credits_consumed"], rg.get("model_file"), flush=True)

if __name__ == "__main__":
    main()
