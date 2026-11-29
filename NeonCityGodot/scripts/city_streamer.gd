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

	# Downtown plots are larger: high-rises need room to keep their real height
	# instead of being crushed to fit the same tiny footprint as a detached house.
	if district == "Downtown":
		for z in [-27.0, 27.0]:
			for x in [-27.0, 27.0]:
				var lot := center + Vector3(x + rng.randf_range(-2.0, 2.0), 0.0, z + rng.randf_range(-2.0, 2.0))
				var path := _pick_building(rng, district)
				_spawn_building(parent, path, lot, Vector2(46.0, 46.0), 110.0, _facing_yaw(x, z), rng)
		return

	# Low-rise districts use smaller residential plots; detached houses must
	# not be scaled to the same width as apartment blocks.
	for z in [-34.0, 0.0, 34.0]:
		for x in [-34.0, 0.0, 34.0]:
			var lot := center + Vector3(x + rng.randf_range(-1.5, 1.5), 0.0, z + rng.randf_range(-1.5, 1.5))
			var path := _pick_building(rng, district)
			# Parking garages are deliberately scarce and only appear in commercial
			# blocks, where their entrance can face the surrounding street.
			if district == "Commercial" and rng.randf() < 0.045:
				path = BUILDINGS["parking"]
			_spawn_building(parent, path, lot, Vector2(29.0, 29.0), 52.0, _facing_yaw(x, z), rng)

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
	instance.rotation.y = yaw
	parent.add_child(instance)
	var bounds := _measure_bounds(instance, parent)
	if bounds.size.x <= 0.001 or bounds.size.z <= 0.001 or bounds.size.y <= 0.001:
		instance.queue_free()
		return

	var model_width := maxf(bounds.size.x, bounds.size.z)
	var file_name := path.get_file().to_lower()
	var is_house := file_name.contains("house") or file_name.contains("machiya") or file_name.contains("kura") or file_name.contains("cottage")
	var is_highrise := file_name.contains("tower") or file_name.contains("mansion") or file_name.contains("office") or file_name.contains("tenant") or file_name.contains("pencil") or file_name.contains("danchi")
	var is_parking := file_name.contains("parking")

	# Match scale targets to the architectural class. Detached houses stay
	# compact; tall buildings get a much wider plot so their height is preserved.
	var target_width := 20.0
	var max_scale := 1.45
	if is_house:
		target_width = 15.5
		max_scale = 1.25
	elif is_highrise:
		target_width = 42.0
		max_scale = 1.8
	elif is_parking:
		target_width = 30.0
		max_scale = 1.45
	else:
		target_width = 22.0
		max_scale = 1.35

	var allowed_width := minf(footprint.x, target_width)
	var fit_scale := allowed_width / model_width
	# Height is an upper safety limit only; it must never shrink a skyscraper
	# merely because its authored model is tall.
	var scale := minf(fit_scale, max_scale)
	if bounds.size.y * scale > max_height:
		scale = minf(scale, max_height / bounds.size.y)
	instance.scale = Vector3.ONE * scale

	var center_x := bounds.position.x + bounds.size.x * 0.5
	var center_z := bounds.position.z + bounds.size.z * 0.5
	instance.position = local_pos + Vector3(-center_x * scale, -bounds.position.y * scale, -center_z * scale)
	_add_building_collision(parent, local_pos, bounds.size * scale)
	_apply_building_palette(instance, rng)
	instance.name = "Building_%s" % path.get_file().get_basename()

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
