class_name FollowCamera
extends Camera3D
## Smooth third-person chase camera. Always stays level (no rolling), and
## turns slowly while the truck is in the air so spins don't make you dizzy.

const BASE_DISTANCE := 9.0
const HEIGHT := 4.0
const LOOK_HEIGHT := 1.2

var target: Truck
## The camera never goes further than this from the arena middle (sideways),
## so it can't end up inside scenery around the edge.
var max_radius := INF

var _yaw := 0.0
var _extra := 0.0


func _ready() -> void:
	fov = 70.0
	far = 500.0
	top_level = true
	# We already move every frame from the truck's interpolated transform, so
	# physics interpolation on the camera itself would blend twice and jitter.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if target:
		_yaw = _truck_yaw(target.global_transform, 0.0)
		global_position = _desired_position(target.global_position)
		look_at(target.global_position + Vector3.UP * LOOK_HEIGHT)


func _process(delta: float) -> void:
	if target == null:
		return
	var xf := target.get_global_transform_interpolated()
	var in_air := target.grounded_count == 0
	_yaw = lerp_angle(_yaw, _truck_yaw(xf, _yaw), minf(1.0, (0.8 if in_air else 3.5) * delta))

	var speed := target.linear_velocity.length()
	var want_extra := speed * 0.12 + (2.5 if in_air else 0.0)
	_extra = lerpf(_extra, want_extra, minf(1.0, 2.0 * delta))

	var want := _desired_position(xf.origin)
	global_position = global_position.lerp(want, minf(1.0, 8.0 * delta))
	look_at(xf.origin + Vector3.UP * LOOK_HEIGHT)


func _desired_position(truck_pos: Vector3) -> Vector3:
	var back := Vector3(sin(_yaw), 0, cos(_yaw)) # behind the truck (+Z is back)
	var p := truck_pos + back * (BASE_DISTANCE + _extra) + Vector3.UP * (HEIGHT + _extra * 0.3)
	p.y = maxf(p.y, 1.5)
	var flat := Vector2(p.x, p.z)
	if flat.length() > max_radius:
		flat = flat.normalized() * max_radius
		p.x = flat.x
		p.z = flat.y
	return p


## Heading of the truck around the vertical axis. Keeps the old value when
## the truck is pointing straight up or down.
func _truck_yaw(xf: Transform3D, fallback: float) -> float:
	var fwd := -xf.basis.z
	if xf.basis.y.y < 0.2:
		return fallback
	var flat := Vector2(fwd.x, fwd.z)
	if flat.length() < 0.3:
		return fallback
	return atan2(-fwd.x, -fwd.z)
