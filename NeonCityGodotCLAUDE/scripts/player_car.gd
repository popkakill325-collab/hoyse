extends CharacterBody3D

const MAX_SPEED := 62.0
const REVERSE_SPEED := 13.0
const ACCELERATION := 38.0
const BRAKE_FORCE := 48.0
const COAST_DRAG := 2.6
const STEER_RATE := 4.2
const TURN_RATE := 1.75

var speed := 0.0
var steering := 0.0
var headlights_on := false
var camera: Camera3D
var camera_pivot: Node3D
var body_material: StandardMaterial3D

func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.4
	_build_collision()
	_build_car_visual()
	_build_camera()

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake := Input.get_action_strength("brake")
	var steer_input := Input.get_axis("steer_right", "steer_left")

	if throttle > 0.0:
		speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
	elif brake > 0.0:
		if speed > 1.0:
			speed = move_toward(speed, 0.0, BRAKE_FORCE * delta)
		else:
			speed = move_toward(speed, -REVERSE_SPEED, ACCELERATION * 0.55 * delta)
	else:
		speed = move_toward(speed, 0.0, COAST_DRAG * delta)

	if Input.is_action_pressed("handbrake"):
		speed = move_toward(speed, 0.0, BRAKE_FORCE * 1.35 * delta)

	steering = move_toward(steering, steer_input, STEER_RATE * delta)
	var speed_factor := clampf(absf(speed) / 8.0, 0.0, 1.0)
	rotation.y += steering * TURN_RATE * speed_factor * delta * (1.0 if speed >= 0.0 else -1.0)

	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.5

	move_and_slide()
	# Floor contact is normal for a grounded car; only damp speed on actual wall impacts.
	for collision_index in range(get_slide_collision_count()):
		var collision := get_slide_collision(collision_index)
		var normal := collision.get_normal()
		if normal.y < 0.65 and velocity.dot(normal) < -0.1:
			speed *= 0.78
			break

func _process(delta: float) -> void:
	if camera == null:
		return
	var desired := global_position + global_transform.basis * Vector3(0.0, 5.2, 11.5)
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-delta * 5.0))
	camera.look_at(global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_lights"):
		headlights_on = not headlights_on
		for light in find_children("*", "SpotLight3D", true, false):
			light.visible = headlights_on

func _build_collision() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.85, 1.25, 4.25)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.625
	add_child(collision)

func _material(color: Color, metallic := 0.0, roughness := 0.55) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, mesh_name: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance

func _build_car_visual() -> void:
	body_material = _material(Color("#d85a62"), 0.48, 0.28)
	var glass := _material(Color("#182d3b"), 0.32, 0.18)
	var trim := _material(Color("#20252b"), 0.12, 0.48)
	var chrome := _material(Color("#b8c5c8"), 0.78, 0.22)
	var headlamp := _material(Color("#fff0c4"), 0.15, 0.18)
	var tail_lamp := _material(Color("#ff354d"), 0.1, 0.2)

	_box(self, Vector3(1.92, 0.58, 4.35), Vector3(0.0, 0.67, 0.0), body_material, "MainBody")
	_box(self, Vector3(1.82, 0.28, 1.12), Vector3(0.0, 0.98, -1.48), body_material, "Hood")
	_box(self, Vector3(1.72, 0.18, 0.42), Vector3(0.0, 0.47, 2.13), trim, "RearBumper")
	_box(self, Vector3(1.72, 0.18, 0.42), Vector3(0.0, 0.47, -2.13), trim, "FrontBumper")
	_box(self, Vector3(1.54, 0.78, 1.92), Vector3(0.0, 1.25, 0.12), glass, "CabinGlass")
	_box(self, Vector3(1.56, 0.12, 1.82), Vector3(0.0, 1.68, 0.12), body_material, "Roof")
	_box(self, Vector3(1.72, 0.08, 0.62), Vector3(0.0, 0.98, 1.15), body_material, "RearDeck")
	_box(self, Vector3(0.56, 0.16, 0.08), Vector3(-0.57, 0.76, -2.2), headlamp, "LeftHeadlight")
	_box(self, Vector3(0.56, 0.16, 0.08), Vector3(0.57, 0.76, -2.2), headlamp, "RightHeadlight")
	_box(self, Vector3(0.5, 0.18, 0.08), Vector3(-0.58, 0.76, 2.2), tail_lamp, "LeftTailLight")
	_box(self, Vector3(0.5, 0.18, 0.08), Vector3(0.58, 0.76, 2.2), tail_lamp, "RightTailLight")
	_box(self, Vector3(1.2, 0.07, 0.04), Vector3(0.0, 0.92, -2.26), chrome, "FrontGrille")

	var wheel_material := _material(Color("#151a1e"), 0.04, 0.82)
	var rim_material := _material(Color("#aeb9bd"), 0.82, 0.24)
	for x in [-0.98, 0.98]:
		for z in [-1.42, 1.42]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.39
			cylinder.bottom_radius = 0.39
			cylinder.height = 0.24
			cylinder.radial_segments = 20
			wheel.mesh = cylinder
			wheel.material_override = wheel_material
			wheel.position = Vector3(x, 0.39, z)
			wheel.rotation_degrees.z = 90.0
			add_child(wheel)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.22
			rim_mesh.bottom_radius = 0.22
			rim_mesh.height = 0.255
			rim_mesh.radial_segments = 12
			rim.mesh = rim_mesh
			rim.material_override = rim_material
			rim.position = Vector3(x * 1.015, 0.39, z)
			rim.rotation_degrees.z = 90.0
			add_child(rim)

	for x in [-0.58, 0.58]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(x, 0.76, -2.22)
		lamp.spot_range = 42.0
		lamp.spot_angle = 28.0
		lamp.light_energy = 1.7
		lamp.visible = headlights_on
		add_child(lamp)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, 2.0, 0.0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "ChaseCamera"
	camera.fov = 72.0
	camera.position = Vector3(0.0, 5.2, 11.5)
	camera.current = true
	camera_pivot.add_child(camera)
	camera.global_position = global_position + Vector3(0.0, 5.2, 11.5)
	camera.look_at(global_position + Vector3(0.0, 1.1, 0.0), Vector3.UP)
