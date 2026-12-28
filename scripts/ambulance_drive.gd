extends Control

# 3D mini game: drive an ambulance through a cosy town with a virtual joystick,
# stop in front of infected houses (do not touch the joystick) and heal them
# in CURE_TIME seconds. Same API as quest_game.gd (setup + finished signal).

signal finished(kind: String, success: bool)

const Vehicles = preload("res://scripts/mini_vehicles.gd")
const DURATION := 150.0
const GOAL := 8
const MAX_MISSED := 3
const CURE_TIME := 5.0
const INFECTION_LIFE := 70.0
const MAX_ACTIVE := 3
const PITCH_ROAD := 24.0
const BLOCK_HALF := 8.0
const MAX_SPEED := 15.0
const MAX_REVERSE := 5.0
const ACCEL := 10.0
const BRAKE := 20.0
const WHEEL_BASE := 3.4
const MAX_STEER := 0.9
const CAR_RADIUS := 1.5
const STOP_RADIUS := 3.2
const MAP_LIMIT := 56.0

var language := "ru"
var kind := "ambulance"
var viewport_3d: SubViewport
var camera: Camera3D
var overlay: Control
var joystick: Control
var pause_button: Button
var pause_label: Label
var paused := false
var timer_label: Label
var score_label: Label
var hint_label: Label
var car: Node3D
var car_body: Node3D
var wheels: Array[Node3D] = []
var bar_materials: Array[StandardMaterial3D] = []
var houses: Array[Dictionary] = []
var active: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var goal := GOAL
var max_missed := MAX_MISSED
var cure_time := CURE_TIME
var duration := DURATION
var infection_life := INFECTION_LIFE
var max_active := MAX_ACTIVE
var urgent_chance := 0.0
var toast := ""
var toast_left := 0.0
var marker_glyph := "🦠"
var marker_color := Color("7be36b")
var marker_emission := Color("39b54a")
var score_glyph := "✚"
var stop_radius := STOP_RADIUS
var wheel_base := WHEEL_BASE
var marker_lift := 4.0
var marker_bob := 0.35
var marker_spin := true

# car state (x, z plane); forward = (sin h, cos h)
var car_pos := Vector2(0.0, 30.0)
var heading := PI
var speed := 0.0
var yaw_rate := 0.0
var accel_long := 0.0
var pitch := 0.0
var pitch_vel := 0.0
var roll := 0.0
var roll_vel := 0.0
var wheel_spin := 0.0
var steer_visual := 0.0

var joy := Vector2.ZERO
var joy_touch := false
var keyboard := Vector2.ZERO
var time_left := DURATION
var score := 0
var missed := 0
var spawn_clock := 0.0
var cure_progress := 0.0
var siren_clock := 0.0
var running := false
var ended := false
var batches := {}
var sparks: CPUParticles3D
var spark_cooldown := 0.0

static func title_of(_kind: String, lang: String) -> String:
	return "Диспетчер скорой" if lang == "ru" else "Ambulance driver"

func setup(kind_id: String, lang: String) -> void:
	kind = kind_id
	language = lang
	rng.randomize()
	time_left = duration
	if String(get_script().resource_path).ends_with("/ambulance_drive.gd"):
		urgent_chance = 0.3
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
	for i in range(2):
		spawn_infection()
	spawn_clock = 6.0
	update_camera(1.0)
	refresh_labels()
	running = true

# ---------------------------------------------------------------- world

func batch_of(key: String, mesh: Mesh, unshaded: bool = false) -> Dictionary:
	if not batches.has(key):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 1.0
		if unshaded:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		batches[key] = {"mesh": mesh, "material": material, "xf": [] as Array[Transform3D], "col": [] as Array[Color]}
	return batches[key]

var tracking_house := -1
var house_instances := {}

func track(key: String, entry: Dictionary) -> void:
	if tracking_house >= 0:
		if not house_instances.has(tracking_house):
			house_instances[tracking_house] = []
		(house_instances[tracking_house] as Array).append([key, (entry.xf as Array).size() - 1])

# Collapses every batched piece of one house to nothing (used when it burns down).
func hide_house(house_id: int) -> void:
	var world := viewport_3d.get_child(0)
	for item in house_instances.get(house_id, []):
		var node := world.get_node_or_null("Batch_" + str(item[0])) as MultiMeshInstance3D
		if node != null:
			node.multimesh.set_instance_transform(int(item[1]), Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))

func put(key: String, mesh: Mesh, pos: Vector3, scale: Vector3, color: Color, yaw: float = 0.0, unshaded: bool = false) -> void:
	var entry := batch_of(key, mesh, unshaded)
	# Scale in the object's own axes, so rotated walls, rails and signs keep their shape.
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(scale)
	(entry.xf as Array).append(Transform3D(basis, pos))
	(entry.col as Array).append(color)
	track(key, entry)

func flush_batches(root: Node3D) -> void:
	for key in batches:
		var entry: Dictionary = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = entry.mesh
		var count: int = (entry.xf as Array).size()
		multi.instance_count = count
		for i in range(count):
			multi.set_instance_transform(i, (entry.xf as Array)[i])
			multi.set_instance_color(i, (entry.col as Array)[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = entry.material
		node.name = "Batch_" + str(key)
		root.add_child(node)
	batches.clear()

func box_mesh() -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	return mesh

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

	var grass := Color("86b861")
	var asphalt := Color("565b63")
	var kerb := Color("cdc8ba")
	var lawn := Color("77ad55")
	var cube := box_mesh()
	put("box", cube, Vector3(0, -0.2, 0), Vector3(340, 0.4, 340), grass)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	var lines := [-48.0, -24.0, 0.0, 24.0, 48.0]
	for line in lines:
		put("box", cube, Vector3(line, 0.02, 0), Vector3(8.0, 0.08, 104.0), asphalt)
		put("box", cube, Vector3(0, 0.03, line), Vector3(104.0, 0.08, 8.0), asphalt)
		for step in range(-50, 50, 6):
			var along := float(step) + 1.5
			if lines.any(func(other: float) -> bool: return absf(along - other) < 5.6):
				continue
			put("box", cube, Vector3(line, 0.09, along), Vector3(0.22, 0.02, 2.6), Color("e8dfa8"))
			put("box", cube, Vector3(along, 0.095, line), Vector3(2.6, 0.02, 0.22), Color("e8dfa8"))
	var palette := [Color("e3d2a8"), Color("d8bb9c"), Color("c9d4bf"), Color("b8cdd8"), Color("e8dfcd"), Color("d9c4b2"), Color("c5d3b9"), Color("e0c9c1")]
	var roofs := [Color("9a5b4a"), Color("6f5a4f"), Color("586a85"), Color("7a4a4a")]
	var centres := [-36.0, -12.0, 12.0, 36.0]
	var index := 0
	for bx in centres:
		for bz in centres:
			put("box", cube, Vector3(bx, 0.07, bz), Vector3(BLOCK_HALF * 2.0, 0.2, BLOCK_HALF * 2.0), kerb)
			put("box", cube, Vector3(bx, 0.19, bz), Vector3(BLOCK_HALF * 2.0 - 1.4, 0.1, BLOCK_HALF * 2.0 - 1.4), lawn)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					# Entrances look left, right and towards the camera (south), always at a road.
					var face := "east" if sx > 0.0 else "west"
					if sz > 0.0 and (index + int(sx) + 3) % 2 == 0:
						face = "south"
					var yaw := 0.0
					var half_x := 3.0
					var half_z := 2.5
					if face == "east":
						yaw = PI / 2.0
					elif face == "west":
						yaw = -PI / 2.0
					if face != "south":
						half_x = 2.5
						half_z = 3.0
					var centre := Vector3(bx + sx * 4.2, 0.0, bz + sz * 4.2)
					var turn := Basis(Vector3.UP, yaw)
					tracking_house = houses.size()
					var tall := varied_house(root, cube, cylinder, sphere, prism, centre, yaw, index)
					var edge_distance := 0.0
					var stop := Vector3.ZERO
					if face == "south":
						edge_distance = (bz + BLOCK_HALF) - (centre.z + 2.5)
						stop = Vector3(centre.x, 0.0, bz + BLOCK_HALF + 2.0)
					elif face == "east":
						edge_distance = (bx + BLOCK_HALF) - (centre.x + 2.5)
						stop = Vector3(bx + BLOCK_HALF + 2.0, 0.0, centre.z)
					else:
						edge_distance = (centre.x - 2.5) - (bx - BLOCK_HALF)
						stop = Vector3(bx - BLOCK_HALF - 2.0, 0.0, centre.z)
					put("box", cube, centre + turn * Vector3(0, 1.0, 2.5 + edge_distance * 0.5), Vector3(1.3, 0.05, edge_distance), Color("d9d3c2"), yaw)
					houses.append({"id": houses.size(), "centre": centre, "stop": stop, "rect": Rect2(centre.x - half_x - 0.2, centre.z - half_z - 0.2, half_x * 2.0 + 0.4, half_z * 2.0 + 0.4), "infected": false, "age": 0.0, "node": null, "ring": null, "height": tall, "burnt": false})
					tracking_house = -1
					index += 1
			# curb-side decorations: lamps, bench, flower beds, hydrants, trees, fountain
			for side in [-1.0, 1.0]:
				var edge_z: float = bz + side * 7.6
				for lx in [-1.8, 1.8]:
					put("pole", cylinder, Vector3(bx + lx, 1.8, edge_z), Vector3(0.18, 3.6, 0.18), Color("40464d"))
					put("glow", sphere, Vector3(bx + lx, 3.8, edge_z), Vector3(0.6, 0.6, 0.6), Color("ffe9a3"), 0.0, true)
				put("box", cube, Vector3(bx, 0.5, edge_z), Vector3(1.8, 0.12, 0.6), Color("8a5a36"))
				put("box", cube, Vector3(bx, 0.85, edge_z + side * 0.28), Vector3(1.8, 0.4, 0.1), Color("8a5a36"))
				for fx in [-6.2, 6.2]:
					put("box", cube, Vector3(bx + fx, 0.4, edge_z), Vector3(1.6, 0.4, 0.7), Color("7b5a3c"))
					put("glow", sphere, Vector3(bx + fx - 0.4, 0.75, edge_z), Vector3(0.45, 0.45, 0.45), Color("e85d75"), 0.0, true)
					put("glow", sphere, Vector3(bx + fx + 0.4, 0.75, edge_z), Vector3(0.45, 0.45, 0.45), Color("ffd24a"), 0.0, true)
			for side in [-1.0, 1.0]:
				var edge_x: float = bx + side * 7.6
				for lz in [-0.0]:
					put("pole", cylinder, Vector3(edge_x, 1.8, bz + lz), Vector3(0.18, 3.6, 0.18), Color("40464d"))
					put("glow", sphere, Vector3(edge_x, 3.8, bz + lz), Vector3(0.6, 0.6, 0.6), Color("ffe9a3"), 0.0, true)
				# fire hydrant on the sidewalk corner
				put("hydrant", cylinder, Vector3(edge_x, 0.45, bz + 6.6 * side), Vector3(0.38, 0.8, 0.38), Color("d63a2f"))
				put("hydrant", sphere, Vector3(edge_x, 0.9, bz + 6.6 * side), Vector3(0.42, 0.3, 0.42), Color("b52d25"))
			put("box", cube, Vector3(bx, 0.45, bz), Vector3(2.4, 0.5, 2.4), Color("b8b6ad"))
			put("glow", sphere, Vector3(bx, 0.9, bz), Vector3(1.6, 0.5, 1.6), Color("7fc4e8"), 0.0, true)
	# Junctions stay free of markings; traffic lights and a few road signs are scenery.
	var sign_index := 0
	for jx: float in lines:
		for jz: float in lines:
			for corner in [Vector2(1, 1), Vector2(-1, -1)]:
				if absf(jx) <= 24.0 and absf(jz) <= 24.0:
					var px: float = jx + corner.x * 4.6
					var pz: float = jz + corner.y * 4.6
					put("pole", cylinder, Vector3(px, 2.0, pz), Vector3(0.2, 4.0, 0.2), Color("30363c"))
					put("box", cube, Vector3(px, 4.1, pz), Vector3(0.6, 1.5, 0.6), Color("23282d"))
					put("glow", sphere, Vector3(px, 4.55, pz), Vector3(0.32, 0.32, 0.32), Color("ff4b3a"), 0.0, true)
					put("glow", sphere, Vector3(px, 4.1, pz), Vector3(0.32, 0.32, 0.32), Color("ffd24a"), 0.0, true)
					put("glow", sphere, Vector3(px, 3.65, pz), Vector3(0.32, 0.32, 0.32), Color("55e06a"), 0.0, true)
			if absf(jx) <= 36.0 and absf(jz) <= 36.0:
				var side := Vector2(1, -1) if (sign_index % 2 == 0) else Vector2(-1, 1)
				road_sign(cube, cylinder, sphere, Vector3(jx + side.x * 4.6, 0.0, jz + side.y * 4.6), Vector2(-side.x, -side.y), sign_index % 4)
				sign_index += 1
	# Zebra crossings beside every junction and utility poles with sagging wires.
	for jx: float in lines:
		for jz: float in lines:
			for dist in [-5.4, 5.4]:
				if absf(jx + dist) <= 50.0:
					add_crosswalk(cube, Vector3(jx + dist, 0.0, jz), true)
				if absf(jz + dist) <= 50.0:
					add_crosswalk(cube, Vector3(jx, 0.0, jz + dist), false)
	# Utility poles stand on the kerb beside the roads, mid-block, with the wires
	# running along the street like in a real town.
	for line: float in lines:
		var z_row: Array = []
		var x_row: Array = []
		for along: float in centres:
			z_row.append(Vector3(line + 5.0, 0.0, along))
			x_row.append(Vector3(along, 0.0, line + 5.0))
		add_pole_row(cube, cylinder, z_row, false)
		add_pole_row(cube, cylinder, x_row, true)
	build_city_extras(cube, cylinder, sphere, 58.0, [-48.0, -24.0, 0.0, 24.0, 48.0])
	flush_batches(root)


# ---------------------------------------------------------------- scenery
func put_xf(key: String, mesh: Mesh, xf: Transform3D, color: Color, unshaded: bool = false) -> void:
	var entry := batch_of(key, mesh, unshaded)
	(entry.xf as Array).append(xf)
	(entry.col as Array).append(color)
	track(key, entry)

# A thin box laid between two points (wires, rails).
func put_segment(cube: Mesh, a: Vector3, b: Vector3, thickness: float, color: Color) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.01:
		return
	var basis := Basis.looking_at(dir.normalized(), Vector3.UP) * Basis.from_scale(Vector3(thickness, thickness, length))
	put_xf("box", cube, Transform3D(basis, (a + b) * 0.5), color)

func put_wire(cube: Mesh, a: Vector3, b: Vector3, sag: float) -> void:
	var previous := a
	for step in range(1, 9):
		var f := float(step) / 8.0
		var point := a.lerp(b, f)
		point.y -= sag * 4.0 * f * (1.0 - f)
		put_segment(cube, previous, point, 0.06, Color("2b2b30"))
		previous = point

# Zebra crossing over a road; `along_x` is the travel direction of the road.
func add_crosswalk(cube: Mesh, centre: Vector3, along_x: bool, road_width: float = 8.0) -> void:
	var count := int(road_width / 1.1)
	for i in range(count):
		var offset := (float(i) - float(count - 1) * 0.5) * 1.1
		if along_x:
			put("box", cube, centre + Vector3(0, 0.1, offset), Vector3(2.0, 0.02, 0.6), Color("f4f1e6"))
		else:
			put("box", cube, centre + Vector3(offset, 0.1, 0), Vector3(0.6, 0.02, 2.0), Color("f4f1e6"))

# A wooden pole with a cross-arm. `arm_along_z` is true for poles beside a road
# that runs along x (the arm then crosses the road); false for z-running roads.
func add_utility_pole(cube: Mesh, cylinder: Mesh, pos: Vector3, arm_along_z: bool = false) -> void:
	put("pole", cylinder, pos + Vector3(0, 5.0, 0), Vector3(0.3, 10.0, 0.3), Color("6e5640"))
	put("box", cube, pos + Vector3(0, 9.7, 0), Vector3(0.2, 0.2, 1.8) if arm_along_z else Vector3(1.8, 0.2, 0.2), Color("5a4634"))
	for d in [-0.8, 0.8]:
		put("box", cube, pos + (Vector3(0, 9.85, d) if arm_along_z else Vector3(d, 9.85, 0)), Vector3(0.16, 0.22, 0.16), Color("d9d4c8"))

func wire_anchor(pos: Vector3, side: float, arm_along_z: bool = false) -> Vector3:
	return pos + (Vector3(0, 9.95, side * 0.8) if arm_along_z else Vector3(side * 0.8, 9.95, 0))

# Poles in a straight row beside a road, two wires between neighbours.
func add_pole_row(cube: Mesh, cylinder: Mesh, poles: Array, arm_along_z: bool, sag: float = 0.9) -> void:
	for i in range(poles.size()):
		add_utility_pole(cube, cylinder, poles[i], arm_along_z)
		if i + 1 < poles.size():
			for side in [-1.0, 1.0]:
				put_wire(cube, wire_anchor(poles[i], side, arm_along_z), wire_anchor(poles[i + 1], side, arm_along_z), sag)

# Parks outside the street grid, separated from the city by a decorative fence.
func add_park_belt(cube: Mesh, cylinder: Mesh, sphere: Mesh, half: float, gaps: Array) -> void:
	var fence_colour := Color("6b4a2f")
	var rail_colour := Color("4a3220")
	var park := Color("6fa84e")
	add_park_ground(cube, cylinder, sphere, half)
	var step := 3.0
	for axis in range(2):
		for side in [-1.0, 1.0]:
			var t := -half
			var run_start := -half
			while t <= half + 0.01:
				var gap := false
				for g: float in gaps:
					if absf(t - g) < 5.5:
						gap = true
				if not gap:
					var pos := Vector3(side * half, 0, t) if axis == 0 else Vector3(t, 0, side * half)
					put("box", cube, pos + Vector3(0, 0.75, 0), Vector3(0.28, 1.5, 0.28), fence_colour)
					put("box", cube, pos + Vector3(0, 1.55, 0), Vector3(0.4, 0.16, 0.4), rail_colour)
					var next_t := t + step
					var next_gap := false
					for g: float in gaps:
						if absf(next_t - g) < 5.5:
							next_gap = true
					if not next_gap and next_t <= half + 0.01:
						var mid_pos := Vector3(side * half, 0, t + step * 0.5) if axis == 0 else Vector3(t + step * 0.5, 0, side * half)
						var size := Vector3(0.1, 0.12, step - 0.3) if axis == 0 else Vector3(step - 0.3, 0.12, 0.1)
						put("box", cube, mid_pos + Vector3(0, 0.55, 0), size, fence_colour)
						put("box", cube, mid_pos + Vector3(0, 1.1, 0), size, fence_colour)
				t += step

# Lush park belt: patchy lawn, winding footpaths, dense shrubs and trees, and
# benches that face the path. Every flat piece has its own height so nothing
# z-fights (that was the white shimmer along the edge).
func add_park_ground(cube: Mesh, cylinder: Mesh, sphere: Mesh, half: float) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed = 4242
	var base_lawn := Color("5f9a45")
	var lawn_tints: Array[Color] = [Color("66a64a"), Color("5c9a43"), Color("6aaa4e"), Color("589440")]
	var bush_tints: Array[Color] = [Color("3f8a4a"), Color("4f9a45"), Color("357a42"), Color("5fa84e")]
	var flower_tints: Array[Color] = [Color("e85d75"), Color("ffd24a"), Color("f4f1e6"), Color("b36ad9")]
	var inner := half + 2.0
	var outer := half + 16.0
	for side in [-1.0, 1.0]:
		put("box", cube, Vector3(side * (inner + outer) * 0.5, 0.0, 0), Vector3(outer - inner, 0.1, (outer + 1.0) * 2.0), base_lawn)
		put("box", cube, Vector3(0, 0.0, side * (inner + outer) * 0.5), Vector3((outer + 1.0) * 2.0, 0.1, outer - inner), base_lawn)
	# patchy lawn: a grid of non-overlapping tinted tiles
	var tile := 3.2
	var gx := -outer
	var index := 0
	while gx < outer:
		var gz := -outer
		while gz < outer:
			var centre := Vector3(gx + tile * 0.5, 0.0, gz + tile * 0.5)
			if maxf(absf(centre.x), absf(centre.z)) > inner + 1.0:
				index += 1
				if (index * 7) % 5 != 0:
					put("box", cube, centre + Vector3(0, 0.056, 0), Vector3(tile - 0.15, 0.02, tile - 0.15), lawn_tints[index % lawn_tints.size()])
			gz += tile
		gx += tile
	# winding footpaths along all four sides
	var path_mid := half + 8.0
	var path_samples: Array[Dictionary] = []
	for axis in range(2):
		for side in [-1.0, 1.0]:
			var s_pos := -outer
			var step := 1.7
			while s_pos < outer:
				var lateral := path_mid + sin(s_pos * 0.2 + float(axis) * 1.3 + side) * 2.2
				var next_s := s_pos + step
				var next_lateral := path_mid + sin(next_s * 0.2 + float(axis) * 1.3 + side) * 2.2
				var a := Vector3(side * lateral, 0.0, s_pos) if axis == 0 else Vector3(s_pos, 0.0, side * lateral)
				var b := Vector3(side * next_lateral, 0.0, next_s) if axis == 0 else Vector3(next_s, 0.0, side * next_lateral)
				var mid := (a + b) * 0.5
				var dir := (b - a)
				var yaw := atan2(dir.x, dir.z)
				put("box", cube, mid + Vector3(0, 0.075, 0), Vector3(2.3, 0.03, dir.length() + 0.25), Color("d9ccaa"), yaw)
				path_samples.append({"pos": mid, "axis": axis, "side": side})
				s_pos = next_s
	# benches every few metres, always turned to face the path
	var bench_count := 0
	for sample in path_samples:
		bench_count += 1
		if bench_count % 11 != 0:
			continue
		var along_x: bool = int(sample.axis) == 1
		var facing_sign: float = float(sample.side)
		var outward := Vector3(0, 0, facing_sign) if along_x else Vector3(facing_sign, 0, 0)
		var inward := -outward
		var spot: Vector3 = sample.pos + outward * 2.1 * (1.0 if (bench_count / 11) % 2 == 0 else -1.0)
		var faces := inward if (bench_count / 11) % 2 == 0 else outward
		add_bench(cube, spot, faces)
	# dense shrubs, trees and flower beds off the path
	var attempts := 0
	var placed := 0
	while placed < 280 and attempts < 1600:
		attempts += 1
		var px := gen.randf_range(-outer, outer)
		var pz := gen.randf_range(-outer, outer)
		var spot := Vector3(px, 0.0, pz)
		if maxf(absf(px), absf(pz)) < inner + 1.2 or maxf(absf(px), absf(pz)) > outer - 0.5:
			continue
		var near_path := false
		for sample in path_samples:
			if (sample.pos as Vector3).distance_to(spot) < 2.8:
				near_path = true
				break
		if near_path:
			continue
		placed += 1
		var roll := gen.randf()
		if roll < 0.18:
			var tall := 3.4 + gen.randf() * 1.6
			put("pole", cylinder, spot + Vector3(0, 1.2, 0), Vector3(0.5, 2.4, 0.5), Color("6b4a2f"))
			put("crown", sphere, spot + Vector3(0, 2.4 + tall * 0.5, 0), Vector3(tall, tall * 1.05, tall), bush_tints[placed % 4])
		elif roll < 0.8:
			var width := 1.3 + gen.randf() * 1.2
			put("crown", sphere, spot + Vector3(0, width * 0.38, 0), Vector3(width, width * 0.8, width), bush_tints[placed % 4])
			if gen.randf() < 0.5:
				put("crown", sphere, spot + Vector3(width * 0.5, width * 0.28, 0.3), Vector3(width * 0.7, width * 0.6, width * 0.7), bush_tints[(placed + 1) % 4])
		else:
			add_flower_bed(cube, sphere, spot, flower_tints[placed % 4], gen)

# A bench whose seat looks along `faces` (an axis-aligned unit vector).
func add_bench(cube: Mesh, spot: Vector3, faces: Vector3) -> void:
	var across_x: bool = absf(faces.z) > 0.5
	var seat := Vector3(1.9, 0.14, 0.62) if across_x else Vector3(0.62, 0.14, 1.9)
	var back := Vector3(1.9, 0.5, 0.1) if across_x else Vector3(0.1, 0.5, 1.9)
	put("box", cube, spot + Vector3(0, 0.5, 0), seat, Color("8a5a36"))
	put("box", cube, spot - faces * 0.3 + Vector3(0, 0.82, 0), back, Color("8a5a36"))
	for end in [-0.8, 0.8]:
		var leg := Vector3(end, 0.25, 0) if across_x else Vector3(0, 0.25, end)
		put("box", cube, spot + leg, Vector3(0.12, 0.5, 0.12) if across_x else Vector3(0.12, 0.5, 0.12), Color("3a3a40"))

# 3D flower bed: low stone curb, soil and a cluster of blooms.
func add_flower_bed(cube: Mesh, sphere: Mesh, spot: Vector3, tint: Color, gen: RandomNumberGenerator) -> void:
	put("box", cube, spot + Vector3(0, 0.16, 0), Vector3(2.2, 0.32, 2.2), Color("b8b2a2"))
	put("box", cube, spot + Vector3(0, 0.2, 0), Vector3(1.8, 0.3, 1.8), Color("5b3d27"))
	for i in range(7):
		var off := Vector3(gen.randf_range(-0.7, 0.7), 0.0, gen.randf_range(-0.7, 0.7))
		put("crown", sphere, spot + off + Vector3(0, 0.55, 0), Vector3(0.45, 0.45, 0.45), Color("3f8a4a"))
		put("glow", sphere, spot + off + Vector3(0, 0.82, 0), Vector3(0.3, 0.3, 0.3), tint, 0.0, true)

func build_city_extras(cube: Mesh, cylinder: Mesh, sphere: Mesh, half: float, gaps: Array) -> void:
	add_park_belt(cube, cylinder, sphere, half, gaps)

# Birds now and then cross the view, so the town feels alive.
var birds: Array[Dictionary] = []
const BIRDS_ENABLED := false
var bird_clock := 6.0

func spawn_bird() -> void:
	var world := viewport_3d.get_node_or_null("World")
	if world == null or camera == null:
		return
	# A small flock of pigeons, white or grey, all heading the same way.
	var transform := camera.global_transform
	var direction := 1.0 if rng.randf() < 0.5 else -1.0
	var flock_origin: Vector3 = transform.origin - transform.basis.z * (14.0 + rng.randf() * 6.0) + transform.basis.y * (rng.randf_range(-5.0, 5.0)) - transform.basis.x * direction * 17.0
	var velocity: Vector3 = transform.basis.x * direction * rng.randf_range(6.0, 9.0) + transform.basis.y * rng.randf_range(-0.2, 0.6)
	var count := rng.randi_range(2, 4)
	for member in range(count):
		var white := rng.randf() < 0.4
		var body_colour := Color("f4f4ef") if white else Color("9aa0a8")
		var wing_colour := Color("dcdcd4") if white else Color("6f757d")
		var node := Node3D.new()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = body_colour
		var wing_material := StandardMaterial3D.new()
		wing_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wing_material.albedo_color = wing_colour
		var dark_material := StandardMaterial3D.new()
		dark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark_material.albedo_color = Color("3b3f45")
		var body := MeshInstance3D.new()
		var body_mesh := SphereMesh.new()
		body_mesh.radius = 0.32
		body_mesh.height = 0.64
		body_mesh.radial_segments = 8
		body_mesh.rings = 4
		body.mesh = body_mesh
		body.scale = Vector3(0.9, 0.85, 1.5)
		body.material_override = material
		node.add_child(body)
		var head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.17
		head_mesh.height = 0.34
		head_mesh.radial_segments = 8
		head_mesh.rings = 4
		head.mesh = head_mesh
		head.position = Vector3(0, 0.14, 0.52)
		head.material_override = material
		node.add_child(head)
		var beak := MeshInstance3D.new()
		var beak_mesh := BoxMesh.new()
		beak_mesh.size = Vector3(0.07, 0.06, 0.16)
		beak.mesh = beak_mesh
		beak.position = Vector3(0, 0.13, 0.7)
		beak.material_override = dark_material
		node.add_child(beak)
		var tail := MeshInstance3D.new()
		var tail_mesh := BoxMesh.new()
		tail_mesh.size = Vector3(0.34, 0.05, 0.42)
		tail.mesh = tail_mesh
		tail.position = Vector3(0, 0.0, -0.58)
		tail.material_override = wing_material
		node.add_child(tail)
		var wings: Array[Node3D] = []
		for sign_value in [-1.0, 1.0]:
			var pivot := Node3D.new()
			var wing := MeshInstance3D.new()
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.95, 0.05, 0.5)
			wing.mesh = wing_mesh
			wing.position = Vector3(sign_value * 0.48, 0, -0.05)
			wing.material_override = wing_material
			pivot.add_child(wing)
			pivot.position = Vector3(sign_value * 0.14, 0.1, 0.0)
			node.add_child(pivot)
			wings.append(pivot)
		world.add_child(node)
		var start: Vector3 = flock_origin + transform.basis.x * (-direction) * float(member) * 1.6 + transform.basis.y * (float(member % 2) * 0.9 - 0.4)
		node.global_position = start
		node.look_at(start + velocity, Vector3.UP)
		node.scale = Vector3.ONE * rng.randf_range(0.9, 1.2)
		birds.append({"node": node, "wings": wings, "velocity": velocity, "age": 0.0, "phase": rng.randf() * TAU})

func update_birds(dt: float) -> void:
	bird_clock -= dt
	if BIRDS_ENABLED and bird_clock <= 0.0 and birds.size() < 3:
		spawn_bird()
		bird_clock = rng.randf_range(10.0, 20.0)
	for entry in birds.duplicate():
		var node: Node3D = entry.node
		if not is_instance_valid(node):
			birds.erase(entry)
			continue
		entry.age = float(entry.age) + dt
		node.global_position += (entry.velocity as Vector3) * dt
		var flap := sin(float(entry.age) * 14.0 + float(entry.phase)) * 0.7
		var wings: Array = entry.wings
		(wings[0] as Node3D).rotation.z = flap
		(wings[1] as Node3D).rotation.z = -flap
		if float(entry.age) > 4.5:
			node.queue_free()
			birds.erase(entry)

# A house front: framed windows with sills, a framed door with a canopy and a
# step, plus side windows and a chimney. `w` is the width, `d` the depth.
func window_unit(cube: Mesh, at: Vector3, yaw: float) -> void:
	var frame := Color("efe8d8")
	put("box", cube, at, Vector3(1.25, 1.35, 0.12), frame, yaw)
	var turn := Basis(Vector3.UP, yaw)
	put("box", cube, at + turn * Vector3(0, 0, 0.04), Vector3(0.95, 1.05, 0.12), Color("8fb0c6"), yaw)
	put("box", cube, at + turn * Vector3(0, 0, 0.1), Vector3(0.07, 1.05, 0.08), frame, yaw)
	put("box", cube, at + turn * Vector3(0, 0, 0.1), Vector3(0.95, 0.07, 0.08), frame, yaw)
	put("box", cube, at + turn * Vector3(0, -0.72, 0.14), Vector3(1.5, 0.1, 0.34), Color("cfc6b2"), yaw)

func house_facade(cube: Mesh, centre: Vector3, yaw: float, w: float, d: float, tall: float, index: int, roof: Color, door_colour: Color = Color(0, 0, 0, 0)) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var front := d * 0.5 + 0.02
	var doors := [Color("7a4b3a"), Color("3e6b64"), Color("52647f"), Color("8a4a3c")]
	var leaf: Color = door_colour if door_colour.a > 0.0 else doors[index % doors.size()]
	put("box", cube, centre + turn * Vector3(0, 1.3, front), Vector3(1.45, 2.2, 0.1), Color("efe8d8"), yaw)
	put("box", cube, centre + turn * Vector3(0, 1.2, front + 0.05), Vector3(1.1, 2.0, 0.1), leaf, yaw)
	put("box", cube, centre + turn * Vector3(0.35, 1.2, front + 0.12), Vector3(0.1, 0.1, 0.06), Color("d9b44a"), yaw)
	put("box", cube, centre + turn * Vector3(0, 2.55, front + 0.5), Vector3(2.0, 0.14, 1.1), roof, yaw)
	put("box", cube, centre + turn * Vector3(0, 0.3, front + 0.4), Vector3(1.7, 0.2, 0.8), Color("cfc8b6"), yaw)
	var floors := 2 if tall >= 5.0 else 1
	for wx in [-w * 0.32, w * 0.32]:
		window_unit(cube, centre + turn * Vector3(wx, 1.95, front + 0.02), yaw)
	if floors == 2:
		for wx in [-w * 0.32, 0.0, w * 0.32]:
			window_unit(cube, centre + turn * Vector3(wx, 4.0, front + 0.02), yaw)
	for sx in [-1.0, 1.0]:
		window_unit(cube, centre + turn * Vector3(sx * (w * 0.5 + 0.02), 1.95, 0.0), yaw + PI * 0.5)
		if floors == 2:
			window_unit(cube, centre + turn * Vector3(sx * (w * 0.5 + 0.02), 4.0, 0.0), yaw + PI * 0.5)
	if index % 2 == 0:
		put("box", cube, centre + turn * Vector3(w * 0.25, tall + 1.6, -d * 0.2), Vector3(0.7, 1.7, 0.7), Color("9c8f84"), yaw)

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

const VARIED_WALLS := [Color("e3d2a8"), Color("d8bb9c"), Color("c9d4bf"), Color("b8cdd8"), Color("e8dfcd"), Color("d9c4b2"), Color("c5d3b9"), Color("e0c9c1"), Color("c7b5a0"), Color("cfd9a8")]
const VARIED_ROOFS := [Color("9a5b4a"), Color("6f5a4f"), Color("586a85"), Color("7a4a4a"), Color("4e5d4a"), Color("3f4650")]
const VARIED_HEIGHTS := [3.6, 4.4, 5.2, 6.4, 4.0, 8.4, 4.8, 7.4, 5.8, 3.8, 6.8, 4.2]
const VARIED_SHOPS := ["GROCERY", "CAFE", "PHARMACY", "BAKERY", "FLOWERS", "BOOKS", "DINER", "HARDWARE"]

# One house of the 6 x 5 lot with its own height, roof, colours and details.
# Returns the wall height so the caller can place infection markers.
func varied_house(root: Node3D, cube: Mesh, cylinder: Mesh, sphere: Mesh, prism: Mesh, centre: Vector3, yaw: float, n: int) -> float:
	var w := 6.0
	var d := 5.0
	var turn := Basis(Vector3.UP, yaw)
	var tall: float = VARIED_HEIGHTS[(n * 5 + n / 7) % VARIED_HEIGHTS.size()]
	var kind := n % 4
	if tall >= 7.4:
		kind = 3
	elif n % 9 == 4:
		kind = 2
		tall = maxf(tall, 5.4)
	var wall: Color = VARIED_WALLS[(n * 3 + n / 5) % VARIED_WALLS.size()]
	var roof: Color = VARIED_ROOFS[(n * 7 + n / 3) % VARIED_ROOFS.size()]
	put("box", cube, centre + Vector3(0, tall * 0.5 + 0.2, 0), Vector3(w, tall, d), wall, yaw)
	put("box", cube, centre + Vector3(0, 0.3, 0), Vector3(w + 0.3, 0.3, d + 0.3), Color("cfc8b6"), yaw)
	if kind == 0 or (kind == 2 and n % 2 == 0):
		if n % 2 == 0:
			put("prism", prism, centre + Vector3(0, tall + 1.2, 0), Vector3(w + 0.6, 2.4, d + 0.6), roof, yaw)
		else:
			put("prism", prism, centre + Vector3(0, tall + 1.2, 0), Vector3(d + 0.6, 2.4, w + 0.6), roof, yaw + PI * 0.5)
		if tall >= 5.0 and n % 2 == 0:
			put("box", cube, centre + turn * Vector3(w * 0.22, tall + 0.9, d * 0.28), Vector3(1.4, 1.4, 1.1), wall, yaw)
			put("prism", prism, centre + turn * Vector3(w * 0.22, tall + 1.9, d * 0.28), Vector3(1.7, 0.8, 1.3), roof, yaw)
	else:
		put("box", cube, centre + Vector3(0, tall + 0.45, 0), Vector3(w + 0.4, 0.5, d + 0.4), roof, yaw)
		put("box", cube, centre + Vector3(0, tall + 0.85, 0), Vector3(w - 0.4, 0.3, d - 0.4), Color("8c8f94"), yaw)
		if kind == 3:
			put("box", cube, centre + turn * Vector3(w * 0.2, tall + 1.7, -d * 0.15), Vector3(1.5, 1.3, 1.3), Color("9a9ea4"), yaw)
			put("pole", cylinder, centre + turn * Vector3(-w * 0.25, tall + 1.7, d * 0.1), Vector3(0.9, 1.3, 0.9), Color("a6a29a"))
	if n % 3 == 0 and kind != 3:
		put("box", cube, centre + turn * Vector3(w * 0.28, tall + 1.9, -d * 0.2), Vector3(0.7, 1.7, 0.7), Color("9c8f84"), yaw)
	var front := d * 0.5 + 0.03
	var floors := maxi(1, int((tall - 0.4) / 2.6))
	var door_x := (-w * 0.25) if n % 2 == 0 else (w * 0.25)
	if kind == 2:
		shop_front(root, cube, centre, yaw, w, d, [Color("c8574b"), Color("4f8a6f"), Color("4b6fa8"), Color("d39b3c")][n % 4], VARIED_SHOPS[(n / 3) % VARIED_SHOPS.size()])
	else:
		put("box", cube, centre + turn * Vector3(door_x, 1.3, front), Vector3(1.45, 2.2, 0.1), Color("efe8d8"), yaw)
		put("box", cube, centre + turn * Vector3(door_x, 1.2, front + 0.05), Vector3(1.1, 2.0, 0.1), [Color("7a4b3a"), Color("3e6b64"), Color("52647f"), Color("8a4a3c"), Color("5d5f3a")][n % 5], yaw)
		put("box", cube, centre + turn * Vector3(door_x, 2.55, front + 0.5), Vector3(2.0, 0.14, 1.1), roof, yaw)
		put("box", cube, centre + turn * Vector3(door_x, 0.3, front + 0.4), Vector3(1.7, 0.2, 0.8), Color("cfc8b6"), yaw)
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
	for f in range(floors):
		var ys := 1.95 + float(f) * 2.7
		for sdir in [-1.0, 1.0]:
			window_unit(cube, centre + turn * Vector3(sdir * (w * 0.5 + 0.02), ys, 0.0), yaw + PI * 0.5 * sdir)
	return tall

func road_sign(cube: Mesh, cylinder: Mesh, sphere: Mesh, at: Vector3, normal: Vector2, kind: int) -> void:
	var yaw := atan2(normal.x, normal.y)
	put("pole", cylinder, at + Vector3(0, 1.3, 0), Vector3(0.1, 2.6, 0.1), Color("8c9298"))
	var plate := at + Vector3(0, 2.6, 0)
	match kind:
		0:
			put("box", cube, plate, Vector3(0.95, 0.95, 0.06), Color("c8423b"), yaw)
			put("box", cube, plate + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.04), Vector3(0.65, 0.14, 0.06), Color("f4f1e8"), yaw)
		1:
			put("disc", sphere, plate, Vector3(0.95, 0.95, 0.07), Color("c8423b"), yaw)
			put("box", cube, plate + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.05), Vector3(0.62, 0.14, 0.06), Color("f4f1e8"), yaw)
		2:
			put("box", cube, plate, Vector3(0.8, 1.0, 0.06), Color("3b6fb6"), yaw)
			put("box", cube, plate + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.04), Vector3(0.42, 0.42, 0.06), Color("f4f1e8"), yaw)
		_:
			put("box", cube, plate, Vector3(0.9, 0.9, 0.06), Color("e9c04a"), yaw)
			put("box", cube, plate + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.04), Vector3(0.14, 0.55, 0.06), Color("2a2d33"), yaw)

func build_car() -> void:
	car = Node3D.new()
	car.name = "Ambulance"
	viewport_3d.get_child(0).add_child(car)
	car_body = Node3D.new()
	car.add_child(car_body)
	var data: Dictionary = Vehicles.ambulance(car, car_body)
	for item: Node3D in data.wheels:
		wheels.append(item)
	for item: StandardMaterial3D in data.bars:
		bar_materials.append(item)
	apply_car_transform()

func build_sparks() -> void:
	sparks = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = 22
	sparks.lifetime = 0.5
	sparks.explosiveness = 1.0
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 75.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 10.0
	sparks.gravity = Vector3(0, -16, 0)
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.09
	spark_mesh.height = 0.18
	spark_mesh.radial_segments = 4
	spark_mesh.rings = 2
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color("ffd24a")
	spark_mesh.material = spark_material
	sparks.mesh = spark_mesh
	viewport_3d.get_child(0).add_child(sparks)

func spawn_sparks(point: Vector2) -> void:
	if sparks == null or spark_cooldown > 0.0:
		return
	spark_cooldown = 0.25
	sparks.position = Vector3(point.x, 1.4, point.y)
	sparks.restart()
	sparks.emitting = true

func body_part(parent: Node3D, pos: Vector3, scale: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = scale
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	part.material_override = material
	part.position = pos
	parent.add_child(part)

# ---------------------------------------------------------------- hud

func hint_text() -> String:
	return "Тяните джойстик туда, куда ехать (вверх экрана — на север). У дома с вирусом 🦠 остановитесь и отпустите джойстик — лечение 5 сек. Красный вызов ⚡ срочный — успеете, получите +1." if language == "ru" else "Drive to infected houses 🦠, stop at the entrance and release the joystick: healing takes 5 s."

func build_hud(view: Vector2) -> void:
	var top := HBoxContainer.new()
	top.position = Vector2(16, 14)
	top.size = Vector2(view.x - 32.0, 44)
	add_child(top)
	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 28)
	timer_label.add_theme_color_override("font_color", Color("ffd24a"))
	top.add_child(hud_panel(timer_label))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 28)
	score_label.add_theme_color_override("font_color", Color("8be36b"))
	top.add_child(hud_panel(score_label))
	hint_label = Label.new()
	hint_label.position = Vector2(16, 60)
	hint_label.size = Vector2(view.x - 32.0, 52)
	hint_label.add_theme_font_size_override("font_size", 17)
	hint_label.add_theme_color_override("font_color", Color.WHITE)
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint_label.add_theme_constant_override("outline_size", 5)
	hint_label.position.y = 66
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text = hint_text()
	add_child(hint_label)
	var quit := Button.new()
	quit.text = "✕"
	quit.position = Vector2(88, view.y - 76)
	quit.size = Vector2(60, 60)
	quit.add_theme_font_size_override("font_size", 26)
	quit.pressed.connect(_end.bind(false))
	style_round_button(quit)
	add_child(quit)
	pause_button = Button.new()
	# Minimal outline-style controls: two pause bars, then a play triangle.
	pause_button.text = "Ⅱ"
	pause_button.position = Vector2(16, view.y - 76)
	pause_button.size = Vector2(60, 60)
	pause_button.add_theme_font_size_override("font_size", 30)
	pause_button.pressed.connect(toggle_pause)
	style_round_button(pause_button)
	add_child(pause_button)
	pause_label = Label.new()
	pause_label.text = "ПАУЗА" if language == "ru" else "PAUSED"
	pause_label.add_theme_font_size_override("font_size", 44)
	pause_label.add_theme_color_override("font_color", Color.WHITE)
	pause_label.position = Vector2(0, view.y * 0.4)
	pause_label.size = Vector2(view.x, 70)
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0, 0, 0, 0.6)
	pause_label.add_theme_stylebox_override("normal", pause_style)
	pause_label.visible = false
	add_child(pause_label)
	joystick = Control.new()
	joystick.position = Vector2(view.x * 0.35, view.y * 0.55)
	joystick.size = Vector2(view.x * 0.65, view.y * 0.45)
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.gui_input.connect(on_joystick_input)
	add_child(joystick)

func style_round_button(item: Button) -> void:
	# Same look as the joystick base: translucent white disc with a thin ring.
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.30 if state == "pressed" else 0.16)
		box.set_corner_radius_all(40)
		box.set_border_width_all(3)
		box.border_color = Color(1, 1, 1, 0.55)
		item.add_theme_stylebox_override(state, box)
	item.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	item.add_theme_color_override("font_pressed_color", Color.WHITE)
	item.add_theme_color_override("font_hover_color", Color.WHITE)

func hud_panel(content: Label) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.08, 0.12, 0.72)
	box.set_corner_radius_all(12)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", box)
	panel.add_child(content)
	return panel

func toggle_pause() -> void:
	paused = not paused
	pause_button.text = "▷" if paused else "Ⅱ"
	pause_label.visible = paused
	if paused:
		joy = Vector2.ZERO
		joy_touch = false
		overlay.queue_redraw()

func joy_center() -> Vector2:
	return Vector2(size.x - 130.0, size.y - 160.0)

func on_joystick_input(event: InputEvent) -> void:
	if paused:
		return
	var local_to_screen := joystick.position
	if event is InputEventMouseButton:
		if event.pressed:
			joy_touch = true
			update_joy(event.position + local_to_screen)
		else:
			joy_touch = false
			joy = Vector2.ZERO
			overlay.queue_redraw()
	elif event is InputEventMouseMotion and joy_touch:
		update_joy(event.position + local_to_screen)

func update_joy(point: Vector2) -> void:
	var offset := (point - joy_center()) / 84.0
	joy = offset.limit_length(1.0)
	overlay.queue_redraw()

func draw_overlay() -> void:
	var center := joy_center()
	overlay.draw_circle(center, 84.0, Color(1, 1, 1, 0.16))
	overlay.draw_arc(center, 84.0, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 3.0)
	overlay.draw_circle(center + joy * 84.0, 36.0, Color(1, 1, 1, 0.55 if joy_touch else 0.32))
	if camera == null:
		return
	var view := size
	for entry in active:
		var world: Vector3 = (entry.centre as Vector3) + Vector3(0, float(entry.height) + 4.0, 0)
		var screen_pos: Vector2 = camera.unproject_position(world)
		var behind: bool = camera.is_position_behind(world)
		var margin := 44.0
		var inside: bool = not behind and screen_pos.x > margin and screen_pos.x < view.x - margin and screen_pos.y > 110.0 and screen_pos.y < view.y - margin
		if inside:
			if cure_progress > 0.0 and entry == nearest_cure_target():
				overlay.draw_circle(screen_pos, 30.0, Color(0, 0, 0, 0.6))
				overlay.draw_arc(screen_pos, 34.0, -PI / 2.0, -PI / 2.0 + TAU * cure_progress / cure_time, 40, Color("6bd66b"), 9.0)
				overlay.draw_string(ThemeDB.fallback_font, screen_pos + Vector2(-8, 10), str(ceili(cure_time - cure_progress)), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
			continue
		var centre := view * 0.5
		var direction: Vector2 = (screen_pos - centre)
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
		overlay.draw_colored_polygon(PackedVector2Array([tip + direction * 18.0, tip - direction * 14.0 + side * 16.0, tip - direction * 14.0 - side * 16.0]), marker_color)
		overlay.draw_string(ThemeDB.fallback_font, tip - direction * 30.0 - Vector2(9, -8), marker_glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

func refresh_labels() -> void:
	timer_label.text = "⏱ %d" % ceili(time_left)
	# Healed houses as a plus counter, remaining lives as filled/empty dots.
	var urgent_left := 0
	for entry in active:
		if bool(entry.get("urgent", false)):
			urgent_left = ceili(life_of(entry) - float(entry.age))
	var urgent_text := "   ⚡%d" % urgent_left if urgent_left > 0 else ""
	score_label.text = score_glyph + " %d/%d%s   %s%s" % [score, goal, urgent_text, "●".repeat(maxi(0, max_missed - missed)), "○".repeat(mini(missed, max_missed))]
	if toast_left > 0.0:
		hint_label.text = toast
		hint_label.visible = true

# ---------------------------------------------------------------- game

func progress_ratio() -> float:
	return clampf(1.0 - time_left / maxf(duration, 1.0), 0.0, 1.0)

# Early in the round fewer calls are open at once; later they come faster and
# each one has less time.
func active_cap() -> int:
	if max_active <= 1:
		return max_active
	return max_active if progress_ratio() > 0.3 else maxi(1, max_active - 1)

func life_of(entry: Dictionary) -> float:
	return float(entry.get("life", infection_life))

func show_toast(text: String) -> void:
	toast = text
	toast_left = 2.2

func spawn_infection() -> void:
	var candidates: Array[Dictionary] = []
	for house in houses:
		if bool(house.infected) or bool(house.get("burnt", false)):
			continue
		var stop: Vector3 = house.stop
		if Vector2(stop.x, stop.z).distance_to(car_pos) > 24.0:
			candidates.append(house)
	if candidates.is_empty():
		return
	ignite(candidates[rng.randi_range(0, candidates.size() - 1)])

func make_marker() -> Node3D:
	var virus := Node3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = marker_color
	material.emission_enabled = true
	material.emission = marker_emission
	material.emission_energy_multiplier = 1.2
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.9
	sphere.height = 1.8
	sphere.radial_segments = 10
	sphere.rings = 6
	core.mesh = sphere
	core.material_override = material
	virus.add_child(core)
	for i in range(8):
		var spike := MeshInstance3D.new()
		var spike_mesh := SphereMesh.new()
		spike_mesh.radius = 0.28
		spike_mesh.height = 0.56
		spike_mesh.radial_segments = 6
		spike_mesh.rings = 3
		spike.mesh = spike_mesh
		spike.material_override = material
		var a := float(i) / 8.0 * TAU
		spike.position = Vector3(cos(a) * 1.15, sin(a * 2.0) * 0.5, sin(a) * 1.15)
		virus.add_child(spike)
	return virus

func ignite(house: Dictionary) -> void:
	house.infected = true
	house.age = 0.0
	var life := infection_life * lerpf(1.0, 0.75, progress_ratio())
	var urgent := urgent_chance > 0.0 and rng.randf() < urgent_chance
	house.urgent = urgent
	var saved_colour := marker_color
	var saved_emission := marker_emission
	if urgent:
		life *= 0.55
		marker_color = Color("ff2a3a")
		marker_emission = Color("ff0018")
	house.life = life
	var virus := make_marker()
	if urgent:
		virus.scale = Vector3.ONE * 1.35
	var centre: Vector3 = house.centre
	virus.position = centre + Vector3(0, float(house.height) + marker_lift, 0)
	viewport_3d.get_child(0).add_child(virus)
	house.node = virus
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = stop_radius - 0.5
	torus.outer_radius = stop_radius
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = marker_color
	ring_material.emission_enabled = true
	ring_material.emission = marker_emission
	ring_material.emission_energy_multiplier = 1.0
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = ring_material
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = (house.stop as Vector3) + Vector3(0, 0.16, 0)
	viewport_3d.get_child(0).add_child(ring)
	house.ring = ring
	marker_color = saved_colour
	marker_emission = saved_emission
	active.append(house)

func on_infection_expired(_house: Dictionary) -> void:
	pass

func clear_infection(house: Dictionary) -> void:
	house.infected = false
	active.erase(house)
	if is_instance_valid(house.node):
		(house.node as Node).queue_free()
	if is_instance_valid(house.ring):
		(house.ring as Node).queue_free()
	house.node = null
	house.ring = null

func nearest_cure_target() -> Dictionary:
	for entry in active:
		var stop: Vector3 = entry.stop
		if Vector2(stop.x, stop.z).distance_to(car_pos) <= stop_radius:
			return entry
	return {}

func _process(delta: float) -> void:
	if not running or ended or paused:
		return
	var dt := minf(delta, 0.05)
	time_left = maxf(0.0, time_left - dt)
	var input := joy if joy.length() > 0.05 else keyboard_input()
	drive(dt, input)
	update_cure(dt, input)
	update_world(dt)
	spawn_clock -= dt
	if spawn_clock <= 0.0 and active.size() < active_cap():
		spawn_infection()
		spawn_clock = rng.randf_range(6.0, 10.0) * lerpf(1.0, 0.65, progress_ratio())
	for entry in active.duplicate():
		entry.age = float(entry.age) + dt
		if float(entry.age) >= life_of(entry):
			on_infection_expired(entry)
			clear_infection(entry)
			missed += 1
			spawn_infection()
	update_camera(dt * 4.0)
	refresh_labels()
	overlay.queue_redraw()
	if score >= goal:
		_end(true)
	elif missed > max_missed or time_left <= 0.0:
		_end(false)

func keyboard_input() -> Vector2:
	return Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))

var reversing := false

# "Tow rope" control: the joystick points where the nose should go on the
# screen (up = north). The car steers itself toward that direction, speed
# follows how far the stick is pulled. Pulling backwards makes it reverse.
func drive(dt: float, input: Vector2) -> void:
	var before := speed
	var pull := input.length()
	var steer := 0.0
	var target_speed := 0.0
	if pull > 0.12:
		var wanted := atan2(input.x, input.y)
		var error := wrapf(wanted - heading, -PI, PI)
		if not reversing and absf(error) > 2.5 and absf(speed) < 2.0:
			reversing = true
		elif reversing and absf(error) < 1.9:
			reversing = false
		if reversing:
			var rear_error := wrapf(error - PI, -PI, PI)
			steer = clampf(rear_error * 1.8, -1.0, 1.0)
			target_speed = -MAX_REVERSE * pull
		else:
			steer = -clampf(error * 2.6, -1.0, 1.0)
			target_speed = MAX_SPEED * pull * lerpf(1.0, 0.35, clampf(absf(error) / PI, 0.0, 1.0))
			if absf(error) > 2.5:
				target_speed = 0.0
	else:
		reversing = false
	var accel := clampf((target_speed - speed) * 3.0, -BRAKE, ACCEL)
	if target_speed == 0.0 and absf(speed) > 0.01:
		accel = -signf(speed) * minf(BRAKE * 0.6, absf(speed) / maxf(dt, 0.001))
	speed += accel * dt
	speed -= speed * 0.12 * dt
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)
	var limit := lerpf(1.0, 0.7, clampf(absf(speed) / MAX_SPEED, 0.0, 1.0))
	steer_visual = lerpf(steer_visual, steer * MAX_STEER * limit, minf(1.0, dt * 10.0))
	yaw_rate = -speed / wheel_base * tan(steer_visual)
	heading += yaw_rate * dt
	var forward := Vector2(sin(heading), cos(heading))
	car_pos += forward * speed * dt
	accel_long = (speed - before) / maxf(dt, 0.001)
	resolve_collisions()
	wheel_spin += speed * dt / 0.45

func resolve_collisions() -> void:
	car_pos.x = clampf(car_pos.x, -MAP_LIMIT, MAP_LIMIT)
	car_pos.y = clampf(car_pos.y, -MAP_LIMIT, MAP_LIMIT)
	for house in houses:
		var rect: Rect2 = house.rect
		if absf(rect.get_center().x - car_pos.x) > 8.0 or absf(rect.get_center().y - car_pos.y) > 8.0:
			continue
		var nearest := Vector2(clampf(car_pos.x, rect.position.x, rect.end.x), clampf(car_pos.y, rect.position.y, rect.end.y))
		var offset := car_pos - nearest
		var distance := offset.length()
		if distance < CAR_RADIUS:
			var normal := offset / distance if distance > 0.001 else Vector2(0, 1)
			car_pos = nearest + normal * CAR_RADIUS
			if absf(speed) > 1.5:
				spawn_sparks(nearest)
			speed *= 0.4

func update_cure(dt: float, input: Vector2) -> void:
	var target := nearest_cure_target()
	if target.is_empty():
		cure_progress = maxf(0.0, cure_progress - dt * 2.0)
		hint_for(false)
		return
	var still := absf(speed) < 0.7 and input.length() < 0.12
	if still:
		cure_progress += dt
		if cure_progress >= cure_time:
			cure_progress = 0.0
			var was_urgent := bool(target.get("urgent", false))
			clear_infection(target)
			score += 1
			if was_urgent:
				score += 1
				show_toast("Срочный вызов! +1" if language == "ru" else "Urgent call! +1")
			spawn_clock = minf(spawn_clock, 2.5)
	else:
		cure_progress = maxf(0.0, cure_progress - dt * 1.5)

func hint_for(_near: bool) -> void:
	pass

func update_world(dt: float) -> void:
	siren_clock += dt
	spark_cooldown = maxf(0.0, spark_cooldown - dt)
	update_birds(dt)
	toast_left = maxf(0.0, toast_left - dt)
	if toast_left > 0.0:
		hint_label.text = toast
		hint_label.visible = true
	else:
		hint_label.text = hint_text()
		hint_label.visible = time_left > duration - 12.0
	var phase := int(siren_clock * 4.0) % 2
	if bar_materials.size() == 2:
		bar_materials[0].emission_energy_multiplier = 2.6 if phase == 0 else 0.15
		bar_materials[1].emission_energy_multiplier = 0.15 if phase == 0 else 2.6
	for entry in active:
		if is_instance_valid(entry.node):
			if marker_spin:
				(entry.node as Node3D).rotation.y += dt * 1.6
			(entry.node as Node3D).position.y = (entry.centre as Vector3).y + float(entry.height) + marker_lift + sin(siren_clock * 3.0 + float(entry.id)) * marker_bob
		if is_instance_valid(entry.ring):
			var pulse := 1.0 + 0.06 * sin(siren_clock * 5.0)
			(entry.ring as Node3D).scale = Vector3(pulse, 0.05, pulse)
	# spring-damper body motion: nose lifts on throttle, dips on braking, lean in turns
	var pitch_target := clampf(-accel_long * 0.012, -0.1, 0.1)
	var lateral := speed * yaw_rate
	var roll_target := clampf(lateral * 0.012, -0.12, 0.12)
	pitch_vel += ((pitch_target - pitch) * 90.0 - pitch_vel * 7.0) * dt
	pitch += pitch_vel * dt
	roll_vel += ((roll_target - roll) * 80.0 - roll_vel * 6.5) * dt
	roll += roll_vel * dt
	apply_car_transform()

func apply_car_transform() -> void:
	car.position = Vector3(car_pos.x, 0.0, car_pos.y)
	car.rotation = Vector3(0, heading, 0)
	car_body.rotation = Vector3(pitch, 0, roll)
	for i in range(wheels.size()):
		if i < 2:
			wheels[i].rotation = Vector3(0, -steer_visual, 0)

func update_camera(weight: float) -> void:
	var focus := Vector3(car_pos.x, 0.0, car_pos.y) + Vector3(sin(heading), 0.0, cos(heading)) * clampf(speed, 0.0, 15.0) * 0.5
	var wanted := focus + Vector3(0, 46.0, 22.0)
	camera.position = camera.position.lerp(wanted, clampf(weight, 0.0, 1.0))
	camera.look_at(Vector3(camera.position.x, 0.0, camera.position.z - 22.0), Vector3.UP)

func _end(success: bool) -> void:
	if ended:
		return
	ended = true
	running = false
	finished.emit(kind, success)
