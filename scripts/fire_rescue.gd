extends "res://scripts/ambulance_drive.gd"

# 3D mini game: drive a fire truck through the town, stop at burning houses and
# put the fire out. A fire that burns for half its life spreads to a new house,
# so waiting makes things worse. Same API as the ambulance game.

const MiniVehicles = preload("res://scripts/mini_vehicles.gd")
var turret: Node3D
var barrel: Node3D
var jet: CPUParticles3D
var splash: CPUParticles3D
const NOZZLE_HEIGHT := 2.9

func _init() -> void:
	goal = 8
	max_missed = 3
	cure_time = 3.5
	duration = 150.0
	wheel_base = 2.9
	infection_life = 30.0
	max_active = 3
	stop_radius = 4.8
	marker_lift = 2.9
	marker_bob = 0.06
	marker_spin = false
	marker_glyph = "🔥"
	marker_color = Color("ff8a2b")
	marker_emission = Color("ff5a14")
	score_glyph = "🔥"

static func title_of(_kind: String, lang: String) -> String:
	return "Пожарная бригада" if lang == "ru" else "Fire brigade"

func hint_text() -> String:
	return "Тушите дома 🔥: подъедьте к огню на длину машины — башня сама наведётся и польёт его. Огонь, который горит долго, перекидывается на соседей! Потушите %d." % goal if language == "ru" else "Put out burning houses 🔥: get within a car length of the fire — the turret aims itself and sprays it. Old fires spread to neighbours! Put out %d." % goal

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
	var sparks := particles(Color("ffb02e"), 0.08, 14, 1.2)
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 40.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.5
	sparks.gravity = Vector3(0, -1.5, 0)
	sparks.position = Vector3(0, 0.6, 0)
	sparks.set_deferred("emitting", true)
	fire.add_child(sparks)
	return fire

func particles(color: Color, radius: float, amount: int, life: float) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 4
	mesh.rings = 2
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	node.mesh = mesh
	node.amount = amount
	node.lifetime = life
	node.local_coords = false
	node.emitting = false
	return node

func build_car() -> void:
	car = Node3D.new()
	car.name = "FireTruck"
	viewport_3d.get_child(0).add_child(car)
	car_body = Node3D.new()
	car.add_child(car_body)
	var data: Dictionary = MiniVehicles.fire_truck(car, car_body)
	for item: Node3D in data.wheels:
		wheels.append(item)
	for item: StandardMaterial3D in data.bars:
		bar_materials.append(item)
	turret = Node3D.new()
	turret.position = Vector3(0, NOZZLE_HEIGHT - 0.2, -0.3)
	car.add_child(turret)
	body_part(turret, Vector3(0, 0.0, 0), Vector3(0.9, 0.35, 0.9), Color("8c9298"))
	barrel = Node3D.new()
	barrel.position = Vector3(0, 0.25, 0)
	turret.add_child(barrel)
	body_part(barrel, Vector3(0, 0, 0.55), Vector3(0.3, 0.3, 1.3), Color("c9ccd0"))
	body_part(barrel, Vector3(0, 0, 1.25), Vector3(0.4, 0.4, 0.2), Color("2a3744"))
	jet = particles(Color("8cc8ff"), 0.2, 160, 0.5)
	jet.direction = Vector3(0, 0, 1)
	jet.position = Vector3(0, 0, 1.4)
	jet.spread = 6.0
	jet.initial_velocity_min = 11.0
	jet.initial_velocity_max = 13.0
	jet.gravity = Vector3(0, -3.0, 0)
	barrel.add_child(jet)
	splash = particles(Color("d6ecff"), 0.16, 90, 0.7)
	splash.direction = Vector3(0, 1, 0)
	splash.spread = 180.0
	splash.initial_velocity_min = 3.0
	splash.initial_velocity_max = 8.0
	splash.gravity = Vector3(0, -9.8, 0)
	viewport_3d.get_child(0).add_child(splash)
	apply_car_transform()

func update_cure(dt: float, _input: Vector2) -> void:
	var target := nearest_cure_target()
	if target.is_empty():
		cure_progress = maxf(0.0, cure_progress - dt * 1.5)
		return
	cure_progress += dt
	if cure_progress >= cure_time:
		cure_progress = 0.0
		clear_infection(target)
		score += 1
		spawn_clock = minf(spawn_clock, 2.5)

func fire_point(entry: Dictionary) -> Vector3:
	return (entry.centre as Vector3) + Vector3(0, float(entry.height) + marker_lift + 0.8, 0)

func update_world(dt: float) -> void:
	super.update_world(dt)
	for entry in active.duplicate():
		if not bool(entry.get("spread", false)) and float(entry.age) >= life_of(entry) * 0.5 and active.size() < 5:
			entry.spread = true
			spawn_infection()
	for entry in active:
		if is_instance_valid(entry.node):
			(entry.node as Node3D).scale = Vector3.ONE * (1.0 + 0.7 * clampf(float(entry.age) / life_of(entry), 0.0, 1.0))
	var target := nearest_cure_target()
	# the turret turns to the nearest fire like a tank gun
	var aim: Dictionary = target
	if aim.is_empty():
		var best := 16.0
		for entry in active:
			var d: float = Vector2(fire_point(entry).x, fire_point(entry).z).distance_to(car_pos)
			if d < best:
				best = d
				aim = entry
	var want := 0.0
	var spraying := not target.is_empty()
	if not aim.is_empty():
		var point := fire_point(aim)
		var flat := Vector2(point.x - car_pos.x, point.z - car_pos.y)
		want = wrapf(atan2(flat.x, flat.y) - heading, -PI, PI)
		var dist := maxf(flat.length(), 1.0)
		var elevation := atan2(point.y - NOZZLE_HEIGHT, dist) + 0.05
		var reach := Vector2(dist, point.y - NOZZLE_HEIGHT).length()
		barrel.rotation.x = lerpf(barrel.rotation.x, -elevation, minf(1.0, dt * 8.0))
		jet.initial_velocity_min = clampf(reach / 0.45, 8.0, 26.0)
		jet.initial_velocity_max = jet.initial_velocity_min * 1.08
		splash.position = point
	else:
		barrel.rotation.x = lerpf(barrel.rotation.x, 0.0, minf(1.0, dt * 4.0))
	var delta_yaw := wrapf(want - turret.rotation.y, -PI, PI)
	turret.rotation.y += clampf(delta_yaw, -5.0 * dt, 5.0 * dt)
	var aimed := absf(delta_yaw) < 0.35
	jet.emitting = spraying and aimed
	splash.emitting = spraying and aimed
	if spraying:
		var k := clampf(cure_progress / cure_time, 0.0, 1.0)
		(target.node as Node3D).scale = Vector3.ONE * (1.0 - 0.6 * k)
