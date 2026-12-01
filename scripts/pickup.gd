class_name Pickup
extends Area3D
## A spinning, bobbing candy. Drive through it to collect it; it comes back later.

signal collected(pickup: Pickup, truck: Truck)

enum Kind { GUMDROP, WRAPPED, LOLLIPOP }

const POINTS := {Kind.GUMDROP: 10, Kind.WRAPPED: 25, Kind.LOLLIPOP: 50}
const RESPAWN_TIME := 20.0

var kind: Kind = Kind.GUMDROP
var color := Color("#ff5e8a")

var _model: Node3D
var _t := 0.0
var _active := true


func setup(k: Kind, c: Color) -> Pickup:
	kind = k
	color = c
	return self


func points() -> int:
	return POINTS[kind]


func _ready() -> void:
	_t = randf() * TAU
	monitoring = true
	monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.8
	shape.shape = sphere
	add_child(shape)

	_model = Node3D.new()
	add_child(_model)
	match kind:
		Kind.GUMDROP:
			var m := Art.add(_model, Art.cylinder(0.45, 0.6, 0.25), color, Vector3.ZERO, Vector3.ZERO, 0.4)
			Art.add(_model, Art.sphere(0.25), color, Vector3(0, 0.3, 0), Vector3.ZERO, 0.4)
			m.scale = Vector3.ONE * 1.2
		Kind.WRAPPED:
			Art.add(_model, Art.sphere(0.45), color, Vector3.ZERO, Vector3.ZERO, 0.4)
			for s in [-1, 1]:
				Art.add(_model, Art.cone(0.35, 0.5), color.lightened(0.4), Vector3(0.6 * s, 0, 0), Vector3(0, 0, 90 * s), 0.3)
			Art.add(_model, Art.torus(0.4, 0.48), Color.WHITE, Vector3.ZERO, Vector3(0, 0, 90))
		Kind.LOLLIPOP:
			Art.add(_model, Art.cylinder(0.06, 1.2), Color.WHITE, Vector3(0, -0.6, 0))
			Art.add(_model, Art.cylinder(0.6, 0.18), color, Vector3(0, 0.2, 0), Vector3(90, 0, 0), 0.5)
			Art.add(_model, Art.torus(0.25, 0.38), Color.WHITE, Vector3(0, 0.2, 0.0), Vector3(90, 0, 0), 0.3)
			_model.scale = Vector3.ONE * 1.5
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 2.0
	_model.position.y = sin(_t * 2.5) * 0.25


func _on_body_entered(body: Node) -> void:
	if not _active or not body is Truck:
		return
	_active = false
	collected.emit(self, body)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(RESPAWN_TIME).timeout
	if not is_inside_tree():
		return
	var final_scale := Vector3.ONE * (1.5 if kind == Kind.LOLLIPOP else 1.0)
	var tw2 := create_tween()
	tw2.tween_property(_model, "scale", final_scale, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_active = true
