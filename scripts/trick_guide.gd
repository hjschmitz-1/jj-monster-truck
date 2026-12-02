class_name TrickGuide
extends Control
## Picture guide to the tricks, made for players who can't read yet.
## Three cards (big air, spin, wheelie) each loop a little cartoon of the truck
## doing the trick, and light up the buttons at the moment to press them. The
## button pictures match how you're playing: touch buttons on phones and
## tablets, a gamepad if one is plugged in, otherwise the keyboard.

## True once the guide has been shown this visit (it opens by itself once).
static var seen := false

const CARD := Vector2(360, 400)
const GAP := 30.0
## Seconds for one loop of each cartoon.
const LOOP := 3.6
## Ground line, measured down from the top of a card.
const GROUND := 215.0
## Normal button picture radius in the recipe row.
const GLYPH_R := 38.0
const RECIPE_Y := 325.0

## Each card: [kind, accent colour, the word the game pops up for it]
const CARDS := [
	["air", Color("#3f8cff"), "BIG AIR!"],
	["spin", Color("#9b5cff"), "SPIN!"],
	["wheelie", Color("#ff8c1a"), "WHEELIE!"],
]

const CARD_BG := Color("#fff7fb")
const PURPLE := Color("#5a2a82")

var truck_color := Color("#ff4f9a")
var close_button: IconButton
var _t := 0.0
var _style := "keys"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Swallow clicks so nothing behind the guide gets pressed.
	mouse_filter = Control.MOUSE_FILTER_STOP
	close_button = IconButton.make("play", 130)
	Hud.place(close_button, Vector2(0.5, 0.5), Rect2(-65, 135, 130, 130))
	add_child(close_button)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_style = input_style()
	queue_redraw()


## Which button pictures to show: "touch", "pad" or "keys".
static func input_style() -> String:
	if TouchControls.active:
		return "touch"
	if not Input.get_connected_joypads().is_empty():
		return "pad"
	return "keys"


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.1, 0.35, 0.7))
	var total_w := CARD.x * CARDS.size() + GAP * (CARDS.size() - 1)
	var origin := size / 2.0 + Vector2(-total_w / 2.0, -300)
	for i in CARDS.size():
		# Stagger the cartoons a little so the cards don't all move in lockstep.
		var u := fposmod(_t / LOOP - i * 0.2, 1.0)
		_draw_card(origin + Vector2(i * (CARD.x + GAP), 0), CARDS[i], u)


# --- Cards -------------------------------------------------------------------

func _draw_card(o: Vector2, card: Array, u: float) -> void:
	var accent: Color = card[1]
	var bg := _box(CARD_BG, 36, Color.WHITE, 6)
	bg.shadow_size = 10
	bg.shadow_color = Color(0, 0, 0, 0.3)
	bg.shadow_offset = Vector2(0, 6)
	draw_style_box(bg, Rect2(o, CARD))

	# Sky and candy-green ground.
	var scene := Rect2(o + Vector2(12, 12), Vector2(CARD.x - 24, 238))
	draw_style_box(_box(accent.lightened(0.62), 26), scene)
	var ground := _box(Color("#7ff2d4"), 0)
	ground.corner_radius_bottom_left = 26
	ground.corner_radius_bottom_right = 26
	draw_style_box(ground, Rect2(scene.position.x, o.y + GROUND, scene.size.x, scene.end.y - o.y - GROUND))
	draw_line(Vector2(scene.position.x, o.y + GROUND), Vector2(scene.end.x, o.y + GROUND), Color("#4fcfae"), 4.0)

	var recipe: Array
	match card[0]:
		"air":
			recipe = _air(o, u)
		"spin":
			recipe = _spin(o, u)
		"wheelie":
			recipe = _wheelie(o, u)

	_draw_recipe(o + Vector2(CARD.x / 2.0, RECIPE_Y), recipe)


## Drive at the ramp holding gas, fly off it, land.
func _air(o: Vector2, u: float) -> Array:
	var g := o.y + GROUND
	var ramp_a := o + Vector2(110, GROUND)
	var ramp_b := o + Vector2(190, GROUND - 50)
	_ramp(PackedVector2Array([ramp_a, ramp_b, Vector2(ramp_b.x, g)]))
	var ramp_rot := -atan2(50.0, 80.0)

	var pos: Vector2
	var rot := 0.0
	if u < 0.25:
		pos = Vector2(o.x + lerpf(55, 110, u / 0.25), g)
	elif u < 0.4:
		pos = ramp_a.lerp(ramp_b, (u - 0.25) / 0.15)
		rot = ramp_rot
	elif u < 0.8:
		var s := (u - 0.4) / 0.4
		pos = Vector2(lerpf(ramp_b.x, o.x + 285, s), lerpf(ramp_b.y, g, s) - 4.0 * 110.0 * s * (1.0 - s))
		rot = ramp_rot * (1.0 - smoothstep(0.0, 0.5, s))
	else:
		pos = Vector2(o.x + 285, g)
	_truck(pos, rot, 1.0, -u * 30.0 if u < 0.8 else -24.0)
	_pop(o, pos, u, CARDS[0][2])
	return [
		["go", u < 0.8, u / 0.8],
		["then"],
		["ramp", u >= 0.25 and u < 0.4],
	]


## Hold a turn button and hop: the truck spins round in the air.
func _spin(o: Vector2, u: float) -> Array:
	var g := o.y + GROUND
	var pos := Vector2(o.x + CARD.x / 2.0, g)
	var yaw := 0.0
	var in_air := u >= 0.2 and u < 0.8
	if in_air:
		var s := (u - 0.2) / 0.6
		pos.y -= 4.0 * 95.0 * s * (1.0 - s)
		yaw = TAU * smoothstep(0.1, 0.9, s)
		_spin_arrow(pos + Vector2(0, -50), s)
	_truck(pos, 0.0, cos(yaw))
	_pop(o, pos, u, CARDS[1][2])
	return [
		["steer", u >= 0.08 and u < 0.75],
		["plus"],
		["hop", u >= 0.15 and u < 0.3],
	]


## From standing still, hold gas: the nose lifts and the truck rolls on its back wheels.
func _wheelie(o: Vector2, u: float) -> Array:
	var g := o.y + GROUND
	var rot := 0.0
	var x := 70.0
	if u >= 0.15 and u < 0.85:
		var s := (u - 0.15) / 0.7
		x = 70.0 + 210.0 * s * s * (1.5 - 0.5 * s)
		rot = -0.5 * smoothstep(0.0, 0.15, s) * (1.0 - smoothstep(0.88, 1.0, s))
	elif u >= 0.85:
		x = 280.0
	# Tip back around the rear wheel, not the middle of the truck.
	var rear := Vector2(o.x + x - TRUCK_WHEEL_X, g)
	var pos := rear + Vector2(TRUCK_WHEEL_X, 0).rotated(rot)
	_truck(pos, rot, 1.0, -x * 0.12)
	_pop(o, pos, u, CARDS[2][2])
	var holding := u >= 0.15 and u < 0.85
	return [["go", holding, (u - 0.15) / 0.7 if holding else -1.0]]


# --- Pictures ----------------------------------------------------------------

const TRUCK_WHEEL_X := 32.0
const TRUCK_WHEEL_R := 24.0


## Side view of a monster truck facing right. `base` is the ground point under
## the middle of the truck; `xs` squashes it sideways (negative = facing left),
## which is how the spin is drawn; `roll` turns the wheels.
func _truck(base: Vector2, rot: float, xs := 1.0, roll := 0.0) -> void:
	draw_set_transform(base, rot, Vector2(xs, 1.0))
	var tyre := Color("#262626")
	for wx in [-TRUCK_WHEEL_X, TRUCK_WHEEL_X]:
		var wc := Vector2(wx, -TRUCK_WHEEL_R)
		for k in 8:
			draw_circle(wc + Vector2.from_angle(roll + k * TAU / 8.0) * TRUCK_WHEEL_R * 0.92, 5.0, tyre)
		draw_circle(wc, TRUCK_WHEEL_R, tyre)
		draw_circle(wc, 10.0, Color("#d9dde3"))
		draw_circle(wc + Vector2.from_angle(roll) * 5.0, 3.0, Color.WHITE)
	draw_rect(Rect2(-42, -36, 84, 8), Color("#3a3a3a"))
	draw_style_box(_box(truck_color, 12, truck_color.darkened(0.3), 3), Rect2(-54, -68, 108, 34))
	draw_style_box(_box(truck_color.lightened(0.35), 10, truck_color.darkened(0.3), 3), Rect2(-20, -96, 46, 31))
	draw_style_box(_box(Color("#bfe9ff"), 5), Rect2(-4, -91, 24, 19))
	draw_circle(Vector2(50, -56), 5.0, Color("#ffe14d"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _ramp(pts: PackedVector2Array) -> void:
	draw_colored_polygon(pts, Color("#ff9ed2"))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color("#e0609f"), 4.0, true)


## Curved arrow swinging round the truck while it spins.
func _spin_arrow(c: Vector2, s: float) -> void:
	var col := Color(1, 1, 1, 0.9)
	var a0 := PI * 0.15
	var a1 := a0 + TAU * 0.8 * clampf(s * 1.6, 0.05, 1.0)
	var pts := PackedVector2Array()
	for i in 33:
		var a := lerpf(a0, a1, i / 32.0)
		pts.append(c + Vector2(cos(a) * 80.0, sin(a) * 22.0))
	draw_polyline(pts, col, 7.0, true)
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 3]).normalized()
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([tip + dir * 16.0, tip + side * 12.0, tip - side * 12.0]), col)


## The same word the game pops up, with a star burst, at the end of each loop.
func _pop(o: Vector2, truck_pos: Vector2, u: float, text: String) -> void:
	if u < 0.8:
		return
	var p := (u - 0.8) / 0.2
	var grow := minf(1.0, p * 5.0)
	var c := truck_pos + Vector2(0, -125 - 12.0 * p)
	# Keep the word inside the card.
	c.x = clampf(c.x, o.x + 125, o.x + CARD.x - 125)
	for i in 5:
		var a := TAU * i / 5.0 + p * 2.0
		var sc := c + Vector2.from_angle(a) * Vector2(95, 38) * grow
		var star := Art.star_points(10.0 * grow, 4.5 * grow)
		var pts := PackedVector2Array()
		for q in star:
			pts.append(sc + Vector2(q.x, -q.y))
		draw_colored_polygon(pts, Art.rainbow(i))
	var font := get_theme_default_font()
	var fs := int(36 * grow) + 1
	var w := 300.0
	var at := c + Vector2(-w / 2.0, fs * 0.35)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 12, PURPLE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color("#ffd23f"))


# --- Recipe row: which buttons to press --------------------------------------

## Items: ["go"|"hop"|"steer"|"ramp", lit, hold progress] or ["then"] / ["plus"].
func _draw_recipe(center: Vector2, items: Array) -> void:
	# "steer" is two buttons (left and right) unless it's a gamepad stick.
	var parts: Array = []
	for it in items:
		if it[0] == "steer" and _style != "pad":
			parts.append(["left", it[1]])
			parts.append(["right", it[1]])
		else:
			parts.append(it)
	var r := GLYPH_R
	var spacing := 12.0
	var total := 0.0
	for p in parts:
		total += _width(p[0], r)
	total += spacing * (parts.size() - 1)
	var avail := CARD.x - 30.0
	if total > avail:
		r *= avail / total
		spacing *= avail / total
		total = avail
	var x := center.x - total / 2.0
	for p in parts:
		var w := _width(p[0], r)
		var c := Vector2(x + w / 2.0, center.y)
		match p[0]:
			"then":
				TouchControls.draw_arrow(self, c, Vector2.RIGHT, r * 0.4, Color("#b9a3cf"))
			"plus":
				var col := Color("#b9a3cf")
				draw_rect(Rect2(c - Vector2(r * 0.4, r * 0.11), Vector2(r * 0.8, r * 0.22)), col)
				draw_rect(Rect2(c - Vector2(r * 0.11, r * 0.4), Vector2(r * 0.22, r * 0.8)), col)
			_:
				_glyph(p[0], c, r, p[1], p[2] if p.size() > 2 else -1.0)
		x += w + spacing


func _width(kind: String, r: float) -> float:
	match kind:
		"then", "plus":
			return r * 0.9
		"ramp":
			return r * 2.4
		"hop":
			return r * 3.2 if _style == "keys" else r * 2.0
	return r * 2.0


## One button picture. Lit ones are bigger with a yellow glow; the others are
## washed out so it's clear which one to press right now. `hold` (0..1) draws
## a ring filling up round it: keep holding.
func _glyph(kind: String, c: Vector2, r: float, lit: bool, hold: float) -> void:
	if lit:
		r *= 1.12
		draw_circle(c, r * 1.45, Color(1.0, 0.85, 0.2, 0.45))
		if hold >= 0.0:
			draw_arc(c, r * 1.3, -PI / 2.0, -PI / 2.0 + TAU * clampf(hold, 0.02, 1.0), 40, Color("#3ccf4e"), 7.0, true)
	var bounds := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	if kind == "ramp":
		var a := c + Vector2(-r * 1.1, r * 0.6)
		var b := c + Vector2(r * 1.1, -r * 0.5)
		_ramp(PackedVector2Array([a, b, Vector2(b.x, a.y)]))
	else:
		match _style:
			"touch":
				draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.15))
				draw_circle(c, r, Color.WHITE)
				draw_arc(c, r, 0, TAU, 40, Color("#d8c8e8"), 4.0, true)
				TouchControls.draw_icon(self, kind, c, r * 0.55)
			"keys":
				if kind == "hop":
					bounds = Rect2(c - Vector2(r * 1.6, r * 0.8), Vector2(r * 3.2, r * 1.6))
				draw_style_box(_box(Color("#f2f2f2"), int(r * 0.35), Color("#9aa0aa"), 5), bounds)
				TouchControls.draw_icon(self, kind, c, r * (0.38 if kind == "hop" else 0.5))
			"pad":
				_pad_glyph(kind, c, r)
	if not lit:
		# Wash it out with the card colour.
		var fade := CARD_BG
		fade.a = 0.55
		draw_style_box(_box(fade, int(r)), bounds.grow(4))


## Gamepad pictures: the left stick (with arrows) and the green A button.
func _pad_glyph(kind: String, c: Vector2, r: float) -> void:
	if kind == "hop":
		draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.2))
		draw_circle(c, r, Color("#3ccf4e"))
		draw_arc(c, r, 0, TAU, 40, Color.WHITE, 4.0, true)
		var font := get_theme_default_font()
		var fs := int(r * 1.2)
		draw_string(font, c + Vector2(-r, fs * 0.36), "A", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color.WHITE)
		return
	draw_circle(c, r, Color("#4a4a55"))
	draw_circle(c, r * 0.62, Color("#6d6d7a"))
	if kind == "steer":
		TouchControls.draw_arrow(self, c + Vector2(-r * 0.45, 0), Vector2.LEFT, r * 0.42, Color("#3f8cff"))
		TouchControls.draw_arrow(self, c + Vector2(r * 0.45, 0), Vector2.RIGHT, r * 0.42, Color("#3f8cff"))
	else:
		TouchControls.draw_icon(self, kind, c, r * 0.5)


static func _box(bg: Color, radius: int, border := Color.TRANSPARENT, border_w := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.set_border_width_all(border_w)
		sb.border_color = border
	sb.anti_aliasing = true
	return sb
