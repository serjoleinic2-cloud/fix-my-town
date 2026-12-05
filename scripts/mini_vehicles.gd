extends RefCounted

# Shaped vehicle models for the mini games, built from boxes, cylinders and
# tilted panels so they read as real vehicles (sloped glass, wheel arches,
# bumpers, light bars) instead of plain blocks. Front is +Z.

static func mat(color: Color, emit: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if emit > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emit
	return material

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, emit: float = 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.material_override = mat(color, emit)
	item.position = pos
	item.rotation_degrees = rot_deg
	parent.add_child(item)
	return item

static func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rot_deg: Vector3 = Vector3.ZERO, top_radius: float = -1.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	item.mesh = mesh
	item.material_override = mat(color)
	item.position = pos
	item.rotation_degrees = rot_deg
	parent.add_child(item)
	return item

static func wheel(car: Node3D, pos: Vector3, radius: float, width: float) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	car.add_child(node)
	cyl(node, Vector3.ZERO, radius, width, Color("1d2024"), Vector3(0, 0, 90))
	cyl(node, Vector3(signf(pos.x) * width * 0.5, 0, 0), radius * 0.6, 0.06, Color("c4c9ce"), Vector3(0, 0, 90))
	return node

static func lamp_pair(body: Node3D, z: float, y: float, x: float, size: Vector3, color: Color, emit: float = 0.8) -> void:
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * x, y, z), size, color, Vector3.ZERO, emit)

static func police(car: Node3D, body: Node3D, lang: String) -> Dictionary:
	var navy := Color("1d2f52")
	var white := Color("eef1f4")
	var glass := Color("27384a")
	var steel := Color("8d949b")
	# lower body, hood and trunk
	box(body, Vector3(0, 0.78, 0.0), Vector3(2.0, 0.62, 4.5), navy)
	box(body, Vector3(0, 1.1, 1.55), Vector3(1.9, 0.14, 1.3), navy, Vector3(-5, 0, 0))
	box(body, Vector3(0, 1.1, -1.75), Vector3(1.9, 0.14, 0.95), navy, Vector3(4, 0, 0))
	# white doors with a dark window line above
	box(body, Vector3(0, 0.95, -0.1), Vector3(2.04, 0.5, 2.3), white)
	# cabin: pillars, sloped windscreen and rear window, roof
	box(body, Vector3(0, 1.38, -0.2), Vector3(1.74, 0.5, 1.5), glass)
	box(body, Vector3(0, 1.4, 0.95), Vector3(1.66, 0.62, 0.07), glass, Vector3(-40, 0, 0))
	box(body, Vector3(0, 1.4, -1.35), Vector3(1.66, 0.58, 0.07), glass, Vector3(40, 0, 0))
	box(body, Vector3(0, 1.72, -0.2), Vector3(1.66, 0.07, 1.35), white)
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 0.86, 1.4, 0.55), Vector3(0.07, 0.52, 0.08), white, Vector3(-30, 0, 0))
		box(body, Vector3(sx * 0.86, 1.4, -0.95), Vector3(0.07, 0.52, 0.08), white, Vector3(30, 0, 0))
		box(body, Vector3(sx * 1.12, 1.18, 0.75), Vector3(0.12, 0.14, 0.22), navy)
	# bumpers, grille, lamps
	box(body, Vector3(0, 0.52, 2.28), Vector3(2.0, 0.24, 0.2), steel)
	box(body, Vector3(0, 0.52, -2.28), Vector3(2.0, 0.24, 0.2), steel)
	box(body, Vector3(0, 0.82, 2.26), Vector3(1.0, 0.22, 0.05), Color("15181c"))
	lamp_pair(body, 2.27, 0.9, 0.78, Vector3(0.4, 0.17, 0.06), Color("fff3b8"), 1.0)
	lamp_pair(body, -2.27, 0.9, 0.78, Vector3(0.4, 0.15, 0.06), Color("d8332d"), 0.8)
	# light bar
	box(body, Vector3(0, 1.82, -0.2), Vector3(1.3, 0.1, 0.4), Color("1a1c20"))
	var bars: Array[StandardMaterial3D] = []
	for sx in [-1.0, 1.0]:
		var lens := box(body, Vector3(sx * 0.33, 1.95, -0.2), Vector3(0.58, 0.18, 0.34), Color("e53935") if sx < 0.0 else Color("1e6fe0"), Vector3.ZERO, 1.5)
		bars.append(lens.material_override)
	# side lettering
	for sx in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "ПОЛИЦИЯ" if lang == "ru" else "POLICE"
		label.font_size = 48
		label.pixel_size = 0.0065
		label.modulate = navy
		label.position = Vector3(sx * 1.045, 0.95, -0.1)
		label.rotation.y = sx * PI * 0.5
		body.add_child(label)
	var wheels: Array[Node3D] = []
	for corner in [Vector3(-1.02, 0.42, 1.45), Vector3(1.02, 0.42, 1.45), Vector3(-1.02, 0.42, -1.45), Vector3(1.02, 0.42, -1.45)]:
		wheels.append(wheel(car, corner, 0.42, 0.3))
		box(body, Vector3(corner.x * 1.02, 0.86, corner.z), Vector3(0.12, 0.1, 1.0), navy)
	return {"wheels": wheels, "bars": bars}

static func fire_truck(car: Node3D, body: Node3D) -> Dictionary:
	var red := Color("c93a32")
	var dark_red := Color("a92e28")
	var glass := Color("27384a")
	var steel := Color("b8bec4")
	var chassis := Color("30353b")
	box(body, Vector3(0, 0.78, -0.1), Vector3(2.3, 0.7, 5.8), chassis)
	# cab: hood, windscreen, roof
	box(body, Vector3(0, 1.3, 2.35), Vector3(2.4, 0.9, 1.15), red)
	box(body, Vector3(0, 1.82, 1.55), Vector3(2.4, 1.1, 1.45), red)
	box(body, Vector3(0, 1.88, 2.2), Vector3(2.1, 0.78, 0.07), glass, Vector3(-28, 0, 0))
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.21, 1.9, 1.55), Vector3(0.06, 0.6, 1.0), glass)
		box(body, Vector3(sx * 1.3, 1.75, 2.35), Vector3(0.12, 0.2, 0.3), chassis)
	box(body, Vector3(0, 2.4, 1.55), Vector3(2.3, 0.1, 1.35), dark_red)
	# rear body with roller-door lockers and a stripe
	box(body, Vector3(0, 1.62, -1.2), Vector3(2.4, 1.5, 3.3), red)
	box(body, Vector3(0, 2.4, -1.2), Vector3(2.4, 0.1, 3.3), dark_red)
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.21, 1.5, -1.2), Vector3(0.05, 1.05, 2.7), steel)
		for h in [1.2, 1.4, 1.6, 1.8]:
			box(body, Vector3(sx * 1.235, h, -1.2), Vector3(0.03, 0.03, 2.7), Color("7c838a"))
		box(body, Vector3(sx * 1.22, 0.98, -0.5), Vector3(0.05, 0.14, 5.0), Color("f2e8c8"))
		cyl(body, Vector3(sx * 1.0, 0.95, -2.9), 0.1, 0.5, steel, Vector3(90, 0, 0))
	# roof ladder with rungs, either side of the water cannon
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 0.95, 2.56, -1.2), Vector3(0.08, 0.1, 3.2), steel)
	for k in range(8):
		box(body, Vector3(0, 2.56, -2.5 + float(k) * 0.4), Vector3(1.9, 0.05, 0.06), steel)
	# bumpers, grille, lamps
	box(body, Vector3(0, 0.6, 3.0), Vector3(2.4, 0.3, 0.3), steel)
	box(body, Vector3(0, 1.1, 2.93), Vector3(1.2, 0.5, 0.06), Color("15181c"))
	box(body, Vector3(0, 0.55, -3.05), Vector3(2.3, 0.2, 0.3), steel)
	lamp_pair(body, 2.94, 1.1, 0.95, Vector3(0.32, 0.2, 0.06), Color("fff3b8"), 1.0)
	lamp_pair(body, -3.0, 1.2, 0.95, Vector3(0.3, 0.3, 0.06), Color("d8332d"), 0.8)
	# light bar
	var bars: Array[StandardMaterial3D] = []
	box(body, Vector3(0, 2.52, 1.55), Vector3(1.5, 0.1, 0.4), Color("1a1c20"))
	for sx in [-1.0, 1.0]:
		var lens := box(body, Vector3(sx * 0.4, 2.65, 1.55), Vector3(0.66, 0.2, 0.34), Color("e53935") if sx < 0.0 else Color("ffb02e"), Vector3.ZERO, 1.5)
		bars.append(lens.material_override)
	var wheels: Array[Node3D] = []
	for corner in [Vector3(-1.1, 0.5, 2.05), Vector3(1.1, 0.5, 2.05), Vector3(-1.1, 0.5, -1.6), Vector3(1.1, 0.5, -1.6)]:
		wheels.append(wheel(car, corner, 0.5, 0.4))
		box(body, Vector3(corner.x * 1.08, 1.05, corner.z), Vector3(0.14, 0.2, 1.3), chassis)
	return {"wheels": wheels, "bars": bars}
