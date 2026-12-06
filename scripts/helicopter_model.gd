extends RefCounted

# Procedural police helicopter: rounded cabin, tail boom, spinning rotors,
# skids and blinking lights. The node origin is the point on the ground below.

static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, emit: float = 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if emit > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emit
	item.material_override = material
	item.position = pos
	parent.add_child(item)
	return item

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "PoliceHelicopter"
	var body := Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 7.5, 0)
	root.add_child(body)
	var navy := Color("22385f")
	var white := Color("eef1f4")
	var cabin := SphereMesh.new()
	cabin.radius = 0.9
	cabin.height = 1.8
	cabin.radial_segments = 14
	cabin.rings = 8
	var cabin_item := part(body, cabin, Vector3.ZERO, white)
	cabin_item.scale = Vector3(0.95, 0.85, 1.5)
	var glass := part(body, cabin, Vector3(0, 0.12, 0.55), Color("2c4258"))
	glass.scale = Vector3(0.78, 0.6, 0.85)
	var belly := BoxMesh.new()
	belly.size = Vector3(1.3, 0.35, 2.2)
	part(body, belly, Vector3(0, -0.5, -0.1), navy)
	var boom := BoxMesh.new()
	boom.size = Vector3(0.32, 0.36, 2.9)
	part(body, boom, Vector3(0, 0.1, -2.4), white)
	var fin := BoxMesh.new()
	fin.size = Vector3(0.1, 0.9, 0.55)
	part(body, fin, Vector3(0, 0.55, -3.65), navy)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(1.75, 0.18, 1.4)
	part(body, stripe, Vector3(0, -0.1, -0.1), navy)
	var skid := BoxMesh.new()
	skid.size = Vector3(0.12, 0.1, 2.4)
	var strut := BoxMesh.new()
	strut.size = Vector3(0.1, 0.55, 0.1)
	for sx in [-0.8, 0.8]:
		part(body, skid, Vector3(sx, -1.0, 0.0), Color("1d2024"))
		part(body, strut, Vector3(sx, -0.72, 0.6), Color("1d2024"))
		part(body, strut, Vector3(sx, -0.72, -0.6), Color("1d2024"))
	var mast := CylinderMesh.new()
	mast.top_radius = 0.1
	mast.bottom_radius = 0.14
	mast.height = 0.5
	part(body, mast, Vector3(0, 0.95, 0), Color("1d2024"))
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 1.25, 0)
	body.add_child(rotor)
	var blade := BoxMesh.new()
	blade.size = Vector3(6.4, 0.05, 0.28)
	part(rotor, blade, Vector3.ZERO, Color("2a2d33"))
	var blade2 := part(rotor, blade, Vector3.ZERO, Color("2a2d33"))
	blade2.rotation.y = PI * 0.5
	var blur := CylinderMesh.new()
	blur.top_radius = 3.2
	blur.bottom_radius = 3.2
	blur.height = 0.02
	blur.radial_segments = 24
	var blur_item := part(rotor, blur, Vector3.ZERO, Color(0.8, 0.85, 0.9))
	(blur_item.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(blur_item.material_override as StandardMaterial3D).albedo_color = Color(0.8, 0.85, 0.9, 0.22)
	var tail_rotor := Node3D.new()
	tail_rotor.name = "TailRotor"
	tail_rotor.position = Vector3(0.12, 0.55, -3.65)
	body.add_child(tail_rotor)
	var tail_blade := BoxMesh.new()
	tail_blade.size = Vector3(0.05, 1.1, 0.12)
	part(tail_rotor, tail_blade, Vector3.ZERO, Color("2a2d33"))
	var red := SphereMesh.new()
	red.radius = 0.1
	red.height = 0.2
	var blue := part(body, red, Vector3(-0.35, 0.95, 0.0), Color("1e6fe0"), 2.0)
	blue.name = "LightBlue"
	var red_item := part(body, red, Vector3(0.35, 0.95, 0.0), Color("e53935"), 2.0)
	red_item.name = "LightRed"
	var shadow := CylinderMesh.new()
	shadow.top_radius = 1.6
	shadow.bottom_radius = 1.6
	shadow.height = 0.02
	var shadow_item := part(root, shadow, Vector3(0, 0.12, 0), Color(0, 0, 0, 0.3))
	shadow_item.name = "Shadow"
	(shadow_item.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(shadow_item.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var beam := CylinderMesh.new()
	beam.top_radius = 0.2
	beam.bottom_radius = 2.4
	beam.height = 7.4
	beam.radial_segments = 16
	var beam_item := part(root, beam, Vector3(0, 3.8, 0), Color(1.0, 0.95, 0.7, 0.18))
	beam_item.name = "Beam"
	(beam_item.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(beam_item.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_item.visible = false
	return root
