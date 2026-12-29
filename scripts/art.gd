extends RefCounted

static var materials: Dictionary = {}
static var cube: BoxMesh
static var crown_mesh: ArrayMesh
static var cylinders: Dictionary = {}
# Night lighting: glow parts are hidden by day and switched on by main.gd.
static var night_on: bool = false
static var lamps_on: bool = false
static var glow_materials: Dictionary = {}

static func glow_material(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var key := color.to_html() + ":" + str(alpha)
	if not glow_materials.has(key):
		var value := StandardMaterial3D.new()
		value.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		value.albedo_color = Color(color.r, color.g, color.b, alpha)
		value.emission_enabled = true
		value.emission = color
		value.emission_energy_multiplier = 1.4
		if alpha < 1.0:
			value.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow_materials[key] = value
	return glow_materials[key]

# A glowing part. group "night_glow" follows the night, "night_lamps" also needs power.
static func glow(parent: Node3D, pos: Vector3, size_value: Vector3, color: Color, alpha: float = 1.0, group: String = "night_glow") -> MeshInstance3D:
	var item := box(parent, pos, size_value, color)
	item.material_override = glow_material(color, alpha)
	item.set_meta("dynamic", true)
	item.add_to_group(group)
	item.visible = lamps_on if group == "night_lamps" else night_on
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item

static func material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not materials.has(key):
		var value := StandardMaterial3D.new()
		value.albedo_color = Color.from_hsv(color.h, color.s * (0.9 if color.r > color.g * 1.15 and color.g > color.b else 0.65), color.v).srgb_to_linear()
		value.roughness = 0.9
		materials[key] = value
	return materials[key]

static func box(parent: Node3D, pos: Vector3, size_value: Vector3, color: Color) -> MeshInstance3D:
	if cube == null:
		cube = BoxMesh.new()
	var item := MeshInstance3D.new()
	item.mesh = cube
	item.material_override = material(color)
	item.position = pos
	item.scale = size_value
	parent.add_child(item)
	return item

static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, top_ratio: float = 1.0, segments: int = 12) -> MeshInstance3D:
	var key := str(top_ratio) + ":" + str(segments)
	if not cylinders.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top_ratio
		mesh.bottom_radius = 1
		mesh.height = 1
		mesh.radial_segments = segments
		cylinders[key] = mesh
	var item := MeshInstance3D.new()
	item.mesh = cylinders[key]
	item.material_override = material(color)
	item.position = pos
	item.scale = Vector3(radius, height, radius)
	parent.add_child(item)
	return item

static func sphere(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	item.mesh = mesh
	item.material_override = material(color)
	item.position = pos
	parent.add_child(item)
	return item

static func triangles(parent: Node3D, vertices: PackedVector3Array, color: Color) -> MeshInstance3D:
	var normals := PackedVector3Array()
	for i in range(0, vertices.size(), 3):
		var normal := (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i]).normalized()
		for j in range(3):
			normals.append(normal)
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var item := MeshInstance3D.new()
	item.mesh = mesh
	var mat := material(color).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	item.material_override = mat
	parent.add_child(item)
	return item

static func tree(parent: Node3D, pos: Vector3, size_value: float = 1.0, pine: bool = false, tint: int = 0) -> void:
	# Trees are camera-facing 2D sprites everywhere (cheap and varied by species).
	RegionalFog.tree_sprite(parent, pos, size_value, pine, tint)

static func hedge(parent: Node3D, pos: Vector3, size_value: Vector3) -> void:
	box(parent, pos, size_value, Color("66864a"))
	box(parent, pos + Vector3(0, size_value.y * 0.5, 0), Vector3(size_value.x * 0.85, 0.18, size_value.z * 0.85), Color("7e9b53"))

static func bench(parent: Node3D, pos: Vector3, angle: float = 0, scale_value: float = 1.0) -> Node3D:
	var node := Node3D.new()
	node.name = "ParkBench"
	node.position = pos
	node.rotation.y = angle
	node.scale = Vector3.ONE * scale_value
	parent.add_child(node)
	for x in [-0.65, 0.65]:
		box(node, Vector3(x, 0.36, 0), Vector3(0.1, 0.72, 0.5), Color("4d6254"))
	for z in [-0.22, 0.02, 0.26]:
		box(node, Vector3(0, 0.65, z), Vector3(1.7, 0.1, 0.17), Color("aa8756"))
	box(node, Vector3(0, 1.1, -0.3), Vector3(1.7, 0.38, 0.12), Color("aa8756"))
	return node

static func lamp(parent: Node3D, pos: Vector3, pole_height: float = 6.2, angle: float = 0.0, group: String = "night_glow", with_pool: bool = true) -> Node3D:
	var node := Node3D.new()
	node.name = "StreetLamp"
	node.position = pos
	node.rotation.y = angle
	parent.add_child(node)
	cylinder(node, Vector3(0, pole_height * 0.5, 0), 0.065, pole_height, Color("56646a"), 1, 7)
	box(node, Vector3(0.35, pole_height, 0), Vector3(0.72, 0.13, 0.16), Color("58666c"))
	box(node, Vector3(0.62, pole_height - 0.08, 0), Vector3(0.34, 0.16, 0.3), Color("edf0dc"))
	glow(node, Vector3(0.62, pole_height - 0.2, 0), Vector3(0.3, 0.08, 0.26), Color("ffe6a0"), 1.0, group)
	# One soft light pool on the ground: a wide ambient circle around the pole
	# plus a brighter lobe in front of the lamp head (the arm points along +x).
	# A single baked quad keeps overdraw and draw calls low on phones.
	if LIGHT_POOLS and with_pool:
		light_pool(node, Vector3(POOL_CENTER_X, 0.235 - pos.y, 0), group)
	return node

# Set to false to measure the cost of the night light pools on a device.
const LIGHT_POOLS := true
const POOL_SIZE := Vector2(10.6, 7.0)
const POOL_CENTER_X := 0.7
static var pool_mesh: QuadMesh
static var pool_material: StandardMaterial3D
static var pool_texture_cache: ImageTexture

static func pool_texture() -> ImageTexture:
	if pool_texture_cache == null:
		var width := 64
		var height := 44
		var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
		for y in range(height):
			for x in range(width):
				var local_x := ((x + 0.5) / width - 0.5) * POOL_SIZE.x + POOL_CENTER_X
				var local_z := ((y + 0.5) / height - 0.5) * POOL_SIZE.y
				var ambient := clampf(1.0 - Vector2(local_x - 0.2, local_z).length() / 3.45, 0.0, 1.0)
				var front := clampf(1.0 - Vector2((local_x - 2.1) / 3.3, local_z / 2.2).length(), 0.0, 1.0)
				ambient = ambient * ambient * (3.0 - 2.0 * ambient) * 0.5
				front = front * front * (3.0 - 2.0 * front) * 0.75
				var alpha := 1.0 - (1.0 - ambient) * (1.0 - front)
				image.set_pixel(x, y, Color(1, 1, 1, alpha))
		pool_texture_cache = ImageTexture.create_from_image(image)
	return pool_texture_cache

static func light_pool(parent: Node3D, pos: Vector3, group: String) -> MeshInstance3D:
	if pool_mesh == null:
		pool_mesh = QuadMesh.new()
		pool_mesh.size = POOL_SIZE
		pool_mesh.orientation = PlaneMesh.FACE_Y
		pool_material = StandardMaterial3D.new()
		pool_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pool_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pool_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pool_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		pool_material.albedo_texture = pool_texture()
		pool_material.albedo_color = Color(1.0, 0.86, 0.5, 0.52)
	var item := MeshInstance3D.new()
	item.add_to_group("perf_pools")
	item.mesh = pool_mesh
	item.material_override = pool_material
	item.position = pos
	item.set_meta("dynamic", true)
	item.add_to_group(group)
	item.visible = lamps_on if group == "night_lamps" else night_on
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

static var window_material: StandardMaterial3D

# Lit windows for a building, merged into one mesh (a single draw call).
# boxes: [{"center": Vector3, "size": Vector3, "floors": int}], windows are
# placed on the four walls of each box and a share of them (ratio) is lit.
static func night_windows(parent: Node3D, boxes: Array, cols: int, seed_value: int, ratio: float = 0.6, color: Color = Color("ffd98a")) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for box_index in range(boxes.size()):
		var spec: Dictionary = boxes[box_index]
		var center: Vector3 = spec.center
		var size_value: Vector3 = spec.size
		var floors: int = int(spec.floors)
		for face in range(4):
			var along_x := face < 2
			var span := size_value.x if along_x else size_value.z
			var depth := size_value.z if along_x else size_value.x
			var sign_value := 1.0 if face % 2 == 0 else -1.0
			var wall_cols := maxi(1, cols if span > 3.0 else 1)
			for floor_index in range(floors):
				var y := center.y - size_value.y * 0.5 + (float(floor_index) + 0.5) * size_value.y / float(floors)
				for column in range(wall_cols):
					if absi(hash("%d:%d:%d:%d:%d" % [seed_value, box_index, face, floor_index, column])) % 100 >= int(ratio * 100.0):
						continue
					var u := -span * 0.5 + (float(column) + 0.5) * span / float(wall_cols)
					var half_w := span / float(wall_cols) * 0.22
					var half_h := size_value.y / float(floors) * 0.26
					var offset := depth * 0.5 + 0.04
					var points: Array[Vector3] = []
					for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						if along_x:
							points.append(Vector3(center.x + u + corner.x * half_w, y + corner.y * half_h, center.z + sign_value * offset))
						else:
							points.append(Vector3(center.x + sign_value * offset, y + corner.y * half_h, center.z + u + corner.x * half_w))
					for index in [0, 1, 2, 0, 2, 3]:
						surface.add_vertex(points[index])
					count += 1
	if count == 0:
		return null
	if window_material == null:
		window_material = StandardMaterial3D.new()
		window_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		window_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		window_material.albedo_color = color
		window_material.emission_enabled = true
		window_material.emission = color
		window_material.emission_energy_multiplier = 1.3
	var item := MeshInstance3D.new()
	item.mesh = surface.commit()
	item.material_override = window_material
	item.name = "NightWindows"
	item.set_meta("dynamic", true)
	item.add_to_group("night_glow")
	item.visible = night_on
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

static func fence(parent: Node3D, pos: Vector3, length: float, angle: float = 0) -> void:
	var node := Node3D.new()
	node.position = pos
	node.rotation.y = angle
	parent.add_child(node)
	box(node, Vector3(0, 0.45, 0), Vector3(length, 0.7, 0.12), Color("c4c2ac"))
	for i in range(int(length / 1.2) + 1):
		box(node, Vector3(-length / 2 + i * 1.2, 0.5, 0), Vector3(0.17, 1, 0.2), Color("d8d4bc"))

static func sign_text(parent: Node3D, pos: Vector3, text_value: String, size_value: int = 60) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.position = pos
	label.font_size = size_value
	label.pixel_size = 0.018
	label.outline_size = 0
	label.modulate = Color("fff9e6")
	parent.add_child(label)
	return label

# Объединение статичных примитивов снижает число вызовов отрисовки.
static func batch(parent: Node3D) -> void:
	var groups: Dictionary = {}
	for child in parent.find_children("*", "MeshInstance3D", true, false):
		if not is_instance_valid(child) or child.has_meta("dynamic"):
			continue
		var key := str(child.mesh.get_instance_id()) + ":" + str(child.material_override.get_instance_id())
		if not groups.has(key):
			groups[key] = {"mesh": child.mesh, "material": child.material_override, "transforms": [], "features": {}}
		groups[key].transforms.append(parent.global_transform.affine_inverse() * child.global_transform)
		var feature: String = str(child.get_meta("batch_feature", ""))
		if feature != "":
			groups[key].features[feature] = true
		child.get_parent().remove_child(child)
		child.free()
	for group in groups.values():
		var instance := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = group.mesh
		multi.instance_count = group.transforms.size()
		for i in range(multi.instance_count):
			multi.set_instance_transform(i, group.transforms[i])
		instance.multimesh = multi
		instance.material_override = group.material
		for feature: String in group.features:
			instance.set_meta(feature, true)
		parent.add_child(instance)
