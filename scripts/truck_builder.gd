extends Node3D
## Truck builder: the truck spins on a turntable while JJ picks color, body,
## wheels and stickers with picture buttons. A grown-up can type a name.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const PLAY_SCENE := "res://scenes/free_play.tscn"

var cfg: TruckConfig
var player_index := 0

const BG_COLOR := Color("#ffd6ee")

var _turntable: Node3D
var _visual: TruckVisual
var _cam: Camera3D
var _stage_view: SubViewport
const MIN_TRUCK_H := 380.0 # stacked layout: keep at least this much (unscaled) room for the truck

var _layout: BoxContainer # truck preview + picker panel; flips to vertical on tall screens
var _ui_layer: CanvasLayer
var _ui_root: Control
var _panel: PanelContainer
var _rows := {} # field name -> Array[IconButton]


func _ready() -> void:
	cfg = GameState.truck_configs[player_index]
	_build_ui()
	_build_stage()
	_refresh()


## The turntable lives in its own SubViewport, shown as an ordinary UI box,
## so the layout containers decide how much room it gets on any screen.
func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffffff")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_stage_view.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	_stage_view.add_child(sun)

	_cam = Camera3D.new()
	_cam.position = Vector3(0, 3.6, 8.5)
	_cam.fov = 50
	_stage_view.add_child(_cam)
	_cam.look_at(Vector3(0, 0.6, 0))

	var stage := Node3D.new()
	_stage_view.add_child(stage)
	_turntable = Node3D.new()
	stage.add_child(_turntable)
	Art.add(stage, Art.cylinder(3.4, 0.4), Color("#ff8fc8"), Vector3(0, -1.5, 0))
	Art.add(stage, Art.torus(3.3, 3.6), Color.WHITE, Vector3(0, -1.3, 0))

	_visual = TruckVisual.new()
	_visual.position = Vector3(0, 0.0, 0)
	_turntable.add_child(_visual)

	_stage_view.size_changed.connect(_fit_camera)
	_fit_camera()


## Keep the whole turntable in view whether the preview box is wide or tall.
func _fit_camera() -> void:
	var s := _stage_view.size
	_cam.keep_aspect = Camera3D.KEEP_WIDTH if s.x < s.y else Camera3D.KEEP_HEIGHT


func _process(delta: float) -> void:
	_turntable.rotation.y += delta * 0.7


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui_layer = layer
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_ui_root = root

	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	root.add_child(margin)

	_layout = BoxContainer.new()
	_layout.add_theme_constant_override("separation", 20)
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_layout)

	var view_box := SubViewportContainer.new()
	view_box.stretch = true
	view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view_box.custom_minimum_size = Vector2(200, 200)
	view_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_child(view_box)
	_stage_view = SubViewport.new()
	_stage_view.own_world_3d = true
	view_box.add_child(_stage_view)

	var panel := PanelContainer.new()
	_panel = panel
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.55)
	sb.set_corner_radius_all(30)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_layout.add_child(panel)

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

	# Home sits on top of the truck preview, in the corner.
	var home := IconButton.make("home", 100)
	home.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	Hud.place(home, Vector2(0, 0), Rect2(20, 20, 100, 100))
	root.add_child(home)

	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout.call_deferred()

	(_rows["color"][0] as Control).grab_focus.call_deferred()


## Wide screens: truck left, panel right, normal size. Tall screens: truck on
## top, panel below, and the whole UI scaled up so the buttons stay finger-sized
## (the canvas is always 1280 wide, which makes them tiny on an upright phone).
func _apply_layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var tall := vp.x < vp.y
	var f := 1.0
	if tall:
		var p := _panel.get_combined_minimum_size()
		var margins := 40.0
		# Fill the width with the panel, but leave the truck at least MIN_TRUCK_H.
		f = minf(vp.x / (p.x + margins), vp.y / (p.y + margins + 20.0 + MIN_TRUCK_H))
		f = maxf(f, 1.0)
	_layout.vertical = tall
	_ui_layer.scale = Vector2(f, f)
	_ui_root.position = Vector2.ZERO
	_ui_root.size = vp / f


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
