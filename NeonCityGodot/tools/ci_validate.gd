extends SceneTree

const VALIDATION_FRAMES := 240
const REQUIRED_CHUNKS := 9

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

	var buildings := city.find_children("Building_*", "Node3D", true, false)
	if buildings.is_empty():
		push_error("CI validation: no building scenes were generated")
		game_instance.queue_free()
		quit(1)
		return

	print("CI VALIDATION PASSED: %d chunks, %d buildings, all city assets loaded" % [
		chunk_count,
		buildings.size()
	])
	game_instance.queue_free()
	await process_frame
	quit(0)
