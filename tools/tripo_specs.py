"""Reference crops and prompts for pre-posed Tripo characters (tools/tripo_character.py)."""
REF = "docs/reference"
SPECS = {
    "old": {
        "reference": f"{REF}/villager_old_target.png", "crop": (0, 60, 580, 1060), "height": 1.59,
        "who": "the short stocky slightly stooped elderly grandpa (bald with white side hair, thick white brows and drooping moustache, thin gold round glasses, brown shawl-collar cardigan with dark buttons, pale sage shirt, taupe cord trousers, leather belt, dark brown work boots, small dark pipe in his mouth)",
        "pose": "He stands relaxed, his near right hand resting on top of a curved wooden cane planted on the ground, the other hand hanging relaxed at his side. Body seen from the side front three-quarter angle, facing right, face visible.",
    },
}

CAR_POSE = ("Make it a clean isolated stylized collectible vinyl toy version of this exact car model: rounded chunky forms, matte colors, simple readable details, "
            "seen from a front three-quarter view slightly from above, the car facing right, all four wheels visible and touching the ground, no people, no readable text or license plate, nothing inside the car except simple dark seats.")
SPECS.update({
    "car_skoda": {"reference": f"{REF}/cars/skoda120/02.jpg", "crop": (0, 0, 1920, 1440), "who": "the Škoda 120 L sedan in teal green", "pose": CAR_POSE, "length": 4.15},
    "car_trabant": {"reference": f"{REF}/cars/trabant601/04.jpg", "crop": (0, 0, 1920, 1256), "who": "the Trabant 601 sedan, repainted in a bright pink", "pose": CAR_POSE, "length": 3.56},
    "car_wartburg": {"reference": f"{REF}/cars/wartburg353/02.jpg", "crop": (0, 0, 1536, 1152), "who": "the Wartburg 353 sedan in mustard yellow", "pose": CAR_POSE, "length": 4.12},
})

PROP_POSE = ("Make it a clean isolated stylized collectible vinyl toy: rounded chunky forms, matte colors, simple readable details, "
             "seen from a front three-quarter view slightly from above, facing right, all feet or wheels touching the ground, nothing else in the picture.")
SPECS.update({
    "tractor": {"reference": f"{REF}/props/tractor_old_front34.png", "crop": (330, 60, 950, 620), "length": 3.6,
                "who": "the small village tractor (blue body, closed blue cab with dark windows, red wheel rims, chunky black rear tires, exhaust pipe), like a Czech Zetor",
                "pose": PROP_POSE},
    "cow": {"reference": f"{REF}/props/cow_old_front34.png", "crop": (330, 60, 950, 620), "length": 2.6,
            "who": "the black and white spotted dairy cow standing, with small horns and a pink muzzle",
            "pose": PROP_POSE.replace("all feet or wheels", "all four hooves")},
    "cow2": {"reference": f"{REF}/props/cow2_old_front34.png", "crop": (330, 60, 950, 620), "length": 2.6,
             "who": "the brown and white spotted dairy cow standing, with small horns and a pink muzzle",
             "pose": PROP_POSE.replace("all feet or wheels", "all four hooves")},
})

# Designed from text (tripo text-to-image), only the model stage runs through tripo_character.py
SPECS.update({"rider": {"length": 1.3}, "burrower": {"length": 1.0}})

# Carrying pose for the barricade builders: hands out in front, the load is added in the game (never drawn).
CARRY_POSE = ("He stands in a carrying pose: both arms stretched out in front of his body at belly height, elbows slightly bent, "
              "both hands open and facing each other with a wide gap of about 70 centimetres between them, as if he were carrying a big flat box which is NOT in the picture. "
              "Do not draw any box, plank or object, the hands are empty. The body is seen from the side front three-quarter angle, facing right, face visible.")
SPECS.update({
    "cap_carry": {**SPECS["old"], "reference": f"{REF}/villager_cap_target.png", "crop": (0, 100, 780, 920), "height": 1.72,
                  "who": "the chubby adult man (blue baseball cap with a small orange patch, brown moustache, brown curls at the sides, royal blue shellsuit jacket with teal shoulder panels and cream chevron stripes, blue tracksuit trousers, white sneakers with blue toe caps)",
                  "pose": CARRY_POSE},
})

_WHO = {
 "m3": "the tall sturdy village rocker (open blue sleeveless denim vest with red, ivory and gold band patches over a black T-shirt, light blue rolled jeans, heavy black boots, brown mullet and fringe, brown moustache, gold hoop earring)",
 "scarf": "the short stout elderly grandma (navy cream-dotted headscarf tied under the chin, gray hair wisps, rosy cheeks, warm smile, pearl earrings, dusty pink floral dress, cream apron with pocket, tan stockings, brown clogs with cream soles)",
 "f2": "the middle-aged stout woman (brown fringe with nine sky-blue hair rollers, red lipstick, gold hoop earrings, pink housecoat with pale pink shawl collar, rose belt and bow, patch pocket, bare calves, rose slippers)",
 "f3": "the young woman (copper brown swept fringe and high side ponytail, vivid pink headband, large gold hoops, ivory and navy striped long sleeve top, pale jeans, red belt with brass buckle, thick pink knitted legwarmers, ivory and pink sneakers)",
 "old": "the short stocky slightly stooped elderly grandpa (bald with white side hair, thick white brows and drooping moustache, thin gold round glasses, brown shawl-collar cardigan with dark buttons, pale sage shirt, taupe cord trousers, leather belt, dark brown work boots, small dark pipe in his mouth)",
}
_CROP = {"m3": (0, 40, 840, 960), "scarf": (0, 120, 880, 940), "f2": (0, 60, 800, 940), "f3": (0, 40, 860, 990), "old": (0, 60, 580, 1060)}
_H = {"m3": 1.75, "scarf": 1.55, "f2": 1.63, "f3": 1.67, "old": 1.59}
for _n in _WHO:
    SPECS[_n + "_carry"] = {"reference": f"{REF}/villager_{_n}_target.png", "crop": _CROP[_n], "height": _H[_n], "who": _WHO[_n],
                            "pose": CARRY_POSE.replace("a big flat box which is NOT in the picture", "a big flat box which is NOT in the picture (no cane either)" if _n == "old" else "a big flat box which is NOT in the picture")}

PANIC_POSE = ("He is panicking and running away in terror: mid-stride sprint with one knee raised, torso leaning forward, BOTH arms thrown high up in the air with open spread fingers, "
              "mouth wide open screaming, wide scared eyes. No weapon, no cane, no other object, empty hands. The body is seen from the side front three-quarter angle, running to the right, face visible.")
for _n in _WHO:
    SPECS[_n + "_panic"] = {"reference": f"{REF}/villager_{_n}_target.png", "crop": _CROP[_n], "height": _H[_n], "who": _WHO[_n], "pose": PANIC_POSE, "faces": 8000}
SPECS["cap_panic"] = {**SPECS["cap_carry"], "pose": PANIC_POSE, "faces": 8000}

# Uncle Milan (intro talk on the street, milan_scene.gd): one panicked pre-posed body, he points at the saucers in the sky all the time.
SPECS["milan"] = {
    "reference": f"{REF}/milan_target.png", "crop": (0, 40, 570, 1000), "height": 1.70,
    "who": "the stocky elderly uncle (dark green beret, curly gray hair at the sides, big bushy gray moustache, big round nose, blue eyes, long brown wool overcoat worn open with rolled cuffs and patch pockets, cream shirt, dark red braces, brown belt with brass buckle, dark charcoal trousers with turned-up hems, brown lace-up work boots)",
    "pose": ("He is alarmed and agitated: standing with feet apart, his near right arm stretched high up pointing at the sky with the index finger, "
             "the other arm raised to the side with the open hand spread, eyebrows up, eyes wide, mouth open shouting. No object in his hands. "
             "Body seen from the side front three-quarter angle, facing right, face visible."),
}

# Natural carrying / jogging pose for the barricade builders: elbows tucked in, forearms forward at waist height, so the same body reads both with a load
# held against the belly and as a brisk jog with empty hands (the old "carry" pose had the arms straight out like a zombie).
TUCK_POSE = ("He is walking briskly in a natural carrying and jogging pose: mid-stride, one knee lifted, torso leaning slightly forward, "
             "both elbows bent about 90 degrees and tucked close to his body, forearms pointing forward at waist height, hands held close together in front of his belly, "
             "fingers loosely curled as if holding a heavy box which is NOT in the picture. Do not draw any box, plank or object, the hands are empty. "
             "The body is seen from the side front three-quarter angle, moving to the right, face visible, relaxed determined expression.")
for _n in _WHO:
    SPECS[_n + "_tuck"] = {"reference": f"{REF}/villager_{_n}_target.png", "crop": _CROP[_n], "height": _H[_n], "who": _WHO[_n],
                           "pose": TUCK_POSE.replace("NOT in the picture.", "NOT in the picture (no cane either).") if _n == "old" else TUCK_POSE, "faces": 12000}
SPECS["cap_tuck"] = {**SPECS["cap_carry"], "pose": TUCK_POSE, "faces": 12000}

# Uncle Milan for the walk / run cycle: arms hang down and slightly away from the body (A-pose) so they can be split off as ArmL / ArmR pivots.
SPECS["milan_walk"] = {**SPECS["milan"], "pose": ("He stands relaxed upright in a neutral A-pose seen from the side front three-quarter angle, facing right, face visible: "
    "BOTH arms hang straight down and slightly away from the body (about 30 degrees gap between arm and coat), open relaxed hands with fingers visible, "
    "feet slightly apart, calm face. No object in his hands, nothing pointing at the sky.")}
