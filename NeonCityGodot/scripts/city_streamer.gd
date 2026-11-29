extends Node3D

const CHUNK_SIZE := 480.0
const ROAD_STEP := 240.0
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
const PROPS := {
	"vending": "res://assets/props/vending_machine.glb",
	"pole": "res://assets/props/utility_pole.glb",
	"sakura": "res://assets/props/sakura_tree.glb",
	"lamp": "res://assets/props/street_lamp.glb",
	"trash": "res://assets/props/trash_bin_stack.glb",
	"bicycle": "res://assets/props/bicycle.glb",
	"bus_stop": "res://assets/props/bus_stop.glb",
	"drink_red": "res://assets/props/drink_machine_red.glb",
	"lantern_string": "res://assets/props/lantern_string.glb",
	"torii": "res://assets/props/torii_gate.glb",
	"koi_pond": "res://assets/props/koi_pond.glb",
	"bamboo": "res://assets/props/bamboo_cluster.glb",
	"bamboo_fence": "res://assets/props/bamboo_fence.glb",
	"zen_garden": "res://assets/props/zen_garden.glb",
	"neon_sign": "res://assets/props/neon_sign.glb",
	"red_lantern": "res://assets/props/red_lantern.glb",
	"paper_lantern": "res://assets/props/paper_lantern_long.glb",
	"shop_sign": "res://assets/props/shop_sign.glb",
	"barrel": "res://assets/props/sake_barrel.glb",
	"cat": "res://assets/props/cat_statue.glb",
	"yokocho_gate": "res://assets/props/yokocho_gate.glb",
	"cherry": "res://assets/props/cherry_tree.glb",
	"maple": "res://assets/props/maple_tree.glb",
	"pine": "res://assets/props/pine_tree_japanese.glb",
	"stone_lantern": "res://assets/props/stone_lantern.glb",
	"bench": "res://assets/props/wooden_bench.glb",
	"hot_rocks": "res://assets/props/hot_spring_rocks.glb",
	"foot_bath": "res://assets/props/foot_bath.glb",
	"onsen_bamboo": "res://assets/props/onsen_bamboo.glb",
	"umbrella": "res://assets/props/paper_umbrella.glb",
	"fountain": "res://assets/props/purification_fountain.glb",
	"komainu": "res://assets/props/komainu.glb",
	"wood_bridge": "res://assets/props/wooden_bridge.glb"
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
var water_material: StandardMaterial3D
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
	water_material = _mat(Color("#4b9eae"), 0.18, 0.2)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var water_color := water_material.albedo_color
	water_color.a = 0.82
	water_material.albedo_color = water_color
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
	_make_water(chunk, cx, cz)

	for bz in range(2):
		for bx in range(2):
			_make_block(chunk, rng, cx * 2 + bx, cz * 2 + bz, bx, bz)

	_make_street_props(chunk, rng, cx, cz)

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
	for i in range(3):
		var local := -CHUNK_SIZE * 0.5 + ROAD_STEP * i
		var global_x := cx * 2 + i
		var global_z := cz * 2 + i
		var width_x := 19.0 if posmod(global_x, 4) == 0 else 13.0
		var width_z := 19.0 if posmod(global_z, 4) == 0 else 13.0
		_add_box(parent, Vector3(width_x, 0.12, CHUNK_SIZE), Vector3(local, 0.015, 0.0), road_material, "Road_X")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.12, width_z), Vector3(0.0, 0.025, local), road_material, "Road_Z")
		_add_box(parent, Vector3(2.0, 0.18, CHUNK_SIZE), Vector3(local - width_x * 0.5 - 1.0, 0.12, 0.0), sidewalk_material, "Walk_X")
		_add_box(parent, Vector3(2.0, 0.18, CHUNK_SIZE), Vector3(local + width_x * 0.5 + 1.0, 0.12, 0.0), sidewalk_material, "Walk_X")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.18, 2.0), Vector3(0.0, 0.13, local - width_z * 0.5 - 1.0), sidewalk_material, "Walk_Z")
		_add_box(parent, Vector3(CHUNK_SIZE, 0.18, 2.0), Vector3(0.0, 0.13, local + width_z * 0.5 + 1.0), sidewalk_material, "Walk_Z")

	for road in range(2):
		for dash in range(12):
			var z := -CHUNK_SIZE * 0.5 + 18.0 + dash * 39.0
			_add_box(parent, Vector3(0.18, 0.025, 13.0), Vector3(-CHUNK_SIZE * 0.5 + ROAD_STEP * (road + 1), 0.105, z), marking_material, "LaneDash")
			var x := -CHUNK_SIZE * 0.5 + 18.0 + dash * 39.0
			_add_box(parent, Vector3(13.0, 0.025, 0.18), Vector3(x, 0.115, -CHUNK_SIZE * 0.5 + ROAD_STEP * (road + 1)), marking_material, "LaneDash")

func _make_block(parent: Node3D, rng: RandomNumberGenerator, block_x: int, block_z: int, bx: int, bz: int) -> void:
	var district := _district_for(block_x, block_z)
	var local_center := Vector3(-CHUNK_SIZE * 0.5 + ROAD_STEP * (bx + 0.5), 0.0, -CHUNK_SIZE * 0.5 + ROAD_STEP * (bz + 0.5))
	# Six lots per block: three narrow frontages across two rows.
	var slots: Array[Vector3] = []
	for z in [-54.0, 54.0]:
		for x in [-64.0, 0.0, 64.0]:
			slots.append(Vector3(x, 0.0, z))
	for i in range(slots.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, i)
		var swap_value := slots[i]
		slots[i] = slots[swap_index]
		slots[swap_index] = swap_value

	for i in range(slots.size()):
		var offset := slots[i] + Vector3(rng.randf_range(-5.0, 5.0), 0.0, rng.randf_range(-5.0, 5.0))
		var footprint := Vector2(rng.randf_range(43.0, 54.0), rng.randf_range(40.0, 49.0))
		var path := _pick_building(rng, district)
		var height_limit := 66.0 if district == "Downtown" else 48.0
		_spawn_building(parent, path, local_center + offset, footprint, height_limit, rng)

	_make_block_props(parent, rng, district, local_center)

func _make_block_props(parent: Node3D, rng: RandomNumberGenerator, district: String, center: Vector3) -> void:
	var pool: Array[String] = []
	match district:
		"Old Town":
			pool = [PROPS["bamboo"], PROPS["bamboo_fence"], PROPS["paper_lantern"], PROPS["lantern_string"], PROPS["stone_lantern"], PROPS["bench"], PROPS["barrel"], PROPS["cat"], PROPS["cherry"]]
		"Residential":
			pool = [PROPS["bicycle"], PROPS["bamboo"], PROPS["cherry"], PROPS["maple"], PROPS["bench"], PROPS["drink_red"], PROPS["bus_stop"]]
		"Commercial":
			pool = [PROPS["neon_sign"], PROPS["red_lantern"], PROPS["paper_lantern"], PROPS["lantern_string"], PROPS["shop_sign"], PROPS["barrel"], PROPS["bicycle"], PROPS["drink_red"], PROPS["yokocho_gate"]]
		"Downtown":
			pool = [PROPS["bicycle"], PROPS["drink_red"], PROPS["neon_sign"], PROPS["shop_sign"], PROPS["bench"], PROPS["pine"]]
		"Shrine":
			pool = [PROPS["torii"], PROPS["koi_pond"], PROPS["bamboo"], PROPS["bamboo_fence"], PROPS["zen_garden"], PROPS["stone_lantern"], PROPS["fountain"], PROPS["komainu"], PROPS["cherry"], PROPS["wood_bridge"]]
		"Onsen":
			pool = [PROPS["hot_rocks"], PROPS["foot_bath"], PROPS["onsen_bamboo"], PROPS["maple"], PROPS["paper_lantern"], PROPS["stone_lantern"], PROPS["bench"], PROPS["umbrella"]]
		_:
			pool = [PROPS["bicycle"], PROPS["cherry"], PROPS["maple"], PROPS["drink_red"], PROPS["neon_sign"], PROPS["bench"], PROPS["bamboo"], PROPS["barrel"]]

	var prop_count := rng.randi_range(5, 8) if district == "Commercial" or district == "Old Town" else rng.randi_range(3, 6)
	for i in range(prop_count):
		var path: String = pool[rng.randi_range(0, pool.size() - 1)]
		var position: Vector3
		if rng.randf() < 0.5:
			position = center + Vector3(rng.randf_range(-88.0, 88.0), 0.0, rng.randf_range(-13.0, 13.0))
		else:
			position = center + Vector3(rng.randf_range(-13.0, 13.0), 0.0, rng.randf_range(-88.0, 88.0))
		var scale_value := rng.randf_range(0.82, 1.18)
		if path == PROPS["cherry"] or path == PROPS["maple"] or path == PROPS["pine"] or path == PROPS["bamboo"] or path == PROPS["onsen_bamboo"]:
			scale_value = rng.randf_range(0.9, 1.35)
		_spawn_prop(parent, path, position, scale_value)

func _district_for(block_x: int, block_z: int) -> String:
	var distance := Vector2(float(block_x), float(block_z)).length()
	if distance < 2.4:
		return "Downtown"
	var region := _district_noise.get_noise_2d(float(block_x), float(block_z))
	var detail := _district_detail_noise.get_noise_2d(float(block_x), float(block_z))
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
			pool = [BUILDINGS["shop"], BUILDINGS["tenant"], BUILDINGS["kanban_shop"], BUILDINGS["izakaya"], BUILDINGS["office"], BUILDINGS["parking"]]
		"Downtown":
			pool = [BUILDINGS["office"], BUILDINGS["mansion"], BUILDINGS["tower"], BUILDINGS["pencil"], BUILDINGS["tenant"], BUILDINGS["parking"]]
		"Shrine":
			pool = [BUILDINGS["japanese_house"], BUILDINGS["machiya"], BUILDINGS["shrine"], BUILDINGS["pagoda"], BUILDINGS["kura"]]
		"Onsen":
			pool = [BUILDINGS["bathhouse"], BUILDINGS["ryokan"], BUILDINGS["guest_cottage"], BUILDINGS["japanese_house"], BUILDINGS["house_tile"]]
		_:
			pool = [BUILDINGS["house_modern"], BUILDINGS["machiya"], BUILDINGS["shop"], BUILDINGS["wooden_apartment"], BUILDINGS["warehouse"], BUILDINGS["mansion_5f"], BUILDINGS["ramen_shop"]]
	return pool[rng.randi_range(0, pool.size() - 1)]

func _spawn_building(parent: Node3D, path: String, local_pos: Vector3, footprint: Vector2, max_height: float, rng: RandomNumberGenerator) -> void:
	var packed := _load_model(path)
	if packed == null:
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return
	instance.rotation.y = float(rng.randi_range(0, 3)) * PI * 0.5
	parent.add_child(instance)
	var bounds := _measure_bounds(instance, parent)
	if bounds.size.x <= 0.001 or bounds.size.z <= 0.001 or bounds.size.y <= 0.001:
		instance.queue_free()
		return
	var horizontal := maxf(bounds.size.x, bounds.size.z)
	var scale := minf(minf(footprint.x, footprint.y) / horizontal, max_height / bounds.size.y)
	instance.scale = Vector3.ONE * scale
	var center_x := bounds.position.x + bounds.size.x * 0.5
	var center_z := bounds.position.z + bounds.size.z * 0.5
	instance.position = local_pos + Vector3(-center_x * scale, -bounds.position.y * scale, -center_z * scale)
	var height := bounds.size.y * scale
	_add_building_collision(parent, local_pos, Vector3(footprint.x * 0.84, height, footprint.y * 0.84))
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

func _spawn_prop(parent: Node3D, path: String, local_pos: Vector3, scale_value: float) -> void:
	var packed := _load_model(path)
	if packed == null:
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return
	instance.scale = Vector3.ONE * scale_value
	instance.rotation.y = fposmod(absf(local_pos.x * 0.173 + local_pos.z * 0.119), TAU)
	instance.position = local_pos
	parent.add_child(instance)

func _make_street_props(parent: Node3D, rng: RandomNumberGenerator, cx: int, cz: int) -> void:
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var road_offset := side * 9.5
		var along := rng.randf_range(-190.0, 190.0)
		var lamp_pos := Vector3(road_offset, 0.0, along) if i < 2 else Vector3(along, 0.0, road_offset)
		_spawn_prop(parent, PROPS["lamp"], lamp_pos, 1.15)
	for i in range(5):
		var x := rng.randf_range(-205.0, 205.0)
		var z := rng.randf_range(-205.0, 205.0)
		_spawn_prop(parent, PROPS["pole"], Vector3(x, 0.0, z), 1.0)
	for i in range(3):
		var trash_pos := Vector3(rng.randf_range(-185.0, 185.0), 0.0, rng.randf_range(-185.0, 185.0))
		_spawn_prop(parent, PROPS["trash"], trash_pos, 1.0)
	if rng.randf() < 0.65:
		var stop_pos := Vector3(-9.5 if rng.randf() < 0.5 else 9.5, 0.0, rng.randf_range(-175.0, 175.0))
		_spawn_prop(parent, PROPS["bus_stop"], stop_pos, 1.0)

func _make_water(parent: Node3D, _cx: int, cz: int) -> void:
	if posmod(cz, 6) != 2:
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(CHUNK_SIZE, 28.0)
	var water := MeshInstance3D.new()
	water.name = "Canal"
	water.mesh = plane
	water.material_override = water_material
	water.position = Vector3(0.0, -0.04, 0.0)
	parent.add_child(water)
	_add_box(parent, Vector3(CHUNK_SIZE, 0.55, 1.2), Vector3(0.0, 0.12, -14.8), sidewalk_material, "CanalBank")
	_add_box(parent, Vector3(CHUNK_SIZE, 0.55, 1.2), Vector3(0.0, 0.12, 14.8), sidewalk_material, "CanalBank")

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
