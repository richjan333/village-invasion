"""Tripo static props of the story after the cooperative (priority 1 of docs/tripo_status.md): ship, rocket, village trees, crop duster, scarecrow, hens.
python3 tools/tripo_props.py NAME [image|model|all]
image: text-to-image (5 cr), model: v3.1 image-to-model (30 cr). Output under work/tripo-props/NAME/. Fit/normalise afterwards with tools/prepare_uv_prop.py."""
import glob, json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from tripo_uv import run, STYLE as _S

STYLE = ("Cute polished rounded 3D animated movie style, matte vinyl collectible toy look, chunky readable forms, saturated but slightly dusty colours. "
         "Plain light gray background, even studio lighting, no text, no letters, no logos, nothing else in the picture, centered with generous margins, suitable for 3D reconstruction.")
VIEW = "Seen from a front three-quarter view slightly from above."
SIDE = "Seen exactly from the side (a profile view), the nose pointing to the right of the picture."
# name -> (prompt, view, face_limit)
PROPS = {
    "mothership": ("alien mothership flying saucer: a very wide thick dark gunmetal disc with a ring of glowing teal portholes around the rim, a smooth glossy dome on top, "
                   "a large round beam emitter hatch in the middle of the underside, a flat landing deck on the upper back, a few short antenna, NO light beam below it, hovering shape only", "Seen from slightly below and the side.", 15000),
    "raketa": ("1960s socialist village monument: a tall slim retro space rocket standing upright on a round concrete plinth, silver and red-white painted body with four swept fins, "
               "a pointed nose cone, a small metal plaque on the plinth, the whole thing stands straight up", "Seen from the front, the whole rocket in view.", 15000),
    "oak": ("an old village oak tree: thick gnarled brown trunk with two big branches, a wide round crown made of chunky rounded leaf clumps in medium green", VIEW, 12000),
    "oak2": ("a tall village oak tree: a thick straight brown bark trunk with two visible branches and a wide oval crown made of many chunky rounded leaf clumps in warm autumn green and olive, natural tree colours", VIEW, 12000),
    "pine": ("a village scots pine tree: a tall straight orange-brown bark trunk with a few short branch stubs, and on top an uneven crown of several dark green rounded foliage clumps, natural tree colours", VIEW, 12000),
    "pine2": ("a young dense spruce tree: a conical shape built from chunky layered dark green branch tiers, short brown trunk at the bottom", VIEW, 12000),
    "scarecrow": ("a field scarecrow standing on one wooden post with arms stretched out on a crossbar: a burlap sack head with stitched face, a faded blue worker jacket stuffed with straw, "
                  "a battered brown felt hat, straw sticking out of the sleeves", "Seen from the front, arms stretched out sideways.", 12000),
    "hen": ("a plump farmyard hen standing, brown-red feathers, small red comb, orange beak and feet", SIDE, 8000),
    "rooster": ("a proud farmyard rooster standing, glossy red-brown feathers with a long curved green-black tail, big red comb, yellow beak and feet", SIDE, 8000),
    "cmelak": ("small vintage crop duster monoplane, the whole airplane complete in view with generous margins: a fat round bumblebee-yellow fuselage with black stripes, ONE single straight wing on top of the fuselage (a monoplane, NO second wing, NO struts between wings), a chemical hopper behind the open cockpit, a glass bubble canopy, a tail with a fin, fixed landing gear with two wheels, and a smooth round black nose cowling ending in a plain rounded yellow nose cap, NO propeller, NO propeller blades", SIDE, 15000),
}

def main():
    name = sys.argv[1]; stage = sys.argv[2] if len(sys.argv) > 2 else "all"
    out = Path(f"work/tripo-props/{name}"); out.mkdir(parents=True, exist_ok=True)
    sp = out / "result.json"; state = json.loads(sp.read_text()) if sp.exists() else {}
    desc, view, faces = PROPS[name]
    if stage in ("image", "all"):
        img = run(name, "generate", "text-to-image", f"A single isolated {desc}. {view} {STYLE}", "--name", f"{name}-img", "-o", str(out / "img"))
        state["image"] = img; sp.write_text(json.dumps(state, indent=1))
        print(name, "image", img["task_id"], img["credits_consumed"], flush=True)
    if stage in ("model", "all"):
        tid = state["image"]["task_id"]       # the newest image (a redrawn one leaves the older folders behind)
        src = sorted(glob.glob(str(out / f"img/tripo-out/*{tid[:8]}*/generated_image.png")) + glob.glob(str(out / f"img/*{tid[:8]}*/generated_image.png")))
        assert src, f"{name}: no image yet"
        md = run(name, "generate", "image-to-model", src[-1], "--name", f"{name}-model", "-p", "model_version=v3.1-20260211",
                 "-p", f"face_limit={faces}", "-p", "texture=true", "-p", "pbr=true", "-p", "export_uv=true", "--timeout", "900", "-o", str(out / "model"))
        state["model"] = md; sp.write_text(json.dumps(state, indent=1))
        print(name, "model", md["task_id"], md["credits_consumed"], md.get("model_file"), flush=True)

if __name__ == "__main__":
    main()
