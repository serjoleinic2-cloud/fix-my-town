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
	box(body, Vector3(0, 0.78, 0.2), Vector3(2.3, 0.7, 4.6), chassis)
	# cab: hood, windscreen, roof
	box(body, Vector3(0, 1.3, 2.35), Vector3(2.4, 0.9, 1.15), red)
	box(body, Vector3(0, 1.82, 1.55), Vector3(2.4, 1.1, 1.45), red)
	box(body, Vector3(0, 1.88, 2.2), Vector3(2.1, 0.78, 0.07), glass, Vector3(-28, 0, 0))
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.21, 1.9, 1.55), Vector3(0.06, 0.6, 1.0), glass)
		box(body, Vector3(sx * 1.3, 1.75, 2.35), Vector3(0.12, 0.2, 0.3), chassis)
	box(body, Vector3(0, 2.4, 1.55), Vector3(2.3, 0.1, 1.35), dark_red)
	# rear body with roller-door lockers and a stripe
	box(body, Vector3(0, 1.62, -0.8), Vector3(2.4, 1.5, 2.3), red)
	box(body, Vector3(0, 2.4, -0.8), Vector3(2.4, 0.1, 2.3), dark_red)
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.21, 1.5, -0.8), Vector3(0.05, 1.05, 1.9), steel)
		for h in [1.2, 1.4, 1.6, 1.8]:
			box(body, Vector3(sx * 1.235, h, -0.8), Vector3(0.03, 0.03, 1.9), Color("7c838a"))
		box(body, Vector3(sx * 1.22, 0.98, -0.1), Vector3(0.05, 0.14, 4.0), Color("f2e8c8"))
		cyl(body, Vector3(sx * 1.0, 0.95, -2.1), 0.1, 0.5, steel, Vector3(90, 0, 0))
	# roof ladder with rungs, either side of the water cannon
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 0.95, 2.56, -0.8), Vector3(0.08, 0.1, 2.2), steel)
	for k in range(6):
		box(body, Vector3(0, 2.56, -1.8 + float(k) * 0.4), Vector3(1.9, 0.05, 0.06), steel)
	# bumpers, grille, lamps
	box(body, Vector3(0, 0.6, 3.0), Vector3(2.4, 0.3, 0.3), steel)
	box(body, Vector3(0, 1.1, 2.93), Vector3(1.2, 0.5, 0.06), Color("15181c"))
	box(body, Vector3(0, 0.55, -2.25), Vector3(2.3, 0.2, 0.3), steel)
	lamp_pair(body, 2.94, 1.1, 0.95, Vector3(0.32, 0.2, 0.06), Color("fff3b8"), 1.0)
	lamp_pair(body, -2.2, 1.2, 0.95, Vector3(0.3, 0.3, 0.06), Color("d8332d"), 0.8)
	# light bar
	var bars: Array[StandardMaterial3D] = []
	box(body, Vector3(0, 2.52, 1.55), Vector3(1.5, 0.1, 0.4), Color("1a1c20"))
	for sx in [-1.0, 1.0]:
		var lens := box(body, Vector3(sx * 0.4, 2.65, 1.55), Vector3(0.66, 0.2, 0.34), Color("e53935") if sx < 0.0 else Color("ffb02e"), Vector3.ZERO, 1.5)
		bars.append(lens.material_override)
	var wheels: Array[Node3D] = []
	for corner in [Vector3(-1.1, 0.5, 1.85), Vector3(1.1, 0.5, 1.85), Vector3(-1.1, 0.5, -1.2), Vector3(1.1, 0.5, -1.2)]:
		wheels.append(wheel(car, corner, 0.5, 0.4))
		box(body, Vector3(corner.x * 1.08, 1.05, corner.z), Vector3(0.14, 0.2, 1.3), chassis)
	return {"wheels": wheels, "bars": bars}

static func ambulance(car: Node3D, body: Node3D) -> Dictionary:
	var white := Color("f4f6f8")
	var red := Color("d83a34")
	var glass := Color("27384a")
	var steel := Color("8d949b")
	var dark := Color("15181c")
	# chassis, tall cargo box, cab with sloped windscreen
	box(body, Vector3(0, 0.8, -0.1), Vector3(2.3, 0.7, 4.4), white)
	box(body, Vector3(0, 1.62, -0.75), Vector3(2.3, 1.3, 2.7), white)
	box(body, Vector3(0, 1.12, 1.85), Vector3(2.2, 0.5, 1.2), white, Vector3(-4, 0, 0))
	box(body, Vector3(0, 1.5, 1.05), Vector3(2.2, 0.8, 1.1), white)
	box(body, Vector3(0, 1.58, 1.68), Vector3(2.0, 0.66, 0.07), glass, Vector3(-38, 0, 0))
	box(body, Vector3(0, 2.0, 1.0), Vector3(2.1, 0.07, 1.0), white)
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.115, 1.6, 1.1), Vector3(0.05, 0.5, 0.85), glass)
		# red side stripe and cross
		box(body, Vector3(sx * 1.17, 0.98, -0.2), Vector3(0.05, 0.2, 4.2), red)
		box(body, Vector3(sx * 1.17, 1.7, -1.0), Vector3(0.05, 0.85, 0.26), red)
		box(body, Vector3(sx * 1.17, 1.7, -1.0), Vector3(0.05, 0.26, 0.85), red)
		box(body, Vector3(sx * 1.17, 1.3, 0.6), Vector3(0.06, 0.07, 0.3), steel)
		# wing mirrors
		box(body, Vector3(sx * 1.3, 1.65, 1.75), Vector3(0.08, 0.28, 0.2), dark)
	# roof cross
	box(body, Vector3(0, 2.29, -1.0), Vector3(0.28, 0.04, 1.1), red)
	box(body, Vector3(0, 2.29, -1.0), Vector3(1.1, 0.04, 0.28), red)
	# rear doors
	box(body, Vector3(0, 1.62, -2.12), Vector3(2.0, 1.0, 0.05), Color("e3e7ea"))
	box(body, Vector3(0, 1.62, -2.15), Vector3(0.04, 1.05, 0.05), steel)
	box(body, Vector3(0, 1.9, -2.15), Vector3(1.5, 0.22, 0.05), glass)
	# bumpers, grille, lamps
	box(body, Vector3(0, 0.5, 2.5), Vector3(2.3, 0.26, 0.2), steel)
	box(body, Vector3(0, 0.5, -2.35), Vector3(2.3, 0.26, 0.2), steel)
	box(body, Vector3(0, 0.88, 2.46), Vector3(1.0, 0.24, 0.05), dark)
	lamp_pair(body, 2.47, 0.92, 0.82, Vector3(0.4, 0.18, 0.06), Color("fff3b8"), 1.0)
	lamp_pair(body, -2.18, 1.0, 0.95, Vector3(0.22, 0.34, 0.06), Color("d8332d"), 0.8)
	# light bar
	box(body, Vector3(0, 2.1, 1.05), Vector3(1.6, 0.1, 0.4), Color("1a1c20"))
	var bars: Array[StandardMaterial3D] = []
	for sx in [-1.0, 1.0]:
		var lens := box(body, Vector3(sx * 0.4, 2.23, 1.05), Vector3(0.7, 0.18, 0.32), Color("e53935") if sx < 0.0 else Color("1e6fe0"), Vector3.ZERO, 1.5)
		bars.append(lens.material_override)
	var wheels: Array[Node3D] = []
	for corner in [Vector3(-1.1, 0.44, 1.6), Vector3(1.1, 0.44, 1.6), Vector3(-1.1, 0.44, -1.5), Vector3(1.1, 0.44, -1.5)]:
		wheels.append(wheel(car, corner, 0.44, 0.32))
		box(body, Vector3(corner.x * 1.02, 0.88, corner.z), Vector3(0.12, 0.1, 1.0), dark)
	return {"wheels": wheels, "bars": bars}

static func pizza_car(car: Node3D, body: Node3D, lang: String) -> Dictionary:
	var yellow := Color("f2b632")
	var red := Color("d8312b")
	var glass := Color("27384a")
	var steel := Color("8d949b")
	var dark := Color("15181c")
	box(body, Vector3(0, 0.78, 0.0), Vector3(2.1, 0.62, 4.1), yellow)
	box(body, Vector3(0, 1.1, 1.5), Vector3(2.0, 0.14, 1.2), yellow, Vector3(-5, 0, 0))
	box(body, Vector3(0, 1.1, -1.7), Vector3(2.0, 0.14, 0.8), yellow, Vector3(4, 0, 0))
	box(body, Vector3(0, 1.38, -0.15), Vector3(1.8, 0.5, 1.7), glass)
	box(body, Vector3(0, 1.4, 0.9), Vector3(1.7, 0.6, 0.07), glass, Vector3(-40, 0, 0))
	box(body, Vector3(0, 1.4, -1.2), Vector3(1.7, 0.56, 0.07), glass, Vector3(40, 0, 0))
	box(body, Vector3(0, 1.72, -0.15), Vector3(1.75, 0.08, 1.45), red)
	for sx in [-1.0, 1.0]:
		box(body, Vector3(sx * 1.06, 0.92, 0.0), Vector3(0.05, 0.18, 3.9), red)
		box(body, Vector3(sx * 0.9, 1.4, 0.5), Vector3(0.07, 0.52, 0.08), yellow, Vector3(-30, 0, 0))
		box(body, Vector3(sx * 0.9, 1.4, -0.8), Vector3(0.07, 0.52, 0.08), yellow, Vector3(30, 0, 0))
		box(body, Vector3(sx * 1.18, 1.18, 0.75), Vector3(0.12, 0.14, 0.22), dark)
	# roof sign with a pizza on top
	box(body, Vector3(0, 2.0, 0.3), Vector3(1.1, 0.42, 0.45), red)
	cyl(body, Vector3(0, 2.3, 0.3), 0.36, 0.08, Color("f0b94d"))
	cyl(body, Vector3(0, 2.35, 0.3), 0.16, 0.06, Color("d8312b"))
	for sx in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "ПИЦЦА" if lang == "ru" else "PIZZA"
		label.font_size = 44
		label.pixel_size = 0.0055
		label.modulate = Color("fff2c8")
		label.position = Vector3(sx * 0.0, 2.0, 0.3 + sx * 0.235)
		label.rotation.y = 0.0 if sx > 0.0 else PI
		body.add_child(label)
	box(body, Vector3(0, 0.52, 2.3), Vector3(2.1, 0.24, 0.2), steel)
	box(body, Vector3(0, 0.52, -2.18), Vector3(2.1, 0.24, 0.2), steel)
	box(body, Vector3(0, 0.82, 2.06), Vector3(0.9, 0.2, 0.05), dark)
	lamp_pair(body, 2.07, 0.9, 0.78, Vector3(0.38, 0.17, 0.06), Color("fff3b8"), 1.0)
	lamp_pair(body, -2.07, 0.9, 0.78, Vector3(0.38, 0.15, 0.06), Color("d8332d"), 0.8)
	var wheels: Array[Node3D] = []
	for corner in [Vector3(-1.05, 0.42, 1.5), Vector3(1.05, 0.42, 1.5), Vector3(-1.05, 0.42, -1.4), Vector3(1.05, 0.42, -1.4)]:
		wheels.append(wheel(car, corner, 0.42, 0.3))
		box(body, Vector3(corner.x * 1.02, 0.86, corner.z), Vector3(0.12, 0.1, 1.0), dark)
	return {"wheels": wheels, "bars": [] as Array[StandardMaterial3D]}
