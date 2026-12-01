class_name GameMode
extends Node3D
## Base for game modes (Free Play now; Race and Demolition Derby later).
## Handles spawning a truck with its camera, HUD, trick scoring and sounds.

const MENU_SCENE := "res://scenes/main_menu.tscn"

class PlayerSlot:
	var index := 0
	var truck: Truck
	var camera: FollowCamera
	var hud: Hud
	var tricks: TrickDetector
	var engine: AudioStreamPlayer


var players: Array[PlayerSlot] = []


func spawn_player(index: int, at: Transform3D) -> PlayerSlot:
	var slot := PlayerSlot.new()
	slot.index = index

	var truck := Truck.new()
	truck.player_index = index
	truck.config = GameState.truck_configs[index]
	truck.spawn_transform = at
	truck.transform = at
	add_child(truck)
	slot.truck = truck

	var tricks := TrickDetector.new()
	tricks.truck = truck
	truck.add_child(tricks)
	tricks.trick.connect(_on_trick.bind(slot))
	slot.tricks = tricks

	var cam := FollowCamera.new()
	cam.target = truck
	add_child(cam)
	cam.make_current()
	slot.camera = cam

	var hud := Hud.new()
	hud.player_index = index
	add_child(hud)
	hud.go_home.connect(go_to_menu)
	slot.hud = hud

	var engine := AudioStreamPlayer.new()
	engine.stream = Sfx.engine_stream
	engine.volume_db = -5.0
	engine.autoplay = true
	truck.add_child(engine)
	slot.engine = engine

	truck.landed.connect(func(): Sfx.play("land", randf_range(0.9, 1.1), -4.0))
	truck.flipped_back.connect(func():
		tricks.cancel()
		Sfx.play("boing"))

	players.append(slot)
	return slot


func _process(_delta: float) -> void:
	for slot in players:
		slot.hud.set_flip_hint(slot.truck.upside_down_time > 3.0)
		slot.hud.set_touch_flip(slot.truck.upside_down_time > 1.0)
		var speed := absf(slot.truck.forward_speed)
		var throttle := absf(slot.truck.input.throttle())
		slot.engine.pitch_scale = 0.7 + speed / Truck.MAX_SPEED * 1.1 + throttle * 0.15


func award(slot: PlayerSlot, text: String, points: int, color := Color("#ffd23f")) -> void:
	GameState.add_score(slot.index, points)
	slot.hud.popup(text, points, color)


func _on_trick(text: String, points: int, slot: PlayerSlot) -> void:
	award(slot, text, points)
	Sfx.play("fanfare", 1.0, -8.0)
	confetti(slot.truck.global_position + Vector3.UP * 2.0)


func confetti(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 60
	p.lifetime = 1.6
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0, -12, 0)
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.4
	var quad := QuadMesh.new()
	quad.size = Vector2(0.25, 0.18)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = mat
	p.mesh = quad
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PackedColorArray([Art.rainbow(0), Art.rainbow(1), Art.rainbow(2), Art.rainbow(3), Art.rainbow(4), Art.rainbow(5)])
	p.color_initial_ramp = g
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
