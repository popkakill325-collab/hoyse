extends SceneTree

const VALIDATION_FRAMES := 240
const REQUIRED_CHUNKS := 9
const REQUIRED_BUILDING_COUNT := 1600

func _initialize() -> void:
	call_deferred("_run_validation")


func _run_validation() -> void:
	var main_resource := ResourceLoader.load("res://scenes/main.tscn")
	var main_scene := main_resource as PackedScene
	if main_scene == null:
		push_error("CI validation: could not load res://scenes/main.tscn")
		quit(1)
		return

	var game_instance := main_scene.instantiate()
	if game_instance == null:
		push_error("CI validation: main scene instantiate returned null")
		quit(1)
		return

	root.add_child(game_instance)

	for frame_index in range(VALIDATION_FRAMES):
		await process_frame
		if not is_instance_valid(game_instance):
			push_error("CI validation: main scene was freed during startup")
			quit(1)
			return

	var city := game_instance.get_node_or_null("CityStreamer")
	if city == null:
		push_error("CI validation: CityStreamer was not created")
		game_instance.queue_free()
		quit(1)
		return

	var load_progress := float(city.get("asset_load_progress"))
	if load_progress < 0.999:
		push_error("CI validation: city GLB loading incomplete (%.1f%%)" % (load_progress * 100.0))
		game_instance.queue_free()
		quit(1)
		return

	var chunk_count := city.get_child_count()
	if chunk_count < REQUIRED_CHUNKS:
		push_error("CI validation: expected %d streamed chunks, got %d" % [
			REQUIRED_CHUNKS,
			chunk_count
		])
		game_instance.queue_free()
		quit(1)
		return

	var batches := city.find_children("Buildings_*", "MultiMeshInstance3D", true, false)
	var building_instance_count := 0
	for batch_node in batches:
		var batch := batch_node as MultiMeshInstance3D
		if batch.multimesh != null:
			building_instance_count += batch.multimesh.visible_instance_count

	if batches.is_empty() or building_instance_count == 0:
		push_error("CI validation: no GPU-instanced buildings were generated")
		game_instance.queue_free()
		quit(1)
		return

	if building_instance_count < REQUIRED_BUILDING_COUNT:
		push_error("CI validation: expected at least %d buildings in the loaded test area, got %d" % [
			REQUIRED_BUILDING_COUNT,
			building_instance_count
		])
		game_instance.queue_free()
		quit(1)
		return

	print("CI VALIDATION PASSED: %d chunks, %d buildings in %d GPU batches, all city assets loaded" % [
		chunk_count,
		building_instance_count,
		batches.size()
	])
	game_instance.queue_free()
	await process_frame
	await process_frame
	quit(0)
