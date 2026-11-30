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
FR = "Seen from the front, the whole object in view."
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
    "saucer_fighter": ("small alien fighter flying saucer: a flat dark gunmetal disc with a ring of glowing teal lights on the rim, a small glossy teal dome on top and two short stubby gun barrels at the front, no beam", "Seen from slightly above and the side.", 10000),
    "beamgun": ("chunky toy-like sci-fi lifting beam blaster pistol in light silver-gray metal with a dark slate grip, a glowing cyan emitter ring at the muzzle and a glowing cyan energy cell on top, "
                "the muzzle pointing to the right", SIDE, 8000),
    "cow_suit": ("a black-and-white spotted cartoon cow standing on four legs wearing a round transparent glass space helmet over its head and a small silver oxygen tank with a hose on its back, funny and cute", SIDE, 12000),
    "bench": ("a park bench with a wooden slatted seat and back and cast iron side legs, weathered green-brown wood", "Seen from a front three-quarter view slightly from above, the whole bench in view.", 8000),
    "shrine": ("a Czech wayside shrine (boží muka): a tall slim plastered stone column with a small roofed niche on top holding a tiny painted picture, a little red tiled gable roof and a tiny iron cross on the roof", VIEW, 8000),
    "beehives": ("three small painted wooden beehives standing side by side in a row on short legs, one cream, one light blue and one yellow, with gray lids", VIEW, 8000),
    "carpet_rack": ("a village carpet beating rack (trepak): a tall frame of rusty iron pipes with a crossbar and a colourful striped rug thrown over the crossbar", "Seen from the front, the whole rack in view.", 8000),
    # Batch 3 (2026-11-06): the most repeated placeholders behind the JZD (part 3/4 detail rounds)
    "high_seat": ("a Czech forest hunting high seat (posed): a small wooden hunter's cabin with a slanted tar paper roof and an open window slit, standing high on four long slanted log legs braced with crossed beams, a wooden ladder leaning up to the door", "Seen from a front three-quarter view, the whole structure in view.", 10000),
    "fuel_bowser": ("an old 1980s socialist airfield fuel bowser trailer: a fat red cylindrical tank lying on a two-axle trailer chassis with four black tyres, a hose reel and a small pump box at the back, a towing bar in front, faded white letters band", SIDE, 12000),
    "alien_crate": ("a chunky alien cargo crate: a rounded dark gunmetal box with bevelled edges, thick ribbed corner bumpers, a glowing teal stripe around the middle and a small glowing teal symbol panel on the front", VIEW, 6000),
    "milk_churn": ("a single old aluminium milk churn (milk can) from a farm: a tall dented metal can with a narrower neck, a round lid with a handle and two side handles, dull matte grey aluminium", "Seen from the front, slightly from above.", 5000),
    "feeding_rack": ("a forest deer feeding rack (krmelec): a small wooden hay manger on four posts under a little pitched shingle roof, filled with hay, a salt lick block on one post", VIEW, 8000),
    "doghouse": ("a small wooden dog house with a pitched roof of dark tar paper, a round entrance hole, weathered boards painted faded red", VIEW, 8000),
    "zetor": ("Czechoslovak Zetor 1970s farm tractor with an OPEN driver's cab: bright blue body and hood with a light grey grille and round headlights, big black rear wheels and small front wheels with orange hubs, "
              "a vertical exhaust pipe, and above the rear axle an open driver's platform with a seat and a steering wheel, only four thin blue pillars holding a flat roof, NO walls and NO glass, the seat clearly visible from the side", SIDE, 20000),
    "jzd_saucer": ("a flat wide cargo flying saucer for abducting cows: a very low wide gunmetal disc, only a small low glossy teal dome on top, a wide round cargo hatch with a glowing teal tractor-beam emitter on the underside, "
                   "a ring of small teal lights around the rim, flatter and wider than a usual saucer, empty dome with NO cow inside, NO light beam and NO glow below", "Seen from slightly below and the side.", 15000),
    "combine": ("a red 1970s grain combine harvester: a boxy red body with a small glass operator cabin on top at the front, a wide yellow cutting header with a reel at the front, big black front wheels and small rear wheels, "
                "a tall unloading auger folded on top", SIDE, 15000),
    "fruit_tree": ("a small village apple tree: a thick short brown trunk with a few branches and a round crown of chunky green leaf clumps dotted with red apples", VIEW, 12000),
    "bush_round": ("a round clipped garden bush shaped like a ball, dense chunky green leaves with a few small pink flowers", VIEW, 6000),
    "lamp2": ("an old-fashioned village street lamp: a slim dark green cast-iron pole with a short curved arm and a cone-shaped metal shade over a round warm white opal bulb", "Seen from the front, the whole lamp in view.", 8000),
    "lamp": ("a grey concrete utility pole with a steel arm carrying a street lamp head, a loudspeaker horn bracket and a wooden crossarm with two white insulators", "Seen from the front, the whole pole in view.", 8000),
    "trash_bin": ("a round grey metal street litter bin on a short post with a domed lid and a ring of small holes", VIEW, 5000),
    "flowerbed": ("a rectangular low flowerbed with a stone kerb, full of red, yellow and purple flowers and green leaves", VIEW, 8000),
    "phonebooth": ("a Czechoslovak 1980s public telephone booth: a box with rounded corners in grey and orange with large glass panes on all sides, a small flat roof and a black phone inside", VIEW, 8000),
    "command_desk": ("a large heavy alien ship commander's desk: dark plum-purple body with a gold trim top, a front panel with a glowing teal strip, two small drawers, a blank gold plate and an ink stamp pad with a red stamp on the top", "Seen from the front, slightly from above.", 10000),
    "console_bank": ("a very long low sci-fi bridge control console: a dark navy body with a sloped top covered in rows of glowing teal and amber buttons, small screens and sliders, built to be seen from the front", "Seen from the front, slightly from above.", 10000),
    "specimen_tube": ("a tall glass cylindrical laboratory specimen tank with a dark metal base and cap, filled with teal liquid and a small floating pink alien organism inside", FR, 8000),
    "heal_station": ("a wall-mounted alien first-aid station: a pale grey-white cabinet with a rounded top, a glowing screen with a big red cross, a small drawer and a green status light", FR, 8000),
    "helm": ("the captain's helm of a sci-fi flying saucer: a dark purple high-back seat on a pedestal, next to it a short pedestal with a silver flight lever with a magenta ball on top and an amber glowing control pad", "Seen from the front three-quarter view slightly from above.", 8000),
    "farmhouse": ("a small Czech village farmhouse: cream plastered walls, a steep red tiled gable roof, a brown wooden door, one small window with shutters and a small chimney", "Seen from a front three-quarter view slightly from above.", 3000),
    "church": ("a village church: a long white nave with a steep red tiled roof, at one end a tall square bell tower with a green copper spire and a small gold cross", "Seen from a front three-quarter view slightly from above, the whole church in view.", 4000),
    "haystack": ("a round field haystack: a tall golden hay cone on a round base with a wooden pole sticking out of the top", VIEW, 1500),
    "parachute_barrel": ("a green chemical barrel hanging by thin strings under a big white round parachute canopy", "Seen from the front, the whole object in view.", 4000),
    # Batch 5 (2026-11-08): the cover and street props that stay on screen all through part 1 (barricades, hedges, the abandoned VB car)
    "sandbags": ("a low wall of stacked burlap sandbags: three staggered tiers of plump tan sandbags like bricks, long and low, a little worn", "Seen from the front, the whole wall in view.", 6000),
    "hay": ("a barricade of rectangular straw bales stacked two high in a staggered row, golden yellow bales tied with orange twine, a few loose straws", "Seen from the front, the whole stack in view.", 6000),
    "panels": ("a barricade made of three big rough weathered wooden board panels standing side by side and propped with slanted beams, grey-brown planks with dark nails", "Seen from the front, the whole barricade in view.", 6000),
    "crate": ("a single sturdy wooden shipping crate made of light planks with a darker frame and diagonal brace on every side, a little weathered", VIEW, 4000),
    "barrel": ("a single old steel oil barrel standing upright: dull dark blue-green painted metal with two raised rolling rings and a flat lid, a bit rusty", "Seen from the front, slightly from above.", 4000),
    "car_vb": ("a 1980s Czechoslovak police patrol car (VB, Veřejná bezpečnost): a small boxy white sedan with a wide blue stripe along the sides, a small blue light bar on the roof, black bumpers, round headlights, small hubcaps, completely plain smooth body sides with NO writing, NO letters and NO numbers anywhere", SIDE, 15000),
    "hedge": ("a straight low trimmed garden hedge segment seen from the front: a wide bar of dense chunky dark green rounded leaf clumps with a flat top, standing on a thin soil strip", "Seen from the front, the whole hedge in view.", 5000),
    "hedge2": ("a long horizontal privet hedge segment, much longer than it is tall, seen from the front: a wide low thick bar of dense chunky medium-green rounded leaf clumps with a slightly wavy top and a few tiny white flowers, standing on a thin soil strip", "Seen from the front, the whole hedge in view.", 5000),
    # Batch 6 (2026-11-08, look unification): ground clutter that fills the foreground of parts 2-3, JZD landmarks and the ship's machines
    "rock_a": ("a single rounded grey field stone: a chunky smooth boulder with a flat-ish top, mid grey with warm brown tint and a few pale lichen spots, sitting on a small patch of soil", VIEW, 3000),
    "rock_b": ("a single weathered grey-brown angular field rock: a chunky blocky stone with a rounded top edge and a few shallow cracks, sitting on a small patch of soil", VIEW, 3000),
    "rock_moss": ("a big mossy forest boulder: a large rounded dark grey stone with thick bright green moss on the top and one side and small ferns at the foot", VIEW, 5000),
    "stump": ("a cut tree stump in a forest: a short thick brown stump with visible light wood rings on the flat top, bark sides and a few thick roots spreading into the soil, a little moss", VIEW, 4000),
    "log": ("a fallen tree log lying on the ground: a thick brown bark trunk piece with a couple of cut branch stubs, a light cut end showing wood rings, patches of moss", "Seen from the side, the whole log in view, lying horizontally.", 4000),
    "fern": ("a clump of forest ferns: a rosette of many large curved bright green fern fronds growing from one centre, chunky and soft", VIEW, 4000),
    "water_tower": ("a Czech collective farm water tower: a tall concrete column with a big round grey-white concrete water tank on top with a small conical roof, a ladder along the column, a few rust streaks, standing on a small concrete base", "Seen from the front, the whole tower in view.", 10000),
    "silo": ("a tall round farm grain silo: a grey-white corrugated metal cylinder with a conical roof, a vertical ladder with a safety cage, a pipe connected to the side near the bottom, a small concrete base", "Seen from the front, the whole silo in view.", 8000),
    "trailer": ("an old two-wheel farm tractor trailer: a wooden flatbed with low weathered wooden side boards painted faded green, two black rubber wheels with rusty hubs, a towing bar with a hook at the front", SIDE, 8000),
    "round_bale": ("a single large round hay bale lying on its side: golden yellow compressed straw wound in a spiral, wrapped with a few dark green plastic straps", "Seen from the front, slightly from above.", 3000),
    "windsock": ("an airfield windsock on a slim white pole: a long striped orange and white cone fabric sleeve blowing out horizontally to the right, a metal ring at the mouth, a small concrete base", "Seen from the front, the whole windsock in view, sleeve pointing to the right.", 4000),
    "cargo_robot": ("a chunky sci-fi cargo loader robot for a spaceship: a boxy dark gunmetal body on two thick tracked treads, two short strong grabber arms in front, a small round head with one glowing teal eye, hazard stripes on the arms, a flat cargo bed on the back", VIEW, 12000),
    "cleaning_robot": ("a small round flat sci-fi cleaning robot like a robot vacuum: a low disc-shaped pale grey body with a dark rim, a glowing teal ring on top, two small brush arms at the front, tiny wheels", VIEW, 5000),
    "camera_drone": ("a small hovering alien surveillance camera drone: a dark gunmetal sphere with one big glass lens eye with a red-purple glowing ring in front, two small side thrusters, a short antenna on top", VIEW, 6000),
    "stasis_pod": ("a sci-fi cow stasis pod on the floor: a large oval transparent glass capsule with a thick dark gunmetal base and top cap, glowing teal fluid and bubbles inside, teal light strips and a small control panel on the base", VIEW, 8000),
    "centrifuge": ("a sci-fi laboratory centrifuge: a round dark gunmetal drum with a glass window showing a ring of small teal sample tubes, standing on a short thick base with a small control panel with glowing buttons", VIEW, 8000),
    "holo_table": ("a sci-fi hologram star map table: a round dark purple pedestal with gold trim and a glowing teal ring on top, above the ring a small floating translucent teal sphere of tiny stars", VIEW, 8000),
    "terminal": ("a sci-fi workstation terminal for aliens: a dark navy desk console with a tilted glowing teal screen showing bars and symbols, a keyboard-like panel with glowing amber buttons and a small swivel stool", VIEW, 8000),
    # Batch 7 (2026-11-08/09): the furniture of Kája's house (level.gd _bedroom and friends) in a 1980s Czechoslovak panelák-style home
    "bed": ("a 1980s Czechoslovak single bed seen from the long side, headboard on the left: a wooden frame with a tall headboard and a low footboard, a thick puffy white feather duvet (peřina) in a faded blue and pink floral cover, a fluffy pillow at the headboard, a knitted wool blanket folded at the foot", "Seen exactly from the front of its long side, the headboard on the left of the picture.", 15000),
    "wardrobe": ("a tall 1980s two-door wooden wardrobe in walnut veneer with a long mirror strip on one door, a low plinth and small brass handles", FR, 8000),
    "nightstand": ("a small bedside cabinet with one drawer and a small door below, dark walnut veneer, round brass knobs, a small white lace doily on top", FR, 6000),
    "desk": ("a simple school desk of light beech wood with a drawer unit on the left and open leg space on the right, on top a small gooseneck desk lamp and a stack of books", FR, 8000),
    "chair": ("a simple desk chair with a thin tubular steel frame and a padded orange vinyl seat and backrest", "Seen from the front three-quarter view, the whole chair in view.", 6000),
    "fridge": ("a 1980s Czechoslovak two-door refrigerator, cream white enamel body with rounded corners, a vertical chrome handle on each door and a small chrome emblem", FR, 8000),
    "kitchen": ("a 1980s Czechoslovak kitchen unit seen from the front: beige and brown lower cabinets with a worktop, a built-in steel sink with a tap and a four-burner stove, a tiled wall between, and two upper wall cabinets", FR, 12000),
    "sofa": ("a 1980s three-seater sofa with a mustard-brown corduroy fabric, thick seat cushions, rounded wooden armrests and four short wooden legs", FR, 10000),
    "sofa_cs": ("a 1980s Czechoslovak three-seater couch with an olive-green velour fabric, a high back with button tufting, two cushions and short wooden legs", FR, 10000),
    "tvstand": ("a low teak veneer television cabinet on four slim slanted legs with two sliding doors and a flat top", FR, 6000),
    "coffeetable": ("a low oval coffee table with a smoked glass top and four slanted wooden legs, a crocheted doily and a glass ashtray on top", "Seen from the front three-quarter view, slightly from above.", 6000),
    "wallunit": ("the iconic Czechoslovak living-room wall unit (obývací stěna): a tall modular walnut veneer cabinet wall that is about one and a half times as wide as it is tall, standing from the floor almost up to the ceiling, with a row of glass-door display cabinets on top, closed cupboard doors below, open shelves with books and porcelain, and a small bar niche", "Seen exactly from the front, the whole unit in view, filling a tall rectangle.", 15000),
    "bunkbed": ("a children's wooden bunk bed with a ladder at one end, two mattresses with colourful striped blankets and pillows, and a safety rail on the upper bunk", "Seen exactly from the front of its long side.", 10000),
    "kidsdesk": ("a small child's desk of bright beech wood with a drawer unit and open leg space, with a few coloured crayons and a notebook on top", FR, 6000),
    "wallshelf": ("a long narrow wall-mounted wooden shelf with a few books standing and a small potted plant", FR, 4000),
    "guitar": ("an acoustic guitar standing upright, sunburst finish, six strings, a dark fretboard", "Seen from the front, the whole guitar upright.", 6000),
    "amp": ("a small guitar combo amplifier with black tolex covering, a silver speaker grille on the front, a control panel with chrome knobs on top and a carry handle", FR, 6000),
    "boombox": ("a 1980s boombox cassette radio: a silver and black plastic body with two big round speakers, a cassette door, a telescopic antenna and a carry handle", FR, 8000),
    "phonetable": ("a small narrow telephone table on three slim legs with a low shelf and on top a cream rotary dial telephone", "Seen from the front three-quarter view.", 5000),
    # Batch 8 (2026-11-09): repair plant machines, hand tools, a milk truck and the 80s waste container
    "lathe": ("a heavy 1960s metal-working lathe (soustruh) on a grey cast iron base: a long bed with a headstock gearbox and chuck on the left, a tailstock on the right, a carriage with a handwheel, a green-grey painted body with a few worn scratches and a small sump tray below", "Seen exactly from the front, the whole machine in view, headstock on the left.", 12000),
    "milling_machine": ("a vertical milling machine from the 1970s: a tall green-grey cast iron column with a head and a spindle on top, a movable table with T-slots and two handwheels, standing on a solid base", "Seen from the front three-quarter view, the whole machine in view.", 10000),
    "workbench": ("a sturdy workshop workbench: a thick wooden top with a heavy steel bench vice on the left, a metal frame below with a low shelf holding a toolbox, a few hand tools lying on top", FR, 8000),
    "forklift": ("a 1980s yellow-orange electric forklift truck: a compact body on four black wheels, a driver's seat under a steel overhead guard cage, a vertical steel mast with two forks at the front, a counterweight at the back", "Seen exactly from the side, forks pointing to the right of the picture.", 12000),
    "wheelbarrow": ("a construction wheelbarrow: a deep galvanized steel tray with a rolled edge on one rubber wheel, two red-painted tubular steel handles and two legs, slightly dented", "Seen from the side, handles on the left, the whole wheelbarrow in view.", 5000),
    "crane_trolley": ("an overhead crane hoist trolley with a hanging hook block: a boxy yellow-grey trolley housing with four small wheels and a drum, a steel cable running down to a heavy hook block with a big hook, hazard stripes", "Seen from the front, the whole trolley and the hanging hook in view.", 8000),
    "hand_cart": ("an old wooden two-wheel hand cart (ruční vozík): an open wooden box on two big spoked wheels with iron rims and two long wooden pull handles at the front, weathered grey-brown boards", "Seen from the side, handles on the right, the whole cart in view.", 6000),
    "milk_truck": ("a 1980s Czechoslovak milk tank truck: a boxy blue cab, a long white-silver horizontal cylindrical stainless steel tank on the chassis with a small hatch on top and a rear valve cabinet, six black wheels, no text and no letters", "Seen exactly from the side, the cab on the left of the picture, the whole truck in view.", 15000),
    "waste_container": ("a classic 1980s Czechoslovak steel waste container for apartment blocks: a rectangular dark green dented steel box on four small castors, a hinged flat lid slightly open at the back, a rust-streaked body with a few welded ribs, no text", VIEW, 6000),
    # Batch C2 (2026-11-30, docs/TRIPO_KANDIDATI.md): prompts ready, NOT generated yet (waits for Rich's credits). Blender stand-ins from testing-C1
    # and the boxes of the ship's corridors and near edge. Wiring after generation: TRIPO_PROPS in scripts/art.gd (+ the prop() calls where the
    # ship code still builds boxes), orientation and size check per model (tools/prepare_uv_prop.py).
    "crow": ("a single black crow standing on the ground: glossy blue-black feathers, a thick black beak, dark eyes, folded wings, a slightly hunched pose", SIDE, 4000),
    "stork_nest": ("a white stork standing in a big round messy nest of sticks on top of a tall grey concrete pole: white body with black wing feathers, a long red beak and long red legs", "Seen from the front, the whole pole, nest and stork in view.", 8000),
    "moped": ("a Czechoslovak 1980s Jawa Pionýr moped: a small red fuel tank and frame, a black seat, chrome round headlight and handlebars, thin spoked wheels with black tyres, a side stand down, parked upright", SIDE, 10000),
    "van_1203": ("a Czechoslovak 1970s Škoda 1203 van: a boxy one-box minibus with a flat front, a cream-white and pale blue two-tone body, round headlights, small windows along the side, sliding side door, black bumpers, small hubcaps, NO text and NO letters", SIDE, 15000),
    "gate_pillar": ("a village garden gate pillar: a square brick pillar with cream plaster, a stone cap on top and a small house number plate", FR, 4000),
    "suitcase": ("an old battered brown leather suitcase with two buckled straps, brass corners and a handle, standing upright", VIEW, 4000),
    "garden_gnome": ("a classic garden gnome: a cheerful little man with a pointed red hat, a long white beard, a blue jacket and brown boots, holding a small shovel", "Seen from the front, the whole gnome in view.", 5000),
    "gas_cylinders": ("three tall industrial gas cylinders standing side by side chained to each other: one blue, one red, one yellow-ochre, dark valve caps on top, a bit scuffed", FR, 5000),
    "cable_coil": ("a coil of thick black industrial cable lying flat on the floor wound around a small grey reel, one loose end trailing out", VIEW, 4000),
    "tool_bench": ("a low metal workshop bench with a worn wooden top: a red toolbox and a tray of spanners on it, steel legs", VIEW, 6000),
    "sample_cooler": ("a sci-fi laboratory sample cooler box: a pale grey-white rounded box with a teal lid and a rack of four small glowing teal test tubes on top", VIEW, 5000),
    "wet_floor_sign": ("a yellow folding wet-floor warning sign (A-frame) standing next to a blue mop bucket with a mop", VIEW, 5000),
    "alien_lockers": ("a row of four tall sci-fi crew lockers for an alien spaceship: steel-blue metal doors with vents and small name plates, one door standing open with a purple uniform hanging inside", "Seen from the front, the whole row in view.", 10000),
    "mess_counter": ("a sci-fi spaceship canteen serving counter: a long grey metal counter with a steel top, four trays of hay on it and a tall shiny hay dispenser urn at one end", "Seen from the front, the whole counter in view.", 10000),
    "hay_vending": ("a funny sci-fi vending machine that sells only hay: a tall purple machine with an amber glowing window full of small hay bundles, a coin slot and a delivery flap, a small stool and a white mug beside it", "Seen from the front, the whole machine in view.", 8000),
    "coolant_column": ("a tall sci-fi coolant pipe column for a spaceship corridor: a thick grey metal pipe from floor to ceiling with a glowing teal collar ring in the middle and a round red valve wheel lower down", "Seen from the front, the whole column in view.", 6000),
}

def main():
    name = sys.argv[1]; stage = sys.argv[2] if len(sys.argv) > 2 else "all"
    hq = "hq" in sys.argv[3:]      # P1 detailed texture model (60 cr) instead of v3.1 (30 cr)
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
        md = run(name, "generate", "image-to-model", src[-1], "--name", f"{name}-model", *(["-p", "model_version=P1-20260311", "-p", "texture_quality=detailed"] if hq else ["-p", "model_version=v3.1-20260211"]),
                 "-p", f"face_limit={faces}", "-p", "texture=true", "-p", "pbr=true", "-p", "export_uv=true", "--timeout", "900", "-o", str(out / "model"))
        state["model"] = md; sp.write_text(json.dumps(state, indent=1))
        print(name, "model", md["task_id"], md["credits_consumed"], md.get("model_file"), flush=True)

if __name__ == "__main__":
    main()
