extends Node3D
## Test scene: the 3x3 chunk neighbourhood around the origin, free camera, statistics and a
## debug overlay (F1): building footprints (white), facade direction (green arrow = where the
## generator believes the FRONT is), cell borders (blue).
##   Move: WASD / Q E (up/down) / mouse wheel not needed, hold Shift to go faster.
## If a green arrow does not point from the building's back to its real entrance, set
## facade_quarters for that model in tools/city_sim/gen_catalog.py and regenerate the catalog.

const CityStreamer = preload("res://scripts/city_streamer.gd")
const RoadGraph = preload("res://scripts/road_graph.gd")

var city: Node3D
var anchor := Node3D.new()
var cam := Camera3D.new()
var label := Label.new()
var overlay := MeshInstance3D.new()
var _overlay_built := false


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9fb4c0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d0d4")
	env.ambient_light_energy = 0.8
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.shadow_enabled = false
	add_child(sun)

	add_child(anchor)  # stays at the origin: the streamer loads chunks (-1..1)^2
	city = CityStreamer.new()
	city.name = "CityStreamer"
	add_child(city)
	city.set_player(anchor)

	cam.far = 4000.0
	cam.position = Vector3(0.0, 520.0, 420.0)
	cam.rotation_degrees = Vector3(-52.0, 0.0, 0.0)
	add_child(cam)
	cam.current = true

	var layer := CanvasLayer.new()
	label.position = Vector2(12, 10)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)
	add_child(layer)
	add_child(overlay)
	overlay.visible = false


func _process(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir -= cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_S): dir += cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_A): dir -= cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_D): dir += cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_E): dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q): dir -= Vector3.UP
	var speed := 400.0 if Input.is_key_pressed(KEY_SHIFT) else 120.0
	cam.position += dir * speed * delta

	var jobs_left: int = city._chunk_jobs.size()
	if jobs_left == 0 and city._models_ready and not _overlay_built:
		_build_overlay()
	label.text = "chunks: %d | pending cells: %d | assets: %d%%\nFPS %d | draw calls %d | objects %d | triangles %.1fM\nF1: overlay (footprints / facade arrows / cells)" % [
		city._chunks.size(), jobs_left, int(city.asset_load_progress * 100.0),
		Engine.get_frames_per_second(),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6
	]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1:
		overlay.visible = not overlay.visible


func _build_overlay() -> void:
	_overlay_built = true
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var y := 0.6
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			for kx in range(RoadGraph.first_line(cx), RoadGraph.first_line(cx) + 4):
				for kz in range(RoadGraph.first_line(cz), RoadGraph.first_line(cz) + 4):
					var cell := RoadGraph.cell_rect(kx, kz)
					_rect_lines(mesh, cell, y, Color(0.3, 0.5, 1.0))
					for plan in city._planner.plan_cell(kx, kz, city._district_for(kx + 2, kz + 2)):
						var r: Rect2 = plan["rect"]
						_rect_lines(mesh, r, y, Color.WHITE)
						var c := r.get_center()
						var yaw := float(plan["yaw"])
						var front := Vector3(-sin(yaw), 0.0, -cos(yaw))
						var a := Vector3(c.x, y, c.y)
						mesh.surface_set_color(Color(0.2, 1.0, 0.3))
						mesh.surface_add_vertex(a)
						mesh.surface_set_color(Color(0.2, 1.0, 0.3))
						mesh.surface_add_vertex(a + front * minf(r.size.x, r.size.y) * 0.6)
	mesh.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	overlay.mesh = mesh
	overlay.material_override = mat


func _rect_lines(mesh: ImmediateMesh, r: Rect2, y: float, color: Color) -> void:
	var p := [
		Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y),
		Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)
	]
	for i in range(4):
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(p[i])
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(p[(i + 1) % 4])
