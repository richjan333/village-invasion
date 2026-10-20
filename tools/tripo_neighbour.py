"""T-pose image then 3D model for one neighbour via Tripo: python3 tools/tripo_neighbour.py NAME
Credits: 5 (T-pose) + 60 (model). Output under work/tripo-neighbours/NAME/."""
import json, subprocess, sys, time
from pathlib import Path

HEAD = ("Completely show the full body of the character in T-pose. Standing upright, facing forward. Arms raise horizontally at shoulder height. "
        "Palms facing down, remove handheld objects but keep hand-worn equipment and accessories. Legs straight, feet shoulder-width apart. "
        "Keep natural body proportions and anatomy. Front view, neutral background.\n")
TAIL = (" One single full body character, straight FRONT VIEW, symmetrical neutral T POSE, both arms straight out horizontally, palms down, "
        "feet flat shoulder width apart, empty hands, all five fingers visible. Cute polished rounded 3D animated movie style, matte vinyl figure look. "
        "Plain light gray background, no shadows on body, even studio lighting, no extra views, no insets, no text. "
        "Entire figure centered with generous margins, suitable for 3D reconstruction and humanoid rigging.")
WHO = {
 "m3": "Extract ONLY the tall sturdy village rocker (open blue sleeveless denim vest over black T-shirt, light blue jeans, heavy black boots, brown mullet and fringe, brown moustache, gold hoop earring, red/ivory/gold band patches). Remove the shotgun completely.",
 "old": "Extract ONLY the short stocky slightly stooped elderly grandpa (balding, white side hair, thick white brows, drooping white moustache, big round nose, thin gold round glasses, brown shawl-collar cardigan with dark buttons, pale sage shirt, taupe cord trousers, dark brown work boots, leather belt). Remove the cane and the pipe completely.",
 "scarf": "Extract ONLY the short stout elderly grandma (gray hair wisps, rosy cheeks, warm smile, pearl earrings, navy cream-dotted scarf tied under chin, dusty pink floral knee-length dress, cream apron with bib and pocket, tan stockings, brown clogs with cream soles). Remove the shotgun completely.",
 "f2": "Extract ONLY the middle-aged stout woman (brown fringe with nine sky-blue cylindrical hair rollers, red lipstick, gold hoop earrings, pink knee-length housecoat with pale pink shawl collar and cuffs, darker rose belt and bow, bare calves, rose slippers). Remove the shotgun completely.",
 "f3": "Extract ONLY the young woman (copper brown swept fringe and high left side ponytail, vivid pink headband, large gold hoops, ivory and navy striped long sleeve top including sleeves, pale jeans, red belt with brass buckle, thick pink knitted legwarmers, ivory sneakers with pink panels). Remove the shotgun completely.",
}
name = sys.argv[1]
ref = Path(f"docs/reference/villager_{name}_target.png")
out = Path(f"work/tripo-neighbours/{name}")

def run(*args):
    for attempt in range(60):  # the generation pool is shared with other jobs: wait and retry on 429 (exit code 9)
        r = subprocess.run(["python3", "tools/run_tripo.py", *args, "--yes", "--no-open", "--json", "--quiet"], capture_output=True, text=True)
        if r.returncode != 9:
            break
        time.sleep(30 + 7 * attempt % 20)
    if r.returncode:
        sys.exit(f"{name}: tripo failed: {r.stdout[-500:]} {r.stderr[-500:]}")
    return json.loads(r.stdout.strip().splitlines()[-1])

tp = run("generate", "image-to-image", str(ref), "--name", f"{name}-tpose", "-p", "template=t_pose", "-p", "model_version=seedream_v5",
         "--prompt", HEAD + WHO[name] + TAIL, "-o", str(out / "tpose"))
print(name, "tpose", tp["task_id"], tp["credits_consumed"], flush=True)
img = Path(tp["output_dir"]) / "generated_image.png"
md = run("generate", "image-to-model", str(img), "--name", f"{name}-model", "-p", "model_version=P1-20260311", "-p", "texture=true", "-p", "pbr=true",
         "-p", "texture_quality=detailed", "-p", "face_limit=18000", "-p", "export_uv=true", "-p", "enable_image_autofix=false",
         "--timeout", "900", "-o", str(out / "model"))
print(name, "model", md["task_id"], md["credits_consumed"], md["model_file"], flush=True)
(out / "result.json").write_text(json.dumps({"tpose": tp, "model": md}, indent=1))
