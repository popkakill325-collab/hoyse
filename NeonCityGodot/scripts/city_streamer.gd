extends Node3D

const CHUNK_SIZE := 480.0
const ROAD_STEP := 120.0
const LOAD_RADIUS := 1
const UNLOAD_RADIUS := 2

const BUILDINGS := {
	"machiya": "res://assets/buildings/machiya_house.glb",
	"kura": "res://assets/buildings/storehouse_kura.glb",
	"house_modern": "res://assets/buildings/tb_house_modern_2f_01.glb",
	"house_tile": "res://assets/buildings/tb_house_tile_2f_01.glb",
	"danchi_4": "res://assets/buildings/tb_danchi_4f_01.glb",
	"danchi_5": "res://assets/buildings/tb_danchi_5f_01.glb",
	"shop": "res://assets/buildings/tb_shop_house_3f_01.glb",
	"tenant": "res://assets/buildings/tb_tenant_building_7f_01.glb",
	"mansion": "res://assets/buildings/tb_mansion_10f_01.glb",
	"office": "res://assets/buildings/tb_office_building_8f_01.glb",
	"tower": "res://assets/buildings/tb_tower_mansion_24f_01.glb",
	"mansion_5f": "res://assets/buildings/tb_mansion_5f_01.glb",
	"pencil": "res://assets/buildings/tb_pencil_building_6f_01.glb",
	"kanban_shop": "res://assets/buildings/tb_kanban_shop_2f_01.glb",
	"parking": "res://assets/buildings/tb_parking_garage_3f_01.glb",
	"warehouse": "res://assets/buildings/tb_warehouse_workshop_01.glb",
	"wooden_apartment": "res://assets/buildings/tb_wooden_apartment_2f_01.glb",
	"japanese_house": "res://assets/buildings/japanese_house.glb",
	"ramen_shop": "res://assets/buildings/ramen_shop.glb",
	"izakaya": "res://assets/buildings/izakaya_shop.glb",
	"bathhouse": "res://assets/buildings/bathhouse.glb",
	"ryokan": "res://assets/buildings/ryokan_main.glb",
	"guest_cottage": "res://assets/buildings/guest_cottage.glb",
	"shrine": "res://assets/buildings/shrine_hall.glb",
	"pagoda": "res://assets/buildings/pagoda.glb"
}
var _player: Node3D
var _chunks: Dictionary = {}
var _model_cache: Dictionary = {}
var _last_center := Vector2i(99999, 99999)
var _district_noise := FastNoiseLite.new()
var _district_detail_noise := FastNoiseLite.new()
var district_name := "Residential"

var road_material: StandardMaterial3D
var sidewalk_material: StandardMaterial3D
var ground_material: StandardMaterial3D
var marking_material: StandardMaterial3D

func _ready() -> void:
	_district_noise.seed = 481516
	_district_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_district_noise.frequency = 0.145
	_district_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_district_noise.fractal_octaves = 3
	_district_noise.fractal_gain = 0.52
	_district_detail_noise.seed = 90210
	_district_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_district_detail_noise.frequency = 0.29
	_district_detail_noise.fractal_octaves = 2
	road_material = _mat(Color("#424b55"), 0.0, 0.92)
	sidewalk_material = _mat(Color("#a8a9a0"), 0.0, 0.9)
	ground_material = _mat(Color("#89978a"), 0.0, 1.0)
	marking_material = _mat(Color("#e5d9ad"), 0.0, 0.8)

func set_player(value: Node3D) -> void:
	_player = value

func _process(_delta: float) -> void:
	if _player == null:
		return
	var center := Vector2i(floori(_player.global_position.x / CHUNK_SIZE), floori(_player.global_position.z / CHUNK_SIZE))
	_last_center = center
	var world_block_x := floori(_player.global_position.x / ROAD_STEP)
	var world_block_z := floori(_player.global_position.z / ROAD_STEP)
	district_name = _district_for(world_block_x, world_block_z)
	var missing: Array[Vector2i] = []
	for z in range(center.y - LOAD_RADIUS, center.y + LOAD_RADIUS + 1):
		for x in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
			var key := Vector2i(x, z)
			if not _chunks.has(key):
				missing.append(key)
	missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := Vector2(a.x - center.x, a.y - center.y).length_squared()
		var db := Vector2(b.x - center.x, b.y - center.y).length_squared()
		return da < db
	)
	if not missing.is_empty():
		_generate_chunk(missing[0].x, missing[0].y, center)
	var unload_keys: Array[Vector2i] = []
	for key in _chunks.keys():
		if abs(key.x - center.x) > UNLOAD_RADIUS or abs(key.y - center.y) > UNLOAD_RADIUS:
			unload_keys.append(key)
	for key in unload_keys:
		_chunks[key].queue_free()
		_chunks.erase(key)

func _generate_chunk(cx: int, cz: int, center: Vector2i) -> void:
	var key := Vector2i(cx, cz)
	if _chunks.has(key):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) ^ 0x4E454F4E
	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.position = Vector3(cx * CHUNK_SIZE, 0.0, cz * CHUNK_SIZE)
	add_child(chunk)
	_chunks[key] = chunk

	_make_ground(chunk)
	_make_roads(chunk, cx, cz)

	for bz in range(4):
		for bx in range(4):
			_make_block(chunk, rng, cx * 4 + bx, cz * 4 + bz, bx, bz)

func _make_ground(parent: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(CHUNK_SIZE, CHUNK_SIZE)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = plane
	ground.material_override = ground_material
	ground.position.y = -0.02
	parent.add_child(ground)

	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CHUNK_SIZE, 0.5, CHUNK_SIZE)
	shape.shape = box
	shape.position.y = -0.25
	body.add_child(shape)
	parent.add_child(body)

func _make_roads(parent: Node3D, cx: int, cz: int) -> void:
	for i in range(5):
		var local := -CHUNK_SIZE * 0.5 + ROAD_STEP * i
		var gx := cx * 4 + i
		var gz := cz * 4 + i
		var wx := 17.0 if posmod(gx, 4) == 0 else 12.5
		var wz := 17.0 if posmod(gz, 4) == 0 else 12.5
		_add_box(parent, Vector3(wx, 0.12, CHUNK_SIZE), Vector3(local, 0.015, 0.0), road_material, "Road_X")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.12, wz), Vector3(0.0, 0.025, local), road_material, "Road_Z")
		_add_box(parent, Vector3(2.0, 0.18, CHUNK_SIZE), Vector3(local - wx * 0.5 - 1.0, 0.12, 0.0), sidewalk_material, "Walk_X")
		_add_box(parent, Vector3(2.0, 0.18, CHUNK_SIZE), Vector3(local + wx * 0.5 + 1.0, 0.12, 0.0), sidewalk_material, "Walk_X")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.18, 2.0), Vector3(0.0, 0.13, local - wz * 0.5 - 1.0), sidewalk_material, "Walk_Z")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.18, 2.0), Vector3(0.0, 0.13, local + wz * 0.5 + 1.0), sidewalk_material, "Walk_Z")
	for road in range(4):
		for dash in range(12):
			var along := -CHUNK_SIZE * 0.5 + 18.0 + dash * 39.0
			var line := -CHUNK_SIZE * 0.5 + ROAD_STEP * (road + 1)
			_add_box(parent, Vector3(0.18, 0.025, 13.0), Vector3(line, 0.105, along), marking_material, "LaneDash")
			_add_box(parent, Vector3(13.0, 0.025, 0.18), Vector3(along, 0.115, line), marking_material, "LaneDash")

func _make_block(parent: Node3D, rng: RandomNumberGenerator, block_x: int, block_z: int, bx: int, bz: int) -> void:
	var district := _district_for(block_x, block_z)
	var center := Vector3(-CHUNK_SIZE * 0.5 + ROAD_STEP * (bx + 0.5), 0.0, -CHUNK_SIZE * 0.5 + ROAD_STEP * (bz + 0.5))

	if district == "Downtown":
		# Four substantial plots leave a clear perimeter for sidewalks and access.
		for z in [-26.0, 26.0]:
			for x in [-26.0, 26.0]:
				var lot := center + Vector3(x, 0.0, z)
				var path := _pick_building(rng, district)
				_spawn_building(parent, path, lot, Vector2(43.0, 43.0), 120.0, _facing_yaw(x, z), rng)
		return

	# Three rows of plots form a compact, continuous urban block. Commercial
	# streets get active frontages; residential blocks stay free of parking decks.
	var parking_slot := -1
	if district == "Commercial" and rng.randf() < 0.08:
		var corner_slots := [0, 2, 6, 8]
		parking_slot = corner_slots[rng.randi_range(0, corner_slots.size() - 1)] # one corner lot, never several garages

	var slot := 0
	for z in [-33.0, 0.0, 33.0]:
		for x in [-33.0, 0.0, 33.0]:
			var lot := center + Vector3(x, 0.0, z)
			var path := BUILDINGS["parking"] if slot == parking_slot else _pick_building(rng, district)
			var yaw := _facing_yaw(x, z)
			# The garage ramp/vehicle opening faces the street-facing side.
			_spawn_building(parent, path, lot, Vector2(27.0, 27.0), 56.0, yaw, rng)
			slot += 1

func _facing_yaw(x: float, z: float) -> float:
	# GLB building fronts are authored toward local -Z. Turn that facade toward
	# the nearest road edge of this block.
	if absf(x) > absf(z):
		return -PI * 0.5 if x > 0.0 else PI * 0.5
	return PI if z > 0.0 else 0.0

func _district_for(block_x: int, block_z: int) -> String:
	# Block indices are chunk-relative; offset them so the four blocks around
	# world origin form the actual downtown core.
	var district_x := float(block_x) - 1.5
	var district_z := float(block_z) - 1.5
	var distance := Vector2(district_x, district_z).length()
	if distance < 2.4:
		return "Downtown"
	var region := _district_noise.get_noise_2d(district_x, district_z)
	var detail := _district_detail_noise.get_noise_2d(district_x, district_z)
	if region < -0.52:
		return "Old Town"
	if region < -0.12:
		return "Residential"
	if region < 0.24:
		return "Commercial"
	if region < 0.58:
		return "Downtown"
	if detail < -0.28:
		return "Shrine"
	if detail > 0.28:
		return "Onsen"
	return "Mixed"

func _pick_building(rng: RandomNumberGenerator, district: String) -> String:
	var pool: Array[String]
	match district:
		"Old Town":
			pool = [BUILDINGS["machiya"], BUILDINGS["kura"], BUILDINGS["house_tile"], BUILDINGS["japanese_house"], BUILDINGS["ramen_shop"], BUILDINGS["izakaya"]]
		"Residential":
			pool = [BUILDINGS["house_modern"], BUILDINGS["house_tile"], BUILDINGS["wooden_apartment"], BUILDINGS["danchi_4"], BUILDINGS["danchi_5"], BUILDINGS["mansion_5f"]]
		"Commercial":
			pool = [BUILDINGS["shop"], BUILDINGS["tenant"], BUILDINGS["kanban_shop"], BUILDINGS["izakaya"], BUILDINGS["office"]]
		"Downtown":
			pool = [BUILDINGS["office"], BUILDINGS["mansion"], BUILDINGS["tower"], BUILDINGS["pencil"], BUILDINGS["tenant"]]
		"Shrine":
			pool = [BUILDINGS["japanese_house"], BUILDINGS["machiya"], BUILDINGS["shrine"], BUILDINGS["pagoda"], BUILDINGS["kura"]]
		"Onsen":
			pool = [BUILDINGS["bathhouse"], BUILDINGS["ryokan"], BUILDINGS["guest_cottage"], BUILDINGS["japanese_house"], BUILDINGS["house_tile"]]
		_:
			pool = [BUILDINGS["house_modern"], BUILDINGS["machiya"], BUILDINGS["shop"], BUILDINGS["wooden_apartment"], BUILDINGS["warehouse"], BUILDINGS["mansion_5f"], BUILDINGS["ramen_shop"]]
	return pool[rng.randi_range(0, pool.size() - 1)]

func _spawn_building(parent: Node3D, path: String, local_pos: Vector3, footprint: Vector2, max_height: float, yaw: float, rng: RandomNumberGenerator) -> void:
	var packed := _load_model(path)
	if packed == null:
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return

	# Measure the authored model before rotation. This keeps the original
	# proportions stable and avoids a rotated AABB distorting the fit calculation.
	parent.add_child(instance)
	var source_bounds := _measure_bounds(instance, parent)
	if source_bounds.size.x <= 0.001 or source_bounds.size.z <= 0.001 or source_bounds.size.y <= 0.001:
		instance.queue_free()
		return

	var file_name := path.get_file().to_lower()
	var target_height := _target_building_height(file_name)
	var width_limit := 22.0
	if file_name.contains("tower") or file_name.contains("mansion_10f") or file_name.contains("office") or file_name.contains("tenant") or file_name.contains("pencil") or file_name.contains("danchi"):
		width_limit = 39.0
	elif file_name.contains("parking"):
		width_limit = 25.0
	elif file_name.contains("warehouse"):
		width_limit = 28.0
	elif file_name.contains("house") or file_name.contains("machiya") or file_name.contains("kura") or file_name.contains("cottage"):
		width_limit = 12.5
	elif file_name.contains("shop") or file_name.contains("izakaya") or file_name.contains("ramen"):
		width_limit = 17.0
	else:
		width_limit = 21.0

	var model_width := maxf(source_bounds.size.x, source_bounds.size.z)
	var desired_scale := target_height / source_bounds.size.y
	var width_scale := minf(footprint.x, width_limit) / model_width
	var depth_scale := minf(footprint.y, width_limit) / model_width
	var final_scale := minf(desired_scale, minf(width_scale, depth_scale))
	# Only use the plot height as a hard safety ceiling; don't squash tall
	# buildings to a generic district-wide height.
	if source_bounds.size.y * final_scale > max_height:
		final_scale = max_height / source_bounds.size.y

	instance.scale = Vector3.ONE * final_scale
	instance.rotation.y = yaw
	var scaled_center := Vector3(
		(source_bounds.position.x + source_bounds.size.x * 0.5) * final_scale,
		source_bounds.position.y * final_scale,
		(source_bounds.position.z + source_bounds.size.z * 0.5) * final_scale
	)
	instance.position = local_pos - Vector3(
		(cos(yaw) * scaled_center.x + sin(yaw) * scaled_center.z),
		scaled_center.y,
		(-sin(yaw) * scaled_center.x + cos(yaw) * scaled_center.z)
	)

	# Recalculate the rotated world-space bounds for collision. This prevents
	# the car from clipping through corners of rotated buildings.
	var final_bounds := _measure_bounds(instance, parent)
	_add_building_collision(parent, Vector3(
		final_bounds.position.x + final_bounds.size.x * 0.5,
		final_bounds.position.y,
		final_bounds.position.z + final_bounds.size.z * 0.5
	), final_bounds.size)
	_apply_building_palette(instance, rng)
	instance.name = "Building_%s" % path.get_file().get_basename()

func _target_building_height(file_name: String) -> float:
	if file_name.contains("tower_mansion_24f"):
		return 82.0
	if file_name.contains("mansion_10f"):
		return 34.0
	if file_name.contains("office_building_8f"):
		return 29.0
	if file_name.contains("tenant_building_7f"):
		return 25.0
	if file_name.contains("pencil_building_6f"):
		return 21.0
	if file_name.contains("mansion_5f") or file_name.contains("danchi_5f"):
		return 17.0
	if file_name.contains("danchi_4f"):
		return 14.0
	if file_name.contains("shop_house_3f"):
		return 11.0
	if file_name.contains("parking_garage"):
		return 11.0
	if file_name.contains("warehouse"):
		return 9.0
	if file_name.contains("wooden_apartment"):
		return 8.5
	if file_name.contains("house") or file_name.contains("machiya") or file_name.contains("kura") or file_name.contains("cottage"):
		return 8.0
	if file_name.contains("pagoda"):
		return 22.0
	if file_name.contains("shrine"):
		return 12.0
	if file_name.contains("bathhouse") or file_name.contains("ryokan"):
		return 10.0
	if file_name.contains("izakaya") or file_name.contains("ramen") or file_name.contains("kanban"):
		return 8.5
	return 12.0

func _apply_building_palette(root: Node3D, rng: RandomNumberGenerator) -> void:
	var palette: Array[Color] = [
		Color("#d8cbb5"), Color("#c4c9c4"), Color("#b8cbd0"),
		Color("#d6c6b8"), Color("#b9c3b1"), Color("#d5d0c4"),
		Color("#b7b9c2"), Color("#cbb6a5")
	]
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var source := mesh_node.get_active_material(surface_index)
			if source is StandardMaterial3D:
				var standard := source as StandardMaterial3D
				if standard.albedo_texture == null and standard.albedo_color.get_luminance() > 0.72:
					var tinted := standard.duplicate() as StandardMaterial3D
					tinted.albedo_color = palette[rng.randi_range(0, palette.size() - 1)]
					tinted.roughness = maxf(tinted.roughness, 0.62)
					mesh_node.set_surface_override_material(surface_index, tinted)

func _measure_bounds(root: Node3D, relative_to: Node3D) -> AABB:
	var found := false
	var result := AABB()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var transform := relative_to.global_transform.affine_inverse() * mesh_node.global_transform
		var item := transform * mesh_node.get_aabb()
		if found:
			result = result.merge(item)
		else:
			result = item
			found = true
	return result

func _add_building_collision(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "BuildingCollision"
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, node_name: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)

func _load_model(path: String) -> PackedScene:
	if _model_cache.has(path):
		return _model_cache[path]
	var packed := load(path) as PackedScene
	_model_cache[path] = packed
	return packed

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
