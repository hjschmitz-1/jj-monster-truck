extends Node
## Takes screenshots of the arena from a few fixed views. Needs a real window
## (not --headless). Run with:
##   Godot_console.exe --path . res://tools/screenshot.tscn -- <out_dir> [prefix]
## Saves <out_dir>/<prefix>_<view>.png and quits.

# Each view: [name, truck position, truck yaw (deg), free camera position or null]
# With a null camera the normal chase camera is used.
const VIEWS := [
	["spawn", Vector3(-6, 1.8, 30), 0.0, null],
	["fence", Vector3(0, 1.8, 58), 180.0, null],
	["hills", Vector3(-10, 1.8, 22), -150.0, null],
	["overview", Vector3(-6, 1.8, 30), 0.0, Vector3(0, 45, 95)],
]

var mode: Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://shots"
	var prefix: String = args[1] if args.size() > 1 else "shot"
	DirAccess.make_dir_recursive_absolute(out_dir)
	TrickGuide.seen = true # don't pause for the trick guide
	mode = load("res://scenes/free_play.tscn").instantiate()
	add_child(mode)
	await get_tree().process_frame
	var slot = mode.players[0]
	for v in VIEWS:
		var truck: Truck = slot.truck
		truck.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(v[2])), v[1])
		truck.linear_velocity = Vector3.ZERO
		truck.angular_velocity = Vector3.ZERO
		truck.reset_physics_interpolation()
		var cam: FollowCamera = slot.camera
		if v[3] == null:
			cam.target = truck
			cam._yaw = deg_to_rad(v[2])
			cam.global_position = cam._desired_position(v[1])
		else:
			cam.target = null
			cam.global_position = v[3]
			cam.look_at(Vector3.ZERO)
		for i in 40:
			await get_tree().process_frame
		if "cheer" in OS.get_cmdline_user_args():
			mode.arena.cheer()
			for i in 6:
				await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s_%s.png" % [out_dir, prefix, v[0]]
		img.save_png(path)
		print("saved ", path)
	get_tree().quit()
