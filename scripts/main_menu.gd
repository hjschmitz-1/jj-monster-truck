extends Control
## Title screen: two huge picture buttons. Wrench = build a truck, Play = drive.

const BUILDER_SCENE := "res://scenes/truck_builder.tscn"
const PLAY_SCENE := "res://scenes/free_play.tscn"


func _ready() -> void:
	# Already in the tree here, so plain set_anchors_preset() would keep our
	# 0x0 size and pile every child into the top-left corner.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#ffb3d9"), Color("#b38cff")])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Floating candy decorations.
	var deco := MenuDeco.new()
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deco)

	var title := Label.new()
	title.text = "JJ's Candy Monster Trucks"
	var ls := LabelSettings.new()
	ls.font_size = 76
	ls.font_color = Color("#fff35c")
	ls.outline_size = 22
	ls.outline_color = Color("#5a2a82")
	ls.shadow_size = 6
	ls.shadow_color = Color(0, 0, 0, 0.3)
	ls.shadow_offset = Vector2(4, 6)
	title.label_settings = ls
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Hud.place(title, Vector2(0.5, 0.0), Rect2(-640, 50, 1280, 110))
	add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 80)
	Hud.place(row, Vector2(0.5, 0.5), Rect2(-300, -90, 600, 260))
	add_child(row)

	var build := IconButton.make("wrench", 240)
	build.pressed.connect(func(): get_tree().change_scene_to_file(BUILDER_SCENE))
	row.add_child(build)
	var play := IconButton.make("play", 240)
	play.pressed.connect(func(): get_tree().change_scene_to_file(PLAY_SCENE))
	row.add_child(play)
	play.grab_focus.call_deferred()


class MenuDeco extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 18:
			var base := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			var p := base + Vector2(0, sin(_t * 1.5 + i) * 12.0)
			var r := rng.randf_range(14, 30)
			var col := Art.rainbow(i)
			col.a = 0.55
			if i % 3 == 0:
				draw_circle(p, r, col)
				draw_arc(p, r * 0.6, 0, PI, 12, Color(1, 1, 1, 0.6), 4.0)
			elif i % 3 == 1:
				draw_line(p, p + Vector2(0, r * 2.2), Color(1, 1, 1, 0.6), 5.0)
				draw_circle(p, r, col)
			else:
				var pts := Art.star_points(r, r * 0.45)
				for k in pts.size():
					pts[k] = p + Vector2(pts[k].x, -pts[k].y).rotated(_t * 0.5 + i)
				draw_colored_polygon(pts, col)
