class_name Art
extends RefCounted
## Helpers for building bright, toy-like 3D art out of simple shapes.

static var _mat_cache := {}


static func mat(color: Color, glow := 0.0, rough := 0.6) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), glow, rough]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mat_cache[key] = m
	return m


## Adds a MeshInstance3D with the given mesh and color under parent.
static func add(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, glow)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func sphere(radius: float, height := -1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0 if height < 0.0 else height
	m.radial_segments = 24
	m.rings = 12
	return m


static func cylinder(radius: float, height: float, top_radius := -1.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top_radius < 0.0 else top_radius
	m.height = height
	m.radial_segments = 24
	return m


static func cone(radius: float, height: float) -> CylinderMesh:
	return cylinder(radius, height, 0.0)


static func prism(size: Vector3, left_to_right := 0.5) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	m.left_to_right = left_to_right
	return m


static func torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	return m


## A flat, double-sided shape from 2D outline points (in the XY plane).
## Uses a triangle fan from the centroid, so outlines should be star-shaped.
static func flat_shape(points: PackedVector2Array) -> ArrayMesh:
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var verts := PackedVector3Array()
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		verts.append(Vector3(center.x, center.y, 0))
		verts.append(Vector3(a.x, a.y, 0))
		verts.append(Vector3(b.x, b.y, 0))
		# back face
		verts.append(Vector3(center.x, center.y, 0))
		verts.append(Vector3(b.x, b.y, 0))
		verts.append(Vector3(a.x, a.y, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func star_points(outer: float, inner: float, tips := 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in tips * 2:
		var r := outer if i % 2 == 0 else inner
		var a := PI / 2.0 + i * PI / tips
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


static func heart_points(size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
		pts.append(Vector2(x, y + 2.0) * size / 32.0)
	return pts


static func flame_points(length: float, height: float) -> PackedVector2Array:
	# A flame licking toward -X (backwards along the truck).
	return PackedVector2Array([
		Vector2(length * 0.5, 0.0),
		Vector2(length * 0.3, height * 0.45),
		Vector2(-length * 0.05, height * 0.3),
		Vector2(-length * 0.2, height * 0.55),
		Vector2(-length * 0.5, height * 0.15),
		Vector2(-length * 0.25, 0.0),
		Vector2(-length * 0.5, -height * 0.2),
		Vector2(-length * 0.15, -height * 0.4),
		Vector2(length * 0.3, -height * 0.4),
	])


static func rainbow(i: int) -> Color:
	const C := [Color("#ff5e8a"), Color("#ffa63f"), Color("#ffe14d"), Color("#5ee07a"), Color("#4fb6ff"), Color("#b07cff")]
	return C[posmod(i, C.size())]
