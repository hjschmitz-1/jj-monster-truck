class_name TouchControls
extends Control
## Big on-screen picture buttons for phones and tablets.
## Left thumb: steer left / right. Right thumb: go, back up, and hop.
## A flip button pops up in the middle when the truck is stuck upside down.
##
## Handles raw touch events itself (not Buttons) so several fingers work at
## once and a thumb can slide from one button to the next. PlayerInput reads
## the shared `held` state for player 0.

## Button name -> true while at least one finger is on it.
static var held := {}
## True once we've decided this device has a touchscreen.
static var active := false

const BTN := 150.0       # normal button size (base 1280x720 viewport)
const GO_BTN := 190.0    # the gas button is the biggest
const MARGIN := 28.0
const GAP := 22.0

## Shown while the truck is upside down (set by the game mode).
var flip_visible := false:
	set(v):
		if v != flip_visible:
			flip_visible = v
			if not v:
				_release("flip")
			queue_redraw()

var _fingers := {}  # touch index -> button name ("" = none)
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.clear()
	active = is_mobile()
	visible = active
	set_process_input(active)
	resized.connect(queue_redraw)


## True on phones and tablets only (not desktops or touchscreen laptops).
static func is_mobile() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if OS.has_feature("web"):
		if OS.has_feature("web_android") or OS.has_feature("web_ios"):
			return true
		# iPads report themselves as Macs, so ask the browser whether the main
		# pointer is a finger. Touch laptops still say "fine" (mouse/trackpad).
		return bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches", true))
	return false


func _exit_tree() -> void:
	held.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_fingers.clear()
		held.clear()
		queue_redraw()


func _process(delta: float) -> void:
	if flip_visible:
		_t += delta
		queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not is_visible_in_tree():
			return
		if event.pressed:
			_set_finger(event.index, _hit(event.position))
		else:
			_set_finger(event.index, "")
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag and is_visible_in_tree():
		if _fingers.has(event.index):
			_set_finger(event.index, _hit(event.position))


func _set_finger(index: int, name: String) -> void:
	if _fingers.get(index, "") == name:
		return
	_fingers[index] = name
	_recount()


func _recount() -> void:
	held.clear()
	for n in _fingers.values():
		if n != "":
			held[n] = true
	queue_redraw()


func _release(name: String) -> void:
	for i in _fingers.keys():
		if _fingers[i] == name:
			_fingers[i] = ""
	_recount()


## Button rects in this control's local space. Hit areas are a little bigger
## than the drawn circles so small, wobbly fingers still land.
func _buttons() -> Dictionary:
	var w := size.x
	var h := size.y
	var bottom := h - MARGIN
	var b := {
		"left": Rect2(MARGIN, bottom - BTN, BTN, BTN),
		"right": Rect2(MARGIN + BTN + GAP, bottom - BTN, BTN, BTN),
		"go": Rect2(w - MARGIN - GO_BTN, bottom - GO_BTN, GO_BTN, GO_BTN),
		"back": Rect2(w - MARGIN - GO_BTN - GAP - BTN * 0.8, bottom - BTN * 0.8, BTN * 0.8, BTN * 0.8),
		"hop": Rect2(w - MARGIN - GO_BTN + (GO_BTN - BTN) * 0.5, bottom - GO_BTN - GAP - BTN, BTN, BTN),
	}
	if flip_visible:
		b["flip"] = Rect2(w * 0.5 - BTN * 0.6, h * 0.5 + 40, BTN * 1.2, BTN * 1.2)
	return b


func _hit(pos: Vector2) -> String:
	var local := get_global_transform_with_canvas().affine_inverse() * pos
	var best := ""
	var best_d := INF
	var buttons := _buttons()
	for name in buttons:
		var r: Rect2 = buttons[name]
		if r.grow(GAP * 0.5).has_point(local):
			var d := local.distance_to(r.get_center())
			if d < best_d:
				best_d = d
				best = name
	return best


func _draw() -> void:
	var b := _buttons()
	for name in b:
		_draw_button(name, b[name])


func _draw_button(name: String, r: Rect2) -> void:
	var c := r.get_center()
	var rad := r.size.x * 0.5
	var down: bool = held.get(name, false)
	if name == "flip":
		rad *= 1.0 + 0.06 * sin(_t * 8.0)
	var alpha := 0.85 if down else 0.55
	if down:
		rad *= 0.94
	draw_circle(c + Vector2(0, 5), rad, Color(0, 0, 0, 0.18))
	draw_circle(c, rad, Color(1, 0.97, 0.98, alpha))
	draw_arc(c, rad, 0, TAU, 48, Color(1, 1, 1, 0.9), 5.0, true)
	draw_icon(self, name, c, rad * 0.55)


## Draws a button's picture (arrow, spring, flip arrow) centred on c, about 2*s
## across. Static so the trick guide can draw the same pictures.
static func draw_icon(ci: CanvasItem, name: String, c: Vector2, s: float) -> void:
	match name:
		"left":
			draw_arrow(ci, c, Vector2.LEFT, s, Color("#3f8cff"))
		"right":
			draw_arrow(ci, c, Vector2.RIGHT, s, Color("#3f8cff"))
		"go":
			draw_arrow(ci, c, Vector2.UP, s, Color("#3ccf4e"))
		"back":
			draw_arrow(ci, c, Vector2.DOWN, s, Color("#ff8c1a"))
		"hop":
			# A spring with a bounce arrow on top.
			var col := Color("#ffb000")
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(c + Vector2((-1 if i % 2 == 0 else 1) * s * 0.55, s * 0.9 - i * s * 0.22))
			ci.draw_polyline(pts, col, s * 0.16, true)
			var tip := c + Vector2(0, -s * 0.95)
			ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-s * 0.55, s * 0.5), tip + Vector2(s * 0.55, s * 0.5)]), col)
		"flip":
			var col := Color("#9b5cff")
			ci.draw_arc(c, s * 0.75, PI, TAU * 0.98, 24, col, s * 0.22, true)
			var tip := c + Vector2(s * 0.75, 0)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.4, -s * 0.05), tip + Vector2(s * 0.4, -s * 0.05), tip + Vector2(0, s * 0.45)]), col)


static func draw_arrow(ci: CanvasItem, c: Vector2, dir: Vector2, s: float, col: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var tip := c + dir * s
	var base := c - dir * s * 0.1
	ci.draw_colored_polygon(PackedVector2Array([tip, base + side * s * 0.85, base - side * s * 0.85]), col)
	var shaft := PackedVector2Array([
		base + side * s * 0.35, c - dir * s * 0.85 + side * s * 0.35,
		c - dir * s * 0.85 - side * s * 0.35, base - side * s * 0.35])
	ci.draw_colored_polygon(shaft, col)
