extends RefCounted
## Block fill planner (replaces the fixed 5x5 / 4x4 / 2x2 slot grids).
##
## A block (cell of the road graph, minus sidewalk and setback) is filled ring by ring:
## north and south strips are packed first, then west and east strips between them, then the
## remaining core is filled the same way (separated by an ALLEY) until the district's ring
## limit is reached. Inside a strip buildings are laid side by side using their REAL scaled
## frontage width; the model is chosen by weighted selection (district category weights x
## height bias x how well it fits the free length/depth x repeat penalty). Leftover length is
## distributed evenly between the buildings, so there are no big gaps along a street.
##
## Every building touches the strip's outer edge, its front (local -Z of the GLB, adjusted by
## the per-model facade_quarters) turns towards that edge = the street (or the alley for
## inner rings). Strips never overlap, so AABB intersections cannot occur; the verifier checks
## it anyway.
##
## Pure data in, pure data out: no scene nodes. Mirrors sim/city_sim.py line by line.

const RoadGraph = preload("res://scripts/road_graph.gd")
const CellRng = preload("res://scripts/cell_rng.gd")

const GAP := 1.5
const ALLEY := 4.0
const MIN_SCALE_FRAC := 0.8
const MIN_FILL_DIM := 6.0

var models: Dictionary = {}
var pools: Dictionary = {}
var districts: Dictionary = {}


func load_catalog(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("LotPlanner: cannot open %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("LotPlanner: invalid catalog %s" % path)
		return false
	var data: Dictionary = parsed
	models = data["models"]
	pools = data["pools"]
	districts = data["districts"]
	return true


## Plans one cell. Returns Array of Dictionaries:
## file, cx, cz (footprint centre, world XZ), yaw, scale, rect (Rect2 in world XZ),
## level, side, height.
func plan_cell(kx: int, kz: int, district: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not pools.has(district):
		return out
	var rng := CellRng.new(RoadGraph.hash_i(kx, kz, RoadGraph.SALT_CELL))
	var r := RoadGraph.cell_rect(kx, kz)
	var used: Dictionary = {}
	_fill(r.position.x, r.position.y, r.end.x, r.end.y, 0, district, rng, used, out)
	return out


func _dims(m: Dictionary) -> Vector2:
	var size: Array = m["size"]
	var sx := float(size[0])
	var sz := float(size[2])
	if (int(m["facade_quarters"]) & 1) == 1:
		return Vector2(sz, sx)
	return Vector2(sx, sz)


func _pack_strip(
	length: float,
	max_depth: float,
	district: String,
	rng: CellRng,
	used: Dictionary
) -> Dictionary:
	var info: Dictionary = districts[district]
	var cat_w: Dictionary = info["cat_w"]
	var bias := float(info["height_bias"])
	var pool: Array = pools[district]
	var items: Array[Dictionary] = []
	var remaining := length
	var depth := 0.0

	while true:
		var avail := remaining - (GAP if not items.is_empty() else 0.0)
		var cands: Array[Dictionary] = []
		var total := 0.0
		for file_variant in pool:
			var file: String = file_variant
			var m: Dictionary = models[file]
			var d := _dims(m)
			var size: Array = m["size"]
			var target_h := float(m["target_h"])
			var s0 := target_h / float(size[1])
			var smax := minf(s0, minf(max_depth / d.y, avail / d.x))
			if smax < s0 * MIN_SCALE_FRAC:
				continue
			var fit := smax / s0
			var w := float(cat_w.get(m["category"], 1.0)) * pow(target_h / 20.0, bias) * fit * fit \
				* pow(0.5, float(used.get(file, 0)))
			cands.append({"file": file, "scale": smax, "fw": d.x * smax, "dp": d.y * smax, "w": w})
			total += w
		if cands.is_empty():
			break

		var r := rng.randf() * total
		var pick: Dictionary = cands[cands.size() - 1]
		for c in cands:
			r -= float(c["w"])
			if r <= 0.0:
				pick = c
				break
		items.append(pick)
		used[pick["file"]] = int(used.get(pick["file"], 0)) + 1
		remaining -= float(pick["fw"]) + (GAP if items.size() > 1 else 0.0)
		depth = maxf(depth, float(pick["dp"]))

	return {"items": items, "remaining": remaining, "depth": depth}


func _place_strip(
	strip: Dictionary,
	side: String,
	x0: float, z0: float, x1: float, z1: float,
	level: int,
	out: Array[Dictionary]
) -> void:
	var items: Array = strip["items"]
	var n := items.size()
	if n == 0:
		return
	var e := float(strip["remaining"]) / float(n + 1)
	var pos := e
	for item_variant in items:
		var item: Dictionary = item_variant
		var fw := float(item["fw"])
		var dpt := float(item["dp"])
		var m: Dictionary = models[item["file"]]
		var cx := 0.0
		var cz := 0.0
		var yaw := 0.0
		var rect := Rect2()
		match side:
			"N":
				cx = x0 + pos + fw * 0.5
				cz = z0 + dpt * 0.5
				yaw = 0.0
				rect = Rect2(cx - fw * 0.5, cz - dpt * 0.5, fw, dpt)
			"S":
				cx = x0 + pos + fw * 0.5
				cz = z1 - dpt * 0.5
				yaw = PI
				rect = Rect2(cx - fw * 0.5, cz - dpt * 0.5, fw, dpt)
			"W":
				cx = x0 + dpt * 0.5
				cz = z0 + pos + fw * 0.5
				yaw = PI * 0.5
				rect = Rect2(cx - dpt * 0.5, cz - fw * 0.5, dpt, fw)
			_:
				cx = x1 - dpt * 0.5
				cz = z0 + pos + fw * 0.5
				yaw = -PI * 0.5
				rect = Rect2(cx - dpt * 0.5, cz - fw * 0.5, dpt, fw)
		var size: Array = m["size"]
		out.append({
			"file": item["file"],
			"cx": cx,
			"cz": cz,
			"yaw": yaw + float(int(m["facade_quarters"])) * PI * 0.5,
			"scale": float(item["scale"]),
			"rect": rect,
			"level": level,
			"side": side,
			"height": float(size[1]) * float(item["scale"])
		})
		pos += fw + GAP + e


func _fill(
	x0: float, z0: float, x1: float, z1: float,
	level: int,
	district: String,
	rng: CellRng,
	used: Dictionary,
	out: Array[Dictionary]
) -> void:
	if level >= int(districts[district]["levels"]):
		return
	var w := x1 - x0
	var h := z1 - z0
	if minf(w, h) < MIN_FILL_DIM:
		return

	# North and south strips: frontage runs along X.
	var strip_n := _pack_strip(w, h * 0.5, district, rng, used)
	var d_n := float(strip_n["depth"])
	var strip_s := _pack_strip(w, maxf(0.0, h - d_n - (GAP if d_n > 0.0 else 0.0)), district, rng, used)
	var d_s := float(strip_s["depth"])
	_place_strip(strip_n, "N", x0, z0, x1, z1, level, out)
	_place_strip(strip_s, "S", x0, z0, x1, z1, level, out)

	# West and east strips: frontage runs along Z between the north/south strips.
	var zs := z0 + d_n + (GAP if d_n > 0.0 else 0.0)
	var ze := z1 - d_s - (GAP if d_s > 0.0 else 0.0)
	var lz := ze - zs
	var d_w := 0.0
	var d_e := 0.0
	if lz >= MIN_FILL_DIM:
		var strip_w := _pack_strip(lz, (w - GAP) * 0.5, district, rng, used)
		d_w = float(strip_w["depth"])
		var strip_e := _pack_strip(lz, maxf(0.0, w - d_w - (GAP if d_w > 0.0 else 0.0)), district, rng, used)
		d_e = float(strip_e["depth"])
		_place_strip(strip_w, "W", x0, zs, x1, ze, level, out)
		_place_strip(strip_e, "E", x0, zs, x1, ze, level, out)

	_fill(
		x0 + (d_w + ALLEY if d_w > 0.0 else 0.0),
		z0 + (d_n + ALLEY if d_n > 0.0 else 0.0),
		x1 - (d_e + ALLEY if d_e > 0.0 else 0.0),
		z1 - (d_s + ALLEY if d_s > 0.0 else 0.0),
		level + 1, district, rng, used, out
	)
