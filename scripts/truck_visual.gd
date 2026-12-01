class_name TruckVisual
extends Node3D
## Builds the look of a truck (body, wheels, stickers, name) from a TruckConfig.
## Front of the truck is -Z.

const WHEEL_X := 1.2
const WHEEL_Z := 1.45
const WHEEL_RADIUS := 0.75
## Where each wheel sits when the suspension is relaxed. Order: FL, FR, RL, RR.
const WHEEL_POSITIONS: Array[Vector3] = [
	Vector3(-WHEEL_X, -0.55, -WHEEL_Z),
	Vector3(WHEEL_X, -0.55, -WHEEL_Z),
	Vector3(-WHEEL_X, -0.55, WHEEL_Z),
	Vector3(WHEEL_X, -0.55, WHEEL_Z),
]

const DARK := Color("#2b2233")
const TIRE := Color("#262626")
const WHITE := Color("#ffffff")
const GOLD := Color("#ffcc33")
const SILVER := Color("#d9dde3")

## Steering pivots (rotate around Y) and spinning parts (rotate around X).
var wheel_pivots: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []

var _body_root: Node3D


func build(cfg: TruckConfig) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	wheel_pivots.clear()
	wheel_spinners.clear()

	_body_root = Node3D.new()
	_body_root.name = "Body"
	add_child(_body_root)

	# Chassis and axles shared by every truck.
	Art.add(_body_root, Art.box(Vector3(1.5, 0.35, 3.3)), DARK, Vector3(0, -0.1, 0))
	for z in [-WHEEL_Z, WHEEL_Z]:
		Art.add(_body_root, Art.cylinder(0.12, WHEEL_X * 2.0), DARK, Vector3(0, -0.5, z), Vector3(0, 0, 90))

	match cfg.body:
		TruckConfig.Body.SHARK:
			_build_shark(cfg.color)
		TruckConfig.Body.UNICORN:
			_build_unicorn(cfg.color)

	_build_stickers(cfg)

	for i in 4:
		var pivot := Node3D.new()
		pivot.position = WHEEL_POSITIONS[i]
		add_child(pivot)
		var spinner := Node3D.new()
		pivot.add_child(spinner)
		_build_wheel(spinner, cfg, i % 2 == 0)
		wheel_pivots.append(pivot)
		wheel_spinners.append(spinner)

	if cfg.truck_name.strip_edges() != "":
		var label := Label3D.new()
		label.text = cfg.truck_name.strip_edges()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 96
		label.outline_size = 24
		label.modulate = WHITE
		label.outline_modulate = Color("#5a2a82")
		label.pixel_size = 0.008
		label.position = Vector3(0, 3.2, 0)
		label.no_depth_test = true
		add_child(label)


func _build_shark(color: Color) -> void:
	var b := _body_root
	# Long rounded body.
	var cap := CapsuleMesh.new()
	cap.radius = 0.8
	cap.height = 3.9
	var body := Art.add(b, cap, color, Vector3(0, 0.75, 0), Vector3(90, 0, 0))
	body.scale = Vector3(1.05, 1.0, 0.85)
	# White belly.
	Art.add(b, Art.box(Vector3(1.3, 0.25, 2.8)), WHITE, Vector3(0, 0.22, 0))
	# Dorsal fin (thin triangle standing up, swept back).
	Art.add(b, Art.prism(Vector3(1.4, 1.3, 0.16), 0.15), color, Vector3(0, 2.05, 0.35), Vector3(0, -90, 0))
	# Tail fin at the back.
	Art.add(b, Art.prism(Vector3(1.0, 1.1, 0.16), 0.0), color, Vector3(0, 1.3, 2.1), Vector3(0, -90, 0))
	# Side fins.
	for s in [-1, 1]:
		Art.add(b, Art.prism(Vector3(0.7, 0.7, 0.1), 0.0), color, Vector3(0.95 * s, 0.4, -0.3), Vector3(0, 0, -100 * s))
	# Mouth and teeth.
	Art.add(b, Art.box(Vector3(1.3, 0.35, 0.3)), DARK, Vector3(0, 0.55, -1.75))
	for i in 6:
		var x := -0.5 + i * 0.2
		Art.add(b, Art.prism(Vector3(0.16, 0.2, 0.08)), WHITE, Vector3(x, 0.62, -1.9), Vector3(180, 0, 0))
	_eyes(Vector3(0.55, 1.15, -1.45), 0.2)


func _build_unicorn(color: Color) -> void:
	var b := _body_root
	# Rounded body with a cab on top.
	var cap := CapsuleMesh.new()
	cap.radius = 0.75
	cap.height = 3.7
	var body := Art.add(b, cap, color, Vector3(0, 0.7, 0.05), Vector3(90, 0, 0))
	body.scale = Vector3(1.1, 1.0, 0.8)
	var light := color.lightened(0.45)
	var cab := Art.add(b, Art.sphere(0.85), light, Vector3(0, 1.3, 0.25))
	cab.scale = Vector3(1.0, 0.8, 1.3)
	# Window.
	Art.add(b, Art.box(Vector3(1.2, 0.4, 0.1)), Color("#bfe9ff"), Vector3(0, 1.45, -0.62), Vector3(-25, 0, 0))
	# Golden horn pointing forward and up.
	Art.add(b, Art.cone(0.2, 1.2), GOLD, Vector3(0, 1.75, -1.25), Vector3(-55, 0, 0), 0.3)
	# Ears.
	for s in [-1, 1]:
		Art.add(b, Art.cone(0.14, 0.4), light, Vector3(0.38 * s, 1.85, -0.75), Vector3(-15, 0, 15 * -s))
	# Rainbow mane down the back.
	for i in 7:
		Art.add(b, Art.sphere(0.24), Art.rainbow(i), Vector3(0, 2.0 - i * 0.12, -0.55 + i * 0.4))
	# Rainbow tail.
	for i in 4:
		Art.add(b, Art.sphere(0.2), Art.rainbow(i + 2), Vector3(0, 1.0 - i * 0.18, 2.15 + i * 0.12))
	# Sparkly stripes.
	for i in 3:
		Art.add(b, Art.box(Vector3(1.72, 0.12, 0.18)), Art.rainbow(i * 2), Vector3(0, 0.5, -0.6 + i * 0.6), Vector3.ZERO, 0.4)
	_eyes(Vector3(0.6, 1.0, -1.35), 0.2)


func _eyes(pos: Vector3, r: float) -> void:
	for s in [-1, 1]:
		var p := Vector3(pos.x * s, pos.y, pos.z)
		Art.add(_body_root, Art.sphere(r), WHITE, p)
		Art.add(_body_root, Art.sphere(r * 0.55), Color.BLACK, p + Vector3(0.05 * s, 0.03, -r * 0.6))


func _build_stickers(cfg: TruckConfig) -> void:
	if cfg.sticker == TruckConfig.Sticker.NONE:
		return
	var side_x := 0.9 if cfg.body == TruckConfig.Body.UNICORN else 0.87
	for s in [-1, 1]:
		match cfg.sticker:
			TruckConfig.Sticker.FLAMES:
				var flame := Art.flat_shape(Art.flame_points(1.8, 0.8))
				Art.add(_body_root, flame, Color("#ff7a1a"), Vector3(side_x * s, 0.8, 0.0), Vector3(0, 90, 0), 0.3)
				var inner := Art.flat_shape(Art.flame_points(1.1, 0.45))
				Art.add(_body_root, inner, Color("#ffe14d"), Vector3((side_x + 0.01) * s, 0.8, -0.2), Vector3(0, 90, 0), 0.3)
			TruckConfig.Sticker.STARS:
				var star := Art.flat_shape(Art.star_points(0.32, 0.14))
				for j in 3:
					var c: Color = [Color("#ffe14d"), WHITE, Color("#ffe14d")][j]
					Art.add(_body_root, star, c, Vector3(side_x * s, 0.75 + (j % 2) * 0.2, -0.75 + j * 0.75), Vector3(0, 90, 0), 0.5)
			TruckConfig.Sticker.HEARTS:
				var heart := Art.flat_shape(Art.heart_points(0.55))
				for j in 3:
					var c: Color = [Color("#ff3b6b"), WHITE, Color("#ff3b6b")][j]
					Art.add(_body_root, heart, c, Vector3(side_x * s, 0.7 + (j % 2) * 0.2, -0.75 + j * 0.75), Vector3(0, 90, 0), 0.3)


func _build_wheel(spinner: Node3D, cfg: TruckConfig, left: bool) -> void:
	var hub_color := cfg.color.lightened(0.3)
	var side := -1.0 if left else 1.0
	match cfg.wheels:
		TruckConfig.Wheels.GIANT:
			Art.add(spinner, Art.cylinder(WHEEL_RADIUS, 0.7), TIRE, Vector3.ZERO, Vector3(0, 0, 90))
			# Chunky tread blocks.
			for i in 12:
				var a := TAU * i / 12.0
				var dir := Vector3(0, sin(a), cos(a))
				var blk := Art.add(spinner, Art.box(Vector3(0.74, 0.14, 0.22)), TIRE.lightened(0.1), dir * WHEEL_RADIUS)
				blk.basis = _basis_pointing(dir)
			Art.add(spinner, Art.cylinder(0.35, 0.12), hub_color, Vector3(0.33 * side, 0, 0), Vector3(0, 0, 90))
		TruckConfig.Wheels.SPIKY:
			var r := WHEEL_RADIUS * 0.85
			Art.add(spinner, Art.cylinder(r, 0.65), TIRE, Vector3.ZERO, Vector3(0, 0, 90))
			for i in 10:
				var a := TAU * i / 10.0
				var dir := Vector3(0, sin(a), cos(a))
				var spike := Art.add(spinner, Art.cone(0.12, 0.3), SILVER, dir * (r + 0.12))
				spike.basis = _basis_pointing(dir)
			Art.add(spinner, Art.cylinder(0.3, 0.1), hub_color, Vector3(0.33 * side, 0, 0), Vector3(0, 0, 90))
			Art.add(spinner, Art.cone(0.15, 0.3), SILVER, Vector3(0.45 * side, 0, 0), Vector3(0, 0, -90 * side))
		TruckConfig.Wheels.GLOWING:
			Art.add(spinner, Art.cylinder(WHEEL_RADIUS, 0.7), TIRE, Vector3.ZERO, Vector3(0, 0, 90))
			var glow := Color("#4dfff3")
			Art.add(spinner, Art.torus(0.45, 0.6), glow, Vector3(0.36 * side, 0, 0), Vector3(0, 0, 90), 2.5)
			Art.add(spinner, Art.cylinder(0.25, 0.1), cfg.color, Vector3(0.36 * side, 0, 0), Vector3(0, 0, 90), 1.5)


## A basis whose +Y axis points along dir (dir must be in the YZ plane).
static func _basis_pointing(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := Vector3.RIGHT
	var z := x.cross(y).normalized()
	return Basis(x, y, z)
