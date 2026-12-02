class_name PlayerInput
extends RefCounted
## Reads one player's controls. Player 0 uses the keyboard, the on-screen
## touch buttons, and the first gamepad. Later players each get their own gamepad (device = player_index).

const DEADZONE := 0.2

var player_index := 0
var joy_device := 0
var use_keyboard := true

var _prev := {}


func _init(index: int = 0) -> void:
	player_index = index
	joy_device = index
	use_keyboard = index == 0


func throttle() -> float:
	var v := 0.0
	if use_keyboard:
		if _key(KEY_W) or _key(KEY_UP) or _touch("go"):
			v += 1.0
		if _key(KEY_S) or _key(KEY_DOWN) or _touch("back"):
			v -= 1.0
	v += Input.get_joy_axis(joy_device, JOY_AXIS_TRIGGER_RIGHT)
	v -= Input.get_joy_axis(joy_device, JOY_AXIS_TRIGGER_LEFT)
	v += _dz(-Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_Y))
	return clampf(v, -1.0, 1.0)


func steer() -> float:
	## -1 = left, +1 = right
	var v := 0.0
	if use_keyboard:
		if _key(KEY_A) or _key(KEY_LEFT) or _touch("left"):
			v -= 1.0
		if _key(KEY_D) or _key(KEY_RIGHT) or _touch("right"):
			v += 1.0
	v += _dz(Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_X))
	if Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_LEFT):
		v -= 1.0
	if Input.is_joy_button_pressed(joy_device, JOY_BUTTON_DPAD_RIGHT):
		v += 1.0
	return clampf(v, -1.0, 1.0)


func hop_held() -> bool:
	return (use_keyboard and (_key(KEY_SPACE) or _touch("hop"))) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_A)


func flip_held() -> bool:
	return (use_keyboard and (_key(KEY_R) or _touch("flip"))) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_Y)


## Opens / closes the picture guide to the tricks.
func help_held() -> bool:
	return (use_keyboard and _key(KEY_TAB)) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_BACK)


func pause_held() -> bool:
	return (use_keyboard and _key(KEY_ESCAPE)) or Input.is_joy_button_pressed(joy_device, JOY_BUTTON_START)


## True only on the frame the button goes down.
func just_pressed(button: String) -> bool:
	var now: bool = call(button + "_held")
	var was: bool = _prev.get(button, false)
	_prev[button] = now
	return now and not was


func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


## On-screen touch buttons (phones/tablets) belong to player 0.
func _touch(button: String) -> bool:
	return TouchControls.held.get(button, false)


func _dz(v: float) -> float:
	return 0.0 if absf(v) < DEADZONE else v
