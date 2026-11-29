extends SceneTree

const SCAN_ROOTS := ["res://assets/buildings", "res://assets/props"]
const SUSPICIOUS_TOKENS := [
	"fan", "vent", "hvac", "aircon", "air_condition", "turbine",
	"exhaust", "duct", "roof", "unit", "cooler"
]

var _asset_results: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run_audit")

func _run_audit() -> void:
	for root_path in SCAN_ROOTS:
		var files: Array[String] = []
		_collect_model_files(root_path, files)
		files.sort()
		for path in files:
			_audit_model(path)

	var report := {
		"generated_by": "Neon City Godot asset audit",
		"asset_count": _asset_results.size(),
		"assets": _asset_results
	}
	var output_path := "user://asset_audit.json"
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		push_error("Asset audit: cannot write report to %s" % output_path)
	else:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()

	print("NEON CITY ASSET AUDIT: %d models scanned" % _asset_results.size())
	print("Report: %s" % ProjectSettings.globalize_path(output_path))
	for item in _asset_results:
		var dims: Dictionary = item.get("dimensions", {})
		print("%s | %.2f x %.2f x %.2f | meshes: %d | flagged: %d" % [
			item.get("path", ""),
			float(dims.get("x", 0.0)),
			float(dims.get("y", 0.0)),
			float(dims.get("z", 0.0)),
			int(item.get("mesh_count", 0)),
			(item.get("flagged_nodes", []) as Array).size()
		])
	quit(0)

func _collect_model_files(directory: String, output: Array[String]) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		push_warning("Asset audit: directory not found: %s" % directory)
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry != "." and entry != "..":
			var path := directory.path_join(entry)
			if dir.current_is_dir():
				_collect_model_files(path, output)
			elif entry.get_extension().to_lower() in ["glb", "gltf"]:
				output.append(path)
		entry = dir.get_next()
	dir.list_dir_end()

func _audit_model(path: String) -> void:
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		_asset_results.append({"path": path, "error": "Could not load as PackedScene"})
		return

	var instance := packed.instantiate()
	if instance == null:
		_asset_results.append({"path": path, "error": "PackedScene instantiate failed"})
		return

	var mesh_records: Array[Dictionary] = []
	var flagged_nodes: Array[Dictionary] = []
	var scan := _walk_nodes(instance, Transform3D.IDENTITY, "", mesh_records, flagged_nodes)
	var bounds: AABB = scan.get("bounds", AABB())
	var has_bounds: bool = scan.get("has_bounds", false)
	var dimensions := bounds.size if has_bounds else Vector3.ZERO
	var origin := bounds.position if has_bounds else Vector3.ZERO

	_asset_results.append({
		"path": path,
		"root_name": instance.name,
		"dimensions": {
			"x": snappedf(dimensions.x, 0.001),
			"y": snappedf(dimensions.y, 0.001),
			"z": snappedf(dimensions.z, 0.001)
		},
		"bounds_origin": {
			"x": snappedf(origin.x, 0.001),
			"y": snappedf(origin.y, 0.001),
			"z": snappedf(origin.z, 0.001)
		},
		"mesh_count": mesh_records.size(),
		"flagged_nodes": flagged_nodes,
		"meshes": mesh_records
	})
	instance.free()

func _walk_nodes(
	node: Node,
	parent_transform: Transform3D,
	parent_path: String,
	mesh_records: Array[Dictionary],
	flagged_nodes: Array[Dictionary]
) -> Dictionary:
	var node_transform := parent_transform
	if node is Node3D:
		node_transform = parent_transform * (node as Node3D).transform
	var node_path: String = str(node.name) if parent_path.is_empty() else parent_path.path_join(str(node.name))

	var aggregate := AABB()
	var has_bounds := false

	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			var model_bounds: AABB = node_transform * mesh_node.get_aabb()
			mesh_records.append({
				"node": node_path,
				"mesh_resource": mesh_node.mesh.resource_name,
				"mesh_type": mesh_node.mesh.get_class(),
				"surfaces": mesh_node.mesh.get_surface_count(),
				"dimensions": _vector_to_dict(model_bounds.size),
				"material_names": _get_material_names(mesh_node)
			})
			aggregate = model_bounds
			has_bounds = true

			var lowered: String = node_path.to_lower()
			var matched: Array[String] = []
			for token in SUSPICIOUS_TOKENS:
				if lowered.contains(token):
					matched.append(token)
			if not matched.is_empty():
				flagged_nodes.append({
					"node": node_path,
					"matched_tokens": matched,
					"dimensions": _vector_to_dict(model_bounds.size)
				})

	for child in node.get_children():
		var child_scan := _walk_nodes(child, node_transform, node_path, mesh_records, flagged_nodes)
		if child_scan.get("has_bounds", false):
			var child_bounds: AABB = child_scan["bounds"]
			if has_bounds:
				aggregate = aggregate.merge(child_bounds)
			else:
				aggregate = child_bounds
				has_bounds = true

	return {"bounds": aggregate, "has_bounds": has_bounds}

func _vector_to_dict(value: Vector3) -> Dictionary:
	return {
		"x": snappedf(value.x, 0.001),
		"y": snappedf(value.y, 0.001),
		"z": snappedf(value.z, 0.001)
	}

func _get_material_names(mesh_node: MeshInstance3D) -> Array[String]:
	var names: Array[String] = []
	if mesh_node.mesh == null:
		return names
	for surface_index in range(mesh_node.mesh.get_surface_count()):
		var material := mesh_node.get_active_material(surface_index)
		names.append(material.resource_name if material != null else "")
	return names
