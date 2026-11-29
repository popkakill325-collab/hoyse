extends Node3D

const CHUNK_SIZE := 480.0
const ROAD_STEP := 120.0
const LOAD_RADIUS := 1
const UNLOAD_RADIUS := 2

# Chunk contents are built over several frames instead of instantiating hundreds
# of imported scenes in one frame.
const MAX_BLOCKS_PER_FRAME := 2
const BUILD_BUDGET_USEC := 3000
const MAX_BUILDINGS_PER_MODEL_PER_CHUNK := 256

const BUILDINGS := {
	"machiya": "res://assets/buildings/machiya_house.glb",
	"kura": "res://assets/buildings/storehouse_kura.glb",
	"house_modern": "res://assets/buildings/tb_house_modern_2f_01.glb",
	"house_modern_b": "res://assets/buildings/tb_house_modern_2f_01_b.glb",
	"house_modern_c": "res://assets/buildings/tb_house_modern_2f_01_c.glb",
	"house_tile": "res://assets/buildings/tb_house_tile_2f_01.glb",
	"house_tile_b": "res://assets/buildings/tb_house_tile_2f_01_b.glb",
	"house_tile_c": "res://assets/buildings/tb_house_tile_2f_01_c.glb",
	"danchi_4": "res://assets/buildings/tb_danchi_4f_01.glb",
	"danchi_5": "res://assets/buildings/tb_danchi_5f_01.glb",
	"danchi_5_b": "res://assets/buildings/tb_danchi_5f_01_b.glb",
	"danchi_5_c": "res://assets/buildings/tb_danchi_5f_01_c.glb",
	"shop": "res://assets/buildings/tb_shop_house_3f_01.glb",
	"shop_b": "res://assets/buildings/tb_shop_house_3f_01_b.glb",
	"shop_c": "res://assets/buildings/tb_shop_house_3f_01_c.glb",
	"tenant": "res://assets/buildings/tb_tenant_building_7f_01.glb",
	"tenant_b": "res://assets/buildings/tb_tenant_building_7f_01_b.glb",
	"tenant_c": "res://assets/buildings/tb_tenant_building_7f_01_c.glb",
	"mansion": "res://assets/buildings/tb_mansion_10f_01.glb",
	"mansion_b": "res://assets/buildings/tb_mansion_10f_01_b.glb",
	"mansion_c": "res://assets/buildings/tb_mansion_10f_01_c.glb",
	"office": "res://assets/buildings/tb_office_building_8f_01.glb",
	"office_b": "res://assets/buildings/tb_office_building_8f_01_b.glb",
	"office_c": "res://assets/buildings/tb_office_building_8f_01_c.glb",
	"tower": "res://assets/buildings/tb_tower_mansion_24f_01.glb",
	"mansion_5f": "res://assets/buildings/tb_mansion_5f_01.glb",
	"mansion_5f_b": "res://assets/buildings/tb_mansion_5f_01_b.glb",
	"mansion_5f_c": "res://assets/buildings/tb_mansion_5f_01_c.glb",
	"pencil": "res://assets/buildings/tb_pencil_building_6f_01.glb",
	"pencil_b": "res://assets/buildings/tb_pencil_building_6f_01_b.glb",
	"pencil_c": "res://assets/buildings/tb_pencil_building_6f_01_c.glb",
	"kanban_shop": "res://assets/buildings/tb_kanban_shop_2f_01.glb",
	"kanban_shop_b": "res://assets/buildings/tb_kanban_shop_2f_01_b.glb",
	"kanban_shop_c": "res://assets/buildings/tb_kanban_shop_2f_01_c.glb",
	"parking": "res://assets/buildings/tb_parking_garage_3f_01.glb",
	"warehouse": "res://assets/buildings/tb_warehouse_workshop_01.glb",
	"wooden_apartment": "res://assets/buildings/tb_wooden_apartment_2f_01.glb",
	"wooden_apartment_b": "res://assets/buildings/tb_wooden_apartment_2f_01_b.glb",
	"wooden_apartment_c": "res://assets/buildings/tb_wooden_apartment_2f_01_c.glb",
	"japanese_house": "res://assets/buildings/japanese_house.glb",
	"ramen_shop": "res://assets/buildings/ramen_shop.glb",
	"izakaya": "res://assets/buildings/izakaya_shop.glb",
	"bathhouse": "res://assets/buildings/bathhouse.glb",
	"ryokan": "res://assets/buildings/ryokan_main.glb",
	"guest_cottage": "res://assets/buildings/guest_cottage.glb",
	"shrine": "res://assets/buildings/shrine_hall.glb",
	"pagoda": "res://assets/buildings/pagoda.glb",
	"tea_house": "res://assets/buildings/tea_house.glb",
	"castle_keep": "res://assets/buildings/castle_keep.glb",
	"watchtower": "res://assets/buildings/watchtower.glb",
	"castle_tower": "res://assets/buildings/castle_tower.glb"
}


# Authored target heights are per-asset, not inferred from broad filename groups.
# Geometry is always scaled uniformly; the parcel fit may reduce the target height
# but never distorts the model's aspect ratio.
const BUILDING_PROFILES := {
	"machiya_house.glb": {"target_height": 8.0},
	"storehouse_kura.glb": {"target_height": 8.0},
	"tb_house_modern_2f_01.glb": {"target_height": 8.0},
	"tb_house_modern_2f_01_b.glb": {"target_height": 8.0},
	"tb_house_modern_2f_01_c.glb": {"target_height": 8.0},
	"tb_house_tile_2f_01.glb": {"target_height": 8.0},
	"tb_house_tile_2f_01_b.glb": {"target_height": 8.0},
	"tb_house_tile_2f_01_c.glb": {"target_height": 8.0},
	"tb_danchi_4f_01.glb": {"target_height": 14.0},
	"tb_danchi_5f_01.glb": {"target_height": 17.0},
	"tb_danchi_5f_01_b.glb": {"target_height": 17.0},
	"tb_danchi_5f_01_c.glb": {"target_height": 17.0},
	"tb_shop_house_3f_01.glb": {"target_height": 11.0},
	"tb_shop_house_3f_01_b.glb": {"target_height": 11.0},
	"tb_shop_house_3f_01_c.glb": {"target_height": 11.0},
	"tb_tenant_building_7f_01.glb": {"target_height": 25.0},
	"tb_tenant_building_7f_01_b.glb": {"target_height": 25.0},
	"tb_tenant_building_7f_01_c.glb": {"target_height": 25.0},
	"tb_mansion_10f_01.glb": {"target_height": 34.0},
	"tb_mansion_10f_01_b.glb": {"target_height": 34.0},
	"tb_mansion_10f_01_c.glb": {"target_height": 34.0},
	"tb_office_building_8f_01.glb": {"target_height": 29.0},
	"tb_office_building_8f_01_b.glb": {"target_height": 29.0},
	"tb_office_building_8f_01_c.glb": {"target_height": 29.0},
	"tb_tower_mansion_24f_01.glb": {"target_height": 82.0},
	"tb_mansion_5f_01.glb": {"target_height": 17.0},
	"tb_mansion_5f_01_b.glb": {"target_height": 17.0},
	"tb_mansion_5f_01_c.glb": {"target_height": 17.0},
	"tb_pencil_building_6f_01.glb": {"target_height": 21.0},
	"tb_pencil_building_6f_01_b.glb": {"target_height": 21.0},
	"tb_pencil_building_6f_01_c.glb": {"target_height": 21.0},
	"tb_kanban_shop_2f_01.glb": {"target_height": 8.5},
	"tb_kanban_shop_2f_01_b.glb": {"target_height": 8.5},
	"tb_kanban_shop_2f_01_c.glb": {"target_height": 8.5},
	"tb_parking_garage_3f_01.glb": {"target_height": 11.0},
	"tb_warehouse_workshop_01.glb": {"target_height": 9.0},
	"tb_wooden_apartment_2f_01.glb": {"target_height": 8.5},
	"tb_wooden_apartment_2f_01_b.glb": {"target_height": 8.5},
	"tb_wooden_apartment_2f_01_c.glb": {"target_height": 8.5},
	"japanese_house.glb": {"target_height": 8.0},
	"ramen_shop.glb": {"target_height": 8.5},
	"izakaya_shop.glb": {"target_height": 8.5},
	"bathhouse.glb": {"target_height": 10.0},
	"ryokan_main.glb": {"target_height": 10.0},
	"guest_cottage.glb": {"target_height": 8.0},
	"shrine_hall.glb": {"target_height": 12.0},
	"pagoda.glb": {"target_height": 22.0},
	"tea_house.glb": {"target_height": 8.5},
	"castle_keep.glb": {"target_height": 15.0},
	"watchtower.glb": {"target_height": 14.0},
	"castle_tower.glb": {"target_height": 12.0}
}

var _player: Node3D
var _chunks: Dictionary = {}
var _chunk_collision_roots: Dictionary = {}
var _chunk_render_batches: Dictionary = {}
var _chunk_jobs: Array[Dictionary] = []
var _model_cache: Dictionary = {}
var _model_geometry_cache: Dictionary = {}
var _pending_model_loads: Array[String] = []
var _failed_model_paths: Array[String] = []
var _models_ready := false
var _model_load_total := 0

var _district_noise := FastNoiseLite.new()
var _district_detail_noise := FastNoiseLite.new()
var district_name := "Residential"
var asset_load_progress := 0.0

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

	_start_model_loading()


func set_player(value: Node3D) -> void:
	_player = value


func _process(_delta: float) -> void:
	if _player == null:
		return

	var player_position := _player.global_position
	var center := Vector2i(
		floori(player_position.x / CHUNK_SIZE),
		floori(player_position.z / CHUNK_SIZE)
	)
	var world_block_x := floori(player_position.x / ROAD_STEP)
	var world_block_z := floori(player_position.z / ROAD_STEP)
	district_name = _district_for(world_block_x, world_block_z)

	# Roads and terrain appear immediately. Heavy GLB buildings wait for their
	# threaded resource loads, then enter the world in a small frame budget.
	_sync_chunks(center)
	if not _models_ready:
		_poll_model_loading()
		return

	_process_chunk_jobs(player_position)


func _start_model_loading() -> void:
	var unique_paths: Array[String] = []
	for path_variant in BUILDINGS.values():
		var model_path: String = str(path_variant)
		if not unique_paths.has(model_path):
			unique_paths.append(model_path)

	_model_load_total = unique_paths.size()
	for model_path in unique_paths:
		var request_error := ResourceLoader.load_threaded_request(
			model_path,
			"PackedScene",
			true
		)
		if request_error == OK or request_error == ERR_BUSY:
			_pending_model_loads.append(model_path)
		else:
			_failed_model_paths.append(model_path)
			_model_cache[model_path] = null
			push_warning("City: couldn't request model %s (error %d)" % [
				model_path,
				request_error
			])

	if _pending_model_loads.is_empty():
		_models_ready = true
		asset_load_progress = 1.0


func _poll_model_loading() -> void:
	var still_loading: Array[String] = []
	var completed := _model_load_total - _pending_model_loads.size()

	for model_path in _pending_model_loads:
		var status := ResourceLoader.load_threaded_get_status(model_path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(model_path)
			var packed := resource as PackedScene
			if packed == null:
				_model_cache[model_path] = null
				_failed_model_paths.append(model_path)
				push_warning("City: imported model is not a PackedScene: %s" % model_path)
			else:
				_model_cache[model_path] = packed
			completed += 1
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_model_cache[model_path] = null
			_failed_model_paths.append(model_path)
			completed += 1
			push_warning("City: threaded model load failed: %s" % model_path)
		else:
			still_loading.append(model_path)

	_pending_model_loads = still_loading
	asset_load_progress = 1.0 if _model_load_total == 0 else float(completed) / float(_model_load_total)
	if _pending_model_loads.is_empty():
		_models_ready = true
		asset_load_progress = 1.0
		print("City assets ready: %d loaded, %d failed" % [
			_model_cache.size() - _failed_model_paths.size(),
			_failed_model_paths.size()
		])


func _sync_chunks(center: Vector2i) -> void:
	for z in range(center.y - LOAD_RADIUS, center.y + LOAD_RADIUS + 1):
		for x in range(center.x - LOAD_RADIUS, center.x + LOAD_RADIUS + 1):
			var key := Vector2i(x, z)
			if not _chunks.has(key):
				_generate_chunk(x, z)

	var unload_keys: Array[Vector2i] = []
	for key_variant in _chunks.keys():
		var key: Vector2i = key_variant
		if abs(key.x - center.x) > UNLOAD_RADIUS or abs(key.y - center.y) > UNLOAD_RADIUS:
			unload_keys.append(key)

	for key in unload_keys:
		var old_chunk: Node3D = _chunks[key]
		old_chunk.queue_free()
		_chunks.erase(key)
		_chunk_collision_roots.erase(key)
		_chunk_render_batches.erase(key)

	if not unload_keys.is_empty():
		var retained_jobs: Array[Dictionary] = []
		for job in _chunk_jobs:
			var job_key: Vector2i = job["chunk_key"]
			if not unload_keys.has(job_key):
				retained_jobs.append(job)
		_chunk_jobs = retained_jobs


func _generate_chunk(cx: int, cz: int) -> void:
	var key := Vector2i(cx, cz)
	if _chunks.has(key):
		return

	var chunk := Node3D.new()
	chunk.name = "Chunk_%d_%d" % [cx, cz]
	chunk.position = Vector3(cx * CHUNK_SIZE, 0.0, cz * CHUNK_SIZE)
	add_child(chunk)
	_chunks[key] = chunk

	# A single static body owns all building and ground collision shapes in
	# this chunk. This avoids creating a separate PhysicsBody3D for every house.
	var collision_root := StaticBody3D.new()
	collision_root.name = "ChunkCollision"
	chunk.add_child(collision_root)
	_chunk_collision_roots[key] = collision_root
	_chunk_render_batches[key] = {}

	_make_ground(chunk, collision_root)
	_make_roads(chunk, cx, cz)

	for bz in range(4):
		for bx in range(4):
			var local_center := Vector3(
				-CHUNK_SIZE * 0.5 + ROAD_STEP * (bx + 0.5),
				0.0,
				-CHUNK_SIZE * 0.5 + ROAD_STEP * (bz + 0.5)
			)
			var world_center := Vector3(
				cx * CHUNK_SIZE + local_center.x,
				0.0,
				cz * CHUNK_SIZE + local_center.z
			)
			_chunk_jobs.append({
				"chunk_key": key,
				"block_x": cx * 4 + bx,
				"block_z": cz * 4 + bz,
				"local_x": bx,
				"local_z": bz,
				"world_position": world_center
			})


func _process_chunk_jobs(player_position: Vector3) -> void:
	if _chunk_jobs.is_empty():
		return

	_chunk_jobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pos_a: Vector3 = a["world_position"]
		var pos_b: Vector3 = b["world_position"]
		return pos_a.distance_squared_to(player_position) < pos_b.distance_squared_to(player_position)
	)

	var started_usec := Time.get_ticks_usec()
	var processed := 0
	while not _chunk_jobs.is_empty() and processed < MAX_BLOCKS_PER_FRAME:
		var job: Dictionary = _chunk_jobs.pop_front()
		var key: Vector2i = job["chunk_key"]
		if not _chunks.has(key):
			continue

		var block_x: int = job["block_x"]
		var block_z: int = job["block_z"]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(block_x, block_z)) ^ 0x4E454F4E

		var chunk: Node3D = _chunks[key]
		var collision_root: StaticBody3D = _chunk_collision_roots[key]
		var render_batches: Dictionary = _chunk_render_batches[key]
		_make_block(
			chunk,
			collision_root,
			render_batches,
			rng,
			block_x,
			block_z,
			int(job["local_x"]),
			int(job["local_z"])
		)
		processed += 1

		# Always finish at least one block, then respect the CPU time budget.
		if processed >= 1 and Time.get_ticks_usec() - started_usec >= BUILD_BUDGET_USEC:
			break


func _make_ground(parent: Node3D, collision_root: StaticBody3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(CHUNK_SIZE, CHUNK_SIZE)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = plane
	ground.material_override = ground_material
	ground.position.y = -0.02
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CHUNK_SIZE, 0.5, CHUNK_SIZE)
	shape.shape = box
	shape.position.y = -0.25
	collision_root.add_child(shape)


func _make_roads(parent: Node3D, cx: int, cz: int) -> void:
	var road_x_transforms: Array[Transform3D] = []
	var road_z_transforms: Array[Transform3D] = []
	var sidewalk_x_transforms: Array[Transform3D] = []
	var sidewalk_z_transforms: Array[Transform3D] = []
	var marking_transforms: Array[Transform3D] = []

	# Each chunk owns the road segment at its left/top boundary and its three
	# internal roads. The far boundary is owned by the neighboring chunk, so
	# adjacent chunks never draw the same asphalt or sidewalks twice.
	for i in range(4):
		var local := -CHUNK_SIZE * 0.5 + ROAD_STEP * i
		var global_x_index := cx * 4 + i
		var global_z_index := cz * 4 + i
		var width_x := 17.0 if posmod(global_x_index, 4) == 0 else 12.5
		var width_z := 17.0 if posmod(global_z_index, 4) == 0 else 12.5

		road_x_transforms.append(_scaled_box_transform(
			Vector3(width_x, 0.12, CHUNK_SIZE),
			Vector3(local, 0.015, 0.0)
		))
		road_z_transforms.append(_scaled_box_transform(
			Vector3(CHUNK_SIZE, 0.12, width_z),
			Vector3(0.0, 0.025, local)
		))

		for side in [-1.0, 1.0]:
			sidewalk_x_transforms.append(_scaled_box_transform(
				Vector3(2.0, 0.18, CHUNK_SIZE),
				Vector3(local + side * (width_x * 0.5 + 1.0), 0.12, 0.0)
			))
			sidewalk_z_transforms.append(_scaled_box_transform(
				Vector3(CHUNK_SIZE, 0.18, 2.0),
				Vector3(0.0, 0.13, local + side * (width_z * 0.5 + 1.0))
			))

	# Road markings are instanced as one mesh per chunk rather than 96 nodes.
	for road in range(4):
		var line := -CHUNK_SIZE * 0.5 + ROAD_STEP * road
		for dash in range(12):
			var along := -CHUNK_SIZE * 0.5 + 18.0 + dash * 39.0
			marking_transforms.append(Transform3D(
				Basis(Vector3.UP, PI * 0.5),
				Vector3(line, 0.105, along)
			))
			marking_transforms.append(Transform3D(
				Basis.IDENTITY,
				Vector3(along, 0.115, line)
			))

	_add_road_multimesh(parent, "Roads_X", road_material, Vector3.ONE, road_x_transforms)
	_add_road_multimesh(parent, "Roads_Z", road_material, Vector3.ONE, road_z_transforms)
	_add_road_multimesh(parent, "Sidewalks_X", sidewalk_material, Vector3.ONE, sidewalk_x_transforms)
	_add_road_multimesh(parent, "Sidewalks_Z", sidewalk_material, Vector3.ONE, sidewalk_z_transforms)
	_add_road_multimesh(parent, "RoadMarkings", marking_material, Vector3(13.0, 0.025, 0.18), marking_transforms)


func _scaled_box_transform(size: Vector3, position: Vector3) -> Transform3D:
	return Transform3D(Basis().scaled(size), position)


func _add_road_multimesh(
	parent: Node3D,
	node_name: String,
	material: Material,
	mesh_size: Vector3,
	transforms: Array[Transform3D]
) -> void:
	if transforms.is_empty():
		return

	var box := BoxMesh.new()
	box.size = mesh_size

	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = box
	multi.instance_count = transforms.size()
	multi.visible_instance_count = transforms.size()
	multi.custom_aabb = AABB(
		Vector3(-CHUNK_SIZE * 0.5 - 24.0, -0.25, -CHUNK_SIZE * 0.5 - 24.0),
		Vector3(CHUNK_SIZE + 48.0, 1.0, CHUNK_SIZE + 48.0)
	)
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])

	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


func _make_block(
	parent: Node3D,
	collision_root: StaticBody3D,
	render_batches: Dictionary,
	rng: RandomNumberGenerator,
	block_x: int,
	block_z: int,
	bx: int,
	bz: int
) -> void:
	var district := _district_for(block_x, block_z)
	var center := Vector3(
		-CHUNK_SIZE * 0.5 + ROAD_STEP * (bx + 0.5),
		0.0,
		-CHUNK_SIZE * 0.5 + ROAD_STEP * (bz + 0.5)
	)

	# Full-size apartment slabs need two-lot parcels. Their imported GLB bounds
	# are ~27–41 m wide, so forcing them into 20 m townhouse slots shrinks their
	# height and breaks the intended real-world scale.
	if district == "Apartments":
		var used_paths: Array[String] = []
		for z in [-30.0, 30.0]:
			for x in [-30.0, 30.0]:
				var lot := center + Vector3(x, 0.0, z)
				var path := _pick_building(rng, district, used_paths)
				_spawn_building(
					parent, collision_root, render_batches, path, lot,
					Vector2(42.0, 42.0), _facing_yaw(x, z), rng
				)
		return

	if district == "Downtown":
		# Four broad plots create a readable skyline without squeezing towers
		# into residential-sized lots.
		var used_paths: Array[String] = []
		for z in [-30.0, 30.0]:
			for x in [-30.0, 30.0]:
				var lot := center + Vector3(x, 0.0, z)
				var path := _pick_building(rng, district, used_paths)
				_spawn_building(
					parent, collision_root, render_batches, path, lot,
					Vector2(43.0, 43.0), _facing_yaw(x, z), rng
				)
		return

	# Compact street-front parcels: residential streets are packed into a
	# 5x5 fabric; commercial/traditional blocks use a 4x4 layout with wider lots.
	var positions: Array[float]
	var footprint := Vector2(24.0, 24.0)
	match district:
		"Residential", "Old Town", "Mixed":
			positions = [-40.0, -20.0, 0.0, 20.0, 40.0]
			footprint = Vector2(20.0, 20.0)
		_:
			positions = [-39.0, -13.0, 13.0, 39.0]
			footprint = Vector2(24.0, 24.0)

	var used_paths: Array[String] = []
	var parking_slot := -1
	if district == "Commercial" and rng.randf() < 0.08:
		var corner_slots := [0, 3, 12, 15]
		parking_slot = corner_slots[rng.randi_range(0, corner_slots.size() - 1)]
		used_paths.append(BUILDINGS["parking"])

	var slot := 0
	for z in positions:
		for x in positions:
			var lot := center + Vector3(x, 0.0, z)
			var path: String = BUILDINGS["parking"] if slot == parking_slot else _pick_building(rng, district, used_paths)
			var yaw := _facing_yaw(x, z)
			_spawn_building(
				parent, collision_root, render_batches, path, lot,
				footprint, yaw, rng
			)
			slot += 1


func _facing_yaw(x: float, z: float) -> float:
	# GLB building fronts are authored toward local -Z. Turn that facade toward
	# the nearest road-facing side of this block.
	if absf(x) > absf(z):
		return -PI * 0.5 if x > 0.0 else PI * 0.5
	return PI if z > 0.0 else 0.0


func _district_for(block_x: int, block_z: int) -> String:
	# The four blocks around the world origin form the downtown core.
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
		return "Apartments" if detail > 0.18 else "Residential"
	if region < 0.24:
		return "Commercial"
	if region < 0.58:
		return "Downtown"
	if detail < -0.28:
		return "Shrine"
	if detail > 0.28:
		return "Onsen"
	return "Mixed"


func _pick_building(
	rng: RandomNumberGenerator,
	district: String,
	used_paths: Array[String]
) -> String:
	var pool: Array[String]
	match district:
		"Old Town":
			pool = [
				BUILDINGS["machiya"], BUILDINGS["kura"], BUILDINGS["house_tile"],
				BUILDINGS["house_tile_b"], BUILDINGS["house_tile_c"],
				BUILDINGS["japanese_house"], BUILDINGS["ramen_shop"],
				BUILDINGS["izakaya"], BUILDINGS["tea_house"],
				BUILDINGS["kanban_shop"], BUILDINGS["kanban_shop_b"],
				BUILDINGS["kanban_shop_c"], BUILDINGS["shop"],
				BUILDINGS["shop_b"], BUILDINGS["shop_c"]
			]
		"Residential":
			pool = [
				BUILDINGS["house_modern"], BUILDINGS["house_modern_b"],
				BUILDINGS["house_modern_c"], BUILDINGS["house_tile"],
				BUILDINGS["house_tile_b"], BUILDINGS["house_tile_c"],
				BUILDINGS["wooden_apartment"], BUILDINGS["wooden_apartment_b"],
				BUILDINGS["wooden_apartment_c"], BUILDINGS["japanese_house"],
				BUILDINGS["guest_cottage"], BUILDINGS["machiya"]
			]
		"Apartments":
			pool = [
				BUILDINGS["danchi_4"], BUILDINGS["danchi_5"],
				BUILDINGS["danchi_5_b"], BUILDINGS["danchi_5_c"],
				BUILDINGS["mansion_5f"], BUILDINGS["mansion_5f_b"],
				BUILDINGS["mansion_5f_c"], BUILDINGS["wooden_apartment"],
				BUILDINGS["wooden_apartment_b"], BUILDINGS["wooden_apartment_c"],
				BUILDINGS["mansion"], BUILDINGS["mansion_b"], BUILDINGS["mansion_c"]
			]
		"Commercial":
			pool = [
				BUILDINGS["shop"], BUILDINGS["shop_b"], BUILDINGS["shop_c"],
				BUILDINGS["tenant"], BUILDINGS["tenant_b"], BUILDINGS["tenant_c"],
				BUILDINGS["kanban_shop"], BUILDINGS["kanban_shop_b"],
				BUILDINGS["kanban_shop_c"], BUILDINGS["izakaya"],
				BUILDINGS["office"], BUILDINGS["office_b"], BUILDINGS["office_c"],
				BUILDINGS["ramen_shop"], BUILDINGS["parking"],
				BUILDINGS["warehouse"]
			]
		"Downtown":
			pool = [
				BUILDINGS["office"], BUILDINGS["office_b"], BUILDINGS["office_c"],
				BUILDINGS["mansion"], BUILDINGS["mansion_b"], BUILDINGS["mansion_c"],
				BUILDINGS["tower"], BUILDINGS["pencil"], BUILDINGS["pencil_b"],
				BUILDINGS["pencil_c"], BUILDINGS["tenant"], BUILDINGS["tenant_b"],
				BUILDINGS["tenant_c"], BUILDINGS["parking"]
			]
		"Shrine":
			pool = [
				BUILDINGS["japanese_house"], BUILDINGS["machiya"],
				BUILDINGS["shrine"], BUILDINGS["pagoda"], BUILDINGS["kura"],
				BUILDINGS["guest_cottage"], BUILDINGS["tea_house"],
				BUILDINGS["castle_keep"], BUILDINGS["watchtower"],
				BUILDINGS["castle_tower"]
			]
		"Onsen":
			pool = [
				BUILDINGS["bathhouse"], BUILDINGS["ryokan"],
				BUILDINGS["guest_cottage"], BUILDINGS["japanese_house"],
				BUILDINGS["house_tile"], BUILDINGS["house_tile_b"],
				BUILDINGS["house_tile_c"], BUILDINGS["izakaya"],
				BUILDINGS["tea_house"], BUILDINGS["machiya"]
			]
		_:
			pool = [
				BUILDINGS["house_modern"], BUILDINGS["house_modern_b"],
				BUILDINGS["house_modern_c"], BUILDINGS["machiya"],
				BUILDINGS["shop"], BUILDINGS["shop_b"], BUILDINGS["shop_c"],
				BUILDINGS["wooden_apartment"], BUILDINGS["wooden_apartment_b"],
				BUILDINGS["wooden_apartment_c"], BUILDINGS["warehouse"],
				BUILDINGS["mansion_5f"], BUILDINGS["mansion_5f_b"],
				BUILDINGS["mansion_5f_c"], BUILDINGS["ramen_shop"],
				BUILDINGS["tenant"], BUILDINGS["tenant_b"], BUILDINGS["tenant_c"],
				BUILDINGS["guest_cottage"], BUILDINGS["izakaya"],
				BUILDINGS["kanban_shop"], BUILDINGS["kanban_shop_b"],
				BUILDINGS["kanban_shop_c"], BUILDINGS["bathhouse"],
				BUILDINGS["office"], BUILDINGS["shrine"], BUILDINGS["tea_house"]
			]

	var candidates: Array[String] = []
	for model_path in pool:
		if not candidates.has(model_path) and not used_paths.has(model_path):
			candidates.append(model_path)

	if candidates.is_empty():
		for model_path in pool:
			if not candidates.has(model_path):
				candidates.append(model_path)

	if candidates.is_empty():
		return BUILDINGS["house_modern"]

	var selected := candidates[rng.randi_range(0, candidates.size() - 1)]
	used_paths.append(selected)
	return selected

func _spawn_building(
	parent: Node3D,
	collision_root: StaticBody3D,
	render_batches: Dictionary,
	path: String,
	local_pos: Vector3,
	footprint: Vector2,
	yaw: float,
	rng: RandomNumberGenerator
) -> void:
	var model_data := _get_model_geometry(path)
	if model_data.is_empty():
		return

	var source_bounds: AABB = model_data["bounds"]
	var source_mesh: ArrayMesh = model_data["mesh"]
	if source_bounds.size.x <= 0.001 or source_bounds.size.y <= 0.001 or source_bounds.size.z <= 0.001:
		return
	if source_mesh.get_surface_count() == 0:
		return

	if not BUILDING_PROFILES.has(path.get_file()):
		push_warning("City: missing scale profile for building asset %s" % path)
		return
	var profile: Dictionary = BUILDING_PROFILES[path.get_file()]
	var target_height := float(profile["target_height"])

	# Calculate the true parcel footprint after facade orientation. The old
	# implementation used max(X, Z) for both axes, which mis-sized rectangular
	# assets and forced unrelated models through filename-based width limits.
	var rotated_footprint := Vector2(source_bounds.size.x, source_bounds.size.z)
	if absf(sin(yaw)) > 0.5:
		rotated_footprint = Vector2(source_bounds.size.z, source_bounds.size.x)

	var desired_scale := target_height / source_bounds.size.y
	var fit_scale := minf(
		footprint.x / maxf(rotated_footprint.x, 0.001),
		footprint.y / maxf(rotated_footprint.y, 0.001)
	)
	var final_scale := minf(desired_scale, fit_scale * 0.94)
	if final_scale <= 0.001:
		return

	# Keep the GLB's proportions intact and place its measured ground-plane
	# center on the parcel center, regardless of the model's imported pivot.
	var source_center_offset := Vector3(
		source_bounds.position.x + source_bounds.size.x * 0.5,
		source_bounds.position.y,
		source_bounds.position.z + source_bounds.size.z * 0.5
	) * final_scale
	var rotated_center_offset := Basis(Vector3.UP, yaw) * source_center_offset
	var root_position := local_pos - rotated_center_offset
	var root_basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * final_scale)
	var building_transform := Transform3D(root_basis, root_position)

	var batch_data: Dictionary
	var multi: MultiMesh
	if render_batches.has(path):
		batch_data = render_batches[path]
		multi = batch_data["multimesh"] as MultiMesh
	else:
		multi = _create_building_batch(parent, render_batches, path, source_mesh, rng)
		if multi == null:
			return
		batch_data = render_batches[path]

	var instance_index: int = batch_data["count"]
	if instance_index >= MAX_BUILDINGS_PER_MODEL_PER_CHUNK:
		push_warning("City: building batch capacity reached for %s" % path)
		return

	multi.set_instance_transform(instance_index, building_transform)
	instance_index += 1
	multi.visible_instance_count = instance_index
	batch_data["count"] = instance_index
	render_batches[path] = batch_data

	var collision_size := source_bounds.size * final_scale
	_add_building_collision(
		collision_root,
		local_pos + Vector3(0.0, collision_size.y * 0.5, 0.0),
		collision_size,
		yaw
	)

func _get_model_geometry(path: String) -> Dictionary:
	if _model_geometry_cache.has(path):
		return _model_geometry_cache[path]

	var packed := _load_model(path)
	if packed == null:
		_model_geometry_cache[path] = {}
		return {}

	var probe := packed.instantiate() as Node3D
	if probe == null:
		_model_geometry_cache[path] = {}
		return {}

	add_child(probe)
	var bounds := _measure_bounds(probe, probe)
	var combined_mesh := ArrayMesh.new()
	var root_inverse := probe.global_transform.affine_inverse()

	for node in probe.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue

		var relative_transform := root_inverse * mesh_node.global_transform
		for surface_index in range(mesh_node.mesh.get_surface_count()):
			var primitive_type: int = mesh_node.mesh.surface_get_primitive_type(surface_index)
			var active_material: Material = mesh_node.get_active_material(surface_index)
			var surface_tool := SurfaceTool.new()
			surface_tool.begin(primitive_type)
			surface_tool.set_material(active_material)
			surface_tool.append_from(mesh_node.mesh, surface_index, relative_transform)
			surface_tool.commit(combined_mesh)

	remove_child(probe)
	probe.free()

	if bounds.size.length_squared() <= 0.000001 or combined_mesh.get_surface_count() == 0:
		push_warning("City: couldn't build merged geometry for %s" % path)
		_model_geometry_cache[path] = {}
		return {}

	var result := {
		"bounds": bounds,
		"mesh": combined_mesh
	}
	_model_geometry_cache[path] = result
	return result


func _create_building_batch(
	parent: Node3D,
	render_batches: Dictionary,
	path: String,
	source_mesh: ArrayMesh,
	rng: RandomNumberGenerator
) -> MultiMesh:
	var batch_mesh := _make_chunk_material_variant(source_mesh, rng)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = batch_mesh
	multi.instance_count = MAX_BUILDINGS_PER_MODEL_PER_CHUNK
	multi.visible_instance_count = 0
	multi.custom_aabb = AABB(
		Vector3(-CHUNK_SIZE * 0.5 - 60.0, -5.0, -CHUNK_SIZE * 0.5 - 60.0),
		Vector3(CHUNK_SIZE + 120.0, 170.0, CHUNK_SIZE + 120.0)
	)

	var instance := MultiMeshInstance3D.new()
	instance.name = "Buildings_%s" % path.get_file().get_basename()
	instance.multimesh = multi
	instance.visibility_range_end = 1100.0
	instance.visibility_range_end_margin = 180.0
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(instance)

	render_batches[path] = {
		"multimesh": multi,
		"count": 0
	}
	return multi


func _make_chunk_material_variant(source_mesh: ArrayMesh, rng: RandomNumberGenerator) -> ArrayMesh:
	var palette: Array[Color] = [
		Color("#d8cbb5"), Color("#c4c9c4"), Color("#b8cbd0"),
		Color("#d6c6b8"), Color("#b9c3b1"), Color("#d5d0c4"),
		Color("#b7b9c2"), Color("#cbb6a5")
	]
	var variant := source_mesh.duplicate() as ArrayMesh
	if variant == null:
		return source_mesh

	for surface_index in range(variant.get_surface_count()):
		var source := variant.surface_get_material(surface_index)
		if source is StandardMaterial3D:
			var standard := source as StandardMaterial3D
			if standard.albedo_texture == null and standard.albedo_color.get_luminance() > 0.72:
				var tinted := standard.duplicate() as StandardMaterial3D
				tinted.albedo_color = palette[rng.randi_range(0, palette.size() - 1)]
				tinted.roughness = maxf(tinted.roughness, 0.62)
				variant.surface_set_material(surface_index, tinted)

	return variant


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
		# Dithered distance fade keeps the far skyline readable while reducing
		# geometry submitted from the outer edge of the streamed city.
		mesh_node.visibility_range_end = 1100.0
		mesh_node.visibility_range_end_margin = 180.0
		mesh_node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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
		var relative_transform := relative_to.global_transform.affine_inverse() * mesh_node.global_transform
		var item := relative_transform * mesh_node.get_aabb()
		if found:
			result = result.merge(item)
		else:
			result = item
			found = true
	return result


func _add_building_collision(
	collision_root: StaticBody3D,
	position: Vector3,
	size: Vector3,
	yaw: float
) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = position
	collision.rotation.y = yaw
	collision_root.add_child(collision)


func _load_model(path: String) -> PackedScene:
	if not _model_cache.has(path):
		return null
	return _model_cache[path] as PackedScene


func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
