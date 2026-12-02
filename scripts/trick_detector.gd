class_name TrickDetector
extends Node
## Watches a truck and reports tricks: big air, flips, spins and wheelies.

signal trick(text: String, points: int)

const BIG_AIR_MIN_TIME := 1.5
const POINTS_PER_HALF_SECOND_AIR := 10
const POINTS_PER_FLIP := 100
const POINTS_PER_SPIN := 75
const POINTS_PER_WHEELIE_SECOND := 20
## Rotation counts as a full flip/spin once it gets within this much of 360°.
const ROTATION_SLACK := deg_to_rad(60.0)

var truck: Truck

var _in_air := false
var _air_time := 0.0
var _pitch := 0.0
var _yaw := 0.0
var _wheelie_time := 0.0
var _wheelie_paid := 0
var _wheelie_grace := 0.0
## A wheelie survives the back wheels leaving the ground for this long.
const WHEELIE_GRACE := 0.4


func _physics_process(delta: float) -> void:
	if truck == null:
		return
	var n := truck.grounded_count
	var b := truck.global_basis.orthonormalized()

	if truck.upside_down_time > 0.3:
		_in_air = false # stuck on the roof or side: that's not a jump
		return

	if n == 0:
		if not _in_air:
			_in_air = true
			_air_time = 0.0
			_pitch = 0.0
			_yaw = 0.0
		_air_time += delta
		var w := truck.angular_velocity
		_pitch += w.dot(b.x) * delta
		_yaw += w.dot(b.y) * delta
	elif _in_air and n >= 2:
		_in_air = false
		_score_landing(b.y.y > 0.5)

	# Wheelie: back wheels down, front wheels up, and moving. The back wheels
	# bounce off the ground for a moment now and then; that doesn't end it.
	var front_down := truck.wheel_grounded[0] or truck.wheel_grounded[1]
	var nose_up := truck.wheel_grounded[2] and truck.wheel_grounded[3] and not front_down
	var bouncing := not front_down and _wheelie_time > 0.0 and _wheelie_grace < WHEELIE_GRACE
	if nose_up and truck.forward_speed > 2.0:
		_wheelie_grace = 0.0
		_wheelie_time += delta
		var whole_seconds := int(_wheelie_time)
		if whole_seconds > _wheelie_paid:
			_wheelie_paid = whole_seconds
			trick.emit("WHEELIE!", POINTS_PER_WHEELIE_SECOND)
	elif bouncing:
		_wheelie_grace += delta
	else:
		_wheelie_time = 0.0
		_wheelie_paid = 0
		_wheelie_grace = 0.0


## Called when the truck is flipped back over: forget the current jump.
func cancel() -> void:
	_in_air = false


func _score_landing(upright: bool) -> void:
	if not upright:
		return # crashed: no bonus, but nothing is taken away either
	var flips := int((absf(_pitch) + ROTATION_SLACK) / TAU)
	var spins := int((absf(_yaw) + ROTATION_SLACK) / TAU)
	if flips > 0:
		trick.emit("FLIP!" if flips == 1 else "%dx FLIP!" % flips, flips * POINTS_PER_FLIP)
	if spins > 0:
		trick.emit("SPIN!" if spins == 1 else "%dx SPIN!" % spins, spins * POINTS_PER_SPIN)
	if _air_time >= BIG_AIR_MIN_TIME:
		trick.emit("BIG AIR!", int(_air_time / 0.5) * POINTS_PER_HALF_SECOND_AIR)
