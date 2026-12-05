extends "res://scripts/ambulance_drive.gd"

# 3D mini game: drive a fire truck through the town, stop at burning houses and
# put the fire out. A fire that burns for half its life spreads to a new house,
# so waiting makes things worse. Same API as the ambulance game.

var spray: MeshInstance3D

func _init() -> void:
	goal = 8
	max_missed = 3
	cure_time = 3.5
	duration = 120.0
	infection_life = 30.0
	max_active = 3
	marker_glyph = "🔥"
	marker_color = Color("ff8a2b")
	marker_emission = Color("ff5a14")
	score_glyph = "🔥"

static func title_of(_kind: String, lang: String) -> String:
	return "Пожарная бригада" if lang == "ru" else "Fire brigade"

func hint_text() -> String:
	return "Тушите дома 🔥: остановитесь у входа и отпустите джойстик на 3–4 сек. Огонь, который горит долго, перекидывается на соседей! Потушите %d." % goal if language == "ru" else "Put out burning houses 🔥: stop at the entrance and release the joystick for 3–4 s. Old fires spread to neighbours! Put out %d." % goal

func make_marker() -> Node3D:
	var fire := Node3D.new()
	var layers := [[1.3, 2.6, Color("ff6a1a")], [0.95, 2.1, Color("ffa626")], [0.55, 1.6, Color("ffe36b")]]
	for layer in layers:
		var material := StandardMaterial3D.new()
		material.albedo_color = layer[2]
		material.emission_enabled = true
		material.emission = layer[2]
		material.emission_energy_multiplier = 1.4
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = float(layer[0])
		mesh.height = float(layer[1])
		mesh.radial_segments = 7
		cone.mesh = mesh
		cone.material_override = material
		cone.position = Vector3(0, float(layer[1]) * 0.5 - 0.6, 0)
		fire.add_child(cone)
	return fire

func build_car() -> void:
	car = Node3D.new()
	car.name = "FireTruck"
	viewport_3d.get_child(0).add_child(car)
	car_body = Node3D.new()
	car.add_child(car_body)
	var red := Color("d8312b")
	body_part(car_body, Vector3(0, 1.05, -0.4), Vector3(2.4, 1.4, 4.3), red)
	body_part(car_body, Vector3(0, 0.8, 1.95), Vector3(2.3, 1.0, 1.5), red)
	body_part(car_body, Vector3(0, 1.55, 1.55), Vector3(2.1, 0.7, 1.0), Color("2a3744"))
	body_part(car_body, Vector3(0, 1.1, -0.4), Vector3(2.44, 0.22, 4.32), Color("f4f6f8"))
	body_part(car_body, Vector3(0, 0.5, 2.78), Vector3(2.4, 0.35, 0.2), Color("c9ccd0"))
	body_part(car_body, Vector3(0, 2.0, -0.6), Vector3(0.5, 0.18, 3.6), Color("b8bec4"))
	body_part(car_body, Vector3(0, 2.2, -0.6), Vector3(1.4, 0.12, 3.4), Color("9aa2aa"))
	for sx in [-0.8, 0.8]:
		body_part(car_body, Vector3(sx, 0.6, 2.78), Vector3(0.4, 0.2, 0.06), Color("fff2a8"))
	for sx in [-0.55, 0.55]:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("e53935")
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 1.5
		var bar := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.9, 0.28, 0.5)
		bar.mesh = mesh
		bar.material_override = material
		bar.position = Vector3(sx, 2.05, 1.6)
		car_body.add_child(bar)
		bar_materials.append(material)
	for corner in [Vector3(-1.15, 0.45, 1.8), Vector3(1.15, 0.45, 1.8), Vector3(-1.15, 0.45, -1.6), Vector3(1.15, 0.45, -1.6)]:
		var wheel := Node3D.new()
		wheel.position = corner
		car.add_child(wheel)
		var tyre := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.5
		cyl.bottom_radius = 0.5
		cyl.height = 0.4
		cyl.radial_segments = 10
		tyre.mesh = cyl
		tyre.rotation_degrees = Vector3(0, 0, 90)
		var tyre_material := StandardMaterial3D.new()
		tyre_material.albedo_color = Color("22262b")
		tyre.material_override = tyre_material
		wheel.add_child(tyre)
		body_part(wheel, Vector3(0, 0, 0), Vector3(0.42, 0.5, 0.2), Color("b8bec4"))
		wheels.append(wheel)
	spray = MeshInstance3D.new()
	var spray_mesh := BoxMesh.new()
	spray_mesh.size = Vector3(0.5, 0.5, 1.0)
	spray.mesh = spray_mesh
	var spray_material := StandardMaterial3D.new()
	spray_material.albedo_color = Color(0.45, 0.75, 1.0, 0.6)
	spray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray.material_override = spray_material
	spray.visible = false
	viewport_3d.get_child(0).add_child(spray)
	apply_car_transform()

func update_world(dt: float) -> void:
	super.update_world(dt)
	for entry in active.duplicate():
		if not bool(entry.get("spread", false)) and float(entry.age) >= infection_life * 0.5 and active.size() < 5:
			entry.spread = true
			spawn_infection()
	var target := nearest_cure_target()
	if spray != null:
		spray.visible = cure_progress > 0.0 and not target.is_empty()
		if spray.visible:
			var from := Vector3(car_pos.x, 2.2, car_pos.y)
			var to: Vector3 = (target.centre as Vector3) + Vector3(0, 2.5, 0)
			spray.position = (from + to) * 0.5
			spray.scale = Vector3(1, 1, from.distance_to(to))
			spray.look_at(to, Vector3.UP)
