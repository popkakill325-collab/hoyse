extends SceneTree
## Headless verification of the road graph, lot planner and 3x3 chunk layout (no scenes needed).
##   godot --headless --path NeonCityGodot --script res://tools/city_verify.gd
## Exits with code 1 if any check fails. The first block compares against values produced by
## the Python reference (sim/city_sim.py) to prove that the GDScript port is bit-compatible.

const RoadGraph = preload("res://scripts/road_graph.gd")
const CellRng = preload("res://scripts/cell_rng.gd")
const LotPlanner = preload("res://scripts/lot_planner.gd")

var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	print("[%s] %s" % ["ok" if ok else "FAIL", label])
	if not ok:
		_failures += 1


func _near(a: float, b: float, eps: float = 1e-6) -> bool:
	return absf(a - b) <= eps


func _stand_in_district(kx: int, kz: int) -> String:
	var names := ["Old Town", "Residential", "Apartments", "Commercial", "Downtown", "Shrine", "Onsen", "Mixed"]
	return names[RoadGraph.hash_i(floori(kx / 2.0), floori(kz / 2.0), 99) % 8]


func _run() -> void:
	var planner := LotPlanner.new()
	if not planner.load_catalog("res://data/city_catalog.json"):
		push_error("catalog missing")
		quit(1)
		return

	print("== Port equivalence with Python reference ==")
	_check(RoadGraph.hash_i(3, -5, 37) == 891396388, "hash_i(3,-5,37)")
	_check(RoadGraph.hash_i(-7, 12, 11) == 2781080764, "hash_i(-7,12,11)")
	var rng := CellRng.new(RoadGraph.hash_i(4, -2, RoadGraph.SALT_CELL))
	_check(_near(rng.randf(), 0.17566863168, 1e-9) and _near(rng.randf(), 0.977301512845, 1e-9) \
		and _near(rng.randf(), 0.819373723119, 1e-9), "CellRng stream")
	_check(_near(RoadGraph.line_x(-7), -833.319881310, 1e-6), "line_x(-7)")
	_check(_near(RoadGraph.line_z(5), 598.566615384, 1e-6), "line_z(5)")
	var cr := RoadGraph.cell_rect(5, -3)
	_check(_near(cr.position.x, 609.9118591803126, 1e-6) and _near(cr.end.y, -252.5, 1e-6), "cell_rect(5,-3)")
	var pm := planner.plan_cell(5, -3, "Mixed")
	var sum_cx := 0.0
	for p in pm:
		sum_cx += float(p["cx"])
	_check(pm.size() == 43 and _near(sum_cx, 28344.459725, 1e-3) and String(pm[0]["file"]) == "tea_house.glb", "plan_cell(5,-3,Mixed)")
	var pd := planner.plan_cell(-8, 6, "Downtown")
	_check(pd.size() == 35 and String(pd[0]["file"]) == "tb_tenant_building_7f_01_b.glb", "plan_cell(-8,6,Downtown)")

	print("== Road graph ==")
	var borders_ok := true
	for c in range(-8, 9):
		var k := RoadGraph.first_line(c)
		borders_ok = borders_ok and RoadGraph.is_highway(k) and RoadGraph.line_x(k) == float(k) * RoadGraph.STEP \
			and RoadGraph.line_z(k) == float(k) * RoadGraph.STEP
	_check(borders_ok, "chunk border lines are straight highways shared by both chunks")
	var owner_ok := true
	for k in range(-40, 41):
		var c := RoadGraph.cell_chunk(k)
		owner_ok = owner_ok and k >= RoadGraph.first_line(c) and k < RoadGraph.first_line(c) + RoadGraph.CHUNK_CELLS
	_check(owner_ok, "every line/cell index belongs to exactly one chunk")

	print("== 3x3 chunks ==")
	var total := 0
	var overlaps := 0
	var outside := 0
	var road_violations := 0
	var facade_bad := 0
	var models_per_chunk := {}
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			var chunk_models := {}
			for kx in range(RoadGraph.first_line(cx), RoadGraph.first_line(cx) + 4):
				for kz in range(RoadGraph.first_line(cz), RoadGraph.first_line(cz) + 4):
					var cell := RoadGraph.cell_rect(kx, kz)
					var plans := planner.plan_cell(kx, kz, _stand_in_district(kx, kz))
					total += plans.size()
					for i in range(plans.size()):
						var r: Rect2 = plans[i]["rect"]
						chunk_models[plans[i]["file"]] = true
						if not cell.grow(0.000001).encloses(r):
							outside += 1
						# Clearance to the road edge = distance to the cell rect border of the outer ring.
						var gap_edge := minf(minf(r.position.x - cell.position.x, r.position.y - cell.position.y),
							minf(cell.end.x - r.end.x, cell.end.y - r.end.y))
						if gap_edge < -0.000001:
							road_violations += 1
						for j in range(i + 1, plans.size()):
							var o: Rect2 = plans[j]["rect"]
							if r.grow(-0.000001).intersects(o.grow(-0.000001)):
								overlaps += 1
						if int(plans[i]["level"]) == 0:
							var f := Vector2(-sin(float(plans[i]["yaw"])), -cos(float(plans[i]["yaw"])))
							var g := {
								Vector2i(0, -1): r.position.y - cell.position.y,
								Vector2i(0, 1): cell.end.y - r.end.y,
								Vector2i(-1, 0): r.position.x - cell.position.x,
								Vector2i(1, 0): cell.end.x - r.end.x
							}
							var face := Vector2i(roundi(f.x), roundi(f.y))
							var best := minf(minf(g[Vector2i(0, -1)], g[Vector2i(0, 1)]), minf(g[Vector2i(-1, 0)], g[Vector2i(1, 0)]))
							if float(g[face]) > 0.001 and float(g[face]) > best + 0.001:
								facade_bad += 1
			models_per_chunk[Vector2i(cx, cz)] = chunk_models.size()
	print("buildings: %d" % total)
	_check(overlaps == 0, "no AABB overlaps inside any cell (cells are disjoint, buildings lie inside their cell)")
	_check(outside == 0, "all buildings inside their buildable cell rect (>= 4 m from road edges, none crosses a chunk border)")
	_check(road_violations == 0, "road/sidewalk clearance")
	_check(facade_bad == 0, "level-0 facades face the nearest street edge")
	var draw_est := 0
	for k in models_per_chunk:
		draw_est += 4 + int(models_per_chunk[k])
	print("estimated draw calls for 3x3 (ground+3 road MultiMeshes+1 per distinct model, no shadows): %d" % draw_est)

	print("== Result: %s ==" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)
