"""Pre-posed Tripo character: crop reference -> clean pose image (5 cr) -> model (30 cr with v3.1, 60 cr with P1 detailed).
python3 tools/tripo_character.py NAME [image|model|all] [--full]      specs: tools/tripo_specs.py
Output under work/tripo-b2/NAME/ ; then tools/rebake_neighbour_texture.py + tools/split_neighbour_aim.py."""
import glob, json, subprocess, sys, time
from pathlib import Path
from PIL import Image
sys.path.insert(0, str(Path(__file__).parent))
from tripo_specs import SPECS

name = sys.argv[1]
stage = sys.argv[2] if len(sys.argv) > 2 and not sys.argv[2].startswith("--") else "all"
full = "--full" in sys.argv
spec = SPECS[name]
out = Path(f"work/tripo-b2/{name}"); out.mkdir(parents=True, exist_ok=True)

def run(*args):
    for attempt in range(60):  # the generation pool is shared: wait and retry on 429 (exit code 9)
        r = subprocess.run(["python3", "tools/run_tripo.py", *args, "--yes", "--no-open", "--json", "--quiet"], capture_output=True, text=True)
        if r.returncode != 9:
            break
        time.sleep(30)
    if r.returncode:
        sys.exit(f"{name}: tripo failed: {r.stdout[-400:]} {r.stderr[-400:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])

existing = sorted(glob.glob(str(out / "img/tripo-out/*/generated_image.png")))
if stage in ("model",) and existing:
    img = {"task_id": Path(existing[-1]).parent.name, "credits_consumed": 0, "output_dir": str(Path(existing[-1]).parent)}
else:
    crop = out / "crop.png"
    Image.open(spec["reference"]).convert("RGB").crop(spec["crop"]).save(crop)
    prompt = (f"Redraw ONLY {spec['who']} from this reference as ONE clean full body character. {spec['pose']} "
              "Keep the exact identity, costume, proportions and colors of the reference. Cute polished rounded 3D animated movie style, matte vinyl figure look. "
              "Plain light gray background, even studio lighting, no shadows on the body, no extra views, no insets, no text. "
              "Entire figure including any held object centered with generous margins, both feet visible on the ground, suitable for 3D reconstruction.")
    img = run("generate", "image-to-image", str(crop), "--name", f"{name}-pose", "-p", "model_version=seedream_v5", "--prompt", prompt, "-o", str(out / "img"))
print(name, "image", img["task_id"], img["credits_consumed"], flush=True)
if stage == "image":
    sys.exit(0)
params = (["-p", "model_version=P1-20260311", "-p", "texture_quality=detailed", "-p", "face_limit=20000"] if full
          else ["-p", "model_version=v3.1-20260211", "-p", f"face_limit={spec.get('faces', 20000)}"])
md = run("generate", "image-to-model", str(Path(img["output_dir"]) / "generated_image.png"), "--name", f"{name}-model", *params,
         "-p", "texture=true", "-p", "pbr=true", "-p", "export_uv=true", "--timeout", "900", "-o", str(out / "model"))
print(name, "model", md["task_id"], md["credits_consumed"], md["model_file"], flush=True)
(out / "result.json").write_text(json.dumps({"image": img, "model": md, "full": full}, indent=1))
