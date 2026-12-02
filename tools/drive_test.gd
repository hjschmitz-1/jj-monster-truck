extends Node
## Headless test drive. Run with:
##   Godot_console.exe --headless --path . res://tools/drive_test.tscn
## Presses keys on a schedule and prints what the truck does.

var mode: Node
var t := 0.0
var log_t := 0.0
var score_events: Array[String] = []

# Scenarios: [start_time, end_time, key]. Pick with: -- <name> [v]  (v = per-tick trace)
const PLANS := {
	"drive": [[0.5, 6.0, KEY_W], [6.0, 7.5, KEY_S], [8.0, 10.0, KEY_W], [8.0, 9.5, KEY_D]],
	# Hold hop and gas through a jump (used to flip): must land on the wheels.
	"hop_gas": [[0.5, 1.8, KEY_SPACE], [0.5, 6.0, KEY_W]],
	"spin": [[0.5, 1.6, KEY_SPACE], [0.6, 1.4, KEY_A]],
	"turn": [[0.5, 9.0, KEY_W], [4.0, 9.0, KEY_D]],
	# How a kid does a spin: hold turn, then tap the hop button.
	"spin_tap": [[0.3, 3.0, KEY_A], [0.5, 0.6, KEY_SPACE]],
	# Hold turn first, then hold hop the whole jump.
	"spin_hold": [[0.3, 3.0, KEY_A], [0.5, 3.0, KEY_SPACE]],
	# Wheelie: floor it from a standstill.
	"wheelie": [[0.5, 4.0, KEY_W]],
}
var min_up_y := 1.0
var plan: Array


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	plan = PLANS[args[0] if args.size() > 0 else "drive"]
	TrickGuide.seen = true # don't pause for the trick guide
	mode = load("res://scenes/free_play.tscn").instantiate()
	add_child(mode)
	GameState.score_changed.connect(func(_i, s): score_events.append("t=%.1f score=%d" % [t, s]))
	_hook_tricks.call_deferred()


func _hook_tricks() -> void:
	if mode.players.size() > 0:
		mode.players[0].tricks.trick.connect(func(text, pts): print("  TRICK t=%.2f %s +%d" % [t, text, pts]))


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
	if truck and OS.get_cmdline_user_args().has("v"):
		var d: TrickDetector = mode.players[0].tricks
		var w := truck.global_basis.orthonormalized()
		print("  t=%.2f grounded=%d wheels=%s fwd=%.1f pitch_deg=%.0f air=%s air_t=%.2f yaw_deg=%.0f" % [
			t, truck.grounded_count, truck.wheel_grounded, truck.forward_speed,
			rad_to_deg(asin(clampf(-w.z.y, -1, 1))), d._in_air, d._air_time, rad_to_deg(d._yaw)])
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
