class_name Phases
extends Node
# Director of the timed phases. Phase 1 (first minute of play): neighbours only in the windows, the
# loudspeaker urges them to build barricades. Phase 2: barricades, crates, rubble and rooftop guards appear.

const PHASE2_AT := 60.0
const BROADCASTS := [
	[4.0, "Rozhlas: Občané, okamžitě opusťte ulice a stavte barikády!"],
	[16.0, "Rozhlas: Soudruzi, pytle s pískem, bedny a prkna na ulici!"],
	[29.0, "Rozhlas: Každý dům ať je připraven k obraně. Mládež k pytlům!"],
	[41.0, "Rozhlas: Muži se zbraněmi na střechy, ženy a děti do krytů!"],
	[52.0, "Rozhlas: Dokončit barikády! Opakuji, dokončit barikády!"],
]

# The loudspeaker keeps talking after the first minute: one remark when the hero enters each zone.
const ZONE_LINES := {
	"RODINNÉ DOMKY": "Rozhlas: Majitelé rodinných domků, sundejte prádlo ze šňůr. Vetřelci jsou na barvu citliví.",
	"SÍDLIŠTĚ": "Rozhlas: Obyvatelé sídliště, výtahy nejsou v provozu. Vetřelci také ne.",
	"NÁMĚSTÍ MÍRU": "Rozhlas: Na náměstí je zakázáno shromažďování. Výjimkou jsou pochodové útvary.",
	"TUZEX A HASIČI": "Rozhlas: Tuzex je z technických důvodů zavřen. Bony držte u srdce.",
	"SÍDLIŠTĚ II": "Rozhlas: Akce Z pokračuje i za vyšší moci. Lešení neodstraňovat.",
	"OKRAJ OBCE": "Rozhlas: Poslední úsek, soudruzi. Ústřední výbor vás očekává s rozpočtem.",
}
var _said_zones := {}
var level: Level
var hud: Hud
var _next := 0
var _part1_text_checked := false

func _ready() -> void:
	Game.zone_changed.connect(_on_zone)

func _on_zone(zone_name: String) -> void:
	if Game.state != Game.State.PLAY or _said_zones.has(zone_name) or Game.time < 20.0:
		return
	_said_zones[zone_name] = true
	if ZONE_LINES.has(zone_name):
		Game.say(ZONE_LINES[zone_name], 4.6)
		Sfx.play("siren", -18.0, 1.5)

func _process(_delta: float) -> void:
	if Game.state != Game.State.PLAY:
		return
	if Game.part2 and Game.phase >= 2 and not _part1_text_checked:      # the jump past the first streets may have set part 1's objective a frame before part 2 began
		_part1_text_checked = true
		if hud._objective.text.contains("Dojdi na konec obce"):
			hud.set_objective("" if Game.part3 else Part2Evidence.objective(0))
	if Game.phase >= 2:
		return
	if Game.part2:      # a start further on (Kapitoly, a load, --start=): the village's first minute does not apply, its countdown must not stay up
		if hud._objective.text.contains("Sousedé staví") or hud._objective.text.contains("Dojdi na konec obce"):
			hud.set_objective("" if Game.part3 else Part2Evidence.objective(0))
		return
	var t := Game.time
	if bool(get_parent().get("_uv_scene_started")):      # Kapitoly → Před Výborem: the Committee's scene plays, the village is behind him
		_next = BROADCASTS.size()
		level.activate_phase2(true)
		hud.set_objective("")
		return
	# a start past the first streets (Kapitoly, a load): the barricades stand already, the loudspeaker's first minute is skipped
	if t < 1.0 and Game.player != null and (Game.player as Node3D).global_position.x > Level.ES_START - 1.0:
		_next = BROADCASTS.size()
		level.activate_phase2(true)
		hud.set_objective("Dojdi na konec obce – na ÚV")
		return
	while _next < BROADCASTS.size() and t >= BROADCASTS[_next][0]:
		Game.say(BROADCASTS[_next][1], 4.5)
		Sfx.play("siren", -16.0, 1.4)
		_next += 1
	var shown := hud._objective.text
	if shown == "" or shown.contains("Sousedé staví"):      # C1: a side job's objective (Milan, the pantry …) is not overwritten every frame
		hud.set_objective("Sousedé staví barikády – hotovo za %d s" % ceili(PHASE2_AT - t))
	if t >= PHASE2_AT:
		start_phase2()

func start_phase2() -> void:
	level.activate_phase2()
	Game.say("Rozhlas: Barikády hotovy! Držte pozice, soudruzi!", 4.0)
	Game.add_shake(0.3)
	Sfx.play("explode", -12.0, 0.6)
	hud.set_objective("Dojdi na konec obce – na ÚV")
