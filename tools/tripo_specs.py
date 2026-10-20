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
