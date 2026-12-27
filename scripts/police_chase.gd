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
var bed_stem: CylinderMesh
var bed_leaf: SphereMesh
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
	put("disc", disc, Vector3(0, 0.015, 0), Vector3(53.0, 0.06, 53.0), Color("d8d2c0"))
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
	bed_stem = CylinderMesh.new()
	bed_stem.top_radius = 0.5
	bed_stem.bottom_radius = 0.5
	bed_stem.height = 1.0
	bed_stem.radial_segments = 5
	bed_leaf = SphereMesh.new()
	bed_leaf.radius = 0.5
	bed_leaf.height = 1.0
	bed_leaf.radial_segments = 6
	bed_leaf.rings = 3
	build_bank(root, cube, cylinder, sphere, prism)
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
	# bank island: grey sectional fence with a front gate, 3D flower beds, statues
	bank_fence(cube, cylinder)
	for i in range(8):
		var a := float(i) / 8.0 * TAU + PI / 8.0
		flower_bed(cube, sphere, Vector3(sin(a) * 10.4, 0.2, cos(a) * 10.4), 2.6, 1.0, i, a + PI * 0.5)
	build_streets(cube, cylinder, sphere)
	build_statues(cube, cylinder, sphere, prism)
	build_district(root, cube, cylinder, sphere, prism)
	build_city_extras(cube, cylinder, sphere, 58.0, [0.0])
	flush_batches(root)


const STREET_X := 32.0
const BLOCK_NEAR := 7.6
const BLOCK_FAR := 56.0

func slab(cube: Mesh, centre_x: float, centre_z: float, size_x: float, size_z: float, colour: Color, top: float = 0.16) -> void:
	put("box", cube, Vector3(centre_x, top * 0.5, centre_z), Vector3(size_x, top, size_z), colour)

func build_streets(cube: Mesh, cylinder: Mesh, sphere: Mesh) -> void:
	var asphalt := Color("565b63")
	var walk := Color("d8d2c0")
	var kerb := Color("bdb7a6")
	# secondary streets: x = +-32 (running along z) and z = +-32 (running along x)
	for sgn in [-1.0, 1.0]:
		put("box", cube, Vector3(sgn * STREET_X, 0.02, 0), Vector3(6.0, 0.08, 116.0), asphalt)
		put("box", cube, Vector3(0, 0.025, sgn * STREET_X), Vector3(116.0, 0.08, 6.0), asphalt)
	# sidewalks beside the arms (between the ring and the first street, then beyond it)
	for sgn in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			for seg: Vector2 in [Vector2(26.0, 29.0), Vector2(35.0, 67.5)]:
				var mid: float = (seg.x + seg.y) * 0.5
				var len: float = seg.y - seg.x
				slab(cube, side * 5.2, sgn * mid, 2.4, len, walk)
				slab(cube, sgn * mid, side * 5.2, len, 2.4, walk)
	# sidewalks beside the secondary streets, broken at the arms and crossings
	for sgn in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			for seg: Vector2 in [Vector2(6.6, 29.0), Vector2(35.0, 57.5)]:
				for other in [-1.0, 1.0]:
					var mid: float = other * (seg.x + seg.y) * 0.5
					var len: float = seg.y - seg.x
					slab(cube, sgn * (STREET_X + side * 3.9), mid, 1.8, len, walk)
					slab(cube, mid, sgn * (STREET_X + side * 3.9), len, 1.8, walk)
	_street_markings(cube)
	# crosswalks sit on the approach roads just before the roundabout, and at the first crossing
	for arm in [Vector2(0, 1), Vector2(0, -1)]:
		add_crosswalk(cube, Vector3(0, 0.0, arm.y * 27.9), false)
		add_crosswalk(cube, Vector3(0, 0.0, arm.y * 36.4), false)
	for arm in [Vector2(1, 0), Vector2(-1, 0)]:
		add_crosswalk(cube, Vector3(arm.x * 27.9, 0.0, 0), true)
		add_crosswalk(cube, Vector3(arm.x * 36.4, 0.0, 0), true)
	# lamps along the sidewalks
	for i in range(16):
		var a := float(i) / 16.0 * TAU + TAU / 32.0
		var lamp := Vector3(sin(a) * 27.0, 0.0, cos(a) * 27.0)
		if absf(lamp.x) < 7.0 or absf(lamp.z) < 7.0 or absf(absf(lamp.x) - STREET_X) < 5.0 or absf(absf(lamp.z) - STREET_X) < 5.0:
			continue
		street_lamp(cube, cylinder, sphere, lamp)
	for sgn in [-1.0, 1.0]:
		for dist in [44.0, 58.0]:
			for side in [-1.0, 1.0]:
				street_lamp(cube, cylinder, sphere, Vector3(side * 5.2, 0.0, sgn * dist))
				street_lamp(cube, cylinder, sphere, Vector3(sgn * dist, 0.0, side * 5.2))
		for run in [13.0, 24.0, 44.0, 52.0]:
			for other in [-1.0, 1.0]:
				street_lamp(cube, cylinder, sphere, Vector3(sgn * (STREET_X - 3.9), 0.0, other * run))
				street_lamp(cube, cylinder, sphere, Vector3(other * run, 0.0, sgn * (STREET_X - 3.9)))
	# utility poles stand on the sidewalks, wires run along the street
	for sgn in [-1.0, 1.0]:
		var z_row: Array = []
		var x_row: Array = []
		for run in [-46.9, -18.3, 18.3, 46.9]:
			z_row.append(Vector3(sgn * (STREET_X + 3.9), 0.0, run))
			x_row.append(Vector3(run, 0.0, sgn * (STREET_X + 3.9)))
		add_pole_row(cube, cylinder, z_row, false, 1.4)
		add_pole_row(cube, cylinder, x_row, true, 1.4)
		for side in [-1.0, 1.0]:
			var arm_z: Array = []
			var arm_x: Array = []
			for dist in [41.0, 52.0, 63.0]:
				arm_z.append(Vector3(side * 5.2, 0.0, sgn * dist))
				arm_x.append(Vector3(sgn * dist, 0.0, side * 5.2))
			add_pole_row(cube, cylinder, arm_z, false, 1.0)
			add_pole_row(cube, cylinder, arm_x, true, 1.0)

func _street_markings(cube: Mesh) -> void:
	var white := Color("f1efe6")
	var yellow := Color("e9c24b")
	for sgn in [-1.0, 1.0]:
		# arms: yellow centre dashes and white edge lines, broken at the first crossing
		for k in range(0, 40):
			var dist := 26.8 + float(k) * 2.4
			if dist > 66.0:
				break
			if dist > 28.5 and dist < 36.0:
				continue
			put("box", cube, Vector3(0, 0.1, sgn * dist), Vector3(0.22, 0.02, 1.3), yellow)
			put("box", cube, Vector3(sgn * dist, 0.1, 0), Vector3(1.3, 0.02, 0.22), yellow)
		for side in [-3.6, 3.6]:
			for seg: Vector2 in [Vector2(26.4, 28.9), Vector2(35.1, 67.0)]:
				var mid: float = (seg.x + seg.y) * 0.5
				put("box", cube, Vector3(side, 0.1, sgn * mid), Vector3(0.16, 0.02, seg.y - seg.x), white)
				put("box", cube, Vector3(sgn * mid, 0.1, side), Vector3(seg.y - seg.x, 0.02, 0.16), white)
		# secondary streets: white centre dashes
		for k in range(0, 24):
			var run := 8.0 + float(k) * 2.4
			if run > 56.0 or absf(run - STREET_X) < 4.2:
				continue
			for other in [-1.0, 1.0]:
				put("box", cube, Vector3(sgn * STREET_X, 0.1, other * run), Vector3(0.18, 0.02, 1.2), white)
				put("box", cube, Vector3(other * run, 0.1, sgn * STREET_X), Vector3(1.2, 0.02, 0.18), white)
	var dashes := 44
	for i in range(dashes):
		var a := float(i) / float(dashes) * TAU
		put("box", cube, Vector3(sin(a) * 18.4, 0.1, cos(a) * 18.4), Vector3(0.22, 0.02, 2.2), white, a + PI * 0.5)

# ---------------------------------------------------------------- district

const WALLS := [Color("e3d2a8"), Color("d8bb9c"), Color("c9d4bf"), Color("b8cdd8"), Color("e8dfcd"), Color("d9c4b2"), Color("c7b5a0"), Color("e0c9c1"), Color("b9b4a8"), Color("cfd9a8")]
const ROOFS := [Color("9a5b4a"), Color("6f5a4f"), Color("586a85"), Color("7a4a4a"), Color("4e5d4a"), Color("3f4650")]
const HEIGHTS := [3.6, 4.4, 5.2, 6.4, 3.8, 8.4, 4.8, 10.8, 5.8, 3.6, 7.4, 4.2]
const SHOP_NAMES := ["GROCERY", "CAFE", "PHARMACY", "BAKERY", "FLOWERS", "BOOKS", "DINER", "HARDWARE"]

func lot_list() -> Array:
	# Lots for one quadrant in positive coordinates. `front` is the street side.
	var lots: Array = []
	var depth_pick := [6.4, 5.6, 7.2, 6.0, 8.0, 6.8]
	# block A: east of the first street, facing west
	for k in range(3):
		lots.append({"z": 11.2 + 7.1 * float(k), "w": 6.2, "face": Vector2(-1, 0), "line": 38.6})
	# block B (corner): three facing west, one facing the cross street
	for k in range(3):
		lots.append({"z": 40.9 + 6.0 * float(k), "w": 5.4, "face": Vector2(-1, 0), "line": 38.6})
	lots.append({"x": 51.5, "w": 7.0, "face": Vector2(0, -1), "line": 38.6})
	# block C: north of the cross street, facing south (mirror of A)
	for k in range(3):
		lots.append({"x": 11.2 + 7.1 * float(k), "w": 6.2, "face": Vector2(0, -1), "line": 38.6})
	for i in range(lots.size()):
		lots[i].depth = depth_pick[i % depth_pick.size()]
	return lots

func build_district(root: Node3D, cube: Mesh, cylinder: Mesh, sphere: Mesh, prism: Mesh) -> void:
	var n := 0
	var lots := lot_list()
	for sx in [1.0, -1.0]:
		for sz in [1.0, -1.0]:
			for lot in lots:
				var face: Vector2 = lot.face
				var depth: float = lot.depth
				var width: float = lot.w
				var centre := Vector3.ZERO
				if absf(face.x) > 0.5:
					centre = Vector3(sx * (float(lot.line) + depth * 0.5), 0.0, sz * float(lot.z))
				else:
					centre = Vector3(sx * float(lot.x), 0.0, sz * (float(lot.line) + depth * 0.5))
				var toward := Vector2(face.x * sx, face.y * sz)
				build_lot(root, cube, cylinder, sphere, prism, centre, toward, width, depth, n)
				n += 1

func build_lot(root: Node3D, cube: Mesh, cylinder: Mesh, sphere: Mesh, prism: Mesh, centre: Vector3, toward: Vector2, w: float, d: float, n: int) -> void:
	var yaw := atan2(toward.x, toward.y)
	var turn := Basis(Vector3.UP, yaw)
	var tall: float = HEIGHTS[(n * 5 + n / 7) % HEIGHTS.size()]
	var kind := n % 4
	if tall >= 8.0:
		kind = 3
	elif n % 9 == 4:
		kind = 2
	var wall: Color = WALLS[(n * 3 + n / 5) % WALLS.size()]
	var roof: Color = ROOFS[(n * 7 + n / 3) % ROOFS.size()]
	if kind == 3:
		d = maxf(d, 7.2)
		w = maxf(w, 6.2)
	var footprint_x := w if absf(toward.x) < 0.5 else d
	var footprint_z := d if absf(toward.x) < 0.5 else w
	# body
	put("box", cube, centre + Vector3(0, tall * 0.5 + 0.1, 0), Vector3(w, tall, d), wall, yaw)
	put("box", cube, centre + Vector3(0, 0.2, 0), Vector3(w + 0.3, 0.3, d + 0.3), Color("cfc8b6"), yaw)
	# roof by kind
	if kind == 0 or kind == 2 and n % 2 == 0:
		var ridge_yaw := yaw if n % 2 == 0 else yaw + PI * 0.5
		var rw := w + 0.6 if n % 2 == 0 else d + 0.6
		var rd := d + 0.6 if n % 2 == 0 else w + 0.6
		put("prism", prism, centre + Vector3(0, tall + 1.3, 0), Vector3(rw, 2.4, rd), roof, ridge_yaw)
	else:
		put("box", cube, centre + Vector3(0, tall + 0.35, 0), Vector3(w + 0.4, 0.5, d + 0.4), roof, yaw)
		put("box", cube, centre + Vector3(0, tall + 0.75, 0), Vector3(w - 0.4, 0.3, d - 0.4), Color("8c8f94"), yaw)
		if kind == 3:
			put("box", cube, centre + turn * Vector3(w * 0.2, tall + 1.6, -d * 0.15), Vector3(1.6, 1.4, 1.4), Color("9a9ea4"), yaw)
			put("cylinder", cylinder, centre + turn * Vector3(-w * 0.25, tall + 1.6, d * 0.1), Vector3(0.9, 1.3, 0.9), Color("a6a29a"))
	if kind == 1 and n % 2 == 1:
		put("box", cube, centre + turn * Vector3(-w * 0.2, tall + 1.2, 0), Vector3(1.1, 1.5, 1.1), Color("b7a99a"), yaw)
	if n % 3 == 0 and kind != 3:
		put("box", cube, centre + turn * Vector3(w * 0.28, tall + 2.0, -d * 0.2), Vector3(0.7, 1.8, 0.7), Color("9c8f84"), yaw)
	# facade
	var front := d * 0.5 + 0.03
	var floors := maxi(1, int((tall - 0.4) / 2.6))
	var door_x := (-w * 0.25) if n % 2 == 0 else (w * 0.25)
	if kind == 2:
		shop_front(root, cube, centre, yaw, w, d, [Color("c8574b"), Color("4f8a6f"), Color("4b6fa8"), Color("d39b3c")][n % 4], SHOP_NAMES[(n / 3) % SHOP_NAMES.size()])
	else:
		put("box", cube, centre + turn * Vector3(door_x, 1.2, front), Vector3(1.4, 2.1, 0.1), Color("efe8d8"), yaw)
		put("box", cube, centre + turn * Vector3(door_x, 1.15, front + 0.05), Vector3(1.05, 1.95, 0.1), [Color("7a4b3a"), Color("3e6b64"), Color("52647f"), Color("8a4a3c"), Color("5d5f3a")][n % 5], yaw)
		put("box", cube, centre + turn * Vector3(door_x, 2.6, front + 0.5), Vector3(1.9, 0.14, 1.0), roof, yaw)
		put("box", cube, centre + turn * Vector3(door_x, 0.28, front + 0.55), Vector3(1.6, 0.2, 1.0), Color("cfc8b6"), yaw)
		for f in range(floors):
			var y := 1.95 + float(f) * 2.7
			for wx in [-w * 0.32, w * 0.32]:
				if f == 0 and absf(wx - door_x) < 1.4:
					continue
				window_unit(cube, centre + turn * Vector3(wx, y, front + 0.02), yaw)
			if f > 0 and kind == 3:
				put("box", cube, centre + turn * Vector3(0, y - 0.7, front + 0.55), Vector3(w * 0.5, 0.15, 1.1), Color("b8b1a2"), yaw)
				put("box", cube, centre + turn * Vector3(0, y - 0.25, front + 1.05), Vector3(w * 0.5, 0.5, 0.06), Color("8c8f94"), yaw)
	if kind == 2:
		for f in range(1, floors):
			var y2 := 1.95 + float(f) * 2.7 + 0.8
			for wx in [-w * 0.3, 0.0, w * 0.3]:
				window_unit(cube, centre + turn * Vector3(wx, y2, front + 0.02), yaw)
	# side windows, a garage on some houses, an awning in front of others
	for f in range(floors):
		var ys := 1.95 + float(f) * 2.7
		for sdir in [-1.0, 1.0]:
			window_unit(cube, centre + turn * Vector3(sdir * (w * 0.5 + 0.02), ys, 0.0), yaw + PI * 0.5 * sdir)
	if kind == 0 and n % 2 == 1:
		put("box", cube, centre + turn * Vector3(w * 0.5 + 1.2, 1.3, 0.3), Vector3(2.4, 2.4, d * 0.7), wall, yaw)
		put("box", cube, centre + turn * Vector3(w * 0.5 + 1.2, 1.4, 0.3 + d * 0.35 + 0.03), Vector3(1.8, 1.8, 0.08), Color("d6d2c6"), yaw)
		put("box", cube, centre + turn * Vector3(w * 0.5 + 1.2, 2.7, 0.3), Vector3(2.6, 0.3, d * 0.75), roof, yaw)
		put("box", cube, centre + turn * Vector3(w * 0.5 + 1.2, 0.06, front + 2.2), Vector3(2.2, 0.06, 4.2), Color("9a9a98"), yaw)
	# yard: fence along the street, flower bed, shrubs and backyard trees
	var half_x := footprint_x * 0.5 + 0.9
	var half_z := footprint_z * 0.5 + 0.9
	if kind != 3 and kind != 2:
		yard_fence(cube, centre, half_x + 0.7, half_z + 0.7, toward)
	var bed := centre + Vector3(toward.x, 0.0, toward.y) * (d * 0.5 + 1.2) + Vector3(-toward.y, 0.0, toward.x) * (w * 0.5 - 0.6)
	flower_bed(cube, sphere, bed, 1.8, 0.8, n, yaw)
	var back := centre - Vector3(toward.x, 0.0, toward.y) * (d * 0.5 + 2.0)
	for t in range(2):
		var side_off := Vector3(-toward.y, 0.0, toward.x) * ((float(t) - 0.5) * w * 0.8)
		var tp := back + side_off
		if absf(tp.x) < 56.0 and absf(tp.z) < 56.0:
			put("pole", cylinder, tp + Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4), Color("6b4a2f"))
			put("crown", sphere, tp + Vector3(0, 2.9, 0), Vector3(2.6 + float((n + t) % 3) * 0.5, 2.6, 2.6 + float((n + t) % 3) * 0.5), Color("4f9a45") if (n + t) % 2 == 0 else Color("5fae55"))
	houses.append({"id": houses.size(), "rect": Rect2(centre.x - footprint_x * 0.5 - 0.3, centre.z - footprint_z * 0.5 - 0.3, footprint_x + 0.6, footprint_z + 0.6)})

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
	put("box", cube, at + Vector3(0, 0.22, 0), Vector3(w, 0.44, d), Color("b9b3a3"), yaw)
	put("box", cube, at + Vector3(0, 0.42, 0), Vector3(w - 0.3, 0.1, d - 0.3), Color("4e3624"), yaw)
	var colours := [Color("d9627a"), Color("f0cf5a"), Color("f4f1e8"), Color("a77bd1"), Color("e8905a")]
	var gen := RandomNumberGenerator.new()
	gen.seed = seed_value * 977 + 13
	var count := int(w * d * 3.2) + 4
	for i in range(count):
		var fx := gen.randf_range(-0.5, 0.5) * (w - 0.6)
		var fz := gen.randf_range(-0.5, 0.5) * (d - 0.6)
		var h := gen.randf_range(0.35, 0.7)
		var base := at + turn * Vector3(fx, 0.47, fz)
		put("pole", bed_stem, base + Vector3(0, h * 0.5, 0), Vector3(0.05, h, 0.05), Color("3f8a4a"))
		put("crown", bed_leaf, base + Vector3(0.09, h * 0.35, 0), Vector3(0.22, 0.1, 0.12), Color("4c9a52"), gen.randf() * TAU)
		var bloom: Color = colours[(i + seed_value) % colours.size()]
		put("glow", sphere, base + Vector3(0, h + 0.04, 0), Vector3(0.2, 0.2, 0.2), Color("f2c94c"), 0.0, true)
		for k in range(5):
			var ang := float(k) / 5.0 * TAU
			put("glow", sphere, base + Vector3(cos(ang) * 0.13, h, sin(ang) * 0.13), Vector3(0.17, 0.1, 0.17), bloom, 0.0, true)
	for i in range(3):
		put("crown", sphere, at + turn * Vector3((float(i) - 1.0) * (w * 0.32), 0.62, d * 0.34), Vector3(0.5, 0.36, 0.5), Color("3f8348"))

func put_local(key: String, mesh: Mesh, pos: Vector3, scale: Vector3, color: Color, yaw: float = 0.0) -> void:
	# Like put(), but the scale is applied in the object's own axes, so long
	# rotated rails and dashes keep their shape.
	var entry := batch_of(key, mesh, false)
	(entry.xf as Array).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), pos))
	(entry.col as Array).append(color)

func street_lamp(cube: Mesh, cylinder: Mesh, sphere: Mesh, at: Vector3) -> void:
	put("pole", cylinder, at + Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.5), Color("30353b"))
	put("pole", cylinder, at + Vector3(0, 2.0, 0), Vector3(0.16, 4.0, 0.16), Color("40464d"))
	put("glow", sphere, at + Vector3(0, 4.1, 0), Vector3(0.62, 0.62, 0.62), Color("ffe9a3"), 0.0, true)

func road_markings(cube: Mesh) -> void:
	var white := Color("f1efe6")
	var yellow := Color("e9c24b")
	# dashed centre line + solid edge lines on the four approach roads
	for arm in [-1.0, 1.0]:
		for k in range(0, 18):
			var dist := 26.5 + float(k) * 2.4
			if dist > 66.0:
				break
			put("box", cube, Vector3(0, 0.1, arm * dist), Vector3(0.22, 0.02, 1.3), yellow)
			put("box", cube, Vector3(arm * dist, 0.1, 0), Vector3(1.3, 0.02, 0.22), yellow)
		for side in [-3.6, 3.6]:
			put("box", cube, Vector3(side, 0.1, arm * 47.0), Vector3(0.16, 0.02, 40.0), white)
			put("box", cube, Vector3(arm * 47.0, 0.1, side), Vector3(40.0, 0.02, 0.16), white)
	# dashed lane line around the roundabout
	var dashes := 44
	for i in range(dashes):
		var a := float(i) / float(dashes) * TAU
		put_local("box", cube, Vector3(sin(a) * 18.4, 0.1, cos(a) * 18.4), Vector3(0.22, 0.02, 2.2), white, a + PI * 0.5)

func bank_fence(cube: Mesh, cylinder: Mesh) -> void:
	var grey := Color("8d939b")
	var dark := Color("6c727a")
	var segments := 36
	var radius := 12.9
	var chord := 2.0 * radius * sin(PI / float(segments))
	for i in range(segments):
		var mid_angle := float(i) / float(segments) * TAU
		var edge := mid_angle - PI / float(segments)
		# front gate: three sections left open
		if i == 0 or i == 1 or i == segments - 1:
			if i == 0:
				continue
			# gate pillars
			var gate_post := Vector3(sin(edge if i == 1 else edge + TAU / float(segments)) * radius, 0, cos(edge if i == 1 else edge + TAU / float(segments)) * radius)
			put("box", cube, gate_post + Vector3(0, 0.8, 0), Vector3(0.45, 1.6, 0.45), dark)
			put("box", cube, gate_post + Vector3(0, 1.7, 0), Vector3(0.6, 0.2, 0.6), grey)
			continue
		var centre := Vector3(sin(mid_angle) * radius, 0, cos(mid_angle) * radius)
		var yaw := mid_angle + PI * 0.5
		# one section: posts at both ends, two rails and pickets
		var post_pos := Vector3(sin(edge) * radius, 0, cos(edge) * radius)
		put("box", cube, post_pos + Vector3(0, 0.65, 0), Vector3(0.22, 1.3, 0.22), dark)
		put("box", cube, post_pos + Vector3(0, 1.35, 0), Vector3(0.32, 0.1, 0.32), grey)
		put_local("box", cube, centre + Vector3(0, 1.05, 0), Vector3(0.08, 0.1, chord), grey, yaw)
		put_local("box", cube, centre + Vector3(0, 0.35, 0), Vector3(0.08, 0.1, chord), grey, yaw)
		for k in range(1, 5):
			var t := float(k) / 5.0 - 0.5
			var along := Vector3(cos(mid_angle), 0, -sin(mid_angle)) * (t * chord)
			put_local("box", cube, centre + along + Vector3(0, 0.62, 0), Vector3(0.07, 1.0, 0.07), grey, yaw)

func build_bank(root: Node3D, cube: Mesh, cylinder: Mesh, sphere: Mesh, prism: Mesh) -> void:
	var stone := Color("e6e0d1")
	var trim := Color("f4f0e6")
	var dark := Color("b2aa96")
	# podium and three symmetric front steps
	put("box", cube, Vector3(0, 0.2, -0.5), Vector3(17.0, 0.4, 14.0), Color("cfc8b6"))
	for k in range(3):
		put("box", cube, Vector3(0, 0.1 + 0.13 * float(2 - k), 8.7 - 0.45 * float(2 - k) + 0.0), Vector3(11.0 - 0.0 * float(k), 0.26 + 0.14 * float(2 - k), 1.2), Color("d6cfbd"))
	# main block, corner pilasters and roof cornice
	put("box", cube, Vector3(0, 3.9, -0.5), Vector3(15.0, 7.0, 12.0), stone)
	for cx in [-7.4, 7.4]:
		for cz in [-6.4, 5.4]:
			put("box", cube, Vector3(cx, 3.9, cz), Vector3(0.9, 7.0, 0.9), trim)
	put("box", cube, Vector3(0, 7.75, -0.5), Vector3(16.2, 0.8, 13.2), dark)
	put("box", cube, Vector3(0, 8.25, -0.5), Vector3(14.6, 0.4, 11.6), Color("9f9884"))
	# portico: six evenly spaced columns, entablature, pediment
	for cx in [-6.0, -3.6, -1.2, 1.2, 3.6, 6.0]:
		put("pole", cylinder, Vector3(cx, 0.55, 7.1), Vector3(1.1, 0.3, 1.1), trim)
		put("pole", cylinder, Vector3(cx, 3.9, 7.1), Vector3(0.8, 7.0, 0.8), trim)
		put("pole", cylinder, Vector3(cx, 7.45, 7.1), Vector3(1.1, 0.3, 1.1), trim)
	put("box", cube, Vector3(0, 7.95, 6.6), Vector3(15.6, 1.2, 2.2), Color("ddd6c3"))
	put("prism", prism, Vector3(0, 9.55, 6.6), Vector3(15.6, 1.9, 2.2), trim)
	put("box", cube, Vector3(0, 0.5, 6.6), Vector3(15.0, 0.2, 2.2), Color("d6cfbd"))
	# front doors (double) with a lintel
	put("box", cube, Vector3(0, 2.0, 5.55), Vector3(3.2, 3.6, 0.2), trim)
	for dx in [-0.7, 0.7]:
		put("box", cube, Vector3(dx, 1.9, 5.68), Vector3(1.2, 3.2, 0.14), Color("4d3a2b"))
	put("box", cube, Vector3(0, 3.85, 5.62), Vector3(3.6, 0.3, 0.3), trim)
	# symmetric windows: front, back and both flanks
	for wx in [-4.5, -2.5, 2.5, 4.5]:
		put("box", cube, Vector3(wx * 1.15, 3.4, 5.55), Vector3(1.5, 2.8, 0.14), Color("8fb4cf"))
		put("box", cube, Vector3(wx * 1.15, 3.4, 5.52), Vector3(1.8, 3.1, 0.1), trim)
	for wx in [-5.5, -2.7, 2.7, 5.5]:
		put("box", cube, Vector3(wx, 4.0, -6.52), Vector3(1.6, 2.2, 0.1), Color("8fb4cf"))
	for sx in [-1.0, 1.0]:
		for wz in [-4.2, 3.2]:
			put("box", cube, Vector3(sx * 7.52, 3.8, wz), Vector3(0.1, 2.4, 1.6), Color("8fb4cf"))
	# back and side exits (robbers run out of these)
	put("box", cube, Vector3(0, 2.0, -6.52), Vector3(2.6, 3.4, 0.3), Color("5b4636"))
	put("box", cube, Vector3(0, 4.0, -6.9), Vector3(3.4, 0.2, 1.0), dark)
	for sx in [-1.0, 1.0]:
		put("box", cube, Vector3(sx * 7.52, 2.0, -0.5), Vector3(0.3, 3.4, 2.6), Color("5b4636"))
		put("box", cube, Vector3(sx * 7.9, 4.0, -0.5), Vector3(1.0, 0.2, 3.4), dark)
	# signs, all in English: fascia lettering and a "$" in the pediment
	var sign_label := Label3D.new()
	sign_label.text = "FIRST NATIONAL BANK"
	sign_label.font_size = 64
	sign_label.pixel_size = 0.016
	sign_label.modulate = Color("4a3b22")
	sign_label.position = Vector3(0, 7.95, 7.72)
	root.add_child(sign_label)
	var dollar := Label3D.new()
	dollar.text = "$"
	dollar.font_size = 96
	dollar.pixel_size = 0.016
	dollar.modulate = Color("8a6a00")
	dollar.position = Vector3(0, 9.2, 7.72)
	root.add_child(dollar)
	var back_sign := Label3D.new()
	back_sign.text = "BANK"
	back_sign.font_size = 64
	back_sign.pixel_size = 0.016
	back_sign.modulate = Color("4a3b22")
	back_sign.position = Vector3(0, 6.2, -6.56)
	back_sign.rotation.y = PI
	root.add_child(back_sign)
	houses.append({"id": 0, "rect": Rect2(-8.0, -7.6, 16.0, 15.2)})

func build_statues(cube: Mesh, cylinder: Mesh, sphere: Mesh, prism: Mesh) -> void:
	var white := Color("f6f3ec")
	var stone := Color("d9d3c4")
	# four statues on lawn plots at the corners, one on the island behind the bank
	var spots := [Vector3(-19.5, 0, -19.5), Vector3(19.5, 0, -19.5), Vector3(-19.5, 0, 19.5), Vector3(19.5, 0, 19.5)]
	for index in range(spots.size()):
		var at: Vector3 = spots[index]
		put("box", cube, at + Vector3(0, 0.15, 0), Vector3(4.6, 0.3, 4.6), Color("a7b79a"))
		houses.append({"id": houses.size(), "rect": Rect2(at.x - 1.3, at.z - 1.3, 2.6, 2.6)})
		put("box", cube, at + Vector3(0, 0.75, 0), Vector3(2.0, 1.0, 2.0), stone)
		put("box", cube, at + Vector3(0, 1.4, 0), Vector3(2.4, 0.3, 2.4), white)
		var top := at + Vector3(0, 1.55, 0)
		if index == 0:
			# robed figure holding a torch overhead
			put("pole", cylinder, top + Vector3(0, 1.6, 0), Vector3(1.1, 3.2, 1.1), white)
			put("crown", sphere, top + Vector3(0, 3.5, 0), Vector3(0.9, 0.9, 0.9), white)
			put("pole", cylinder, top + Vector3(0.55, 3.9, 0), Vector3(0.22, 1.5, 0.22), white, 0.0)
			put("glow", sphere, top + Vector3(0.55, 4.8, 0), Vector3(0.42, 0.6, 0.42), Color("f3c24a"), 0.0, true)
		elif index == 1:
			# obelisk
			put("box", cube, top + Vector3(0, 3.0, 0), Vector3(1.1, 6.0, 1.1), white)
			put("prism", prism, top + Vector3(0, 6.4, 0), Vector3(1.1, 0.9, 1.1), white)
		elif index == 2:
			# bell on a frame
			put("box", cube, top + Vector3(-1.0, 1.4, 0), Vector3(0.25, 2.8, 0.25), white)
			put("box", cube, top + Vector3(1.0, 1.4, 0), Vector3(0.25, 2.8, 0.25), white)
			put("box", cube, top + Vector3(0, 2.8, 0), Vector3(2.5, 0.25, 0.3), white)
			put("crown", sphere, top + Vector3(0, 1.8, 0), Vector3(1.4, 1.7, 1.4), white)
		else:
			# column with an urn
			put("pole", cylinder, top + Vector3(0, 2.0, 0), Vector3(0.9, 4.0, 0.9), white)
			put("box", cube, top + Vector3(0, 4.1, 0), Vector3(1.4, 0.3, 1.4), white)
			put("crown", sphere, top + Vector3(0, 4.7, 0), Vector3(1.1, 1.1, 1.1), white)
	# eagle on a column, behind the bank on the island axis
	var back := Vector3(0, 0, -10.6)
	put("pole", cylinder, back + Vector3(0, 1.4, 0), Vector3(1.0, 2.8, 1.0), white)
	put("box", cube, back + Vector3(0, 2.9, 0), Vector3(1.5, 0.3, 1.5), white)
	put("crown", sphere, back + Vector3(0, 3.5, 0), Vector3(0.8, 0.9, 0.7), white)
	put("box", cube, back + Vector3(-0.85, 3.7, 0), Vector3(1.6, 0.12, 0.6), white, 0.0)
	put("box", cube, back + Vector3(0.85, 3.7, 0), Vector3(1.6, 0.12, 0.6), white, 0.0)
	put("prism", prism, back + Vector3(0, 3.95, 0.4), Vector3(0.3, 0.4, 0.4), Color("e8b84a"))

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
