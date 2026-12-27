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
var ruins: Array[Dictionary] = []
var fire_clock := 0.0
var ember_material: StandardMaterial3D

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
	animate_fires(dt)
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


# ---------------------------------------------------------------- burning houses

func flame_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func flame_tongue(parent: Node3D, at: Vector3, radius: float, height: float, colour: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	cone.mesh = mesh
	cone.material_override = flame_material(colour, 1.6)
	cone.position = Vector3(0, height * 0.5, 0)
	pivot.add_child(cone)
	parent.add_child(pivot)
	return pivot

func smoke_column(width: float, life: float, amount: int, dark: float) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(dark, dark, dark + 0.02, 0.62)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	node.mesh = mesh
	node.amount = amount
	node.lifetime = life
	node.local_coords = false
	node.direction = Vector3(0.25, 1, 0.1)
	node.spread = 18.0
	node.initial_velocity_min = 1.8
	node.initial_velocity_max = 3.2
	node.gravity = Vector3(0.6, 0.4, 0)
	node.scale_amount_min = width * 0.7
	node.scale_amount_max = width * 1.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.8))
	node.scale_amount_curve = curve
	node.emitting = true
	return node

func ignite(house: Dictionary) -> void:
	super.ignite(house)
	var centre: Vector3 = house.centre
	var rect: Rect2 = house.rect
	var tall: float = house.height
	var half_x := rect.size.x * 0.5 - 0.1
	var half_z := rect.size.y * 0.5 - 0.1
	var blaze := Node3D.new()
	blaze.position = centre
	viewport_3d.get_child(0).add_child(blaze)
	# soot: a dark skin over the walls that thickens while the fire burns
	var soot := MeshInstance3D.new()
	var soot_mesh := BoxMesh.new()
	soot_mesh.size = Vector3(half_x * 2.0 + 0.16, tall, half_z * 2.0 + 0.16)
	soot.mesh = soot_mesh
	var soot_material := StandardMaterial3D.new()
	soot_material.albedo_color = Color(0.04, 0.035, 0.035, 0.0)
	soot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soot.material_override = soot_material
	soot.position = Vector3(0, tall * 0.5 + 0.2, 0)
	blaze.add_child(soot)
	# flames licking out of the windows on every wall and over the roof
	var tongues: Array[Dictionary] = []
	var floors := 2 if tall >= 5.0 else 1
	for floor_index in range(floors):
		var y := 1.6 + float(floor_index) * 2.0
		for side in [-1.0, 1.0]:
			for k in range(2):
				var slide := (float(k) - 0.5) * 2.2
				var on_x := Vector3(side * (half_x + 0.15), y, slide * (half_z / 3.0))
				var on_z := Vector3(slide * (half_x / 3.0), y, side * (half_z + 0.15))
				for pos in [on_x, on_z]:
					var colour := Color("ff7a1f") if (k + floor_index) % 2 == 0 else Color("ffb23a")
					var node := flame_tongue(blaze, pos, 0.75, 2.0 + float(k) * 0.5, colour)
					tongues.append({"node": node, "base": node.scale, "phase": rng.randf() * TAU, "speed": rng.randf_range(7.0, 12.0)})
	for k in range(5):
		var pos := Vector3(rng.randf_range(-half_x, half_x) * 0.8, tall + 0.6, rng.randf_range(-half_z, half_z) * 0.8)
		var node := flame_tongue(blaze, pos, 0.9, 2.2 + rng.randf() * 1.2, Color("ff6a1a") if k % 2 == 0 else Color("ffd34a"))
		tongues.append({"node": node, "base": node.scale, "phase": rng.randf() * TAU, "speed": rng.randf_range(6.0, 10.0)})
	var smoke := smoke_column(1.6, 3.4, 16, 0.12)
	smoke.position = Vector3(0, tall + 1.6, 0)
	blaze.add_child(smoke)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff7a2a")
	glow.omni_range = 11.0
	glow.light_energy = 2.0
	glow.position = Vector3(0, tall + 1.5, 0)
	blaze.add_child(glow)
	house.blaze = blaze
	house.soot = soot_material
	house.tongues = tongues
	house.glow = glow

func free_blaze(house: Dictionary) -> void:
	var blaze = house.get("blaze", null)
	if blaze != null and is_instance_valid(blaze):
		(blaze as Node).queue_free()
	house.blaze = null
	house.tongues = []

func clear_infection(house: Dictionary) -> void:
	free_blaze(house)
	super.clear_infection(house)

# A house that burned too long collapses into charred, smouldering ruins and
# can never catch fire again.
func on_infection_expired(house: Dictionary) -> void:
	house.burnt = true
	hide_house(int(house.id))
	var centre: Vector3 = house.centre
	var rect: Rect2 = house.rect
	var half_x := rect.size.x * 0.5 - 0.1
	var half_z := rect.size.y * 0.5 - 0.1
	var ruin := Node3D.new()
	ruin.position = Vector3(centre.x, 0.0, centre.z)
	viewport_3d.get_child(0).add_child(ruin)
	var coal := Color("26262a")
	var ash := Color("3c3b3f")
	var grey := Color("55545a")
	var gen := RandomNumberGenerator.new()
	gen.seed = int(house.id) * 131 + 7
	if ember_material == null:
		ember_material = flame_material(Color("ff5a14"), 1.6)
	ruin_box(ruin, Vector3(0, 0.28, 0), Vector3(half_x * 2.0 + 0.5, 0.16, half_z * 2.0 + 0.5), Color("1c1c1f"))
	# broken wall stumps of uneven height along the footprint
	for side in [-1.0, 1.0]:
		for k in range(4):
			var t := (float(k) / 3.0 - 0.5) * 2.0
			var h := gen.randf_range(0.5, 2.3)
			ruin_box(ruin, Vector3(t * half_x * 0.9, 0.3 + h * 0.5, side * half_z), Vector3(gen.randf_range(0.9, 1.6), h, 0.32), coal if k % 2 == 0 else grey)
			var h2 := gen.randf_range(0.5, 2.0)
			ruin_box(ruin, Vector3(side * half_x, 0.3 + h2 * 0.5, t * half_z * 0.9), Vector3(0.32, h2, gen.randf_range(0.9, 1.6)), ash if k % 2 == 0 else coal)
	# fallen roof beams, rubble and glowing embers
	for k in range(7):
		var beam := ruin_box(ruin, Vector3(gen.randf_range(-half_x, half_x) * 0.7, 0.55 + gen.randf() * 0.4, gen.randf_range(-half_z, half_z) * 0.7), Vector3(0.22, 0.22, gen.randf_range(2.0, 3.6)), Color("2a1d16"))
		beam.rotation = Vector3(gen.randf_range(-0.35, 0.35), gen.randf() * TAU, gen.randf_range(-0.3, 0.3))
	for k in range(14):
		var size := gen.randf_range(0.5, 1.3)
		var rubble := ruin_box(ruin, Vector3(gen.randf_range(-half_x, half_x) * 0.85, 0.3 + size * 0.25, gen.randf_range(-half_z, half_z) * 0.85), Vector3(size, size * 0.5, size * gen.randf_range(0.6, 1.2)), coal if k % 3 == 0 else (ash if k % 3 == 1 else grey))
		rubble.rotation.y = gen.randf() * TAU
	for k in range(9):
		var ember := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.26
		mesh.radial_segments = 5
		mesh.rings = 3
		ember.mesh = mesh
		ember.material_override = ember_material
		ember.position = Vector3(gen.randf_range(-half_x, half_x) * 0.8, 0.55 + gen.randf() * 0.5, gen.randf_range(-half_z, half_z) * 0.8)
		ruin.add_child(ember)
	var smoke := smoke_column(1.1, 4.0, 8, 0.2)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.8
	smoke.position = Vector3(0, 1.0, 0)
	ruin.add_child(smoke)
	ruins.append({"node": ruin, "id": int(house.id)})

func ruin_box(parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

func animate_fires(dt: float) -> void:
	fire_clock += dt
	if ember_material != null:
		ember_material.emission_energy_multiplier = 1.1 + 0.9 * sin(fire_clock * 2.3) * sin(fire_clock * 0.7 + 1.0)
	for entry in active:
		if entry.get("blaze", null) == null:
			continue
		var heat := clampf(float(entry.age) / life_of(entry), 0.0, 1.0)
		(entry.soot as StandardMaterial3D).albedo_color.a = 0.08 + 0.55 * heat
		(entry.glow as OmniLight3D).light_energy = 1.6 + 0.6 * sin(fire_clock * 9.0 + float(entry.id)) + heat
		for tongue in entry.tongues:
			var node := tongue.node as Node3D
			if not is_instance_valid(node):
				continue
			var wobble: float = 0.75 + 0.35 * sin(fire_clock * float(tongue.speed) + float(tongue.phase))
			node.scale = Vector3((tongue.base as Vector3).x * (0.9 + 0.2 * wobble), (tongue.base as Vector3).y * wobble * (0.8 + 0.5 * heat), (tongue.base as Vector3).z * (0.9 + 0.2 * wobble))
