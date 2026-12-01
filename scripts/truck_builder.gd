extends Node3D
## Truck builder: the truck spins on a turntable while JJ picks color, body,
## wheels and stickers with picture buttons. A grown-up can type a name.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const PLAY_SCENE := "res://scenes/free_play.tscn"

var cfg: TruckConfig
var player_index := 0

var _turntable: Node3D
var _visual: TruckVisual
var _rows := {} # field name -> Array[IconButton]


func _ready() -> void:
	cfg = GameState.truck_configs[player_index]
	_build_stage()
	_build_ui()
	_refresh()


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#ffd6ee")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffffff")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(3.2, 3.6, 8.5)
	cam.fov = 50
	add_child(cam)
	cam.look_at(Vector3(3.2, 0.6, 0))

	_turntable = Node3D.new()
	add_child(_turntable)
	Art.add(self, Art.cylinder(3.4, 0.4), Color("#ff8fc8"), Vector3(0, -1.5, 0))
	Art.add(self, Art.torus(3.3, 3.6), Color.WHITE, Vector3(0, -1.3, 0))

	_visual = TruckVisual.new()
	_visual.position = Vector3(0, 0.0, 0)
	_turntable.add_child(_visual)


func _process(delta: float) -> void:
	_turntable.rotation.y += delta * 0.7


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var home := IconButton.make("home", 100)
	home.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	Hud.place(home, Vector2(0, 0), Rect2(20, 20, 100, 100))
	root.add_child(home)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.55)
	sb.set_corner_radius_all(30)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	Hud.place(panel, Vector2(1, 0.5), Rect2(-640, -340, 620, 680))
	root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)

	# Colors: two rows of four swatches.
	var colors: Array[IconButton] = []
	for half in 2:
		var row := _row(col)
		for i in 4:
			var ci := half * 4 + i
			var b := IconButton.make("color", 82, TruckConfig.COLORS[ci])
			b.pressed.connect(_pick.bind("color", ci))
			row.add_child(b)
			colors.append(b)
	_rows["color"] = colors

	_rows["body"] = _option_row(col, "body", ["shark", "unicorn"], [TruckConfig.Body.SHARK, TruckConfig.Body.UNICORN])
	_rows["wheels"] = _option_row(col, "wheels", ["wheel_giant", "wheel_spiky", "wheel_glow"],
		[TruckConfig.Wheels.GIANT, TruckConfig.Wheels.SPIKY, TruckConfig.Wheels.GLOWING])
	_rows["sticker"] = _option_row(col, "sticker", ["none", "flames", "stars", "hearts"],
		[TruckConfig.Sticker.NONE, TruckConfig.Sticker.FLAMES, TruckConfig.Sticker.STARS, TruckConfig.Sticker.HEARTS])

	# Name (for a grown-up to type) and the big GO button.
	var bottom := _row(col)
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Truck name"
	name_edit.text = cfg.truck_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(300, 70)
	name_edit.add_theme_font_size_override("font_size", 32)
	name_edit.text_changed.connect(func(t: String):
		cfg.truck_name = t
		_refresh())
	bottom.add_child(name_edit)
	var go := IconButton.make("play", 110)
	go.pressed.connect(func(): get_tree().change_scene_to_file(PLAY_SCENE))
	bottom.add_child(go)

	(_rows["color"][0] as Control).grab_focus.call_deferred()


func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	return row


func _option_row(parent: Container, field: String, icons: Array, values: Array) -> Array[IconButton]:
	var row := _row(parent)
	var out: Array[IconButton] = []
	for i in icons.size():
		var b := IconButton.make(icons[i], 100)
		b.pressed.connect(_pick.bind(field, values[i]))
		row.add_child(b)
		out.append(b)
	return out


func _pick(field: String, value: int) -> void:
	if field == "color":
		cfg.color = TruckConfig.COLORS[value]
	else:
		cfg.set(field, value)
	Sfx.play("boing", randf_range(0.9, 1.2))
	_refresh()
	# A happy little hop on the turntable.
	var tw := create_tween()
	tw.tween_property(_visual, "position:y", 0.6, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	_visual.build(cfg)
	var color_buttons: Array = _rows["color"]
	for i in color_buttons.size():
		color_buttons[i].selected = TruckConfig.COLORS[i] == cfg.color
	_mark("body", cfg.body)
	_mark("wheels", cfg.wheels)
	_mark("sticker", cfg.sticker)


func _mark(field: String, value: int) -> void:
	var buttons: Array = _rows[field]
	for i in buttons.size():
		buttons[i].selected = i == value
