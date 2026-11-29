extends CanvasLayer

var _player
var _city
var _speed_label: Label
var _district_label: Label
var _fps_label: Label

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(26.0, 24.0)
	top_panel.custom_minimum_size = Vector2(300.0, 104.0)
	top_panel.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(top_panel)

	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 5)
	top_panel.add_child(top_box)

	var title := Label.new()
	title.text = "NEON CITY"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color("#f4f1e7"))
	top_box.add_child(title)

	_district_label = Label.new()
	_district_label.text = "LOADING DISTRICT"
	_district_label.add_theme_font_size_override("font_size", 13)
	_district_label.add_theme_color_override("font_color", Color("#9fc6c9"))
	top_box.add_child(_district_label)

	_fps_label = Label.new()
	_fps_label.add_theme_font_size_override("font_size", 12)
	_fps_label.add_theme_color_override("font_color", Color("#aab5b7"))
	top_box.add_child(_fps_label)

	var speed_panel := PanelContainer.new()
	speed_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_panel.offset_left = -228.0
	speed_panel.offset_top = -126.0
	speed_panel.offset_right = -28.0
	speed_panel.offset_bottom = -26.0
	speed_panel.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(speed_panel)

	_speed_label = Label.new()
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speed_label.add_theme_font_size_override("font_size", 34)
	_speed_label.add_theme_color_override("font_color", Color("#f5f0df"))
	speed_panel.add_child(_speed_label)

	var controls := Label.new()
	controls.text = "WASD / ARROWS  DRIVE     SPACE  HANDBRAKE     L  LIGHTS"
	controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 28.0
	controls.offset_top = -34.0
	controls.offset_right = 680.0
	controls.offset_bottom = -12.0
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color("#d3dcda"))
	root.add_child(controls)

func bind_game(player, city) -> void:
	_player = player
	_city = city

func _process(_delta: float) -> void:
	if _player != null:
		var kmh := int(round(absf(_player.speed) * 3.6))
		_speed_label.text = "%03d  KM/H" % kmh
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if _city != null:
		if _city.asset_load_progress < 0.999:
			_district_label.text = "CITY ASSETS  /  %d%%" % int(_city.asset_load_progress * 100.0)
		else:
			_district_label.text = "JAPAN  /  %s" % _city.district_name

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.075, 0.085, 0.82)
	style.border_color = Color(0.45, 0.68, 0.7, 0.42)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style
