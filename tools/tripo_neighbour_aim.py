"""Armed neighbour already aiming: crop hero from the reference sheet -> Tripo clean pose image (5 cr) -> Tripo model (60 cr).
python3 tools/tripo_neighbour_aim.py NAME   (NAME in m3 scarf f2 f3); output under work/tripo-neighbours/NAME/aim/"""
import json, subprocess, sys, time
from pathlib import Path
from PIL import Image

CROPS = {"m3": (0, 40, 840, 960), "scarf": (0, 120, 880, 940), "f2": (0, 60, 800, 940), "f3": (0, 40, 860, 990)}
WHO = {
 "m3": "the tall sturdy village rocker (open blue sleeveless denim vest with red, ivory and gold band patches over a black T-shirt, light blue rolled jeans, heavy black boots, brown mullet and fringe, brown moustache, gold hoop earring)",
 "scarf": "the short stout elderly grandma (navy cream-dotted headscarf tied under the chin, gray hair wisps, rosy cheeks, warm smile, pearl earrings, dusty pink floral dress, cream apron with pocket, tan stockings, brown clogs with cream soles)",
 "f2": "the middle-aged stout woman (brown fringe with nine sky-blue hair rollers, red lipstick, gold hoop earrings, pink housecoat with pale pink shawl collar, rose belt and bow, patch pocket, bare calves, rose slippers)",
 "f3": "the young woman (copper brown swept fringe and high side ponytail, vivid pink headband, large gold hoops, ivory and navy striped long sleeve top, pale jeans, red belt with brass buckle, thick pink knitted legwarmers, ivory and pink sneakers)",
}
name = sys.argv[1]
stage = sys.argv[2] if len(sys.argv) > 2 else "all"      # image: stop after the 5-credit pose image; model: reuse that image; all: both
out = Path(f"work/tripo-neighbours/{name}/aim"); out.mkdir(parents=True, exist_ok=True)
crop = out / "hero_crop.png"
Image.open(f"docs/reference/villager_{name}_target.png").convert("RGB").crop(CROPS[name]).save(crop)

def run(*args):
    for attempt in range(60):  # the generation pool is shared: wait and retry on 429 (exit code 9)
        r = subprocess.run(["python3", "tools/run_tripo.py", *args, "--yes", "--no-open", "--json", "--quiet"], capture_output=True, text=True)
        if r.returncode != 9:
            break
        time.sleep(30)
    if r.returncode:
        sys.exit(f"{name}: tripo failed: {r.stdout[-400:]} {r.stderr[-400:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])

prompt = (f"Redraw ONLY {WHO[name]} from this reference as ONE clean full body character standing in a neutral shouldered-shotgun aiming pose. "
          "Keep the double-barrel shotgun (walnut stock, brass receiver, dark barrels) EXACTLY as in the reference, held with the right hand on the trigger and the left hand supporting the fore-end near the barrels, "
          "butt against the shoulder, barrels pointing to the right. Body seen from the side front three-quarter angle, face visible, both feet visible on the ground. "
          "Keep the exact identity, costume and colors of the reference. Cute polished rounded 3D animated movie style, matte vinyl figure look. "
          "Plain light gray background, even studio lighting, no shadows on the body, no extra views, no insets, no text. Entire figure including the full gun centered with generous margins, suitable for 3D reconstruction.")
import glob
existing = sorted(glob.glob(str(out / "img/tripo-out/*/generated_image.png")))
if stage == "model" and existing:
    img = {"task_id": Path(existing[-1]).parent.name, "credits_consumed": 0, "output_dir": str(Path(existing[-1]).parent)}
else:
    img = run("generate", "image-to-image", str(crop), "--name", f"{name}-aim", "-p", "model_version=seedream_v5", "--prompt", prompt, "-o", str(out / "img"))
print(name, "image", img["task_id"], img["credits_consumed"], flush=True)
if stage == "image":
    sys.exit(0)
md = run("generate", "image-to-model", str(Path(img["output_dir"]) / "generated_image.png"), "--name", f"{name}-aim-model", "-p", "model_version=P1-20260311", "-p", "texture=true",
         "-p", "pbr=true", "-p", "texture_quality=detailed", "-p", "face_limit=20000", "-p", "export_uv=true", "-p", "enable_image_autofix=false", "--timeout", "900", "-o", str(out / "model"))
print(name, "model", md["task_id"], md["credits_consumed"], md["model_file"], flush=True)
(out / "result.json").write_text(json.dumps({"image": img, "model": md}, indent=1))
