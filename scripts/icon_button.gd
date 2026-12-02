class_name IconButton
extends Button
## A big rounded button that shows a picture instead of words.
## Works with mouse, touch, keyboard and gamepad (it can take focus).

@export var kind := "play"
@export var swatch := Color.WHITE
@export var selected := false:
	set(v):
		selected = v
		_update_styles()
		queue_redraw()

var _t := 0.0


static func make(k: String, size_px := 110.0, c := Color.WHITE) -> IconButton:
	var b := IconButton.new()
	b.kind = k
	b.swatch = c
	b.custom_minimum_size = Vector2(size_px, size_px)
	return b


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	_update_styles()
	pressed.connect(func(): Sfx.play("click"))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _process(delta: float) -> void:
	if has_focus():
		_t += delta
		pivot_offset = size / 2.0
		scale = Vector2.ONE * (1.0 + 0.04 * sin(_t * 6.0))
	elif scale != Vector2.ONE:
		scale = Vector2.ONE


func _style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(custom_minimum_size.x * 0.22))
	s.set_border_width_all(border_w)
	s.border_color = border
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_offset = Vector2(0, 4)
	return s


func _update_styles() -> void:
	var border := Color("#3ccf4e") if selected else Color("#ffffff")
	var bw := 10 if selected else 4
	add_theme_stylebox_override("normal", _style(Color("#fff7fb"), border, bw))
	add_theme_stylebox_override("hover", _style(Color("#ffffff"), border.lerp(Color("#ffd23f"), 0.5), bw))
	add_theme_stylebox_override("pressed", _style(Color("#ffe6f3"), border, bw))
	add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), Color("#ffd23f"), 10))


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size / 2.0
	var r := s * 0.32
	match kind:
		"color":
			draw_circle(c, r * 1.15, swatch)
			draw_arc(c, r * 1.15, 0, TAU, 48, swatch.darkened(0.3), 4.0, true)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r), c + Vector2(r, 0), c + Vector2(-r * 0.7, r)]), Color("#3ccf4e"))
		"back":
			draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.7, -r), c + Vector2(-r, 0), c + Vector2(r * 0.7, r)]), Color("#ff8c1a"))
		"pause":
			for x in [-r * 0.55, r * 0.15]:
				draw_rect(Rect2(c + Vector2(x, -r * 0.85), Vector2(r * 0.4, r * 1.7)), Color("#9b5cff"))
		"home":
			var col := Color("#3f8cff")
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.1, -r * 0.05), c + Vector2(0, -r * 1.05), c + Vector2(r * 1.1, -r * 0.05)]), Color("#ff3b3b"))
			draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.1), Vector2(r * 1.5, r * 1.0)), col)
			draw_rect(Rect2(c + Vector2(-r * 0.2, r * 0.3), Vector2(r * 0.4, r * 0.6)), Color("#ffd23f"))
		"wrench":
			var dir := Vector2(1, -1).normalized()
			var a := c - dir * r * 0.8
			var b := c + dir * r * 0.6
			draw_line(a, b, Color("#8a94a6"), s * 0.13, true)
			draw_circle(b, r * 0.42, Color("#8a94a6"))
			draw_circle(b + dir * r * 0.2, r * 0.2, Color("#fff7fb"))
			draw_circle(a, r * 0.2, Color("#8a94a6"))
			# A little truck wheel next to the wrench.
			_wheel(c + Vector2(-r * 0.55, -r * 0.5), r * 0.45, Color("#ff4f9a"))
		"shark":
			var col := Color("#5b8fd6")
			_ellipse(c + Vector2(0, r * 0.15), Vector2(r * 1.15, r * 0.55), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.3), c + Vector2(r * 0.1, -r * 1.1), c + Vector2(r * 0.4, -r * 0.3)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.95, r * 0.1), c + Vector2(r * 1.35, -r * 0.4), c + Vector2(r * 1.3, r * 0.6)]), col)
			_ellipse(c + Vector2(0, r * 0.4), Vector2(r * 0.9, r * 0.25), Color.WHITE)
			draw_circle(c + Vector2(-r * 0.65, 0), r * 0.13, Color.BLACK)
			for i in 4:
				var x := -r * 1.0 + i * r * 0.16
				draw_colored_polygon(PackedVector2Array([c + Vector2(x, r * 0.3), c + Vector2(x + r * 0.16, r * 0.3), c + Vector2(x + r * 0.08, r * 0.5)]), Color.WHITE)
		"unicorn":
			var col := Color("#ff9ed2")
			for i in 5:
				draw_circle(c + Vector2(r * 0.35 + i * r * 0.1, -r * 0.55 + i * r * 0.28), r * 0.28, Art.rainbow(i))
			draw_circle(c + Vector2(-r * 0.1, r * 0.1), r * 0.75, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.45, -r * 0.45), c + Vector2(-r * 0.75, -r * 1.25), c + Vector2(-r * 0.1, -r * 0.6)]), Color("#ffcc33"))
			draw_circle(c + Vector2(-r * 0.4, 0), r * 0.13, Color.BLACK)
		"wheel_giant":
			_wheel(c, r * 1.1, Color("#ff4f9a"))
			for i in 10:
				var a := TAU * i / 10.0
				draw_circle(c + Vector2(cos(a), sin(a)) * r * 1.1, r * 0.16, Color("#3a3a3a"))
		"wheel_spiky":
			for i in 10:
				var a := TAU * i / 10.0
				var d := Vector2(cos(a), sin(a))
				var p := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([c + d * r * 0.85 + p * r * 0.18, c + d * r * 1.35, c + d * r * 0.85 - p * r * 0.18]), Color("#b8bec8"))
			_wheel(c, r * 0.95, Color("#9b5cff"))
		"wheel_glow":
			draw_circle(c, r * 1.25, Color(0.3, 1.0, 0.95, 0.35))
			_wheel(c, r * 1.05, Color("#22c7c7"))
			draw_arc(c, r * 0.72, 0, TAU, 48, Color("#4dfff3"), r * 0.18, true)
		"none":
			draw_arc(c, r, 0, TAU, 48, Color("#ff3b3b"), s * 0.07, true)
			draw_line(c + Vector2(-r, r).rotated(0) * 0.7, c + Vector2(r, -r) * 0.7, Color("#ff3b3b"), s * 0.07, true)
		"flames":
			var big := _scaled(Art.flame_points(1.0, 0.7), c, r * 1.9)
			draw_colored_polygon(big, Color("#ff7a1a"))
			var small := _scaled(Art.flame_points(0.6, 0.38), c + Vector2(-r * 0.1, 0), r * 1.9)
			draw_colored_polygon(small, Color("#ffe14d"))
		"stars":
			draw_colored_polygon(_scaled(Art.star_points(1.0, 0.45), c, r * 1.1), Color("#ffd23f"))
		"tricks":
			# A big star with a question mark: "how do I do tricks?"
			draw_colored_polygon(_scaled(Art.star_points(1.0, 0.5), c, r * 1.3), Color("#ffd23f"))
			var font := get_theme_default_font()
			var fs := int(r * 1.15)
			draw_string(font, c + Vector2(-r, fs * 0.4), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color("#5a2a82"))
		"hearts":
			draw_colored_polygon(_scaled(Art.heart_points(2.0), c, r * 1.1), Color("#ff3b6b"))


func _wheel(c: Vector2, r: float, hub: Color) -> void:
	draw_circle(c, r, Color("#262626"))
	draw_circle(c, r * 0.45, hub)
	draw_circle(c, r * 0.15, Color.WHITE)


func _ellipse(c: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, col)


## Converts 3D-style outline points (y up) to screen points (y down).
func _scaled(pts: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(-p.x, -p.y) * k)
	return out
