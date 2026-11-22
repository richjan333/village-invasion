class_name AuditHouse
extends RefCounted
# Dev: `-- --audit-house[=out.tsv]` (with --skipintro --skipcard or during the intro) lists what is wrong with the furniture of Kája's cutaway house:
#   CLASH     two furniture models whose boxes share a large part of the smaller one (grown into each other)
#   IN_STAIRS a furniture model reaches into a stair flight, the landing or the loft stairs
#   IN_LANE   a tall model stands on the walking lane (z -0.45..0.45), so Kája walks through it
#   FLOAT     a floor-standing model hovers above its floor (> 4 cm) or sinks into it
#   IN_WALL   a model pokes through the back wall (z < -1.75) or a room wall (x of a doorway post)
# Boxes are world AABBs of the visible meshes, read once the house is built.

const FLOORS := [0.0, Level.F2, Level.F3]
const WALL_MOUNTED := ["poster", "poster_misha", "poster_cs", "wallshelf", "chandelier", "guitar", "radio", "boombox", "crt", "flintlock"]
const ROOM_WALLS := [[-10.2, 0.0], [-5.0, 0.0], [-10.6, Level.F2], [-5.0, Level.F2]]      # doorway posts: x, floor

static func boxes(level: Level) -> Array:
	var out: Array = []
	if level.interior == null:
		return out
	for n in level.interior.get_children():
		if n is Node3D and n.has_meta("art_model") and (n as Node3D).visible:
			var bb := OverlapFix.mesh_aabb(n as Node3D)
			if bb.size.length() > 0.01:
				out.append({"name": String(n.get_meta("art_model")), "aabb": bb, "node": n})
	return out

static func stairs(level: Level) -> Array:
	var out: Array = []
	for n in level.interior.get_children():
		if n is Block and n.get_meta("house_wood", false):
			var bb := (n as Block).global_transform * (n as MeshInstance3D).get_aabb()
			if bb.size.x < 0.5 and bb.size.y < 0.3 and bb.size.z > 1.0:
				out.append(bb)      # a tread or a riser of the main stairs
	if level.ladder != null and level.ladder.visible:
		for c in level.ladder.get_children():
			if c is MeshInstance3D:
				out.append((c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb())
	return out

static func report(level: Level) -> PackedStringArray:
	var lines: PackedStringArray = []
	var bs := boxes(level)
	var st := stairs(level)
	for i in bs.size():
		var a: Dictionary = bs[i]
		var ab: AABB = a.aabb
		var where := "x=%.2f y=%.2f z=%.2f size=%.2f,%.2f,%.2f" % [ab.get_center().x, ab.position.y, ab.get_center().z, ab.size.x, ab.size.y, ab.size.z]
		for j in range(i + 1, bs.size()):
			var b: Dictionary = bs[j]
			var bb: AABB = b.aabb
			if not ab.intersects(bb):
				continue
			var inter := ab.intersection(bb)
			var small := minf(ab.get_volume(), bb.get_volume())
			if small > 0.0 and inter.get_volume() / small > 0.15 and not (a.name in WALL_MOUNTED and b.name in WALL_MOUNTED):
				lines.append("CLASH\t%s + %s\t%.0f%%\t%s" % [a.name, b.name, 100.0 * inter.get_volume() / small, where])
		for s: AABB in st:
			if ab.grow(-0.03).intersects(s):
				lines.append("IN_STAIRS\t%s\t\t%s" % [a.name, where])
				break
		if not a.name in WALL_MOUNTED:
			var base := ab.position.y
			var fl := 0.0
			for f in FLOORS:
				if absf(base - f) < absf(base - fl):
					fl = f
			if ab.size.y > 0.5 and ab.position.z < 0.45 and ab.end.z > -0.45:
				lines.append("IN_LANE\t%s\tz=%.2f..%.2f\t%s" % [a.name, ab.position.z, ab.end.z, where])
			if absf(base - fl) > 0.04 and absf(base - fl) < 1.2:
				lines.append("FLOAT\t%s\tdy=%.2f\t%s" % [a.name, base - fl, where])
		if ab.position.z < -1.75:
			lines.append("IN_WALL\t%s\tback z=%.2f\t%s" % [a.name, ab.position.z, where])
		for w in ROOM_WALLS:
			if ab.position.x < w[0] - 0.11 and ab.end.x > w[0] + 0.11 and ab.position.y < w[1] + 2.5 and ab.end.y > w[1] + 0.1 and ab.position.y > w[1] - 0.5 and ab.position.z < -0.7:
				lines.append("IN_WALL\t%s\troom wall x=%.1f\t%s" % [a.name, w[0], where])
	return lines

static func run(tree: SceneTree, out: String) -> void:
	await tree.create_timer(3.0).timeout
	var level: Level = tree.current_scene.get("level")
	var lines := report(level)
	for b in boxes(level):
		lines.append("ITEM\t%s\t\tx=%.2f..%.2f y=%.2f..%.2f z=%.2f..%.2f" % [b.name, b.aabb.position.x, b.aabb.end.x, b.aabb.position.y, b.aabb.end.y, b.aabb.position.z, b.aabb.end.z])
	for l in lines:
		print("HOUSE\t", l)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
	tree.quit()
