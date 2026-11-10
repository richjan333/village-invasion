class_name AuditOverlap
extends RefCounted
# Dev: `-- --start=<part> --audit-overlap[=out.tsv]` waits for the world to be built and lists models that grow into each other, one line per finding:
#   TREE_IN_SOLID   a tree trunk stands inside a building / a tall collider box (or its crown reaches into it deeper than CROWN_DEPTH)
#   PROP_CLASH      two other models (cars, crates, sheds, tractor ...) whose boxes share a large part of the smaller one
#   BUILDING_CLASH  two buildings (art models or tall collider boxes) share a footprint that is neither containment nor a touching wall
# Boxes are axis-aligned world AABBs, so a rotated building is a little too big: read the numbers, then look at the render (`--shot-x`, see docs/PLAYTEST_FIXES.md).

const NatureK := preload("res://scripts/part2/zones/nature.gd")
const PROP_RATIO := 0.35            # two props clash when their boxes share this fraction of the smaller box
const PROP_SKIP := ["manhole", "poster", "house_number_plate", "hill", "flowerbed", "mothership", "hedge", "hedge2", "hedge3", "fence_wire", "fence", "gate_pillar", "bush_round", "plant"]
const CHARACTERS := ["villager", "runner", "drone", "heavy", "hero", "milan", "rider", "burrower", "kaja", "cow", "alien"]      # actors move about and are staged on purpose
const MIN_SOLID_H := 2.5            # collider boxes lower than this are walls, kerbs, steps - trees may stand next to those

static func run(tree: SceneTree, spec: String) -> void:
	await tree.create_timer(7.0).timeout
	var root := tree.current_scene
	var lines_h: PackedStringArray = []
	var solids: Array = []       # {name, aabb, path}
	var trees: Array = []        # {name, pos, r, h, path}
	for n: Node in root.find_children("*", "Node3D", true, false):
		if not (n is Node3D):
			continue
		if n.has_meta("art_model"):
			var m := String(n.get_meta("art_model"))
			var up := (n as Node3D).global_transform.basis.y.normalized().y
			if up < 0.7:
				lines_h.append("UPSIDE_DOWN\t%s\tup=%.2f\tx=%.1f z=%.1f\t\t%s" % [m, up, (n as Node3D).global_position.x, (n as Node3D).global_position.z, str(n.get_path())])
			if m in OverlapFix.TREES:
				var bb := OverlapFix.mesh_aabb(n as Node3D)
				if OS.get_cmdline_user_args().has("--audit-debug") and trees.size() < 3:
					print("DBG tree ", m, " ", n.get_class(), " kids=", n.get_child_count(), " meshes=", n.find_children("*", "MeshInstance3D", true, false).size(), " bb=", bb, " pos=", (n as Node3D).global_position)
				if bb.size.y > 0.5:
					trees.append({"name": m, "pos": (n as Node3D).global_position, "r": maxf(bb.size.x, bb.size.z) * 0.5, "h": bb.size.y, "path": str(n.get_path())})
			elif OverlapFix.is_building(m):
				var bb := OverlapFix.mesh_aabb(n as Node3D)
				if bb.size.y > 1.0:
					solids.append({"name": m, "aabb": bb, "path": str(n.get_path()), "building": true})
	for sb: StaticBody3D in root.find_children("*", "StaticBody3D", true, false):
		if not sb.is_inside_tree():
			continue
		for cs: CollisionShape3D in sb.find_children("*", "CollisionShape3D", false, false):
			if cs.disabled or not (cs.shape is BoxShape3D):
				continue
			var half := (cs.shape as BoxShape3D).size * 0.5
			var xf := cs.global_transform
			var bb := xf * AABB(-half, half * 2.0)
			if bb.size.y >= MIN_SOLID_H and bb.size.x >= 1.5 and bb.size.z >= 1.5:
				solids.append({"name": sb.name, "aabb": bb, "path": str(sb.get_path()), "building": false})
	# Nature.scatter trees (parts 2 and 3) are MultiMesh instances.
	var oak_mesh: Mesh = NatureK.mesh_of("tree_oak")
	for mm: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh == null or mm.multimesh.mesh != oak_mesh or oak_mesh == null:
			continue
		var base: AABB = oak_mesh.get_aabb()
		for i in mm.multimesh.instance_count:
			var xf: Transform3D = mm.global_transform * mm.multimesh.get_instance_transform(i)
			var bb: AABB = xf * base
			trees.append({"name": "tree_oak", "pos": xf.origin, "r": maxf(bb.size.x, bb.size.z) * 0.5, "h": bb.size.y, "path": str(mm.get_path()) + "#" + str(i)})
	# Part2Kit.prop() records the props it places (Life.finish merges them into one mesh afterwards): trees, buildings and props of parts 2-4 join the lists from there.
	var PK := preload("res://scripts/part2/part2_kit.gd")
	var recorded: Array = []
	for r in PK.placed:
		if is_instance_valid(r["root"]) and (r["root"] as Node3D).is_inside_tree():
			recorded.append({"model": r["model"], "aabb": (r["root"] as Node3D).global_transform * (r["aabb"] as AABB), "path": str(r["root"].get_path()) + "#" + str(r["model"])})
	for r in recorded:
		var bb: AABB = r["aabb"]
		var m: String = r["model"]
		if m in OverlapFix.TREES and bb.size.y > 0.5:
			trees.append({"name": m, "pos": Vector3(bb.get_center().x, bb.position.y, bb.get_center().z), "r": maxf(bb.size.x, bb.size.z) * 0.5, "h": bb.size.y, "path": r["path"]})
		elif OverlapFix.is_building(m) and bb.size.y > 1.0:
			solids.append({"name": m, "aabb": bb, "path": r["path"], "building": true})
	for a in OS.get_cmdline_user_args():      # `--audit-probe=x,z`: every mesh whose box contains that spot at ground level (what is lying there?)
		if a.begins_with("--audit-probe="):
			var xz := a.substr(14).split(",")
			var pt := Vector3(float(xz[0]), 0.03, float(xz[1]))
			for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and (mi.global_transform * mi.get_aabb()).grow(0.02).has_point(pt):
					var mat: Material = mi.material_override if mi.material_override != null else mi.get_active_material(0)
					lines_h.append("PROBE\t%s\t%s\tsize=%s\t\t%s" % [mi.name, mi.mesh.get_class(), str((mi.global_transform * mi.get_aabb()).size), str(mi.get_path()) + " mat=" + (mat.resource_name if mat != null else "-")])
	var props: Array = []        # every other art model (not a tree / building): {name, aabb, path}
	for n: Node in root.find_children("*", "Node3D", true, false):
		if n.has_meta("art_model") and n is Node3D:
			var m := String(n.get_meta("art_model"))
			if m in OverlapFix.TREES or OverlapFix.is_building(m) or m in PROP_SKIP:
				continue
			var person := false
			for c in CHARACTERS:
				if m.begins_with(c):
					person = true
			if person:
				continue
			var bb := OverlapFix.mesh_aabb(n as Node3D)
			if m in ["lamp", "lamp2", "silo", "water_tower", "high_seat", "windsock"]:      # tall Tripo models: their real heights in this world
				lines_h.append("HEIGHT\t%s\t%.2f\tx=%.1f z=%.1f\tscale=%.2f\t%s" % [m, bb.size.y, bb.get_center().x, bb.get_center().z, (n as Node3D).scale.y, str(n.get_path())])
			if bb.size.y >= 0.5 and bb.size.x * bb.size.z >= 0.2:
				props.append({"name": m, "aabb": bb, "path": str(n.get_path())})
	for r in recorded:
		var m: String = r["model"]
		var bb: AABB = r["aabb"]
		var person := false
		for c in CHARACTERS:
			if m.begins_with(c):
				person = true
		if person or m in OverlapFix.TREES or OverlapFix.is_building(m) or m in PROP_SKIP:
			continue
		if m in ["lamp", "lamp2", "silo", "water_tower", "high_seat", "windsock"]:
			lines_h.append("HEIGHT\t%s\t%.2f\tx=%.1f z=%.1f\t(part 2 kit)\t%s" % [m, bb.size.y, bb.get_center().x, bb.get_center().z, r["path"]])
		if bb.size.y >= 0.5 and bb.size.x * bb.size.z >= 0.2:
			props.append({"name": m, "aabb": bb, "path": r["path"]})
	var uniq := {}      # a prop seen both live and in the Part2Kit record is one object
	var kept: Array = []
	for pr in props:
		var c: Vector3 = (pr["aabb"] as AABB).get_center()
		var key := "%s|%d|%d|%d" % [pr["name"], roundi(c.x * 10.0), roundi(c.y * 10.0), roundi(c.z * 10.0)]
		if not uniq.has(key):
			uniq[key] = true
			kept.append(pr)
	props = kept
	props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["aabb"].position.x < b["aabb"].position.x)
	var lines: PackedStringArray = []
	var seen := {}
	for i in props.size():
		var a: AABB = props[i]["aabb"]
		for j in range(i + 1, props.size()):
			var b: AABB = props[j]["aabb"]
			if b.position.x > a.end.x:
				break
			var inter := a.intersection(b)
			if inter.size.x <= 0.05 or inter.size.y <= 0.05 or inter.size.z <= 0.05:
				continue
			var vol := inter.size.x * inter.size.y * inter.size.z
			var small := minf(a.size.x * a.size.y * a.size.z, b.size.x * b.size.y * b.size.z)
			if vol / maxf(small, 0.001) > PROP_RATIO:
				lines.append("PROP_CLASH\t%s\t%s\tx=%.1f z=%.1f\toverlap=%d%% of the smaller (%.1fx%.1fx%.1f)\t%s | %s" % [props[i]["name"], props[j]["name"], inter.get_center().x, inter.get_center().z, int(100.0 * vol / maxf(small, 0.001)), inter.size.x, inter.size.y, inter.size.z, props[i]["path"], props[j]["path"]])
	for t in trees:
		var p: Vector3 = t["pos"]
		for s in solids:
			var bb: AABB = s["aabb"]
			if p.y > bb.end.y - 0.3 or p.y + float(t["h"]) < bb.position.y + 0.3:
				continue
			var inside := p.x > bb.position.x + 0.15 and p.x < bb.end.x - 0.15 and p.z > bb.position.z + 0.15 and p.z < bb.end.z - 0.15
			var core: float = float(t["r"]) * OverlapFix.CROWN_CORE
			var m := maxf(0.4, core - OverlapFix.CROWN_DEPTH)      # the same rule as OverlapFix._tree_clear
			var near: bool = s["building"] and p.x > bb.position.x - m and p.x < bb.end.x + m and p.z > bb.position.z - m and p.z < bb.end.z + m
			if inside or near:
				var key := "%s|%s" % [t["path"], s["path"]]
				if seen.has(key):
					continue
				seen[key] = true
				var depth := minf(minf(p.x - bb.position.x, bb.end.x - p.x), minf(p.z - bb.position.z, bb.end.z - p.z))
				lines.append("TREE_IN_SOLID\t%s\t%s\tx=%.1f z=%.1f\t%s\t%s\tdepth=%.1f crown_r=%.1f" % [t["name"], "trunk-inside" if inside else "crown", p.x, p.z, s["name"], s["path"], depth, core])
	for i in solids.size():
		var a: Dictionary = solids[i]
		for j in range(i + 1, solids.size()):
			var b: Dictionary = solids[j]
			if not (a["building"] and b["building"]):
				continue
			var ba: AABB = a["aabb"]
			var bbb: AABB = b["aabb"]
			if ba.end.y < bbb.position.y + 1.0 or bbb.end.y < ba.position.y + 1.0:
				continue
			var ov := OverlapFix.footprint_overlap(ba, bbb)
			if ov.x > 0.3 and ov.y > 0.3:
				var area := ov.x * ov.y
				var smaller := minf(ba.size.x * ba.size.z, bbb.size.x * bbb.size.z)
				lines.append("BUILDING_CLASH\t%s\t%s\tx=%.1f z=%.1f\toverlap=%.1fx%.1f=%.1fm2 (%d%% of the smaller)\t%s | %s" % [a["name"], b["name"], (maxf(ba.position.x, bbb.position.x) + minf(ba.end.x, bbb.end.x)) * 0.5, (maxf(ba.position.z, bbb.position.z) + minf(ba.end.z, bbb.end.z)) * 0.5, ov.x, ov.y, area, int(100.0 * area / maxf(smaller, 0.01)), a["path"], b["path"]])
	lines.sort()
	lines_h.sort()
	lines.append_array(lines_h)
	for l in lines:
		print("OVERLAP ", l)
	print("OVERLAP summary: %d trees, %d solids, %d findings" % [trees.size(), solids.size(), lines.size()])
	if spec != "":
		var f := FileAccess.open(spec, FileAccess.WRITE)
		if f:
			f.store_string("\n".join(lines) + "\n")
		var d := FileAccess.open(spec + ".json", FileAccess.WRITE)
		if d:
			var js_s: Array = []
			for s in solids:
				var b: AABB = s["aabb"]
				js_s.append({"n": String(s["name"]), "p": s["path"], "b": s["building"], "min": [b.position.x, b.position.y, b.position.z], "max": [b.end.x, b.end.y, b.end.z]})
			var js_t: Array = []
			for t in trees:
				var v: Vector3 = t["pos"]
				js_t.append({"n": t["name"], "p": t["path"], "x": v.x, "y": v.y, "z": v.z, "r": t["r"], "h": t["h"]})
			d.store_string(JSON.stringify({"solids": js_s, "trees": js_t}))
	tree.quit()
