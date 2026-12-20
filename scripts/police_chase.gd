extends "res://scripts/ambulance_drive.gd"

# 3D mini game: a bank stands on a roundabout. Thieves with money bags run out
# of it and circle around; drive the police car into them to catch them before
# the time is up. Reuses the driving, joystick, pause and HUD of the ambulance
# game. Same API: setup + finished signal.

const MiniVehicles = preload("res://scripts/mini_vehicles.gd")
const P_TIME := 110.0
const P_GOAL := 10
const P_LIVES := 4
const P_ACTIVE := 4
const RING_R := 18.0
const CATCH_RADIUS := 3.0
const THIEF_LIFE := 22.0

var thieves: Array[Dictionary] = []
var popping: Array[Dictionary] = []
var thief_clock := 0.0
var alarm_material: StandardMaterial3D
var materials := {}

static func title_of(_kind: String, lang: String) -> String:
	return "Погоня за ворами" if lang == "ru" else "Bank robbers chase"

func setup(kind_id: String, lang: String) -> void:
	kind = kind_id
	language = lang
	rng.randomize()
	time_left = P_TIME
	var view := get_viewport_rect().size
	position = Vector2.ZERO
	size = view
	z_index = 300
	mouse_filter = Control.MOUSE_FILTER_STOP
	var container := SubViewportContainer.new()
	container.stretch = true
	container.position = Vector2.ZERO
	container.size = view
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	viewport_3d = SubViewport.new()
	viewport_3d.own_world_3d = true
	viewport_3d.size = Vector2i(int(view.x), int(view.y))
	viewport_3d.handle_input_locally = false
	viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport_3d)
	car_pos = Vector2(0.0, 32.0)
	heading = PI
	build_world()
	build_car()
	build_sparks()
	overlay = Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = view
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(draw_overlay)
	add_child(overlay)
	build_hud(view)
	hint_label.text = "Воры с мешками бегают вокруг банка. Подъезжайте к ним вплотную — поймайте %d за %d сек. Не дайте убежать!" % [P_GOAL, int(P_TIME)] if language == "ru" else "Robbers with money bags run around the bank. Ram into them to catch %d in %d s. Don't let them escape!" % [P_GOAL, int(P_TIME)]
	for i in range(2):
		spawn_thief()
	thief_clock = 2.0
	update_camera(1.0)
	refresh_labels()
	running = true

func mat(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var key := str(color) + str(unshaded)
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		if unshaded:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = material
	return materials[key]

# ---------------------------------------------------------------- world

func build_world() -> void:
	var root := Node3D.new()
	root.name = "World"
	viewport_3d.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9d4ee")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff1dc")
	env.ambient_light_energy = 0.75
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -32, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = false
	root.add_child(sun)
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 41.0
	camera.near = 1.0
	camera.far = 220.0
	root.add_child(camera)
	camera.current = true

	var asphalt := Color("565b63")
	var cube := box_mesh()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 1.0
	disc.radial_segments = 56
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	put("box", cube, Vector3(0, -0.2, 0), Vector3(340, 0.4, 340), Color("86b861"))
	# cross roads leading out of the roundabout, then the roundabout itself
	for arm in [Vector2(0, 1), Vector2(0, -1)]:
		put("box", cube, Vector3(0, 0.02, arm.y * 40.0), Vector3(8.0, 0.08, 56.0), asphalt)
	for arm in [Vector2(1, 0), Vector2(-1, 0)]:
		put("box", cube, Vector3(arm.x * 40.0, 0.02, 0), Vector3(56.0, 0.08, 8.0), asphalt)
	put("disc", disc, Vector3(0, 0.03, 0), Vector3(48.0, 0.08, 48.0), asphalt)
	put("disc", disc, Vector3(0, 0.09, 0), Vector3(25.0, 0.2, 25.0), Color("cdc8ba"))
	put("disc", disc, Vector3(0, 0.2, 0), Vector3(22.6, 0.2, 22.6), Color("e3dccb"))
	# The ring is intentionally clean: a raised curb and a few road studs read
	# better than dense decorative stripes during the chase.
	var curb := TorusMesh.new()
	curb.inner_radius = 12.35
	curb.outer_radius = 12.85
	curb.rings = 48
	curb.ring_segments = 8
	put("curb", curb, Vector3(0, 0.25, 0), Vector3.ONE, Color("d2c8ae"))
	# the bank
	put("box", cube, Vector3(0, 3.7, -0.5), Vector3(15.0, 7.0, 12.0), Color("e9e2d2"))
	put("box", cube, Vector3(0, 7.4, -0.5), Vector3(16.0, 0.8, 13.0), Color("b8b09c"))
	put("prism", prism, Vector3(0, 9.0, 5.6), Vector3(13.0, 2.6, 1.2), Color("d8d0bb"))
	put("box", cube, Vector3(0, 0.5, 7.4), Vector3(9.0, 0.6, 2.0), Color("cfc8b6"))
	put("box", cube, Vector3(0, 2.0, 6.05), Vector3(2.6, 3.4, 0.3), Color("5b4636"))
	# back and side exits so robbers do not all come out of the front door
	put("box", cube, Vector3(0, 2.0, -6.52), Vector3(2.6, 3.4, 0.3), Color("5b4636"))
	put("box", cube, Vector3(0, 4.0, -6.9), Vector3(3.4, 0.2, 1.0), Color("b8b09c"))
	for sx in [-1.0, 1.0]:
		put("box", cube, Vector3(sx * 7.52, 2.0, -0.5), Vector3(0.3, 3.4, 2.6), Color("5b4636"))
		put("box", cube, Vector3(sx * 7.9, 4.0, -0.5), Vector3(1.0, 0.2, 3.4), Color("b8b09c"))
	for cx in [-5.2, -3.0, 3.0, 5.2]:
		put("pole", cylinder, Vector3(cx, 3.6, 6.9), Vector3(0.9, 6.4, 0.9), Color("f4efe2"))
	for wx in [-5.5, -2.7, 2.7, 5.5]:
		put("box", cube, Vector3(wx, 4.0, -6.52), Vector3(1.6, 2.0, 0.1), Color("8fb4cf"))
		put("box", cube, Vector3(wx, 4.0, 6.08), Vector3(1.6, 2.0, 0.1), Color("8fb4cf"))
	put("glow", sphere, Vector3(0, 9.8, 5.6), Vector3(2.6, 2.6, 2.6), Color("ffcf3a"), 0.0, true)
	var sign_label := Label3D.new()
	sign_label.text = "БАНК" if language == "ru" else "BANK"
	sign_label.font_size = 96
	sign_label.pixel_size = 0.03
	sign_label.modulate = Color("5b4636")
	sign_label.position = Vector3(0, 7.9, 6.3)
	root.add_child(sign_label)
	var dollar := Label3D.new()
	dollar.text = "$"
	dollar.font_size = 96
	dollar.pixel_size = 0.03
	dollar.modulate = Color("8a6a00")
	dollar.position = Vector3(0, 9.8, 6.3)
	root.add_child(dollar)
	alarm_material = StandardMaterial3D.new()
	alarm_material.albedo_color = Color("e53935")
	alarm_material.emission_enabled = true
	alarm_material.emission = Color("e53935")
	alarm_material.emission_energy_multiplier = 2.0
	for ax in [-6.5, 6.5]:
		var alarm := MeshInstance3D.new()
		var alarm_mesh := SphereMesh.new()
		alarm_mesh.radius = 0.5
		alarm_mesh.height = 1.0
		alarm.mesh = alarm_mesh
		alarm.material_override = alarm_material
		alarm.position = Vector3(ax, 8.2, 0)
		root.add_child(alarm)
	houses.append({"id": 0, "rect": Rect2(-8.0, -7.6, 16.0, 15.2)})
	# neighbourhood outside the roundabout: houses and shops with fenced yards
	var palette := [Color("e3d2a8"), Color("d8bb9c"), Color("c9d4bf"), Color("b8cdd8"), Color("e8dfcd"), Color("d9c4b2")]
	var roofs := [Color("9a5b4a"), Color("6f5a4f"), Color("586a85"), Color("7a4a4a")]
	var shop_names := ["МАГАЗИН", "КАФЕ", "АПТЕКА", "ПЕКАРНЯ", "ЦВЕТЫ", "КНИГИ"] if language == "ru" else ["SHOP", "CAFE", "PHARMACY", "BAKERY", "FLOWERS", "BOOKS"]
	var awning_colours := [Color("c8574b"), Color("4f8a6f"), Color("4b6fa8"), Color("d39b3c")]
	var n := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for pair in [Vector2(34, 34), Vector2(46, 34), Vector2(34, 46), Vector2(46, 46)]:
				var centre := Vector3(sx * pair.x, 0.0, sz * pair.y)
				var toward := Vector2(-sx, 0.0) if pair.x > pair.y or (pair.x == pair.y and n % 2 == 0) else Vector2(0.0, -sz)
				var yaw := atan2(toward.x, toward.y)
				var shop := n % 3 == 0
				var tall := 4.0 + float(n % 3) if not shop else 4.4
				var colour: Color = palette[n % palette.size()]
				var roof: Color = roofs[n % roofs.size()]
				put("box", cube, centre + Vector3(0, tall * 0.5, 0), Vector3(8.0, tall, 7.0) if absf(toward.x) < 0.5 else Vector3(7.0, tall, 8.0), colour, 0.0)
				if shop:
					put("box", cube, centre + Vector3(0, tall + 0.2, 0), Vector3(8.4, 0.5, 7.4) if absf(toward.x) < 0.5 else Vector3(7.4, 0.5, 8.4), roof, 0.0)
					shop_front(root, cube, centre, yaw, 8.0 if absf(toward.x) < 0.5 else 7.0, 7.0 if absf(toward.x) < 0.5 else 8.0, awning_colours[n % awning_colours.size()], shop_names[(n / 3) % shop_names.size()])
				else:
					put("prism", prism, centre + Vector3(0, tall + 1.2, 0), Vector3(8.8, 2.4, 7.8) if absf(toward.x) < 0.5 else Vector3(7.8, 2.4, 8.8), roof, 0.0 if absf(toward.x) < 0.5 else PI * 0.5)
					house_facade(cube, centre, yaw, 7.0 if absf(toward.x) < 0.5 else 8.0, 8.0 if absf(toward.x) < 0.5 else 7.0, tall, n, roof)
				houses.append({"id": houses.size(), "rect": Rect2(centre.x - 4.2, centre.z - 3.7, 8.4, 7.4) if absf(toward.x) < 0.5 else Rect2(centre.x - 3.7, centre.z - 4.2, 7.4, 8.4)})
				# fenced yard with a flower bed by the door
				yard_fence(cube, centre, 6.4, 6.4, toward)
				var bed := centre + Vector3(toward.x, 0.0, toward.y) * 5.2 + Vector3(-toward.y, 0.0, toward.x) * 2.6
				flower_bed(cube, sphere, bed, 2.2, 0.9, n)
				n += 1
	# bank island: low fence ring with bollards and flower beds
	for i in range(36):
		var a := float(i) / 36.0 * TAU
		if absf(sin(a)) < 0.12 and cos(a) > 0.0:
			continue
		put("pole", cylinder, Vector3(sin(a) * 12.9, 0.45, cos(a) * 12.9), Vector3(0.2, 0.9, 0.2), Color("f1eee4"))
		var a2 := a + TAU / 72.0
		put("box", cube, Vector3(sin(a2) * 12.9, 0.85, cos(a2) * 12.9), Vector3(0.1, 0.1, 2.3), Color("f1eee4"), a2 + PI * 0.5)
		put("box", cube, Vector3(sin(a2) * 12.9, 0.45, cos(a2) * 12.9), Vector3(0.1, 0.1, 2.3), Color("f1eee4"), a2 + PI * 0.5)
	for i in range(8):
		var a := float(i) / 8.0 * TAU + PI / 8.0
		flower_bed(cube, sphere, Vector3(sin(a) * 10.4, 0.2, cos(a) * 10.4), 2.6, 1.0, i, a + PI * 0.5)
	for i in range(14):
		var a := float(i) / 14.0 * TAU + 0.2
		var tree := Vector3(sin(a) * 29.0, 0.0, cos(a) * 29.0)
		if absf(tree.x) < 6.0 or absf(tree.z) < 6.0:
			continue
		put("pole", cylinder, tree + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5), Color("6b4a2f"))
		put("crown", sphere, tree + Vector3(0, 3.0, 0), Vector3(3.0, 3.0, 3.0), Color("4f9a45"))
	for i in range(12):
		var a := float(i) / 12.0 * TAU
		put("pole", cylinder, Vector3(sin(a) * 25.3, 1.8, cos(a) * 25.3), Vector3(0.18, 3.6, 0.18), Color("40464d"))
		put("glow", sphere, Vector3(sin(a) * 25.3, 3.8, cos(a) * 25.3), Vector3(0.6, 0.6, 0.6), Color("ffe9a3"), 0.0, true)
	# Zebra crossings on every arm and wired utility poles around the roundabout.
	for arm in [Vector2(0, 1), Vector2(0, -1)]:
		add_crosswalk(cube, Vector3(0, 0.0, arm.y * 22.0), false)
	for arm in [Vector2(1, 0), Vector2(-1, 0)]:
		add_crosswalk(cube, Vector3(arm.x * 22.0, 0.0, 0), true)
	var pole_ring: Array[Vector3] = []
	for i in range(8):
		var a := float(i) / 8.0 * TAU + PI / 8.0
		pole_ring.append(Vector3(sin(a) * 34.0, 0.0, cos(a) * 34.0))
	for i in range(pole_ring.size()):
		add_utility_pole(cube, cylinder, pole_ring[i])
		var next_pole: Vector3 = pole_ring[(i + 1) % pole_ring.size()]
		for side in [-1.0, 1.0]:
			put_wire(cube, wire_anchor(pole_ring[i], side), wire_anchor(next_pole, side), 1.3)
	build_city_extras(cube, cylinder, sphere, 58.0, [0.0])
	flush_batches(root)

func yard_fence(cube: Mesh, centre: Vector3, half_x: float, half_z: float, toward: Vector2) -> void:
	var white := Color("f1eee4")
	var corners := [Vector3(-half_x, 0, -half_z), Vector3(half_x, 0, -half_z), Vector3(half_x, 0, half_z), Vector3(-half_x, 0, half_z)]
	for i in range(4):
		var from: Vector3 = centre + corners[i]
		var to: Vector3 = centre + corners[(i + 1) % 4]
		var length := from.distance_to(to)
		var steps := int(length / 1.1)
		var middle := (from + to) * 0.5
		# leave a gate gap on the side that faces the street
		var side_normal := Vector2((to - from).z, -(to - from).x).normalized()
		var gate := side_normal.dot(toward) > 0.7
		for k in range(steps + 1):
			var t := float(k) / float(steps)
			var post := from.lerp(to, t)
			if gate and absf(t - 0.5) < 0.16:
				continue
			put("box", cube, post + Vector3(0, 0.45, 0), Vector3(0.12, 0.9, 0.12), white)
		var yaw := atan2(to.x - from.x, to.z - from.z)
		if gate:
			for part in [-1.0, 1.0]:
				var mid := from.lerp(to, 0.5 + part * 0.29)
				for h in [0.3, 0.7]:
					put("box", cube, mid + Vector3(0, h, 0), Vector3(0.07, 0.07, length * 0.34), white, yaw)
		else:
			for h in [0.3, 0.7]:
				put("box", cube, middle + Vector3(0, h, 0), Vector3(0.07, 0.07, length), white, yaw)

func flower_bed(cube: Mesh, sphere: Mesh, at: Vector3, w: float, d: float, seed_value: int, yaw: float = 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	put("box", cube, at + Vector3(0, 0.25, 0), Vector3(w, 0.5, d), Color("8a6b4a"), yaw)
	put("box", cube, at + Vector3(0, 0.5, 0), Vector3(w - 0.2, 0.12, d - 0.2), Color("5a4332"), yaw)
	var colours := [Color("d9627a"), Color("f0cf5a"), Color("f4f1e8"), Color("a77bd1"), Color("e8905a")]
	for i in range(8):
		var fx := (float(i % 4) / 3.0 - 0.5) * (w - 0.5)
		var fz := (float(i / 4) - 0.5) * (d - 0.4)
		put("glow", sphere, at + turn * Vector3(fx, 0.72, fz), Vector3(0.38, 0.38, 0.38), colours[(i + seed_value) % colours.size()], 0.0, true)

func shop_front(root: Node3D, cube: Mesh, centre: Vector3, yaw: float, w: float, d: float, awning: Color, text: String) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var front := d * 0.5 + 0.03
	put("box", cube, centre + turn * Vector3(-w * 0.18, 1.6, front), Vector3(w * 0.5, 2.2, 0.12), Color("efe8d8"), yaw)
	put("box", cube, centre + turn * Vector3(-w * 0.18, 1.6, front + 0.05), Vector3(w * 0.5 - 0.3, 1.9, 0.12), Color("9fc2d6"), yaw)
	put("box", cube, centre + turn * Vector3(w * 0.28, 1.3, front), Vector3(1.4, 2.4, 0.12), Color("efe8d8"), yaw)
	put("box", cube, centre + turn * Vector3(w * 0.28, 1.2, front + 0.05), Vector3(1.1, 2.1, 0.12), Color("3e6b64"), yaw)
	# striped awning over the whole front
	var stripes := 8
	var stripe_w := (w - 0.6) / float(stripes)
	for i in range(stripes):
		var x := -w * 0.5 + 0.3 + stripe_w * (float(i) + 0.5)
		put("box", cube, centre + turn * Vector3(x, 3.0, front + 0.75), Vector3(stripe_w, 0.12, 1.5), awning if i % 2 == 0 else Color("f4f1e8"), yaw)
		put("box", cube, centre + turn * Vector3(x, 2.78, front + 1.45), Vector3(stripe_w, 0.34, 0.08), awning if i % 2 == 0 else Color("f4f1e8"), yaw)
	put("box", cube, centre + turn * Vector3(0, 3.95, front + 0.05), Vector3(w * 0.7, 0.9, 0.16), Color("3a3f48"), yaw)
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.022
	label.modulate = Color("ffe9a3")
	label.position = centre + turn * Vector3(0, 3.95, front + 0.16)
	label.rotation.y = yaw
	root.add_child(label)
	for sx in [-1.0, 1.0]:
		window_unit(cube, centre + turn * Vector3(sx * w * 0.28, 5.4, front + 0.02), yaw)

func build_car() -> void:
	car = Node3D.new()
	car.name = "PoliceCar"
	viewport_3d.get_child(0).add_child(car)
	car_body = Node3D.new()
	car.add_child(car_body)
	var data: Dictionary = MiniVehicles.police(car, car_body, language)
	for item: Node3D in data.wheels:
		wheels.append(item)
	for item: StandardMaterial3D in data.bars:
		bar_materials.append(item)
	apply_car_transform()

# ---------------------------------------------------------------- thieves

func ring_point(angle: float, lateral: float) -> Vector2:
	return Vector2(sin(angle), cos(angle)) * (RING_R + lateral)

func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat(color)
	parent.add_child(instance)

func spawn_thief() -> void:
	# Pick the bank exit farthest from the police car, so waiting at one door does not work.
	var exits := [0.0, PI * 0.5, PI, PI * 1.5]
	var best_angle: float = exits[0]
	var best_distance := -1.0
	var far: Array[float] = []
	for exit_angle: float in exits:
		var distance := ring_point(exit_angle, 0.0).distance_to(car_pos)
		if distance > best_distance:
			best_distance = distance
			best_angle = exit_angle
		if distance > 16.0:
			far.append(exit_angle)
	var chosen: float = far[rng.randi_range(0, far.size() - 1)] if not far.is_empty() else best_angle
	var car_angle := atan2(car_pos.x, car_pos.y)
	var run_dir := -1.0 if sin(car_angle - chosen) > 0.0 else 1.0
	var node := Node3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(0.7, 1.0, 0.45)
	var head := SphereMesh.new()
	head.radius = 0.28
	head.height = 0.56
	head.radial_segments = 8
	head.rings = 4
	var leg := BoxMesh.new()
	leg.size = Vector3(0.25, 0.7, 0.28)
	var mask := BoxMesh.new()
	mask.size = Vector3(0.52, 0.16, 0.1)
	var sack := SphereMesh.new()
	sack.radius = 0.5
	sack.height = 0.9
	sack.radial_segments = 8
	sack.rings = 4
	var stripe_dark := Color("2a2d33")
	var shirts := [Color("e0554f"), Color("4f8fe0"), Color("4fb56e"), Color("eab240"), Color("a566d9"), Color("ee8a3c"), Color("3cb9b9"), Color("e66aa0")]
	var trousers := [Color("2a2d33"), Color("3d4a6b"), Color("5a4a3a"), Color("4a5a47")]
	var picked := rng.randi_range(0, shirts.size() - 1)
	stripe_dark = trousers[rng.randi_range(0, trousers.size() - 1)]
	part(node, body, Vector3(0, 1.2, 0), shirts[picked])
	part(node, leg, Vector3(-0.18, 0.35, 0), stripe_dark)
	part(node, leg, Vector3(0.18, 0.35, 0), stripe_dark)
	part(node, head, Vector3(0, 1.95, 0), Color("f0c9a0"))
	part(node, mask, Vector3(0, 1.98, 0.22), Color("111111"))
	var bag := Node3D.new()
	bag.position = Vector3(0, 1.45, -0.55)
	node.add_child(bag)
	part(bag, sack, Vector3.ZERO, Color("c9b58a"))
	var tie := BoxMesh.new()
	tie.size = Vector3(0.2, 0.25, 0.2)
	part(bag, tie, Vector3(0, 0.5, 0), Color("c9b58a"))
	var coin := CylinderMesh.new()
	coin.top_radius = 0.22
	coin.bottom_radius = 0.22
	coin.height = 0.06
	coin.radial_segments = 10
	var coin_mesh := MeshInstance3D.new()
	coin_mesh.mesh = coin
	coin_mesh.material_override = mat(Color("ffd24a"), true)
	coin_mesh.rotation_degrees = Vector3(90, 0, 0)
	coin_mesh.position = Vector3(0, 0.05, -0.48)
	bag.add_child(coin_mesh)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.2
	torus.outer_radius = 1.55
	torus.rings = 20
	torus.ring_segments = 4
	ring.mesh = torus
	ring.material_override = mat(Color("ffd24a"), true)
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = Vector3(0, 0.15, 0)
	node.add_child(ring)
	viewport_3d.get_child(0).add_child(node)
	var thief := {
		"node": node, "angle": chosen, "dir": run_dir, "door": Vector2(sin(chosen), cos(chosen)) * 8.8,
		"lat": 0.0, "phase": rng.randf() * TAU, "age": 0.0, "flip": 0.0, "pos": Vector2(sin(chosen), cos(chosen)) * 8.8, "ring": ring,
	}
	thieves.append(thief)
	node.position = Vector3(sin(chosen) * 8.8, 0, cos(chosen) * 8.8)

func update_thieves(dt: float) -> void:
	for thief in thieves.duplicate():
		thief.age = float(thief.age) + dt
		thief.flip = maxf(0.0, float(thief.flip) - dt)
		var pos: Vector2 = thief.pos
		var to_car := car_pos - pos
		var distance := to_car.length()
		var tangent := Vector2(cos(float(thief.angle)), -sin(float(thief.angle))) * float(thief.dir)
		var speed_now := 7.0
		if distance < 15.0:
			speed_now = 9.5
			if distance < 12.0 and float(thief.flip) <= 0.0 and to_car.dot(tangent) > 3.0:
				thief.dir = -float(thief.dir)
				thief.flip = 1.5
		thief.angle = float(thief.angle) + float(thief.dir) * speed_now / RING_R * dt
		thief.lat = 2.6 * sin(float(thief.age) * 1.6 + float(thief.phase))
		var target := ring_point(float(thief.angle), float(thief.lat))
		if float(thief.age) < 1.0:
			target = (thief.door as Vector2).lerp(target, float(thief.age))
		thief.pos = target
		var node: Node3D = thief.node
		node.position = Vector3(target.x, absf(sin(float(thief.age) * 14.0)) * 0.18, target.y)
		var heading_vec := Vector2(cos(float(thief.angle)), -sin(float(thief.angle))) * float(thief.dir)
		node.rotation.y = atan2(heading_vec.x, heading_vec.y)
		var hurry: float = clampf((float(thief.age) - (THIEF_LIFE - 5.0)) / 5.0, 0.0, 1.0)
		(thief.ring as Node3D).scale = Vector3(1.0 + 0.15 * sin(siren_clock * 6.0) * hurry, 0.05, 1.0 + 0.15 * sin(siren_clock * 6.0) * hurry)
		if float(thief.age) > 0.7 and target.distance_to(car_pos) < CATCH_RADIUS:
			catch_thief(thief)
		elif float(thief.age) >= THIEF_LIFE:
			thieves.erase(thief)
			(thief.node as Node).queue_free()
			missed += 1
			spawn_clock = 0.0
	for pop in popping.duplicate():
		pop.t = float(pop.t) + dt
		var node: Node3D = pop.node
		if not is_instance_valid(node) or float(pop.t) >= 0.35:
			if is_instance_valid(node):
				node.queue_free()
			popping.erase(pop)
			continue
		var k := float(pop.t) / 0.35
		node.scale = Vector3.ONE * (1.0 - k)
		node.position = node.position.lerp(Vector3(car_pos.x, 1.6, car_pos.y), k)

func catch_thief(thief: Dictionary) -> void:
	thieves.erase(thief)
	score += 1
	(thief.ring as Node).queue_free()
	popping.append({"node": thief.node, "t": 0.0})
	spawn_sparks(thief.pos)

# ---------------------------------------------------------------- hud and loop

func draw_overlay() -> void:
	var center := joy_center()
	overlay.draw_circle(center, 84.0, Color(1, 1, 1, 0.16))
	overlay.draw_arc(center, 84.0, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	overlay.draw_circle(center + joy * 84.0, 36.0, Color(1, 1, 1, 0.55 if joy_touch else 0.32))
	if camera == null:
		return
	var view := size
	for thief in thieves:
		var world := Vector3((thief.pos as Vector2).x, 3.2, (thief.pos as Vector2).y)
		var screen_pos: Vector2 = camera.unproject_position(world)
		var behind: bool = camera.is_position_behind(world)
		var margin := 44.0
		var inside: bool = not behind and screen_pos.x > margin and screen_pos.x < view.x - margin and screen_pos.y > 110.0 and screen_pos.y < view.y - margin
		if inside:
			continue
		var centre := view * 0.5
		var direction: Vector2 = screen_pos - centre
		if behind:
			direction = -direction
		if direction.length() < 1.0:
			continue
		direction = direction.normalized()
		var t := 9999.0
		if absf(direction.x) > 0.001:
			t = minf(t, (view.x * 0.5 - margin) / absf(direction.x))
		if absf(direction.y) > 0.001:
			t = minf(t, (view.y * 0.5 - margin - 40.0) / absf(direction.y))
		var tip := centre + direction * t
		var side := Vector2(-direction.y, direction.x)
		overlay.draw_colored_polygon(PackedVector2Array([tip + direction * 18.0, tip - direction * 14.0 + side * 16.0, tip - direction * 14.0 - side * 16.0]), Color("ffd24a"))
		overlay.draw_string(ThemeDB.fallback_font, tip - direction * 30.0 - Vector2(6, -8), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

func refresh_labels() -> void:
	timer_label.text = "⏱ %d" % ceili(time_left)
	score_label.text = "$ %d/%d   %s%s" % [score, P_GOAL, "●".repeat(maxi(0, P_LIVES - missed)), "○".repeat(mini(missed, P_LIVES))]

func update_world(dt: float) -> void:
	siren_clock += dt
	spark_cooldown = maxf(0.0, spark_cooldown - dt)
	hint_label.visible = time_left > P_TIME - 9.0
	var phase := int(siren_clock * 4.0) % 2
	if bar_materials.size() == 2:
		bar_materials[0].emission_energy_multiplier = 2.6 if phase == 0 else 0.15
		bar_materials[1].emission_energy_multiplier = 0.15 if phase == 0 else 2.6
	if alarm_material != null:
		alarm_material.emission_energy_multiplier = 2.4 if phase == 0 else 0.2
	var pitch_target := clampf(-accel_long * 0.012, -0.1, 0.1)
	var lateral := speed * yaw_rate
	var roll_target := clampf(lateral * 0.012, -0.12, 0.12)
	pitch_vel += ((pitch_target - pitch) * 90.0 - pitch_vel * 7.0) * dt
	pitch += pitch_vel * dt
	roll_vel += ((roll_target - roll) * 80.0 - roll_vel * 6.5) * dt
	roll += roll_vel * dt
	apply_car_transform()

func _process(delta: float) -> void:
	if not running or ended or paused:
		return
	var dt := minf(delta, 0.05)
	time_left = maxf(0.0, time_left - dt)
	var input := joy if joy.length() > 0.05 else keyboard_input()
	drive(dt, input)
	update_world(dt)
	update_thieves(dt)
	thief_clock -= dt
	if thief_clock <= 0.0 and thieves.size() < P_ACTIVE:
		spawn_thief()
		thief_clock = rng.randf_range(1.8, 3.0)
	elif thieves.size() < 2:
		spawn_thief()
	update_camera(dt * 4.0)
	refresh_labels()
	overlay.queue_redraw()
	if score >= P_GOAL:
		_end(true)
	elif missed >= P_LIVES or time_left <= 0.0:
		_end(false)

# The bank island in the middle of the roundabout is closed for traffic.
func resolve_collisions() -> void:
	super.resolve_collisions()
	var radius := 13.6
	var length := car_pos.length()
	if length < radius:
		var normal := car_pos / length if length > 0.001 else Vector2(0, 1)
		car_pos = normal * radius
		if absf(speed) > 1.5:
			spawn_sparks(normal * 12.5)
		speed *= 0.4
