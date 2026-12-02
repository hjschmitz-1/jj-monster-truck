class_name ArenaCandy
extends Node3D
## Candy land arena, built from simple shapes: frosting ground, candy cane
## fence, chocolate ramps, gumdrop hills, a half-pipe, a milk river jump,
## giant lollipops and cupcake towers. Also places the candy to collect.

const RADIUS := 72.0

const FROSTING := Color("#5fd3a0")
const OUTSIDE := Color("#f78fc0")
const CHOCOLATE := Color("#7b4a2e")
const CHOCOLATE_LIGHT := Color("#9a6340")
const MILK := Color("#f4fbff")
const PINK := Color("#ff8fc8")

## Stadium stands: wafer tiers stepping up and away from the fence.
const STANDS_START := RADIUS + 3.0
const TIERS := 6
const TIER_DEPTH := 2.4
const TIER_RISE := 1.6
const STAND_SEGMENTS := 64
const WAFER_A := Color("#6b2f8f")
const WAFER_B := Color("#4a2a1c")
const WAFER_TRIM := Color("#ff9ccf")

## The crowd bobs gently all the time and jumps when someone does a trick.
const CROWD_SHADER := """
shader_type spatial;
uniform float cheer = 0.0;
varying vec3 tint;
void vertex() {
	tint = COLOR.rgb;
	float phase = INSTANCE_CUSTOM.r * 6.2832;
	float bob = 0.06 * sin(TIME * 2.0 + phase);
	float hop = cheer * 0.9 * abs(sin(TIME * 9.0 + phase));
	VERTEX.y += bob + hop;
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.6;
}
"""

var spawn_points: Array[Transform3D] = []
var pickups: Array[Pickup] = []

var _crowd_mat: ShaderMaterial
var _cheer_tween: Tween


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_fence()
	_build_stands()
	_build_features()
	_place_pickups()
	for i in 4:
		var x := -6.0 + i * 4.0
		spawn_points.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.8, 30)))


# ---------------------------------------------------------------- sky & light

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3d9cff")
	sky_mat.sky_horizon_color = Color("#ffb8dc")
	sky_mat.ground_bottom_color = Color("#c46a9e")
	sky_mat.ground_horizon_color = Color("#ffb8dc")
	sky.sky_material = sky_mat
	env.sky = sky
	# Lighting is balanced so sun + fill on a flat, sunny surface adds up to
	# about 1.0. More than that blows bright candy colours out to white.
	# Fill is a soft neutral lilac (sky fill tinted every shadow bright cyan).
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6ddff")
	env.ambient_light_energy = 0.4
	# Sky reflections tinted every surface pale blue-white; candy is matte.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_color = Color("#fff1dd")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


# ---------------------------------------------------------------- ground

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 2, 400)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	ground.add_child(shape)
	Art.add(ground, Art.cylinder(RADIUS + 2.0, 0.2), FROSTING, Vector3(0, -0.1, 0))
	var outside := PlaneMesh.new()
	outside.size = Vector2(400, 400)
	Art.add(ground, outside, OUTSIDE, Vector3(0, -0.15, 0))
	# Sprinkles scattered on the frosting.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sprinkle := Art.box(Vector3(0.15, 0.06, 0.6))
	for i in 220:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (RADIUS - 2.0)
		var mi := Art.add(ground, sprinkle, Art.rainbow(i), Vector3(cos(a) * r, 0.02, sin(a) * r))
		mi.rotation.y = rng.randf() * TAU
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_fence() -> void:
	var fence := StaticBody3D.new()
	fence.name = "Fence"
	add_child(fence)
	var segments := 48
	var seg_len := TAU * RADIUS / segments + 0.5
	var wall := BoxShape3D.new()
	wall.size = Vector3(seg_len, 40, 2)
	var stripe := Art.cylinder(0.42, 0.5)
	for i in segments:
		var a := TAU * i / segments
		var dir := Vector3(cos(a), 0, sin(a))
		# Invisible tall wall so trucks can't jump out.
		var cs := CollisionShape3D.new()
		cs.shape = wall
		var mid_a := a + PI / segments
		cs.position = Vector3(cos(mid_a), 0, sin(mid_a)) * (RADIUS + 1.0) + Vector3.UP * 20
		cs.rotation.y = -mid_a + PI / 2.0
		fence.add_child(cs)
		# Candy cane post: stacked red and white bands with a hook on top.
		var post_pos := dir * RADIUS
		for j in 8:
			Art.add(fence, stripe, Color.WHITE if j % 2 == 0 else Color("#ff3b4f"), post_pos + Vector3.UP * (0.25 + j * 0.5))
		var hook := Art.add(fence, Art.torus(0.35, 0.8), Color("#ff3b4f"), post_pos + Vector3.UP * 4.0, Vector3(90, 0, 0))
		hook.rotation.y = -a
		# Pink ribbon between posts.
		var ribbon := Art.add(fence, Art.box(Vector3(seg_len - 0.8, 0.4, 0.2)), PINK, Vector3(cos(mid_a), 0, sin(mid_a)) * RADIUS + Vector3.UP * 2.0)
		ribbon.rotation.y = -mid_a + PI / 2.0


## Rings of wafer-cookie bleachers outside the fence, filled with a cheering
## gumdrop crowd. The dark tiers frame the bright arena so things stand out.
## Built with MultiMesh so hundreds of pieces stay cheap to draw.
func _build_stands() -> void:
	var stands := Node3D.new()
	stands.name = "Stands"
	add_child(stands)

	var tier_mesh := BoxMesh.new()
	tier_mesh.size = Vector3.ONE
	var tier_mat := StandardMaterial3D.new()
	tier_mat.vertex_color_use_as_albedo = true
	tier_mat.roughness = 0.8
	var tiers := _multimesh(stands, tier_mesh, TIERS * STAND_SEGMENTS * 2, tier_mat)

	_crowd_mat = ShaderMaterial.new()
	_crowd_mat.shader = Shader.new()
	_crowd_mat.shader.code = CROWD_SHADER
	var body_mesh := Art.sphere(0.6, 1.3)
	var eye_mesh := Art.sphere(0.17)
	var pupil_mesh := Art.sphere(0.09)
	var seats := TIERS * STAND_SEGMENTS * 2
	var bodies := _multimesh(stands, body_mesh, seats, _crowd_mat, true)
	var eyes := _multimesh(stands, eye_mesh, seats * 2, _crowd_mat, true)
	var pupils := _multimesh(stands, pupil_mesh, seats * 2, _crowd_mat, true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var n_tier := 0
	var n_fan := 0
	for t in TIERS:
		var r_in := STANDS_START + t * TIER_DEPTH
		var r_out := r_in + TIER_DEPTH
		var h := (t + 1) * TIER_RISE
		var chord := 2.0 * r_out * sin(PI / STAND_SEGMENTS) + 0.1
		var color := WAFER_A if t % 2 == 0 else WAFER_B
		for s in STAND_SEGMENTS:
			var a := TAU * (s + 0.5) / STAND_SEGMENTS
			var dir := Vector3(cos(a), 0, sin(a))
			# Faces the arena: local -Z points at the middle.
			var basis := Basis.looking_at(-dir, Vector3.UP)
			var mid := dir * (r_in + TIER_DEPTH / 2.0)
			var xf := Transform3D(basis.scaled_local(Vector3(chord, h, TIER_DEPTH)), mid + Vector3.UP * h / 2.0)
			tiers.multimesh.set_instance_transform(n_tier, xf)
			tiers.multimesh.set_instance_color(n_tier, color)
			n_tier += 1
			# Pink frosting trim along the front edge of each step.
			var trim := Transform3D(basis.scaled_local(Vector3(chord, 0.25, 0.3)),
					dir * (r_in + 0.15) + Vector3.UP * (h + 0.12))
			tiers.multimesh.set_instance_transform(n_tier, trim)
			tiers.multimesh.set_instance_color(n_tier, WAFER_TRIM)
			n_tier += 1
			# Two seats per segment, most of them filled.
			for k in 2:
				if rng.randf() < 0.2:
					continue
				var side := (k - 0.5) * chord * 0.5 + rng.randf_range(-0.2, 0.2)
				var pos := mid + basis.x * side + dir * rng.randf_range(-0.2, 0.3) + Vector3.UP * (h + 0.65)
				var phase := rng.randf()
				var custom := Color(phase, 0, 0, 0)
				var fan_basis := basis.rotated(Vector3.UP, rng.randf_range(-0.3, 0.3))
				bodies.multimesh.set_instance_transform(n_fan, Transform3D(fan_basis, pos))
				bodies.multimesh.set_instance_color(n_fan, Art.rainbow(rng.randi()))
				bodies.multimesh.set_instance_custom_data(n_fan, custom)
				for e in 2:
					var i := n_fan * 2 + e
					var eye_pos := pos + fan_basis * Vector3((e - 0.5) * 0.36, 0.25, -0.48)
					eyes.multimesh.set_instance_transform(i, Transform3D(fan_basis, eye_pos))
					eyes.multimesh.set_instance_color(i, Color.WHITE)
					eyes.multimesh.set_instance_custom_data(i, custom)
					var pupil_pos := eye_pos + fan_basis * Vector3(0, 0, -0.12)
					pupils.multimesh.set_instance_transform(i, Transform3D(fan_basis, pupil_pos))
					pupils.multimesh.set_instance_color(i, Color("#2a1a33"))
					pupils.multimesh.set_instance_custom_data(i, custom)
				n_fan += 1
	tiers.multimesh.visible_instance_count = n_tier
	bodies.multimesh.visible_instance_count = n_fan
	eyes.multimesh.visible_instance_count = n_fan * 2
	pupils.multimesh.visible_instance_count = n_fan * 2


func _multimesh(parent: Node3D, mesh: Mesh, count: int, material: Material, custom := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	parent.add_child(mmi)
	return mmi


## Make the crowd jump and cheer for a moment.
func cheer() -> void:
	if _crowd_mat == null:
		return
	if _cheer_tween:
		_cheer_tween.kill()
	_cheer_tween = create_tween()
	_cheer_tween.tween_method(_set_cheer, 1.0, 0.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _set_cheer(v: float) -> void:
	_crowd_mat.set_shader_parameter("cheer", v)


# ---------------------------------------------------------------- features

func _build_features() -> void:
	# Big gumdrop hill in the middle.
	_gumdrop_hill(Vector3(0, 0, 0), 9.0, 4.5, Color("#ff6fb5"))
	_gumdrop_hill(Vector3(28, 0, -18), 6.0, 2.5, Color("#ffd23f"))
	_gumdrop_hill(Vector3(-24, 0, 38), 6.0, 2.5, Color("#9b5cff"))
	_gumdrop_hill(Vector3(40, 0, 30), 5.0, 2.0, Color("#3ccf4e"))

	# Milk river with a jump over it.
	var river := StaticBody3D.new()
	add_child(river)
	Art.add(river, Art.box(Vector3(70, 0.12, 9)), MILK, Vector3(0, 0.02, -38))
	for x in [-20, 0, 20]:
		Art.add(river, Art.box(Vector3(2.2, 0.14, 0.5)), Color("#cfeaff"), Vector3(x + 4, 0.03, -36))
	_chocolate_ramp(Vector3(-8, 0, -27), 0.0, Vector3(8, 2.6, 8))
	_chocolate_ramp(Vector3(-8, 0, -49), 180.0, Vector3(8, 2.6, 8))
	_chocolate_ramp(Vector3(10, 0, -28), 0.0, Vector3(8, 1.8, 6))
	_chocolate_ramp(Vector3(10, 0, -48), 180.0, Vector3(8, 1.8, 6))

	# Kicker ramps scattered around.
	_chocolate_ramp(Vector3(30, 0, 10), 90.0, Vector3(6, 2.0, 6))
	_chocolate_ramp(Vector3(-28, 0, -20), -60.0, Vector3(6, 2.4, 7))
	_chocolate_ramp(Vector3(18, 0, 45), 160.0, Vector3(7, 3.2, 9))
	_chocolate_ramp(Vector3(48, 0, -8), 0.0, Vector3(6, 1.6, 5))
	_chocolate_ramp(Vector3(0, 0, 18), 0.0, Vector3(5, 1.2, 4))

	# Half-pipe along the left side.
	_half_pipe(Vector3(-46, 0, 8), 0.0, 16.0, 10.0, 6.0)

	# Giant lollipops around the edge and a few inside.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		_lollipop(Vector3(cos(a), 0, sin(a)) * 64.0, Art.rainbow(i), rng.randf_range(8, 12))
	_lollipop(Vector3(22, 0, -4), Color("#ff5e8a"), 9.0)
	_lollipop(Vector3(-14, 0, 14), Color("#4fb6ff"), 8.0)

	# Cupcake towers.
	_cupcake(Vector3(38, 0, -40), Color("#ff8fc8"))
	_cupcake(Vector3(-40, 0, -40), Color("#ffe14d"))
	_cupcake(Vector3(42, 0, 48), Color("#b07cff"))
	_cupcake(Vector3(-52, 0, 40), Color("#5ee07a"))


func _gumdrop_hill(pos: Vector3, radius: float, height: float, color: Color) -> void:
	# A sphere sunk into the ground so only a gentle dome sticks out.
	var center := pos + Vector3.UP * (height - radius)
	var body := StaticBody3D.new()
	body.position = center
	add_child(body)
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	cs.shape = sphere
	body.add_child(cs)
	var mesh := Art.sphere(radius)
	mesh.radial_segments = 48
	mesh.rings = 24
	Art.add(body, mesh, color)
	# Sugar sparkles on top.
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a) * 0.35, 0.94, sin(a) * 0.35).normalized()
		Art.add(body, Art.sphere(0.25), Color.WHITE, d * radius)


func _chocolate_ramp(pos: Vector3, yaw_deg: float, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw_deg
	add_child(body)
	var w := size.x
	var h := size.y
	var l := size.z
	var pts := PackedVector3Array([
		Vector3(-w / 2, 0, l / 2), Vector3(w / 2, 0, l / 2),
		Vector3(-w / 2, h, -l / 2), Vector3(w / 2, h, -l / 2),
		Vector3(-w / 2, 0, -l / 2), Vector3(w / 2, 0, -l / 2),
	])
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	body.add_child(cs)
	Art.add(body, _wedge_mesh(w, h, l), CHOCOLATE)
	# Chocolate bar squares on the slope.
	var slope_len := sqrt(l * l + h * h)
	var angle := atan2(h, l)
	var rows := maxi(2, int(slope_len / 2.0))
	for r in rows:
		for c in 2:
			var t := (r + 0.5) / rows
			var p := Vector3((c - 0.5) * w * 0.5, h * t + 0.06, l / 2 - l * t)
			var sq := Art.add(body, Art.box(Vector3(w * 0.42, 0.12, slope_len / rows * 0.8)), CHOCOLATE_LIGHT, p)
			sq.rotation.x = angle


## Wedge rising toward -Z. Triangles wound clockwise for Godot front faces.
func _wedge_mesh(w: float, h: float, l: float) -> ArrayMesh:
	var A := Vector3(-w / 2, 0, l / 2)
	var B := Vector3(w / 2, 0, l / 2)
	var C := Vector3(-w / 2, h, -l / 2)
	var D := Vector3(w / 2, h, -l / 2)
	var E := Vector3(-w / 2, 0, -l / 2)
	var F := Vector3(w / 2, 0, -l / 2)
	var tris := [A, C, D, A, D, B, F, D, C, F, C, E, E, C, A, B, D, F]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for v in tris:
		st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Two curved ramps facing each other. Runs along local X; walls rise toward ±Z.
func _half_pipe(pos: Vector3, yaw_deg: float, width: float, flat: float, radius: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw_deg
	add_child(body)
	var segs := 9
	var max_angle := deg_to_rad(80.0)
	var color := Color("#ff7fbf")
	for side in [-1.0, 1.0]:
		for i in segs:
			var a0 := max_angle * i / segs
			var a1 := max_angle * (i + 1) / segs
			var p0 := Vector3(0, radius - radius * cos(a0), radius * sin(a0))
			var p1 := Vector3(0, radius - radius * cos(a1), radius * sin(a1))
			var mid := (p0 + p1) / 2.0
			var chord := p0.distance_to(p1) + 0.05
			var am := (a0 + a1) / 2.0
			var n_out := Vector3(0, -cos(am), sin(am))
			var center := mid + n_out * 0.3
			center.z += flat / 2.0
			var xf := Transform3D(Basis(Vector3.RIGHT, -am), center)
			if side < 0:
				xf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * xf
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(width, 0.6, chord)
			cs.shape = box
			cs.transform = xf
			body.add_child(cs)
			var mi := Art.add(body, Art.box(box.size), color if i % 2 == 0 else Color("#ffb3d9"))
			mi.transform = xf
		# Pink frosting lip along the top edge.
		var lip_pos := Vector3(0, radius - radius * cos(max_angle) + 0.4, (flat / 2.0 + radius * sin(max_angle) + 0.3) * side)
		Art.add(body, Art.cylinder(0.45, width), Color("#ff6fb5"), lip_pos, Vector3(0, 0, 90))


func _lollipop(pos: Vector3, color: Color, height: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = height
	cs.shape = cyl
	cs.position = Vector3.UP * height / 2.0
	body.add_child(cs)
	Art.add(body, Art.cylinder(0.4, height), Color.WHITE, Vector3.UP * height / 2.0)
	var candy := Node3D.new()
	candy.position = Vector3.UP * (height + 2.0)
	candy.rotation.y = randf() * TAU
	body.add_child(candy)
	Art.add(candy, Art.cylinder(3.0, 0.7), color, Vector3.ZERO, Vector3(90, 0, 0))
	Art.add(candy, Art.torus(1.6, 2.1), Color.WHITE, Vector3.ZERO, Vector3(90, 0, 0))
	Art.add(candy, Art.torus(0.4, 0.8), Color.WHITE, Vector3.ZERO, Vector3(90, 0, 0))


func _cupcake(pos: Vector3, frosting: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 4.0
	cyl.height = 7.0
	cs.shape = cyl
	cs.position = Vector3.UP * 3.5
	body.add_child(cs)
	Art.add(body, Art.cylinder(3.2, 3.5, 4.0), Color("#ffe8b0"), Vector3.UP * 1.75)
	for i in 12:
		var a := TAU * i / 12.0
		var ridge := Art.add(body, Art.box(Vector3(0.3, 3.5, 0.3)), Color("#f5c97a"), Vector3(cos(a) * 3.55, 1.75, sin(a) * 3.55))
		ridge.rotation.y = -a
	var top := Art.add(body, Art.sphere(4.2), frosting, Vector3.UP * 4.5)
	top.scale = Vector3(1.0, 0.65, 1.0)
	Art.add(body, Art.sphere(1.6), frosting.lightened(0.3), Vector3.UP * 7.0)
	Art.add(body, Art.sphere(0.8), Color("#ff2244"), Vector3.UP * 8.8)


# ---------------------------------------------------------------- candy

func _place_pickups() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	# A ring of gumdrops to follow around the arena.
	for i in 24:
		var a := TAU * i / 24.0
		_add_pickup(Pickup.Kind.GUMDROP, Vector3(cos(a) * 55.0, 1.2, sin(a) * 55.0), Art.rainbow(i))
	# Gumdrops scattered around.
	for i in 16:
		var a := rng.randf() * TAU
		var r := rng.randf_range(14.0, 50.0)
		_add_pickup(Pickup.Kind.GUMDROP, Vector3(cos(a) * r, 1.2, sin(a) * r), Art.rainbow(i + 3))
	# Wrapped candies near the ramps and hills.
	for p in [Vector3(30, 1.2, 4), Vector3(-26, 1.2, -14), Vector3(18, 1.2, 38), Vector3(48, 1.2, -2),
			Vector3(28, 3.5, -18), Vector3(-24, 3.5, 38), Vector3(40, 3.0, 30), Vector3(-46, 1.2, 8)]:
		_add_pickup(Pickup.Kind.WRAPPED, p, Art.rainbow(rng.randi()))
	# Lollipops up in the air: only reachable by jumping!
	for p in [Vector3(-8, 6.5, -38), Vector3(10, 5.5, -38), Vector3(0, 7.0, 0), Vector3(-46, 8.5, -2),
			Vector3(-46, 8.5, 18), Vector3(18, 7.5, 52)]:
		_add_pickup(Pickup.Kind.LOLLIPOP, p, Art.rainbow(rng.randi()))


func _add_pickup(kind: Pickup.Kind, pos: Vector3, color: Color) -> void:
	var p := Pickup.new().setup(kind, color)
	p.position = pos
	add_child(p)
	pickups.append(p)
