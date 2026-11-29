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
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#91b6c4")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b7c9d0")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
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
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
