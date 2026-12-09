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

# Per-segment distance past which no trees are planted: trees stand taller than
# the ground mist, so anything inside the dense part of the fog would poke
# through it and only cost performance.
const FOREST_DEPTH := 46.0
static func forest_limits(rects: Array) -> PackedFloat32Array:
	var limits := PackedFloat32Array()
	for i in range(SEGMENTS):
		var angle := TAU * float(i) / float(SEGMENTS)
		var wave := sin(angle * 3.0 + 0.7) * 6.0 + sin(angle * 7.0) * 3.5
		limits.append(clear_radius(angle, rects, 10.0) + 6.0 + wave + FOREST_DEPTH)
	return limits

static func build(parent: Node3D, rects: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "RegionalHorizonFog"
	root.add_to_group("perf_fog")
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
	# The open land is the world's floor, so it is not part of the fog toggle:
	# hiding the haze must never reveal bare edges or gaps.
	var old_land := parent.get_node_or_null("OpenLand")
	if old_land != null:
		old_land.queue_free()
	parent.add_child(land)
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
	# One shared material and about half the puffs: these are huge alpha quads,
	# so overdraw (not vertex count) is what costs frame time on a phone.
	var puff_material := StandardMaterial3D.new()
	puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_material.albedo_texture = texture
	puff_material.albedo_color = Color(FOG_COLOR.lightened(0.18), 0.75)
	puff_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n in range(24):
		var angle := TAU * (float(n) + hash01(n, 9)) / 24.0
		var index := int(angle / TAU * float(SEGMENTS)) % SEGMENTS
		var radius: float = radii[index] + 6.0 + hash01(n, 5) * float(BANDS) * BAND_WIDTH * 0.55
		var quad := MeshInstance3D.new()
		var plane := QuadMesh.new()
		var size := 34.0 + hash01(n, 7) * 40.0
		plane.size = Vector2(size * 1.5, size)
		quad.mesh = plane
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
			break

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
# Camera-facing 2D trees (one MultiMesh per species). Cheap on a phone and
# gives spruce, pine, birch, broadleaf and shrubs without 3D geometry.

const SPECIES := {
	"spruce": {"size": Vector2(3.4, 6.4), "px": Vector2i(96, 160)},
	"pine": {"size": Vector2(3.4, 7.4), "px": Vector2i(96, 176)},
	"birch": {"size": Vector2(3.0, 6.4), "px": Vector2i(80, 160)},
	"broadleaf": {"size": Vector2(4.6, 5.6), "px": Vector2i(120, 140)},
	"bush": {"size": Vector2(2.4, 1.7), "px": Vector2i(72, 52)},
}

static func _blob(image: Image, cx: float, cy: float, rx: float, ry: float, color: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in range(maxi(0, int(cy - ry)), mini(image.get_height(), int(cy + ry) + 1)):
		for x in range(maxi(0, int(cx - rx)), mini(image.get_width(), int(cx + rx) + 1)):
			var dx := (float(x) - cx) / rx
			var dy := (float(y) - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				var shade := (-dx * 0.5 - dy * 0.6) * 0.16 + rng.randf_range(-0.04, 0.04)
				image.set_pixel(x, y, color.lightened(shade) if shade > 0.0 else color.darkened(-shade))

static func _tier(image: Image, cx: float, top: float, base: float, half: float, color: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for y in range(int(top), int(base) + 1):
		var u := (float(y) - top) / maxf(1.0, base - top)
		var width := half * u
		for x in range(int(cx - width), int(cx + width) + 1):
			if x < 0 or x >= image.get_width() or y < 0 or y >= image.get_height():
				continue
			var side := (float(x) - cx) / maxf(1.0, half)
			var shade := -side * 0.18 + rng.randf_range(-0.04, 0.04) + (0.06 if u < 0.35 else 0.0)
			image.set_pixel(x, y, color.lightened(shade) if shade > 0.0 else color.darkened(-shade))

static func _rect(image: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	for y in range(maxi(0, y0), mini(image.get_height(), y1)):
		for x in range(maxi(0, x0), mini(image.get_width(), x1)):
			image.set_pixel(x, y, color)

static var texture_cache := {}

static func species_texture(kind: String, variant: int) -> ImageTexture:
	var cache_key := "%s:%d" % [kind, variant]
	if texture_cache.has(cache_key):
		return texture_cache[cache_key]
	var info: Dictionary = SPECIES[kind]
	var px: Vector2i = info.px
	var image := Image.create(px.x, px.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var cx := float(px.x) * 0.5
	var h := float(px.y)
	var shift := float(variant) * 0.03
	match kind:
		"spruce":
			var green := Color(0.17 + shift, 0.36 + shift, 0.22)
			_rect(image, int(cx) - 4, int(h) - 22, int(cx) + 4, int(h), Color("5a4630"))
			for tier in range(5):
				var top := 6.0 + float(tier) * 26.0
				_tier(image, cx, top, top + 44.0, 16.0 + float(tier) * 7.0, green, variant * 11 + tier)
		"pine":
			_rect(image, int(cx) - 4, 40, int(cx) + 4, px.y, Color("7a4e32"))
			_rect(image, int(cx) - 1, 40, int(cx) + 2, px.y, Color("8f5f3c"))
			var pine_green := Color(0.30 + shift, 0.50 + shift, 0.24)
			_blob(image, cx - 14.0, 44.0, 22.0, 11.0, pine_green.darkened(0.1), variant + 3)
			_blob(image, cx + 12.0, 30.0, 24.0, 12.0, pine_green, variant + 5)
			_blob(image, cx - 4.0, 16.0, 26.0, 13.0, pine_green.lightened(0.05), variant + 7)
		"birch":
			_rect(image, int(cx) - 4, 60, int(cx) + 4, px.y, Color("ecebe2"))
			for mark in range(7):
				_rect(image, int(cx) - 4, 70 + mark * 12, int(cx) - 4 + 2 + mark % 3, 72 + mark * 12, Color("2f2f2a"))
			var leaf := Color(0.40 + shift, 0.60 + shift, 0.26)
			_blob(image, cx, 50.0, 28.0, 36.0, leaf.darkened(0.08), variant + 1)
			_blob(image, cx - 8.0, 38.0, 20.0, 24.0, leaf, variant + 2)
			_blob(image, cx + 12.0, 62.0, 14.0, 16.0, leaf.darkened(0.04), variant + 4)
		"broadleaf":
			_rect(image, int(cx) - 6, 80, int(cx) + 6, px.y, Color("6b4a2b"))
			var crown := Color(0.28 + shift, 0.52 + shift, 0.24)
			_blob(image, cx - 22.0, 66.0, 34.0, 32.0, crown.darkened(0.1), variant + 1)
			_blob(image, cx + 24.0, 64.0, 32.0, 30.0, crown.darkened(0.05), variant + 2)
			_blob(image, cx, 40.0, 38.0, 34.0, crown, variant + 3)
		"bush":
			var shrub := Color(0.30 + shift, 0.50 + shift, 0.26)
			_blob(image, cx - 14.0, 34.0, 20.0, 15.0, shrub.darkened(0.08), variant + 1)
			_blob(image, cx + 14.0, 32.0, 21.0, 16.0, shrub, variant + 2)
			_blob(image, cx, 24.0, 20.0, 15.0, shrub.lightened(0.06), variant + 3)
			if variant % 2 == 1:
				for berry in range(5):
					image.set_pixel(18 + berry * 9, 26 + (berry * 7) % 14, Color("d9534f"))
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	texture_cache[cache_key] = result
	return result

# Single camera-facing tree for decorative uses (Art.tree).
static func tree_sprite(parent: Node3D, pos: Vector3, size_value: float, pine: bool, tint: int) -> void:
	var kinds := ["broadleaf", "birch", "pine", "broadleaf"]
	var kind: String = "spruce" if pine else kinds[posmod(tint, kinds.size())]
	var info: Dictionary = SPECIES[kind]
	var px: Vector2i = info.px
	var size: Vector2 = info.size
	var sprite := Sprite3D.new()
	sprite.texture = species_texture(kind, posmod(tint, 3))
	sprite.pixel_size = size.x / float(px.x)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.shaded = true
	sprite.centered = true
	sprite.offset = Vector2(0, float(px.y) * 0.5)
	sprite.position = pos
	sprite.scale = Vector3.ONE * size_value * 0.8
	parent.add_child(sprite)

# points: Array of {"kind", "variant", "pos", "scale", "tint"}
static func build_forest(parent: Node3D, points: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "RegionalForest"
	root.add_to_group("perf_trees")
	parent.add_child(root)
	var groups := {}
	for entry in points:
		var key := "%s:%d" % [entry.kind, entry.variant]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(entry)
	for key: String in groups:
		var list: Array = groups[key]
		var kind: String = list[0].kind
		var info: Dictionary = SPECIES[kind]
		var size: Vector2 = info.size
		var quad := QuadMesh.new()
		quad.size = size
		quad.center_offset = Vector3(0, size.y * 0.5, 0)
		var material := StandardMaterial3D.new()
		material.albedo_texture = species_texture(kind, int(list[0].variant))
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.5
		material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		material.billboard_keep_scale = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 1.0
		quad.material = material
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = quad
		multi.instance_count = list.size()
		for index in range(list.size()):
			var entry: Dictionary = list[index]
			multi.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(entry.scale)), entry.pos))
			multi.set_instance_color(index, entry.tint)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
	return root
