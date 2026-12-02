extends Node
## Headless test drive. Run with:
##   Godot_console.exe --headless --path . res://tools/drive_test.tscn
## Presses keys on a schedule and prints what the truck does.

var mode: Node
var t := 0.0
var log_t := 0.0
var score_events: Array[String] = []

# Scenarios: [start_time, end_time, key]. Pick with: -- drive | flip | spin | crash
const PLANS := {
	"drive": [[0.5, 6.0, KEY_W], [6.0, 7.5, KEY_S], [8.0, 10.0, KEY_W], [8.0, 9.5, KEY_D]],
	"flip": [[0.5, 0.9, KEY_SPACE], [0.55, 0.9, KEY_W]],
	"kidflip": [[0.5, 1.8, KEY_SPACE], [0.5, 6.0, KEY_W]],
	"spin": [[0.5, 1.6, KEY_SPACE], [0.6, 1.4, KEY_A]],
	"crash": [[0.5, 1.6, KEY_SPACE], [0.6, 1.0, KEY_S], [4.0, 4.1, KEY_R]],
	"turn": [[0.5, 9.0, KEY_W], [4.0, 9.0, KEY_D]],
}
var min_up_y := 1.0
var plan: Array


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	plan = PLANS[args[0] if args.size() > 0 else "drive"]
	mode = load("res://scenes/free_play.tscn").instantiate()
	add_child(mode)
	GameState.score_changed.connect(func(_i, s): score_events.append("t=%.1f score=%d" % [t, s]))


func _physics_process(delta: float) -> void:
	t += delta
	var want := {}
	for step in plan:
		want[step[2]] = want.get(step[2], false) or (t >= step[0] and t < step[1])
	for k in want:
		_key(k, want[k])
	log_t += delta
	var truck: Truck = mode.players[0].truck if mode.players.size() > 0 else null
	if truck and log_t >= 0.5:
		log_t = 0.0
		var p := truck.global_position
		print("t=%4.1f pos=(%6.1f %5.1f %6.1f) thr=%.1f fwd_speed=%5.1f grounded=%d up_y=%.2f wheels=%s" % [
			t, p.x, p.y, p.z, truck.input.throttle(), truck.forward_speed, truck.grounded_count, truck.global_basis.y.y, truck.wheel_grounded])
	if truck:
		min_up_y = minf(min_up_y, truck.global_basis.y.y)
	if t > 4.0 and plan != PLANS["drive"] and plan != PLANS["turn"] or t > 12.0:
		print("lowest up_y: %.2f" % min_up_y)
		print("score events: ", score_events)
		print("final score: ", GameState.scores[0])
		get_tree().quit()


var _down := {}
func _key(k: Key, down: bool) -> void:
	if _down.get(k, false) == down:
		return
	_down[k] = down
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)
