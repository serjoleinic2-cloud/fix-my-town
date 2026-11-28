extends RefCounted

## Non-uniform mist that closes the world behind the four regional campuses.
## It is a ring around the whole region: clear inside, thickening outwards,
## then solid fog colour to the horizon, so no world edge is ever visible.
class_name RegionalFog

const FOG_COLOR := Color(0.80, 0.86, 0.84)
const SEGMENTS := 160
const BANDS := 9
const BAND_WIDTH := 16.0
const OUTER_RADIUS := 1400.0

static func hash01(a: int, b: int) -> float:
	var h := (a * 374761393 + b * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10000) / 10000.0

# Distance from the region centre where the last campus (grown by a margin) ends
# in this direction, so the mist starts behind every location.
static func clear_radius(angle: float, rects: Array, margin: float) -> float:
	var direction := Vector2(cos(angle), sin(angle))
	var result := 90.0
	var r := 60.0
	while r < 330.0:
		var point := direction * r
		for rect: Rect2 in rects:
			if rect.grow(margin).has_point(point):
				result = maxf(result, r)
		r += 2.0
	return result

static func build(parent: Node3D, rects: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "RegionalHorizonFog"
	parent.add_child(root)
	# Open land under everything: the city grid is only part of the world.
	var land := MeshInstance3D.new()
	var land_mesh := BoxMesh.new()
	land_mesh.size = Vector3(2600, 0.6, 2600)
	land.mesh = land_mesh
	var land_material := StandardMaterial3D.new()
	land_material.albedo_color = Color("607e4c")
	land.material_override = land_material
	land.name = "OpenLand"
	land.position.y = -0.45
	root.add_child(land)
	var radii: Array[float] = []
	for i in range(SEGMENTS):
		var angle := TAU * float(i) / float(SEGMENTS)
		# Smooth, uneven starting radius: slow waves plus per-segment noise.
		var wave := sin(angle * 3.0 + 0.7) * 6.0 + sin(angle * 7.0) * 3.5
		radii.append(clear_radius(angle, rects, 10.0) + 6.0 + wave + hash01(i, 3) * 5.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(SEGMENTS):
		var j := (i + 1) % SEGMENTS
		for band in range(BANDS + 1):
			var r0 := radii[i] + float(band) * BAND_WIDTH
			var r1 := radii[j] + float(band) * BAND_WIDTH
			var last := band == BANDS
			var r0b := OUTER_RADIUS if last else radii[i] + float(band + 1) * BAND_WIDTH
			var r1b := OUTER_RADIUS if last else radii[j] + float(band + 1) * BAND_WIDTH
			var a0 := smoothstep(0.0, 1.0, float(band) / float(BANDS)) * (0.88 + 0.12 * hash01(i, band))
			var a1 := 1.0 if last else smoothstep(0.0, 1.0, float(band + 1) / float(BANDS)) * (0.88 + 0.12 * hash01(i, band + 1))
			var ang_i := TAU * float(i) / float(SEGMENTS)
			var ang_j := TAU * float(j) / float(SEGMENTS)
			var p00 := Vector3(cos(ang_i) * r0, 0, sin(ang_i) * r0)
			var p10 := Vector3(cos(ang_j) * r1, 0, sin(ang_j) * r1)
			var p01 := Vector3(cos(ang_i) * r0b, 0, sin(ang_i) * r0b)
			var p11 := Vector3(cos(ang_j) * r1b, 0, sin(ang_j) * r1b)
			var c0 := Color(1, 1, 1, a0)
			var c1 := Color(1, 1, 1, a1)
			for tri in [[p00, c0, p01, c1, p10, c0], [p10, c0, p01, c1, p11, c1]]:
				for k in range(3):
					tool.set_color(tri[k * 2 + 1])
					tool.add_vertex(tri[k * 2])
	var ring := MeshInstance3D.new()
	ring.name = "MistRing"
	tool.generate_normals()
	ring.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = FOG_COLOR
	ring.material_override = material
	ring.set_meta("is_ring", true)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 2.2
	root.add_child(ring)
	# Drifting mist clouds in the band, so the fog edge is alive and uneven.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.85))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var puffs := Node3D.new()
	puffs.name = "MistPuffs"
	root.add_child(puffs)
	for n in range(46):
		var angle := TAU * (float(n) + hash01(n, 9)) / 46.0
		var index := int(angle / TAU * float(SEGMENTS)) % SEGMENTS
		var radius: float = radii[index] + 6.0 + hash01(n, 5) * float(BANDS) * BAND_WIDTH * 0.55
		var quad := MeshInstance3D.new()
		var plane := QuadMesh.new()
		var size := 34.0 + hash01(n, 7) * 40.0
		plane.size = Vector2(size * 1.5, size)
		quad.mesh = plane
		var puff_material := StandardMaterial3D.new()
		puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff_material.albedo_texture = texture
		puff_material.albedo_color = Color(FOG_COLOR.lightened(0.18), 0.75)
		puff_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material_override = puff_material
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quad.rotation_degrees = Vector3(-90, hash01(n, 11) * 180.0, 0)
		quad.position = Vector3(cos(angle) * radius, 2.6 + hash01(n, 13) * 0.8, sin(angle) * radius)
		quad.set_meta("drift_origin", quad.position)
		quad.set_meta("drift_phase", hash01(n, 17) * TAU)
		puffs.add_child(quad)
	return root

static func set_tint(root: Node3D, color: Color) -> void:
	if root == null:
		return
	var ring := root.get_node_or_null("MistRing") as MeshInstance3D
	if ring != null:
		(ring.material_override as StandardMaterial3D).albedo_color = color
	var puffs := root.get_node_or_null("MistPuffs")
	if puffs != null:
		for quad in puffs.get_children():
			((quad as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(color.lightened(0.18), 0.75)

static func animate(root: Node3D, time: float) -> void:
	if root == null:
		return
	var puffs := root.get_node_or_null("MistPuffs")
	if puffs == null:
		return
	for quad in puffs.get_children():
		var origin: Vector3 = quad.get_meta("drift_origin")
		var phase: float = quad.get_meta("drift_phase")
		quad.position = origin + Vector3(sin(time * 0.05 + phase) * 7.0, 0, cos(time * 0.04 + phase) * 5.0)


# ------------------------------------------------------------ open forest
# The wild land between the campuses is wooded like the city's own forest
# cells, so the campuses read as clearings in one continuous forest.

static func forest_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := Color("78634a")
	var green := Color.WHITE
	_prism(surface, 0.0, 1.5, 0.17, 0.14, 5, trunk)
	_cone(surface, 1.0, 2.1, 1.15, 0.0, 6, green)
	_cone(surface, 1.9, 2.0, 0.9, 0.0, 6, green.darkened(0.05))
	_cone(surface, 2.7, 1.9, 0.65, 0.0, 6, green.darkened(0.1))
	surface.generate_normals()
	var mesh := surface.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	return mesh

static func _cone(surface: SurfaceTool, y0: float, height: float, radius: float, top_radius: float, segments: int, color: Color) -> void:
	for index in range(segments):
		var a := TAU * float(index) / float(segments)
		var b := TAU * float(index + 1) / float(segments)
		var p := Vector3(cos(a) * radius, y0, sin(a) * radius)
		var q := Vector3(cos(b) * radius, y0, sin(b) * radius)
		var apex := Vector3(0, y0 + height, 0)
		for vertex in [p, q, apex]:
			surface.set_color(color)
			surface.add_vertex(vertex)

static func _prism(surface: SurfaceTool, y0: float, height: float, radius: float, top_radius: float, segments: int, color: Color) -> void:
	for index in range(segments):
		var a := TAU * float(index) / float(segments)
		var b := TAU * float(index + 1) / float(segments)
		var p0 := Vector3(cos(a) * radius, y0, sin(a) * radius)
		var q0 := Vector3(cos(b) * radius, y0, sin(b) * radius)
		var p1 := Vector3(cos(a) * top_radius, y0 + height, sin(a) * top_radius)
		var q1 := Vector3(cos(b) * top_radius, y0 + height, sin(b) * top_radius)
		for vertex in [p0, q0, p1, q0, q1, p1]:
			surface.set_color(color)
			surface.add_vertex(vertex)

# points: Array of {"pos": Vector3, "scale": float, "tint": Color, "yaw": float}
static func build_forest(parent: Node3D, points: Array) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = forest_mesh()
	multi.instance_count = points.size()
	for index in range(points.size()):
		var entry: Dictionary = points[index]
		var basis := Basis(Vector3.UP, float(entry.yaw)).scaled(Vector3.ONE * float(entry.scale))
		multi.set_instance_transform(index, Transform3D(basis, entry.pos))
		multi.set_instance_color(index, entry.tint)
	var instance := MultiMeshInstance3D.new()
	instance.name = "RegionalForest"
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
