class_name Truck
extends RigidBody3D
## Arcade monster truck: 4 raycast springs for bouncy suspension, simple
## drive/grip forces, and strong air control so flips and spins are easy.

signal flipped_back
signal landed

@export var player_index := 0

# --- Tuning (all in "per unit of mass" so mass can change freely) ---
const SUSPENSION_TRAVEL := 0.8
const SPRING := 14.0
const DAMPING := 2.2
const MAX_SPEED := 24.0
const DRIVE_ACCEL := 16.0
const BRAKE_ACCEL := 30.0
const REVERSE_SPEED := 10.0
const REVERSE_ACCEL := 10.0
const COAST_DECEL := 4.0
const GRIP := 10.0
const TURN_RATE := 2.1
const AIR_PITCH_RATE := 6.5
const AIR_YAW_RATE := 7.5
const HOP_SPEED := 8.0
const LEVEL_RATE := 3.0
const ROLL_ASSIST := 8.0
## How far below the body the sideways grip pushes. Lower = tips more in sharp turns.
const GRIP_HEIGHT := 0.7
## How strongly the truck rights itself in the air when no trick button is held.
const AIR_LEVEL_BLEND := 1.5
const WHEELIE_LAUNCH := 40.0
const WHEELIE_ANGLE := deg_to_rad(30.0)

var config: TruckConfig
var input: PlayerInput
var visual: TruckVisual
var spawn_transform := Transform3D.IDENTITY

## Per-wheel state, read by TrickDetector and the visuals. Order: FL, FR, RL, RR.
var wheel_grounded: Array[bool] = [false, false, false, false]
var wheel_distance: Array[float] = [0.0, 0.0, 0.0, 0.0]
var grounded_count := 0
var forward_speed := 0.0
var upside_down_time := 0.0

var _ray_length := SUSPENSION_TRAVEL + TruckVisual.WHEEL_RADIUS
var _attach: Array[Vector3] = []
var _steer := 0.0
var _wheel_spin := 0.0


func _ready() -> void:
	add_to_group("truck")
	if config == null:
		config = GameState.truck_configs[player_index]
	input = PlayerInput.new(player_index)

	mass = 60.0
	gravity_scale = 1.4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.1, 0)
	inertia = Vector3(60, 70, 45)
	continuous_cd = true
	can_sleep = false
	angular_damp = 0.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.4
	pm.bounce = 0.1
	physics_material_override = pm

	# Body collider (the wheels themselves are raycasts).
	var body_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.3, 3.6)
	body_shape.shape = box
	body_shape.position = Vector3(0, 0.55, 0)
	add_child(body_shape)
	var roof := CollisionShape3D.new()
	var roof_box := BoxShape3D.new()
	roof_box.size = Vector3(1.4, 0.8, 2.0)
	roof.shape = roof_box
	roof.position = Vector3(0, 1.6, 0.2)
	add_child(roof)

	for p in TruckVisual.WHEEL_POSITIONS:
		_attach.append(Vector3(p.x, 0.0, p.z))

	visual = TruckVisual.new()
	add_child(visual)
	visual.build(config)


func respawn() -> void:
	_teleport_to = spawn_transform


var _teleport_to = null # Transform3D or null


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	var xf := state.transform

	if _teleport_to != null:
		state.transform = _teleport_to
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_teleport_to = null
		reset_physics_interpolation.call_deferred()
		flipped_back.emit()
		return

	var b := xf.basis.orthonormalized()
	var up := b.y
	var fwd := -b.z
	var right := b.x
	var v := state.linear_velocity
	var space := state.get_space_state()

	# --- Suspension ---
	var was_grounded := grounded_count
	grounded_count = 0
	var normal_sum := Vector3.ZERO
	for i in 4:
		var origin := xf * _attach[i]
		var query := PhysicsRayQueryParameters3D.create(origin, origin - up * _ray_length)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			wheel_grounded[i] = false
			wheel_distance[i] = _ray_length
			continue
		var dist := origin.distance_to(hit.position)
		wheel_grounded[i] = true
		wheel_distance[i] = dist
		grounded_count += 1
		normal_sum += hit.normal
		var compression := _ray_length - dist
		var offset := origin - xf.origin
		var point_vel := v + state.angular_velocity.cross(offset)
		var force := SPRING * compression - DAMPING * point_vel.dot(up)
		if force > 0.0:
			state.apply_force(up * force * mass, offset)

	forward_speed = v.dot(fwd)
	var throttle := input.throttle()
	_steer = input.steer()

	if grounded_count > 0:
		_drive(state, dt, fwd, right, up, normal_sum.normalized(), throttle)
	else:
		_air_control(state, dt, right, up, throttle)

	# Landing event (for the bounce sound).
	if was_grounded == 0 and grounded_count >= 2:
		landed.emit()

	# --- Buttons ---
	if input.just_pressed("hop") and grounded_count >= 2:
		state.apply_central_impulse(up * HOP_SPEED * mass)

	var tipped := up.y < 0.6
	if tipped and v.length() < 4.0:
		upside_down_time += dt
	else:
		upside_down_time = 0.0
	if input.just_pressed("flip") and (tipped or (grounded_count < 2 and v.length() < 3.0)):
		_teleport_to = _upright_transform(xf)

	# Fell out of the world somehow? Put the truck back.
	if xf.origin.y < -20.0:
		_teleport_to = spawn_transform


func _drive(state: PhysicsDirectBodyState3D, dt: float, fwd: Vector3, right: Vector3, up: Vector3, ground_n: Vector3, throttle: float) -> void:
	var gf := minf(1.0, grounded_count / 2.0)
	var v := state.linear_velocity
	var drive_dir := (fwd - ground_n * fwd.dot(ground_n)).normalized()
	var speed := forward_speed

	var accel := 0.0
	if throttle > 0.05:
		if speed < -0.5:
			accel = BRAKE_ACCEL * throttle
		elif speed < MAX_SPEED:
			accel = DRIVE_ACCEL * throttle
	elif throttle < -0.05:
		if speed > 0.5:
			accel = BRAKE_ACCEL * throttle
		elif speed > -REVERSE_SPEED:
			accel = REVERSE_ACCEL * throttle
	else:
		accel = -signf(speed) * minf(absf(speed) / dt, COAST_DECEL)
	state.apply_central_force(drive_dir * accel * mass * gf)

	# Sideways grip: stop the truck sliding like it's on ice. It pushes at the
	# tyres, below the body, so cornering hard leans the truck (and can tip it).
	var lateral := v.dot(right)
	state.apply_force(-right * lateral * GRIP * mass * gf, -up * GRIP_HEIGHT)

	# Steering: directly steer the yaw rate.
	var steer_amount := clampf(absf(speed) / 5.0, 0.0, 1.0)
	var dir_sign := 1.0 if speed >= -0.5 else -1.0
	var target_yaw := -_steer * TURN_RATE * steer_amount * dir_sign
	var w := state.angular_velocity
	var cur := w.dot(up)
	var new_yaw := lerpf(cur, target_yaw, minf(1.0, 8.0 * dt) * gf)
	state.angular_velocity = w + up * (new_yaw - cur)

	# Gently keep the truck from rolling over sideways.
	var roll_err := up.cross(ground_n).dot(fwd)
	state.apply_torque(fwd * roll_err * ROLL_ASSIST * mass)

	# Monster truck wheelies: launching hard lifts the nose, then we balance it.
	var front_down := wheel_grounded[0] or wheel_grounded[1]
	var rear_down := wheel_grounded[2] and wheel_grounded[3]
	var pitch := asin(clampf(fwd.y, -1.0, 1.0))
	if throttle > 0.8 and speed > 0.0 and speed < 7.0 and grounded_count == 4:
		state.apply_torque(right * WHEELIE_LAUNCH * mass)
	elif rear_down and not front_down and throttle > 0.5:
		var pitch_rate := state.angular_velocity.dot(right)
		var t := (WHEELIE_ANGLE - pitch) * 80.0 - pitch_rate * 12.0 + 20.0
		state.apply_torque(right * t * mass)


func _air_control(state: PhysicsDirectBodyState3D, dt: float, right: Vector3, up: Vector3, throttle: float) -> void:
	var w := state.angular_velocity
	var blend := minf(1.0, 6.0 * dt)
	# Turning in the air always spins, even if hop was only tapped: kids tap.
	if absf(_steer) > 0.1:
		var cur_yaw := w.dot(up)
		var target_yaw := -_steer * AIR_YAW_RATE
		w += up * (lerpf(cur_yaw, target_yaw, blend) - cur_yaw)
		state.angular_velocity = w
	if not input.hop_held():
		# No trick button: gently level out so holding the gas still lands nicely.
		# Rotate the shortest way back to upright (so a half-done flip finishes).
		var angle := acos(clampf(up.y, -1.0, 1.0))
		var tilt_axis := up.cross(Vector3.UP)
		if tilt_axis.length() < 0.05:
			tilt_axis = right * (1.0 if w.dot(right) >= 0.0 else -1.0)
		var yaw_part := up * w.dot(up)
		var level_w := tilt_axis.normalized() * angle * LEVEL_RATE + yaw_part
		state.angular_velocity = w.lerp(level_w, minf(1.0, AIR_LEVEL_BLEND * dt))
		return
	# Trick button held: forward = front flip, back = back flip.
	if absf(throttle) > 0.1:
		var cur_pitch := w.dot(right)
		var target := -throttle * AIR_PITCH_RATE
		w += right * (lerpf(cur_pitch, target, blend) - cur_pitch)
	state.angular_velocity = w


func _upright_transform(xf: Transform3D) -> Transform3D:
	var fwd := -xf.basis.z
	var flat := Vector3(fwd.x, 0, fwd.z)
	if flat.length() < 0.1:
		flat = Vector3(xf.basis.y.x, 0, xf.basis.y.z)
	var yaw := atan2(-flat.x, -flat.z) if flat.length() > 0.01 else 0.0
	return Transform3D(Basis(Vector3.UP, yaw), xf.origin + Vector3.UP * 2.5)


func _process(delta: float) -> void:
	if visual == null or visual.wheel_pivots.size() < 4:
		return
	_wheel_spin -= forward_speed / TruckVisual.WHEEL_RADIUS * delta
	for i in 4:
		var pivot := visual.wheel_pivots[i]
		var base := TruckVisual.WHEEL_POSITIONS[i]
		var target_y := -(wheel_distance[i] - TruckVisual.WHEEL_RADIUS)
		target_y = clampf(target_y, -SUSPENSION_TRAVEL, 0.1)
		pivot.position = Vector3(base.x, lerpf(pivot.position.y, target_y, minf(1.0, 20.0 * delta)), base.z)
		if i < 2:
			pivot.rotation.y = -_steer * 0.45
		visual.wheel_spinners[i].rotation.x = _wheel_spin
