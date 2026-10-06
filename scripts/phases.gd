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

var level: Level
var hud: Hud
var _next := 0

func _process(_delta: float) -> void:
	if Game.state != Game.State.PLAY or Game.phase >= 2:
		return
	var t := Game.time
	while _next < BROADCASTS.size() and t >= BROADCASTS[_next][0]:
		Game.say(BROADCASTS[_next][1], 4.5)
		Sfx.play("siren", -16.0, 1.4)
		_next += 1
	hud.set_objective("Sousedé staví barikády – hotovo za %d s" % ceili(PHASE2_AT - t))
	if t >= PHASE2_AT:
		start_phase2()

func start_phase2() -> void:
	level.activate_phase2()
	Game.say("Rozhlas: Barikády hotovy! Držte pozice, soudruzi!", 4.0)
	Game.add_shake(0.3)
	Sfx.play("explode", -12.0, 0.6)
	hud.set_objective("Dojdi na konec obce – na ÚV")
