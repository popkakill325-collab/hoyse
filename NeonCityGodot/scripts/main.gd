extends Node3D

const CityStreamer = preload("res://scripts/city_streamer.gd")
const PlayerCar = preload("res://scripts/player_car.gd")
const GameHUD = preload("res://scripts/hud.gd")

var city
var player
var hud

func _ready() -> void:
	_setup_environment()
	city = CityStreamer.new()
	city.name = "CityStreamer"
	add_child(city)

	player = PlayerCar.new()
	player.name = "PlayerCar"
	player.position = Vector3(0.0, 0.0, 0.0)
	add_child(player)
	city.set_player(player)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.bind_game(player, city)

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#587b96")
	sky_material.sky_horizon_color = Color("#e5d1b3")
	sky_material.ground_bottom_color = Color("#454f52")
	sky_material.ground_horizon_color = Color("#aab5ac")
	sky_material.sun_angle_max = 12.0
	sky_material.sun_curve = 0.12
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Forward+ screen-space effects add contact depth and restrained reflections
	# without replacing authored materials or using expensive real-time GI.
	# High-cost screen-space effects disabled for FPS; fog and lighting keep depth.
	environment.ssao_enabled = false
	environment.ssao_radius = 1.35
	environment.ssao_intensity = 1.2
	environment.ssao_power = 1.2
	environment.ssao_detail = 0.25
	environment.ssao_sharpness = 0.9
	environment.ssr_enabled = false
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.15
	environment.ssr_fade_out = 2.0
	environment.fog_enabled = true
	environment.fog_light_color = Color("#a9c2c8")
	environment.fog_density = 0.0014
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "AfternoonSun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("#fff0d6")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	add_child(sun)
