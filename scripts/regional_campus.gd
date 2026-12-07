extends Node3D

## One regional campus (airport, rail depot, energy complex, farm campus).
## It is built in parts: an always-visible base, an access road, and four
## modules that appear one by one as the player builds them. Every module has
## its own moving details so the place visibly lives.
class_name RegionalCampus
const TerritoryGrid = preload("res://scripts/territory_grid.gd")

const Art = preload("res://scripts/art.gd")
const ExternalLocations = preload("res://scripts/external_locations.gd")

const YAW := {"airport": PI * 0.5, "rail_depot": -PI * 0.5, "energy_complex": 0.0, "farm_campus": PI, "port": PI}
const ROAD_LENGTH := {"airport": 34.0, "rail_depot": 58.0, "energy_complex": 50.0, "farm_campus": 46.0, "port": 18.4}
const PAD_COLOR := {"airport": Color("8e9a86"), "rail_depot": Color("958f7f"), "energy_complex": Color("8d9b84"), "farm_campus": Color("86a059"), "port": Color("9aa3a0")}

var location_id: String = ""
var size: Vector2 = Vector2(43.2, 43.2)
var module_groups: Array[Node3D] = []
var plot_markers: Array[Node3D] = []
var lines_group: Node3D
var road_group: Node3D
var road_marker: Node3D
var link_marker: Node3D
var gate_arch: Node3D
var road_linked := false
var anims: Array = []
var built_cache: Array[bool] = [false, false, false, false]
var road_cache: bool = false
var growing: Array = []
var wind_rotors: Array[Node3D] = []
var clock: float = 0.0

static func rotated_footprint(id: String) -> Vector2:
	var raw: Vector2 = ExternalLocations.DEFINITIONS[id].footprint
	return Vector2(raw.y, raw.x) if id == "airport" else raw

func setup(id: String) -> void:
	location_id = id
	var definition: Dictionary = ExternalLocations.DEFINITIONS[id]
	size = definition.footprint
	name = "campus_" + id
	rotation.y = YAW.get(id, 0.0)
	build_base()
	for index in range(4):
		var group := Node3D.new()
		group.name = "Module%d" % index
		group.visible = false
		add_child(group)
		module_groups.append(group)
		var marker := make_plot_marker(index)
		marker.visible = false
		add_child(marker)
		plot_markers.append(marker)
	road_group = Node3D.new()
	road_group.name = "AccessRoad"
	road_group.visible = false
	add_child(road_group)
	build_access_road()
	road_marker = Node3D.new()
	road_marker.name = "RoadNeeded"
	road_marker.visible = false
	add_child(road_marker)
	build_road_marker()
	link_marker = Node3D.new()
	link_marker.name = "CityLinkNeeded"
	link_marker.visible = false
	add_child(link_marker)
	build_link_marker()
	gate_arch = Node3D.new()
	gate_arch.name = "GateArch"
	gate_arch.visible = false
	add_child(gate_arch)
	build_gate_arch()
	match id:
		"airport": build_airport()
		"rail_depot": build_depot()
		"energy_complex": build_energy()
		"farm_campus": build_farm()
		"port": build_port()

# Merge the static meshes of each module (call after the node is in the tree).
func finalize() -> void:
	if lines_group != null:
		Art.batch(lines_group)
	for group in module_groups:
		Art.batch(group)

# ---------------------------------------------------------------- helpers

func box(parent: Node3D, pos: Vector3, dims: Vector3, color: Color) -> MeshInstance3D:
	return Art.box(parent, pos, dims, color)

func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, top := 1.0, segs := 12) -> MeshInstance3D:
	return Art.cylinder(parent, pos, radius, height, color, top, segs)

func dynamic(node: Node) -> Node:
	node.set_meta("dynamic", true)
	for child in node.get_children():
		dynamic(child)
	return node

func glow(parent: Node3D, pos: Vector3, dims: Vector3, color: Color, group := "night_glow") -> MeshInstance3D:
	var mesh := Art.glow(parent, pos, dims, color, 1.0, group)
	mesh.set_meta("dynamic", true)
	return mesh

func spin(node: Node3D, axis: Vector3, speed: float) -> void:
	dynamic(node)
	anims.append({"k": "spin", "n": node, "axis": axis, "s": speed})

func blink(node: Node3D, speed: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "blink", "n": node, "s": speed, "p": phase})

func shuttle(node: Node3D, a: Vector3, b: Vector3, speed: float, dwell: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "shuttle", "n": node, "a": a, "b": b, "s": speed, "d": dwell, "p": phase})

func loop(node: Node3D, points: Array, speed: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "loop", "n": node, "pts": points, "s": speed, "p": phase})

func train_move(node: Node3D, z: float, x0: float, x1: float, stop_x: float, move_time: float, dwell: float, gap: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "train", "n": node, "z": z, "x0": x0, "x1": x1, "stop": stop_x, "mt": move_time, "dw": dwell, "gap": gap, "p": phase})

# Constant-speed pass along a line; hidden between runs. dir = +1 or -1.
func train_pass(node: Node3D, z: float, x_from: float, x_to: float, speed: float, gap: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "pass", "n": node, "z": z, "x0": x_from, "x1": x_to, "s": speed, "gap": gap, "p": phase})

func smoke(parent: Node3D, pos: Vector3, count: int, rise: float, color: Color) -> void:
	for index in range(count):
		var puff := Art.sphere(parent, pos, 0.55, color)
		dynamic(puff)
		anims.append({"k": "puff", "n": puff, "o": pos, "r": rise, "p": float(index) / float(count)})

func vehicle(parent: Node3D, body: Color, length := 2.6, width := 1.2, height := 0.9, cab := Color("dfe8ea")) -> Node3D:
	# Passenger cars share the city car size (1.4 x 2.5 m); utility vehicles keep theirs.
	if length >= 2.3 and length <= 3.0 and width <= 1.35:
		width = 1.4
		length = maxf(length, 2.5)
	var car := Node3D.new()
	parent.add_child(car)
	box(car, Vector3(0, height * 0.5 + 0.2, 0), Vector3(width, height, length), body)
	box(car, Vector3(0, height + 0.45, -length * 0.12), Vector3(width * 0.86, 0.55, length * 0.5), cab)
	for side in [-1, 1]:
		for z in [-length * 0.32, length * 0.32]:
			box(car, Vector3(side * width * 0.52, 0.28, z), Vector3(0.18, 0.5, 0.5), Color("2b2d2f"))
	glow(car, Vector3(0, 0.55, length * 0.5 + 0.02), Vector3(width * 0.8, 0.14, 0.05), Color("fff2bd"))
	return car

func airplane(parent: Node3D, body: Color, accent: Color, scale_value := 1.0) -> Node3D:
	var plane := Node3D.new()
	parent.add_child(plane)
	var fuselage := cyl(plane, Vector3.ZERO, 0.85, 9.0, body, 1.0, 10)
	fuselage.rotation_degrees.z = 90
	var nose := Art.sphere(plane, Vector3(4.5, 0, 0), 0.85, body)
	nose.scale = Vector3(1.3, 0.9, 0.9)
	box(plane, Vector3(-4.2, 0.25, 0), Vector3(1.6, 0.18, 0.1), accent)
	box(plane, Vector3(0.3, -0.05, 0), Vector3(1.9, 0.16, 9.6), body.darkened(0.08))
	box(plane, Vector3(-4.1, 0.2, 0), Vector3(0.9, 0.12, 3.2), body.darkened(0.08))
	box(plane, Vector3(-4.0, 1.3, 0), Vector3(1.4, 2.1, 0.16), accent)
	for z in [-2.6, 2.6]:
		var engine := cyl(plane, Vector3(0.9, -0.55, z), 0.38, 1.5, Color("8a949a"), 1.0, 8)
		engine.rotation_degrees.z = 90
	box(plane, Vector3(2.6, 0.3, 0), Vector3(2.2, 0.08, 1.73), Color("5f98b8"))
	for z in [-1.0, 1.0]:
		glow(plane, Vector3(0.3, -0.04, z * 4.8), Vector3(0.18, 0.18, 0.18), Color("ff4a3f") if z < 0 else Color("49e46b"), "night_glow")
	plane.scale = Vector3.ONE * scale_value
	return plane

# Gabled roof, ridge along z, drawn from both sides so it is lit correctly.
func gable_roof(parent: Node3D, cx: float, cz: float, width_x: float, depth_z: float, y0: float, rise: float, color: Color) -> void:
	var hw := width_x * 0.5 + 0.4
	var hd := depth_z * 0.5 + 0.4
	var a := Vector3(cx - hw, y0, cz - hd)
	var b := Vector3(cx + hw, y0, cz - hd)
	var c := Vector3(cx + hw, y0, cz + hd)
	var d := Vector3(cx - hw, y0, cz + hd)
	var r1 := Vector3(cx, y0 + rise, cz - hd)
	var r2 := Vector3(cx, y0 + rise, cz + hd)
	var faces := [[a, b, r1], [d, r2, c], [a, r1, r2], [a, r2, d], [b, c, r2], [b, r2, r1]]
	var vertices := PackedVector3Array()
	for face in faces:
		vertices.append_array(PackedVector3Array([face[0], face[1], face[2]]))
		vertices.append_array(PackedVector3Array([face[0], face[2], face[1]]))
	Art.triangles(parent, vertices, color)

func make_plot_marker(index: int) -> Node3D:
	# A surveyed plot: low outline and a flag, pulsing so "build here" is obvious.
	var marker := Node3D.new()
	marker.name = "Plot%d" % index
	var rect := plot_rect(index)
	var edge := Color("f2b84b")
	box(marker, Vector3(rect.position.x + rect.size.x * 0.5, 0.35, rect.position.y), Vector3(rect.size.x, 0.12, 0.3), edge)
	box(marker, Vector3(rect.position.x + rect.size.x * 0.5, 0.35, rect.position.y + rect.size.y), Vector3(rect.size.x, 0.12, 0.3), edge)
	box(marker, Vector3(rect.position.x, 0.35, rect.position.y + rect.size.y * 0.5), Vector3(0.3, 0.12, rect.size.y), edge)
	box(marker, Vector3(rect.position.x + rect.size.x, 0.35, rect.position.y + rect.size.y * 0.5), Vector3(0.3, 0.12, rect.size.y), edge)
	var centre := Vector3(rect.position.x + rect.size.x * 0.5, 0, rect.position.y + rect.size.y * 0.5)
	cyl(marker, centre + Vector3(0, 2.2, 0), 0.12, 4.4, Color("6b4a2b"), 1.0, 6)
	box(marker, centre + Vector3(0.9, 3.8, 0), Vector3(1.8, 1.0, 0.1), edge)
	dynamic(marker)
	anims.append({"k": "pulse", "n": marker, "p": float(index) * 0.7})
	return marker

# Local rectangle (x, z origin and size) of each module's plot.
func plot_rect(index: int) -> Rect2:
	var half := size * 0.5
	var quarter_x := size.x * 0.5
	var quarter_z := size.y * 0.5
	match index:
		0: return Rect2(-half.x + 2.0, 0.0 + 1.0, quarter_x - 3.0, quarter_z - 3.0)
		1: return Rect2(-half.x + 2.0, -half.y + 2.0, size.x - 4.0, quarter_z - 4.0) if location_id in ["airport", "rail_depot"] else Rect2(0.0 + 1.0, 0.0 + 1.0, quarter_x - 3.0, quarter_z - 3.0)
		2: return Rect2(1.0, 1.0, quarter_x - 3.0, quarter_z - 3.0) if location_id in ["airport", "rail_depot"] else Rect2(-half.x + 2.0, -half.y + 2.0, quarter_x - 3.0, quarter_z - 4.0)
		_: return Rect2(1.0, -half.y + 2.0, quarter_x - 3.0, quarter_z - 4.0)

# ----------------------------------------------------------------- base

func build_base() -> void:
	var pad_color: Color = PAD_COLOR.get(location_id, Color("a9b4a4"))
	# Soft earth apron so the pad grows out of the same ground as the city.
	box(self, Vector3(0, 0.04, 0), Vector3(size.x + 10.0, 0.08, size.y + 10.0), Color("6a8750"))
	box(self, Vector3(0, 0.1, 0), Vector3(size.x + 3.0, 0.2, size.y + 3.0), Color("6f8a55"))
	box(self, Vector3(0, 0.22, 0), Vector3(size.x, 0.12, size.y), pad_color)
	# Low curb and a gate on the side that faces the city.
	for x in [-1, 1]:
		box(self, Vector3(x * (size.x * 0.5 + 0.7), 0.5, 0), Vector3(0.4, 0.6, size.y + 1.6), Color("c9c6b8"))
	box(self, Vector3(0, 0.5, -size.y * 0.5 - 0.7), Vector3(size.x + 1.6, 0.6, 0.4), Color("c9c6b8"))
	for x in [-1, 1]:
		var front_inner := 5.7
		var front_outer := size.x * 0.5 + 0.9
		box(self, Vector3(x * (front_inner + front_outer) * 0.5, 0.5, size.y * 0.5 + 0.7), Vector3(front_outer - front_inner, 0.6, 0.4), Color("c9c6b8"))
		box(self, Vector3(x * 5.2, 2.2, size.y * 0.5 + 0.7), Vector3(0.9, 4.2, 0.9), Color("8b8d88"))
	box(self, Vector3(0, 4.3, size.y * 0.5 + 0.7), Vector3(11.4, 0.7, 0.9), Color("65727a"))
	var title := Label3D.new()
	title.text = ExternalLocations.DEFINITIONS[location_id].title_ru
	title.font_size = 64
	title.pixel_size = 0.032
	title.modulate = Color("f6f0dc")
	title.outline_size = 10
	title.outline_modulate = Color("2d3a33")
	title.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	title.position = Vector3(0, 5.6, size.y * 0.5 + 1.2)
	add_child(title)
	for x in [-6.0, 6.0]:
		Art.lamp(self, Vector3(x, 0.2, size.y * 0.5 + 2.5), 5.2, 0.0, "night_glow")

const ROAD_SEGMENT := 4.8
var road_segments: Array[Dictionary] = []
var road_vehicles: Array[Node3D] = []

const PORT_LEG_Z := 41.2

var leg_segments: Array[Dictionary] = []

# One piece of access road in the same style as city streets: 2.8 m asphalt,
# 0.9 m concrete sidewalks, a thin centre marking and a raised bridge deck.
func road_piece(center: Vector3, length: float, along_x: bool) -> Dictionary:
	var node := Node3D.new()
	node.name = "RoadSegment"
	road_group.add_child(node)
	var bridge := Node3D.new()
	bridge.name = "BridgeDeck"
	bridge.visible = false
	node.add_child(bridge)
	var asphalt := Color("777d80")
	var concrete := Color("b6b2a3")
	var long := length + 0.02
	if along_x:
		box(node, center + Vector3(0, 0.16, 0), Vector3(long, 0.08, 2.8), asphalt)
		for side in [-1.85, 1.85]:
			box(node, center + Vector3(0, 0.18, side), Vector3(long, 0.1, 0.9), concrete)
		box(node, center + Vector3(0, 0.21, 0), Vector3(length * 0.55, 0.04, 0.16), Color("e4e1d0"))
		box(bridge, center + Vector3(0, 0.34, 0), Vector3(long, 0.3, 4.8), Color("8b9298"))
		for side in [-2.4, 2.4]:
			box(bridge, center + Vector3(0, 0.85, side), Vector3(long, 0.7, 0.3), Color("e8ebe6"))
	else:
		box(node, center + Vector3(0, 0.16, 0), Vector3(2.8, 0.08, long), asphalt)
		for side in [-1.85, 1.85]:
			box(node, center + Vector3(side, 0.18, 0), Vector3(0.9, 0.1, long), concrete)
		box(node, center + Vector3(0, 0.21, 0), Vector3(0.16, 0.04, length * 0.55), Color("e4e1d0"))
		box(bridge, center + Vector3(0, 0.34, 0), Vector3(4.8, 0.3, long), Color("8b9298"))
		for side in [-2.4, 2.4]:
			box(bridge, center + Vector3(side, 0.85, 0), Vector3(0.3, 0.7, long), Color("e8ebe6"))
	return {"node": node, "bridge": bridge}

func update_port_leg() -> void:
	if location_id != "port" or leg_segments.is_empty() or link_marker == null:
		return
	var river_local: float = channel_group.position.x if channel_group != null else 37.0
	for leg in leg_segments:
		var x: float = leg.x
		(leg.node as Node3D).visible = x <= river_local + 11.0
		(leg.bridge as Node3D).visible = absf(x - river_local) < 8.0
	link_marker.position = Vector3(river_local + 10.0, 0.0, PORT_LEG_Z)
	link_marker.rotation.y = PI / 2.0
	if gate_arch != null:
		gate_arch.position = link_marker.position
		gate_arch.rotation.y = PI / 2.0

func build_access_road() -> void:
	var length: float = ROAD_LENGTH.get(location_id, 40.0)
	var z0 := size.y * 0.5 + 1.4
	var count := int(ceil(length / ROAD_SEGMENT))
	var seg := length / float(count)
	for i in range(count):
		var zc := z0 + (float(i) + 0.5) * seg
		var piece := road_piece(Vector3(0, 0, zc), seg, false)
		var node: Node3D = piece.node
		var lamp_node := Node3D.new()
		node.add_child(lamp_node)
		if i % 2 == 1:
			Art.lamp(lamp_node, Vector3(-3.1, 0.2, zc), 5.0, 0.0, "night_glow")
			Art.lamp(lamp_node, Vector3(3.1, 0.2, zc), 5.0, PI, "night_glow")
		road_segments.append({"node": node, "bridge": piece.bridge, "z": zc})
	if location_id == "port":
		# The port road bends towards the river, crosses the widened mouth on a
		# bridge and ends on the city bank.
		for k in range(12):
			var xc := 1.1 + float(k) * 5.0
			var leg := road_piece(Vector3(xc, 0, PORT_LEG_Z), 5.0, true)
			leg["x"] = xc
			leg_segments.append(leg)
		update_port_leg()
	# A service vehicle shuttles between the city edge and the gate.
	var colors := {"airport": Color("e9b53a"), "rail_depot": Color("c75a3f"), "energy_complex": Color("3f8fc7"), "farm_campus": Color("6f9a4e"), "port": Color("2f7fb0")}
	var service := vehicle(road_group, colors.get(location_id, Color("d0d0d0")), 3.4, 1.5, 1.2)
	road_vehicles.append(service)
	shuttle(service, Vector3(0.8, 0, z0 + length - 2.0), Vector3(0.8, 0, z0 + 3.0), 6.0, 4.0)
	var back := vehicle(road_group, Color("e6e2d4"), 2.6, 1.2, 0.9)
	road_vehicles.append(back)
	shuttle(back, Vector3(-0.8, 0, z0 + 3.0), Vector3(-0.8, 0, z0 + length - 2.0), 5.0, 6.0, 3.0)
	# Once the road is public, ordinary city cars use it as well.
	var civil_colors: Array[Color] = [Color("c9544a"), Color("4c78b8"), Color("e1d9c2")]
	for k in range(3):
		var civil := vehicle(road_group, civil_colors[k], 2.6, 1.2, 0.9)
		road_vehicles.append(civil)
		if k % 2 == 0:
			shuttle(civil, Vector3(0.8, 0, z0 + length - 3.0), Vector3(0.8, 0, z0 + 4.0), 7.0 + k, 2.0, 1.5 * k)
		else:
			shuttle(civil, Vector3(-0.8, 0, z0 + 4.0), Vector3(-0.8, 0, z0 + length - 3.0), 7.0, 2.0, 2.0)

func build_link_marker() -> void:
	# Barrier at the end of the access road: the city street must reach it.
	# Children sit around the node origin; the node is placed at the road end.
	var z_end: float = size.y * 0.5 + 1.4 + float(ROAD_LENGTH.get(location_id, 40.0)) + 1.5
	link_marker.position = Vector3(0, 0, z_end)
	for x in [-2.6, 2.6]:
		box(link_marker, Vector3(x, 1.2, 0), Vector3(0.4, 2.4, 0.4), Color("f4f0e6"))
	box(link_marker, Vector3(0, 1.9, 0), Vector3(5.6, 0.45, 0.3), Color("ee7b2f"))
	for step in range(-2, 3, 2):
		box(link_marker, Vector3(float(step), 1.9, 0.18), Vector3(0.9, 0.46, 0.06), Color("f7f3e8"))
	var beacon := Node3D.new()
	link_marker.add_child(beacon)
	cyl(beacon, Vector3(0, 3.0, 0), 0.5, 0.7, Color("ffb23a"), 0.0, 8)
	blink(beacon, 2.4)
	var text := Label3D.new()
	text.text = "Проложите дорогу города сюда"
	text.font_size = 48
	text.pixel_size = 0.03
	text.modulate = Color("ffe9a8")
	text.outline_size = 10
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.position = Vector3(0, 4.6, 0)
	link_marker.add_child(text)
	update_port_leg()

func build_gate_arch() -> void:
	# Open checkpoint: a stone portal (П-shape) over the public road.
	var z_end: float = size.y * 0.5 + 1.4 + float(ROAD_LENGTH.get(location_id, 40.0)) + 1.5
	gate_arch.position = Vector3(0, 0, z_end)
	for x in [-3.0, 3.0]:
		box(gate_arch, Vector3(x, 2.4, 0), Vector3(0.9, 4.8, 0.9), Color("c9c3b2"))
		box(gate_arch, Vector3(x, 0.25, 0), Vector3(1.3, 0.5, 1.3), Color("9d978a"))
	box(gate_arch, Vector3(0, 5.05, 0), Vector3(7.6, 0.9, 1.1), Color("b8b2a1"))
	box(gate_arch, Vector3(0, 5.65, 0), Vector3(8.0, 0.3, 1.3), Color("8f8a7d"))
	box(gate_arch, Vector3(0, 5.05, 0.58), Vector3(5.2, 0.55, 0.06), Color("2f8f5b"))
	for x in [-2.0, 0.0, 2.0]:
		box(gate_arch, Vector3(x, 4.5, 0.2), Vector3(0.28, 0.28, 0.28), Color("49e46b"))
	var plate := Label3D.new()
	plate.text = "ПРОЕЗД ОТКРЫТ"
	plate.font_size = 40
	plate.pixel_size = 0.02
	plate.modulate = Color("f4fff4")
	plate.position = Vector3(0, 5.05, 0.64)
	gate_arch.add_child(plate)
	var plate_back := Label3D.new()
	plate_back.text = "ПРОЕЗД ОТКРЫТ"
	plate_back.font_size = 40
	plate_back.pixel_size = 0.02
	plate_back.modulate = Color("f4fff4")
	plate_back.position = Vector3(0, 5.05, -0.64)
	plate_back.rotation.y = PI
	gate_arch.add_child(plate_back)

func build_road_marker() -> void:
	var z := size.y * 0.5 + 6.0
	for x in [-3.0, -1.0, 1.0, 3.0]:
		cyl(road_marker, Vector3(x, 0.7, z), 0.45, 1.3, Color("ee7b2f"), 0.35, 8)
		cyl(road_marker, Vector3(x, 1.0, z), 0.47, 0.25, Color("f4f0e6"), 0.9, 8)
	box(road_marker, Vector3(0, 0.45, z + 1.6), Vector3(8.0, 0.35, 0.5), Color("f2b84b"))
	var label := Label3D.new()
	label.text = "Нужна дорога"
	label.font_size = 56
	label.pixel_size = 0.03
	label.modulate = Color("ffe9a8")
	label.outline_size = 10
	label.outline_modulate = Color("493a14")
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.position = Vector3(0, 3.4, z)
	road_marker.add_child(label)
	dynamic(road_marker)
	anims.append({"k": "pulse", "n": road_marker, "p": 0.0})

# ------------------------------------------------------------- airport
# Local layout: runway along x at the back (z -14), apron in the middle,
# terminal and parking in front (+z, the gate side).

func build_airport() -> void:
	# Module 0: terminal, parking, apron and an airport bus.
	var g := module_groups[0]
	box(g, Vector3(-12, 2.6, 10.5), Vector3(22, 4.8, 8.0), Color("e4e1d6"))
	box(g, Vector3(-12, 2.7, 14.55), Vector3(21.0, 2.6, 0.12), Color("6fb4cf"))
	box(g, Vector3(-12, 5.2, 10.5), Vector3(23.4, 0.7, 9.4), Color("55636b"))
	box(g, Vector3(-12, 3.9, 15.4), Vector3(8.0, 0.25, 2.6), Color("55636b"))
	for x in [-15.0, -9.0]:
		box(g, Vector3(x, 2.0, 16.4), Vector3(0.3, 4.0, 0.3), Color("8f969a"))
	box(g, Vector3(-12, 0.3, 3.0), Vector3(30, 0.1, 6.0), Color("747c80"))
	Art.night_windows(g, [{"center": Vector3(-12, 2.7, 10.5), "size": Vector3(22, 4.8, 8.0), "floors": 2}], 6, 71, 0.8)
	var lot_colors := [Color("c94a3d"), Color("3d78c9"), Color("e6d6a0"), Color("4a9a68"), Color("8e5ac9"), Color("d9d9d9")]
	box(g, Vector3(-24, 0.28, 17), Vector3(12, 0.08, 8), Color("5a6468"))
	for n in range(8):
		var parked := vehicle(g, lot_colors[n % lot_colors.size()], 2.4, 1.1, 0.8)
		parked.position = Vector3(-28.5 + float(n % 4) * 3.0, 0, 15.0 + float(n / 4) * 4.0)
		parked.rotation.y = PI * 0.5 if n % 2 == 0 else -PI * 0.5
	var bus := vehicle(g, Color("e9b53a"), 4.6, 1.7, 1.4)
	shuttle(bus, Vector3(-4, 0, 6.6), Vector3(-20, 0, 6.6), 3.2, 3.0)
	for n in range(4):
		var person := box(g, Vector3(-16.0 + float(n) * 3.2, 0.85, 17.4), Vector3(0.35, 1.0, 0.35), Color("d8604a") if n % 2 == 0 else Color("3f6fa8"))
		dynamic(person)
		anims.append({"k": "walk", "n": person, "o": person.position, "a": 1.6, "s": 0.8 + float(n) * 0.15, "p": float(n)})

	# Module 1: runway with markings, edge lights and landing/departing aircraft.
	g = module_groups[1]
	box(g, Vector3(0, 0.3, -14), Vector3(57.2, 0.12, 6.4), Color("3f484d"))
	for d in range(-12, 13):
		box(g, Vector3(float(d) * 2.1, 0.38, -14), Vector3(1.2, 0.04, 0.3), Color("efefe4"))
	for z in [-1.6, -0.5, 0.5, 1.6]:
		box(g, Vector3(-25.2, 0.38, -14 + z), Vector3(2.2, 0.04, 0.35), Color("efefe4"))
		box(g, Vector3(25.2, 0.38, -14 + z), Vector3(2.2, 0.04, 0.35), Color("efefe4"))
	var jet := airplane(g, Color("f2f2ee"), Color("2f6ea8"), 1.0)
	dynamic(jet)
	jet.position = Vector3(-26, 1.0, -14)
	anims.append({"k": "flight", "n": jet, "p": 0.0})
	var second := airplane(g, Color("eef0ea"), Color("c94a3d"), 0.85)
	dynamic(second)
	second.position = Vector3(-26, 1.0, -14)
	anims.append({"k": "flight", "n": second, "p": 120.0})

	# Module 2: cargo terminal with containers, a freight plane and a loader.
	g = module_groups[2]
	var hangar := box(g, Vector3(20, 3.0, 8), Vector3(14, 5.6, 10), Color("c9a468"))
	gable_roof(g, 20, 8, 14, 10, 5.8, 2.4, Color("7a5f3a"))
	box(g, Vector3(20, 2.0, 13.07), Vector3(6, 3.6, 0.12), Color("4a4f52"))
	box(g, Vector3(20, 0.3, -1), Vector3(24, 0.1, 6), Color("747c80"))
	var palette := [Color("c9503f"), Color("3d78c9"), Color("e0a93a"), Color("4a9a68"), Color("8e5a3c")]
	for n in range(8):
		box(g, Vector3(10.5 + float(n % 4) * 2.8, 0.9 + float(n / 4) * 1.5, 15.5 + 0.0), Vector3(2.5, 1.4, 1.2), palette[n % palette.size()])
	var cargo_plane := airplane(g, Color("d89a3a"), Color("5d4630"), 1.15)
	cargo_plane.position = Vector3(20, 1.15, -1.5)
	cargo_plane.rotation.y = PI * 0.5
	var loader := vehicle(g, Color("e0a93a"), 3.2, 1.4, 1.0)
	shuttle(loader, Vector3(10, 0, 3.5), Vector3(30, 0, 3.5), 2.6, 2.5)
	var forklift := vehicle(g, Color("d9d34a"), 2.0, 1.0, 0.8)
	shuttle(forklift, Vector3(13, 0, 11), Vector3(26, 0, 11), 2.0, 3.0, 2.0)

	# Module 3: control tower, passenger jet at the gate, jet bridge, tug.
	g = module_groups[3]
	box(g, Vector3(2, 1.8, 11), Vector3(5, 3.2, 5), Color("c8c3b3"))
	cyl(g, Vector3(2, 8.0, 11), 1.3, 12.0, Color("d5d1c2"), 0.8, 10)
	var cab := box(g, Vector3(2, 14.7, 11), Vector3(5.6, 2.6, 5.6), Color("7ea9bc"))
	box(g, Vector3(2, 16.3, 11), Vector3(6.4, 0.5, 6.4), Color("55636b"))
	Art.night_windows(g, [{"center": Vector3(2, 14.7, 11), "size": Vector3(5.6, 2.6, 5.6), "floors": 1}], 4, 73, 1.0)
	var radar := Node3D.new()
	radar.position = Vector3(2, 17.2, 11)
	g.add_child(radar)
	box(radar, Vector3.ZERO, Vector3(0.2, 0.2, 3.4), Color("8f969a"))
	box(radar, Vector3(0, 0.5, 1.4), Vector3(1.4, 1.0, 0.2), Color("b9c0c4"))
	spin(radar, Vector3(0, 1, 0), 2.2)
	var beacon := glow(g, Vector3(2, 18.0, 11), Vector3(0.5, 0.5, 0.5), Color("ff4a3f"))
	blink(beacon, 2.0)
	var gate_plane := airplane(g, Color("f4f4f0"), Color("e0a93a"), 1.0)
	gate_plane.position = Vector3(-17, 1.15, 0.5)
	gate_plane.rotation.y = PI * 0.5
	box(g, Vector3(-17, 2.4, 4.4), Vector3(1.5, 1.5, 4.6), Color("98a4a8"))
	var tug := vehicle(g, Color("6f7a80"), 2.2, 1.0, 0.7)
	shuttle(tug, Vector3(-10, 0, 1.5), Vector3(-24, 0, 1.5), 2.8, 3.5)
	var fuel := vehicle(g, Color("d9d9d3"), 4.0, 1.5, 1.4)
	shuttle(fuel, Vector3(-4, 0, 3.0), Vector3(-26, 0, 3.0), 2.2, 6.0, 4.0)
	airport_details()

# ----------------------------------------------------------- rail depot
# Local layout: tracks run along x. Station in front, yard at the back.

func rail_track(g: Node3D, z: float, length: float) -> void:
	box(g, Vector3(0, 0.32, z), Vector3(length, 0.18, 3.2), Color("7a7468"))
	for rail in [-0.7, 0.7]:
		box(g, Vector3(0, 0.5, z + rail), Vector3(length, 0.1, 0.14), Color("b8bcbd"))
	for n in range(int(length / 1.5)):
		box(g, Vector3(-length * 0.5 + float(n) * 1.5, 0.4, z), Vector3(0.35, 0.08, 2.6), Color("5c4a38"))

func train(parent: Node3D, cars: int, body: Color, stripe: Color, freight := false) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	var loco := box(node, Vector3(0, 1.4, 0), Vector3(5.0, 2.2, 2.5), stripe)
	box(node, Vector3(1.6, 2.6, 0), Vector3(1.8, 0.8, 2.3), stripe.darkened(0.2))
	glow(node, Vector3(2.55, 1.2, 0), Vector3(0.1, 0.5, 1.4), Color("fff2bd"))
	for n in range(cars):
		var offset := -5.6 - float(n) * 5.2
		if freight:
			box(node, Vector3(offset, 1.2, 0), Vector3(4.8, 1.8, 2.3), [Color("c9503f"), Color("3d78c9"), Color("e0a93a"), Color("4a9a68")][n % 4])
		else:
			box(node, Vector3(offset, 1.5, 0), Vector3(4.8, 2.4, 2.5), body)
			box(node, Vector3(offset, 1.9, 1.27), Vector3(4.2, 0.7, 0.06), Color("86bcd4"))
			box(node, Vector3(offset, 1.9, -1.27), Vector3(4.2, 0.7, 0.06), Color("86bcd4"))
			box(node, Vector3(offset, 0.9, 1.27), Vector3(4.8, 0.3, 0.06), stripe)
	return node

const LINE_FAR := -300.0
const LINE_PORTAL := 58.0

# Main lines that run out of the fog, through the depot and into a tunnel.
func build_depot_lines() -> void:
	lines_group = Node3D.new()
	lines_group.name = "MainLines"
	add_child(lines_group)
	var g := lines_group
	var centre := (LINE_FAR + LINE_PORTAL) * 0.5
	var length := LINE_PORTAL - LINE_FAR
	for z in [-2.0, -7.5, -27.0, -31.5]:
		box(g, Vector3(centre, 0.32, z), Vector3(length, 0.18, 3.2), Color("7a7468"))
		for rail in [-0.7, 0.7]:
			box(g, Vector3(centre, 0.5, z + rail), Vector3(length, 0.1, 0.14), Color("b8bcbd"))
		for n in range(int(length / 2.4)):
			box(g, Vector3(LINE_FAR + float(n) * 2.4, 0.4, z), Vector3(0.35, 0.08, 2.6), Color("5c4a38"))
	# Signal posts and wire poles along the open line.
	for n in range(0, 14):
		var x := LINE_FAR + 20.0 + float(n) * 24.0
		box(g, Vector3(x, 2.0, -34.5), Vector3(0.2, 4.0, 0.2), Color("6b7378"))
		box(g, Vector3(x, 4.0, -33.4), Vector3(0.2, 0.2, 2.4), Color("6b7378"))
		var lamp_color := Color("49e46b") if n % 3 != 0 else Color("ff4a3f")
		glow(g, Vector3(x, 3.5, -34.2), Vector3(0.35, 0.35, 0.15), lamp_color)
	# Tunnel portal: a grass hill with a dark mouth for each line.
	box(g, Vector3(LINE_PORTAL + 9.0, 4.5, -17.5), Vector3(18.0, 9.0, 36.0), Color("5a8a42"))
	box(g, Vector3(LINE_PORTAL + 9.0, 9.4, -17.5), Vector3(14.0, 1.6, 30.0), Color("4f7d3a"))
	for z in [-2.0, -7.5, -27.0, -31.5]:
		box(g, Vector3(LINE_PORTAL - 0.1, 2.3, z), Vector3(0.5, 4.6, 4.4), Color("a9a493"))
		box(g, Vector3(LINE_PORTAL + 0.3, 2.1, z), Vector3(0.5, 3.6, 3.2), Color("15181a"))
	# Ambient traffic: a slow freight and a fast express, always running.
	var freight_a := train(g, 6, Color.WHITE, Color("8e5a3c"), true)
	train_pass(freight_a, -31.5, LINE_FAR - 40.0, LINE_PORTAL - 2.0, 6.0, 6.0, 0.0)
	var express := train(g, 5, Color("e8e6dc"), Color("c9503f"))
	express.rotation.y = PI
	train_pass(express, -27.0, LINE_PORTAL - 2.0, LINE_FAR - 40.0, 34.0, 18.0, 5.0)

func build_depot() -> void:
	build_depot_lines()
	# Module 0: station, platform and a passenger train that stops and leaves.
	var g := module_groups[0]
	box(g, Vector3(-4, 0.55, 3.2), Vector3(34, 0.7, 4.4), Color("c9c6b8"))
	box(g, Vector3(-10, 2.8, 11), Vector3(16, 5.0, 6.5), Color("c97f55"))
	box(g, Vector3(-10, 5.5, 11), Vector3(17.4, 0.7, 7.9), Color("55414a"))
	box(g, Vector3(-4, 4.6, 3.2), Vector3(30, 0.3, 4.6), Color("8a949a"))
	for x in [-17, -10, -3, 4, 11]:
		box(g, Vector3(float(x), 2.5, 4.7), Vector3(0.25, 4.0, 0.25), Color("8a949a"))
	Art.night_windows(g, [{"center": Vector3(-10, 2.8, 11), "size": Vector3(16, 5.0, 6.5), "floors": 1}], 6, 81, 0.9)
	box(g, Vector3(-10, 3.2, 14.27), Vector3(3.0, 3.6, 0.12), Color("5b4633"))
	var clock_face := glow(g, Vector3(-10, 6.9, 14.3), Vector3(1.4, 1.4, 0.1), Color("f4efdc"))
	for n in range(5):
		var passenger := box(g, Vector3(-14.0 + float(n) * 3.0, 1.55, 3.4), Vector3(0.36, 1.0, 0.36), Color("d8604a") if n % 2 == 0 else Color("4a7ab8"))
		dynamic(passenger)
		anims.append({"k": "walk", "n": passenger, "o": passenger.position, "a": 1.4, "s": 0.7 + float(n) * 0.1, "p": float(n) * 1.3, "axis": "x"})
	var passenger_train := train(g, 4, Color("e8e6dc"), Color("3f6ea8"))
	train_move(passenger_train, -2.0, -240.0, LINE_PORTAL - 2.0, 6.0, 9.0, 8.0, 12.0)

	# Module 1: freight yard, second track, crane with moving trolley.
	g = module_groups[1]
	box(g, Vector3(0, 0.3, -17), Vector3(size.x - 4.0, 0.1, 8.0), Color("6e6a5f"))
	var palette := [Color("c9503f"), Color("3d78c9"), Color("e0a93a"), Color("4a9a68"), Color("8e5a3c"), Color("d9d9d3")]
	for n in range(12):
		box(g, Vector3(-18.0 + float(n % 4) * 5.4, 1.0 + float(n / 8) * 2.1, -15.0 - float((n / 4) % 2) * 3.2), Vector3(5.0, 2.0, 2.4), palette[n % palette.size()])
	for x in [-20.0, -2.0]:
		box(g, Vector3(x, 4.5, -12.5), Vector3(0.7, 8.5, 0.7), Color("d9a43a"))
		box(g, Vector3(x, 4.5, -20.5), Vector3(0.7, 8.5, 0.7), Color("d9a43a"))
	box(g, Vector3(-11, 8.8, -12.5), Vector3(19, 0.7, 0.7), Color("d9a43a"))
	box(g, Vector3(-11, 8.8, -20.5), Vector3(19, 0.7, 0.7), Color("d9a43a"))
	var trolley := box(g, Vector3(-17, 8.2, -16.5), Vector3(2.0, 0.8, 8.8), Color("3f484d"))
	box(trolley, Vector3(0, -2.6, 0), Vector3(1.2, 3.8, 0.15), Color("8a949a"))
	shuttle(trolley, Vector3(-17, 8.2, -16.5), Vector3(-5, 8.2, -16.5), 3.0, 2.5)
	var freight := train(g, 5, Color.WHITE, Color("c9503f"), true)
	train_pass(freight, -7.5, LINE_PORTAL - 2.0, LINE_FAR - 40.0, 7.0, 10.0, 9.0)
	freight.rotation.y = PI

	# Module 2: signals, switch tower and overhead wire poles.
	g = module_groups[2]
	for x in [-18.0, -6.0, 6.0, 18.0]:
		box(g, Vector3(x, 3.3, 0.8), Vector3(0.22, 6.0, 0.22), Color("6b7378"))
		box(g, Vector3(x, 6.2, -2.6), Vector3(0.18, 0.18, 7.2), Color("6b7378"))
	box(g, Vector3(0, 6.35, -2.0), Vector3(size.x, 0.08, 0.08), Color("3f4448"))
	for x in [-21.0, 21.0]:
		box(g, Vector3(x, 2.0, 1.0), Vector3(0.2, 3.6, 0.2), Color("4a5258"))
		box(g, Vector3(x, 3.8, 1.0), Vector3(0.7, 1.5, 0.35), Color("2c3033"))
		var red := glow(g, Vector3(x, 4.2, 1.2), Vector3(0.4, 0.4, 0.12), Color("ff4a3f"))
		var green := glow(g, Vector3(x, 3.5, 1.2), Vector3(0.4, 0.4, 0.12), Color("49e46b"))
		blink(red, 0.5, 0.0 if x < 0 else PI)
		blink(green, 0.5, PI if x < 0 else 0.0)
	box(g, Vector3(10, 2.2, 8), Vector3(5, 3.8, 4), Color("a9a493"))
	box(g, Vector3(10, 4.4, 8), Vector3(5.6, 0.5, 4.6), Color("55636b"))
	var lantern := glow(g, Vector3(10, 5.1, 8), Vector3(0.6, 0.6, 0.6), Color("ffd95a"))
	blink(lantern, 1.6)
	Art.night_windows(g, [{"center": Vector3(10, 2.2, 8), "size": Vector3(5, 3.8, 4), "floors": 1}], 3, 83, 0.8)
	var second := train(g, 6, Color.WHITE, Color("3d78c9"), true)
	train_pass(second, -31.5, LINE_FAR - 40.0, LINE_PORTAL - 2.0, 6.0, 6.0, 38.0)

	# Module 3: repair depot, turntable and welding sparks.
	g = module_groups[3]
	var hall := box(g, Vector3(12, 3.4, -14), Vector3(16, 6.2, 12), Color("b9b2a0"))
	gable_roof(g, 12, -14, 16, 12, 6.5, 2.6, Color("6f5b4a"))
	for n in range(3):
		box(g, Vector3(7.5 + float(n) * 4.5, 2.4, -7.93), Vector3(3.4, 4.4, 0.12), Color("4a4f52"))
	Art.night_windows(g, [{"center": Vector3(12, 3.4, -14), "size": Vector3(16, 6.2, 12), "floors": 2}], 5, 85, 0.6)
	cyl(g, Vector3(-12, 0.45, -14), 6.0, 0.3, Color("5d6469"), 1.0, 20)
	var bar := box(g, Vector3(-12, 0.7, -14), Vector3(11.0, 0.3, 1.8), Color("8a949a"))
	anims.append({"k": "yaw", "n": bar, "amp": 0.6, "s": 0.35})
	box(bar, Vector3(0, 0.9, 0), Vector3(3.5, 1.5, 1.7), Color("3f6ea8"))
	for n in range(4):
		var spark := glow(g, Vector3(8.0 + float(n) * 1.6, 1.2, -7.6), Vector3(0.28, 0.28, 0.28), Color("fff0a0"))
		blink(spark, 9.0, float(n) * 1.9)
	cyl(g, Vector3(-18, 2.0, -6), 1.8, 4.0, Color("b9b5a6"), 1.0, 12)
	cyl(g, Vector3(-18, 4.1, -6), 1.8, 0.3, Color("6f7a80"), 1.0, 12)
	depot_details()

# ------------------------------------------------- 2D sprites and details

func tex_from(rows: Array, palette: Dictionary) -> ImageTexture:
	var h := rows.size()
	var w := (rows[0] as String).length()
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var row: String = rows[y]
		for x in range(mini(w, row.length())):
			var key := row.substr(x, 1)
			if palette.has(key):
				image.set_pixel(x, y, palette[key])
	return ImageTexture.create_from_image(image)

func person_frames(shirt: Color, trousers := Color("2f3a4a")) -> Array:
	var palette := {"h": Color("f0cfae"), "s": shirt, "l": trousers, "d": Color("3a2e28")}
	var a := [".ddd.", ".hhh.", ".sss.", "sssss", ".sss.", ".sss.", ".l.l.", ".l.l.", ".l.l."]
	var b := [".ddd.", ".hhh.", ".sss.", "sssss", ".sss.", ".sss.", ".lll.", "..l..", "..l.."]
	return [tex_from(a, palette), tex_from(b, palette)]

func windsock_frames() -> Array:
	var frames: Array = []
	for f in range(3):
		var image := Image.create(14, 14, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y in range(14):
			image.set_pixel(1, y, Color("7c858a"))
		for col in range(2, 12):
			var droop := int(float(col - 2) * (0.15 + 0.12 * float(f)))
			var height := maxi(2, 5 - int(float(col - 2) / 3.0))
			for row in range(height):
				var color := Color("f0803a") if (col / 2) % 2 == 0 else Color("f6f6ee")
				image.set_pixel(col, mini(13, row + 1 + droop), color)
		frames.append(ImageTexture.create_from_image(image))
	return frames

func flag_frames(color: Color) -> Array:
	var frames: Array = []
	for f in range(4):
		var image := Image.create(14, 10, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y in range(10):
			image.set_pixel(0, y, Color("8a949a"))
		for col in range(1, 13):
			var wave := int(round(sin(float(col) * 0.7 + float(f) * 1.6) * 1.2))
			for row in range(5):
				var yy := clampi(row + 1 + wave, 0, 9)
				image.set_pixel(col, yy, color if row != 2 else color.lightened(0.5))
		frames.append(ImageTexture.create_from_image(image))
	return frames

func board_frames() -> Array:
	var frames: Array = []
	var generator := RandomNumberGenerator.new()
	generator.seed = 77
	for f in range(4):
		var image := Image.create(18, 8, false, Image.FORMAT_RGBA8)
		image.fill(Color("1b232a"))
		for row in range(1, 8, 2):
			var length := generator.randi_range(6, 15)
			for col in range(1, 1 + length):
				image.set_pixel(col, row, Color("ffb938") if col > 8 or row % 4 == 1 else Color("9fe3a0"))
		frames.append(ImageTexture.create_from_image(image))
	return frames

func make_sprite(parent: Node3D, frames: Array, pos: Vector3, pixel := 0.16, fps := 0.0) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = frames[0]
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = pixel
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.position = pos
	parent.add_child(sprite)
	if fps > 0.0 and frames.size() > 1:
		anims.append({"k": "frames", "n": sprite, "f": frames, "fps": fps, "p": randf() * 3.0})
	return sprite

func flag_pole(parent: Node3D, frames: Array, pos: Vector3, pixel: float, fps: float) -> void:
	# The sprite's own mast column sits on the node origin, with a real pole underneath.
	var sprite := make_sprite(parent, frames, pos, pixel, fps)
	sprite.offset = Vector2(6.5, 0.0)
	# Mast from the ground up to the top of the flag, so it never hangs in the air.
	var top_y := pos.y + 5.0 * pixel
	box(parent, Vector3(pos.x, top_y * 0.5, pos.z), Vector3(0.16, top_y, 0.16), Color("8a949a"))

func walker(parent: Node3D, a: Vector3, b: Vector3, shirt: Color, speed := 0.8, dwell := 3.0, phase := 0.0) -> void:
	var sprite := make_sprite(parent, person_frames(shirt), a + Vector3(0, 0.75, 0), 0.16)
	anims.append({"k": "swalk", "n": sprite, "a": a + Vector3(0, 0.75, 0), "b": b + Vector3(0, 0.75, 0), "f": person_frames(shirt), "s": speed, "d": dwell, "p": phase})

func night_blink(node: Node3D, speed: float, phase := 0.0) -> void:
	dynamic(node)
	anims.append({"k": "blink", "n": node, "s": speed, "p": phase, "night": true})

func label3d(parent: Node3D, text_value: String, pos: Vector3, scale_value := 0.02) -> Label3D:
	var item := Label3D.new()
	item.text = text_value
	item.font_size = 64
	item.pixel_size = scale_value
	item.modulate = Color("f6f0dc")
	item.outline_size = 8
	item.outline_modulate = Color("2d3a33")
	item.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	item.position = pos
	parent.add_child(item)
	return item

func tree(parent: Node3D, pos: Vector3, tall := 3.0) -> void:
	cyl(parent, pos + Vector3(0, tall * 0.25, 0), 0.22, tall * 0.5, Color("6b4a2b"), 1.0, 6)
	var crown := Art.sphere(parent, pos + Vector3(0, tall * 0.7, 0), tall * 0.38, Color("4f8f3f"))
	crown.scale = Vector3(1.0, 1.15, 1.0)

func small_building(parent: Node3D, cx: float, cz: float, w: float, d: float, h: float, wall: Color, roof: Color, seed_value := 5, door_front := true) -> void:
	box(parent, Vector3(cx, h * 0.5 + 0.3, cz), Vector3(w, h, d), wall)
	gable_roof(parent, cx, cz, w, d, h + 0.3, minf(w, d) * 0.28, roof)
	Art.night_windows(parent, [{"center": Vector3(cx, h * 0.5 + 0.3, cz), "size": Vector3(w, h, d), "floors": 1}], maxi(2, int(w / 2.4)), seed_value, 0.8)
	if door_front:
		box(parent, Vector3(cx, 1.0, cz + d * 0.5 + 0.04), Vector3(1.1, 1.8, 0.1), Color("5b4633"))

func fence_line(parent: Node3D, a: Vector3, b: Vector3, color := Color("8a949a")) -> void:
	var length := a.distance_to(b)
	var count := int(length / 2.0)
	var middle := (a + b) * 0.5
	var along := (b - a)
	var vertical := Vector3(0, 0.0, 0)
	var rail := box(parent, middle + Vector3(0, 0.9, 0), Vector3(maxf(absf(along.x), 0.08), 0.08, maxf(absf(along.z), 0.08)), color)
	for n in range(count + 1):
		var point := a.lerp(b, float(n) / float(maxi(count, 1)))
		box(parent, point + Vector3(0, 0.6, 0) + vertical, Vector3(0.12, 1.2, 0.12), color.darkened(0.15))

func towed_vehicle(parent: Node3D, body: Color, carts: int, cart_color: Color) -> Node3D:
	var tractor := vehicle(parent, body, 2.0, 1.0, 0.8)
	for n in range(carts):
		box(tractor, Vector3(0, 0.55, -2.0 - float(n) * 1.7), Vector3(1.1, 0.5, 1.4), cart_color)
		box(tractor, Vector3(0, 0.95, -2.0 - float(n) * 1.7), Vector3(0.9, 0.5, 1.1), Color("8a6f4a"))
	return tractor

func airport_details() -> void:
	# Terminal: sign, rooftop plant, flag, trees, taxis, passengers, board.
	var g := module_groups[0]
	label3d(g, "АЭРОПОРТ", Vector3(-12, 8.2, 10.5), 0.026)
	for x in [-19.0, -13.0, -7.0]:
		box(g, Vector3(x, 6.1, 10.5), Vector3(2.4, 0.9, 1.8), Color("9aa3a8"))
		var fan := box(g, Vector3(x, 6.6, 10.5), Vector3(2.0, 0.08, 0.3), Color("3f484d"))
		spin(fan, Vector3(0, 1, 0), 6.0)
	flag_pole(g, flag_frames(Color("d9534f")), Vector3(-1.2, 7.6, 16.2), 0.18, 4.0)
	make_sprite(g, board_frames(), Vector3(-12, 3.2, 16.6), 0.22, 1.2)
	for p in [Vector3(-29, 0.3, 8), Vector3(-29, 0.3, 3), Vector3(-1.5, 0.3, 19), Vector3(-30, 0.3, 12.5)]:
		tree(g, p, 3.2)
	var taxi := vehicle(g, Color("f2c53a"), 2.6, 1.2, 0.85)
	shuttle(taxi, Vector3(-3, 0, 19.8), Vector3(-17, 0, 19.8), 3.5, 5.0, 1.0)
	var taxi_two := vehicle(g, Color("f2c53a"), 2.6, 1.2, 0.85)
	shuttle(taxi_two, Vector3(-17, 0, 20.4), Vector3(-3, 0, 20.4), 3.0, 7.0, 6.0)
	walker(g, Vector3(-22, 0.3, 16.8), Vector3(-14, 0.3, 16.2), Color("d8604a"), 0.9, 2.0, 0.0)
	walker(g, Vector3(-20, 0.3, 17.4), Vector3(-10, 0.3, 16.0), Color("3f6fa8"), 0.8, 3.0, 4.0)
	walker(g, Vector3(-9, 0.3, 16.4), Vector3(-19, 0.3, 17.4), Color("e0b23a"), 0.85, 2.5, 8.0)
	walker(g, Vector3(-6, 0.3, 16.0), Vector3(-6, 0.3, 19.0), Color("8e5ac9"), 0.7, 4.0, 2.0)
	for n in range(3):
		box(g, Vector3(-14.0 + float(n) * 1.4, 0.8, 17.9), Vector3(1.0, 0.7, 0.6), Color("56646a"))

	# Runway: new taxiway to a stand, windsock, ILS, patrol car, night lights.
	g = module_groups[1]
	box(g, Vector3(5, 0.3, -6.5), Vector3(4.0, 0.1, 15.0), Color("4a5358"))
	box(g, Vector3(5, 0.3, 2.0), Vector3(13.0, 0.1, 8.0), Color("565f64"))
	for n in range(7):
		box(g, Vector3(5, 0.38, -12.0 + float(n) * 2.2), Vector3(0.18, 0.04, 1.2), Color("e6c94a"))
	box(g, Vector3(5, 0.38, -10.4), Vector3(4.0, 0.04, 0.2), Color("e6c94a"))
	box(g, Vector3(5, 0.38, -10.0), Vector3(4.0, 0.04, 0.2), Color("e6c94a"))
	box(g, Vector3(-3.4, 0.38, 2.0), Vector3(0.14, 0.04, 6.0), Color("efefe4"))
	box(g, Vector3(13.4, 0.38, 2.0), Vector3(0.14, 0.04, 6.0), Color("efefe4"))
	box(g, Vector3(3.0, 0.3, -9.2), Vector3(46, 0.08, 1.4), Color("5a6468"))
	make_sprite(g, windsock_frames(), Vector3(-26.5, 2.0, -9.2), 0.22, 3.0)
	for n in range(5):
		box(g, Vector3(25.0 + float(n % 2) * 1.2, 1.2 + float(n) * 0.5, -19.5 + float(n) * 0.5), Vector3(0.1, 0.6, 1.8 - float(n) * 0.2), Color("b9c0c4"))
	box(g, Vector3(26.0, 1.2, -19.5), Vector3(0.2, 2.4, 0.2), Color("8a949a"))
	var patrol := vehicle(g, Color("f2c53a"), 2.6, 1.2, 0.85)
	var bar := glow(patrol, Vector3(0, 1.75, 0), Vector3(0.9, 0.18, 0.3), Color("ff9a3a"))
	blink(bar, 4.0)
	shuttle(patrol, Vector3(-26, 0, -9.2), Vector3(26, 0, -9.2), 5.5, 9.0, 3.0)
	for n in range(27):
		var lamp_x := -26.0 + float(n) * 2.0
		glow(g, Vector3(lamp_x, 0.55, -17.4), Vector3(0.3, 0.3, 0.3), Color("fff2c0"))
		glow(g, Vector3(lamp_x, 0.55, -10.6), Vector3(0.3, 0.3, 0.3), Color("fff2c0"))
	for z in [-16.4, -15.2, -14.0, -12.8, -11.6]:
		glow(g, Vector3(-27.4, 0.5, z), Vector3(0.4, 0.3, 0.4), Color("49e46b"))
		glow(g, Vector3(27.4, 0.5, z), Vector3(0.4, 0.3, 0.4), Color("ff4a3f"))
	for n in range(8):
		glow(g, Vector3(2.8, 0.5, -11.0 + float(n) * 1.9), Vector3(0.25, 0.25, 0.25), Color("7dd3ff"))
		glow(g, Vector3(7.2, 0.5, -11.0 + float(n) * 1.9), Vector3(0.25, 0.25, 0.25), Color("7dd3ff"))
	for n in range(10):
		# Sequenced flashers run along the paved centreline, never over grass.
		var approach := glow(g, Vector3(-27.0 + float(n) * 2.6, 0.46, -14.0), Vector3(0.9, 0.12, 0.5), Color("fffbe0"))
		night_blink(approach, 2.0, -float(n) * 0.3)
	for n in range(4):
		glow(g, Vector3(-20.0 + float(n) * 1.0, 0.6, -19.0), Vector3(0.5, 0.4, 0.5), Color("ff4a3f") if n < 2 else Color("fffbe0"))
	# Ground crew at the stand and service vehicles.
	walker(g, Vector3(1.5, 0.3, -2.0), Vector3(9.0, 0.3, 4.6), Color("f08a2a"), 0.8, 4.0, 0.0)
	walker(g, Vector3(9.5, 0.3, 0.0), Vector3(1.0, 0.3, 5.0), Color("f2d23a"), 0.7, 5.0, 6.0)
	var baggage := towed_vehicle(g, Color("d9534f"), 3, Color("5d6469"))
	loop(baggage, [Vector3(-1, 0, 7.2), Vector3(12.2, 0, 7.2), Vector3(12.2, 0, -4.0), Vector3(12.2, 0, 7.2)], 2.6, 0.0)
	var catering := vehicle(g, Color("f2f2ee"), 3.6, 1.5, 1.2)
	box(catering, Vector3(0, 2.2, -0.2), Vector3(1.4, 1.6, 2.4), Color("e0e4e6"))
	shuttle(catering, Vector3(11.5, 0, 6.0), Vector3(11.5, 0, -2.0), 2.0, 12.0, 3.0)
	var follow_me := vehicle(g, Color("f2c53a"), 2.4, 1.1, 0.8)
	shuttle(follow_me, Vector3(2.8, 0, -9.6), Vector3(2.8, 0, 0.0), 2.4, 40.0, 20.0)

	# Cargo: office cabin, pallets, trucks, dock lights.
	g = module_groups[2]
	small_building(g, 4.5, 19.0, 5.0, 3.4, 2.4, Color("d9d4c3"), Color("7a5f3a"), 14)
	for n in range(6):
		box(g, Vector3(3.0 + float(n % 3) * 1.5, 0.5, 14.0 + float(n / 3) * 1.4), Vector3(1.2, 0.5, 1.0), Color("a9824a"))
		box(g, Vector3(3.0 + float(n % 3) * 1.5, 1.0, 14.0 + float(n / 3) * 1.4), Vector3(1.0, 0.6, 0.8), palette_color(n))
	var trailer := vehicle(g, Color("3d78c9"), 5.6, 1.7, 1.5)
	box(trailer, Vector3(0, 1.4, -2.0), Vector3(1.6, 1.7, 3.2), Color("e9e9e4"))
	shuttle(trailer, Vector3(8.5, 0, 21.0), Vector3(8.5, 0, 14.5), 2.2, 8.0, 5.0)
	walker(g, Vector3(18, 0.3, 14.5), Vector3(25, 0.3, 14.8), Color("f08a2a"), 0.7, 3.0, 1.0)
	for x in [15.0, 20.0, 25.0]:
		glow(g, Vector3(x, 4.6, 13.2), Vector3(0.8, 0.2, 0.2), Color("fff2bd"))

	# Services: fire station, fuel depot, crew and parked equipment.
	g = module_groups[3]
	small_building(g, -24.0, -7.0, 7.4, 4.6, 3.8, Color("d9574a"), Color("5a4a44"), 21, false)
	for x in [-26.0, -22.0]:
		box(g, Vector3(x, 1.8, -4.65), Vector3(2.6, 3.2, 0.12), Color("e6e2d4"))
	var siren := glow(g, Vector3(-24, 5.7, -7), Vector3(1.0, 0.4, 0.4), Color("5aa9ff"), "night_lamps")
	blink(siren, 2.0)
	for x in [-26.0, -22.0]:
		var fire_truck := vehicle(g, Color("d63a30"), 3.7, 1.7, 1.3)
		fire_truck.position = Vector3(x, 0, -2.6)
		var lights := glow(fire_truck, Vector3(0, 2.0, 0.6), Vector3(1.0, 0.2, 0.3), Color("ff4a3f"))
		blink(lights, 3.0, x)
	var duty_truck := vehicle(g, Color("d63a30"), 3.7, 1.7, 1.3)
	shuttle(duty_truck, Vector3(-24, 0, -2.0), Vector3(-24, 0, 6.5), 3.0, 40.0, 12.0)
	for n in range(3):
		var tank := cyl(g, Vector3(23.0 + float(n % 2) * 3.0, 1.6, 17.5 + float(n / 2) * 3.0), 1.3, 2.8, Color("d9d9d3"), 1.0, 14)
		cyl(g, Vector3(23.0 + float(n % 2) * 3.0, 3.1, 17.5 + float(n / 2) * 3.0), 1.3, 0.3, Color("c9503f"), 1.0, 14)
	box(g, Vector3(22, 0.6, 15.4), Vector3(6, 0.5, 0.2), Color("e0a93a"))
	var tanker := vehicle(g, Color("e0a93a"), 4.6, 1.6, 1.3)
	shuttle(tanker, Vector3(20.5, 0, 20.6), Vector3(10, 0, 20.6), 2.4, 14.0, 8.0)
	small_building(g, -6.0, -3.0, 4.0, 3.0, 2.2, Color("c8c3b3"), Color("6a5b4e"), 31, false)
	walker(g, Vector3(-12, 0.3, 4.5), Vector3(-3, 0.3, 4.5), Color("f08a2a"), 0.7, 3.0, 2.0)
	for n in range(4):
		box(g, Vector3(-9.0 + float(n) * 1.3, 0.6, -2.0), Vector3(1.0, 0.6, 0.8), Color("5d6469"))

func palette_color(n: int) -> Color:
	return [Color("c9503f"), Color("3d78c9"), Color("e0a93a"), Color("4a9a68"), Color("8e5a3c"), Color("d9d9d3")][n % 6]

func depot_details() -> void:
	# Station forecourt and waiting passengers.
	var g := module_groups[0]
	label3d(g, "ВОКЗАЛ", Vector3(-10, 8.6, 11), 0.026)
	make_sprite(g, board_frames(), Vector3(-4.0, 3.2, 3.6), 0.2, 1.0)
	flag_pole(g, flag_frames(Color("3f6ea8")), Vector3(-16.5, 7.0, 3.5), 0.18, 4.0)
	for p in [Vector3(-19, 0.3, 17), Vector3(-1, 0.3, 17), Vector3(-19, 0.3, 11), Vector3(-1.5, 0.3, 20)]:
		tree(g, p, 3.0)
	for x in [-14.0, -6.0]:
		box(g, Vector3(x, 0.6, 16.0), Vector3(2.4, 0.2, 0.7), Color("8b6842"))
		box(g, Vector3(x, 0.9, 16.4), Vector3(2.4, 0.5, 0.15), Color("8b6842"))
	box(g, Vector3(-10, 0.4, 18.5), Vector3(14, 0.2, 1.6), Color("6aa84f"))
	for x in [-16.0, -4.0]:
		Art.lamp(g, Vector3(x, 0.3, 15.5), 4.6, 0.0, "night_glow")
	small_building(g, 0.0, 16.5, 5.0, 3.6, 2.6, Color("e0c28a"), Color("8a4a3a"), 41)
	var kiosk_sign := box(g, Vector3(0, 2.7, 18.4), Vector3(3.0, 0.5, 0.1), Color("d9534f"))
	var bus := vehicle(g, Color("3f8a5f"), 5.2, 1.8, 1.6)
	shuttle(bus, Vector3(-24, 0, 19.5), Vector3(-6, 0, 19.5), 3.0, 10.0, 2.0)
	var taxi := vehicle(g, Color("f2c53a"), 2.6, 1.2, 0.85)
	shuttle(taxi, Vector3(-3, 0, 21.0), Vector3(-17, 0, 21.0), 3.4, 9.0, 7.0)
	walker(g, Vector3(-16, 0.9, 3.4), Vector3(-6, 0.9, 3.0), Color("d8604a"), 0.5, 4.0, 0.0)
	walker(g, Vector3(2, 0.9, 3.0), Vector3(-12, 0.9, 3.8), Color("3f6fa8"), 0.45, 5.0, 3.0)
	walker(g, Vector3(-8, 0.3, 15.4), Vector3(-8, 0.9, 6.0), Color("e0b23a"), 0.8, 6.0, 1.0)
	walker(g, Vector3(-12, 0.3, 17.5), Vector3(-5, 0.3, 17.5), Color("8e5ac9"), 0.7, 3.0, 5.0)
	# Right of the station: cafe, car park, water tower.
	small_building(g, 15.0, 16.0, 6.0, 4.0, 2.8, Color("e9d6b0"), Color("a9523a"), 45)
	label3d(g, "КАФЕ", Vector3(15, 5.2, 18.4), 0.02)
	for n in range(6):
		var car := vehicle(g, palette_color(n + 2), 2.4, 1.1, 0.8)
		car.position = Vector3(5.0 + float(n % 3) * 3.0, 0, 10.5 + float(n / 3) * 3.4)
		car.rotation.y = PI * 0.5
	box(g, Vector3(7, 0.28, 11.8), Vector3(10.0, 0.06, 7.6), Color("5a6468"))
	for x in [22.5, 25.5]:
		box(g, Vector3(x, 4.0, 12), Vector3(0.3, 8.0, 0.3), Color("6b7378"))
	cyl(g, Vector3(24.0, 9.0, 12), 2.2, 3.0, Color("b9bfc2"), 1.0, 14)
	cyl(g, Vector3(24.0, 11.0, 12), 2.3, 0.8, Color("8a949a"), 0.3, 14)
	# Staff cottage with garden.
	small_building(g, -24.0, 12.0, 5.0, 4.2, 2.6, Color("e8dcc0"), Color("8a4a3a"), 47)
	tree(g, Vector3(-27.5, 0.3, 16.0), 3.0)
	walker(g, Vector3(-24, 0.3, 16.2), Vector3(-21, 0.3, 18.0), Color("5aa97a"), 0.5, 5.0, 2.0)

	# Freight: warehouse, pallets, trucks, workers.
	g = module_groups[1]
	small_building(g, 22.5, -15.0, 8.0, 9.0, 4.4, Color("b9b9ac"), Color("55636b"), 51, false)
	for z in [-18.0, -15.0, -12.0]:
		box(g, Vector3(18.4, 1.6, z), Vector3(0.12, 2.6, 2.2), Color("4a4f52"))
	for n in range(8):
		box(g, Vector3(14.0 + float(n % 4) * 1.5, 0.6, -10.0 - float(n / 4) * 1.3), Vector3(1.2, 0.6, 1.0), Color("a9824a"))
	var yard_truck := vehicle(g, Color("e0a93a"), 4.6, 1.7, 1.4)
	box(yard_truck, Vector3(0, 1.5, -1.6), Vector3(1.6, 1.3, 2.6), Color("c9503f"))
	shuttle(yard_truck, Vector3(-26, 0, -10.3), Vector3(-3, 0, -10.3), 3.0, 6.0, 0.0)
	var stacker := vehicle(g, Color("d9a43a"), 3.4, 1.8, 1.8)
	shuttle(stacker, Vector3(2.0, 0, -9.8), Vector3(14.0, 0, -9.8), 2.0, 5.0, 4.0)
	walker(g, Vector3(-16, 0.3, -12.2), Vector3(-6, 0.3, -12.2), Color("f2d23a"), 0.6, 3.0, 0.0)
	walker(g, Vector3(-4, 0.3, -11.6), Vector3(-19, 0.3, -11.6), Color("f08a2a"), 0.55, 4.0, 6.0)
	fence_line(g, Vector3(-26, 0, -21), Vector3(26, 0, -21), Color("7c858a"))

	# Signals: relay cabinets, gantry, track workers.
	g = module_groups[2]
	for x in [-14.0, 0.0, 14.0]:
		box(g, Vector3(x, 1.0, -11.0), Vector3(1.4, 1.4, 0.9), Color("a9a493"))
		glow(g, Vector3(x, 1.2, -10.5), Vector3(0.25, 0.25, 0.1), Color("49e46b"))
	box(g, Vector3(-1, 7.4, -2.0), Vector3(0.4, 7.4, 0.4), Color("6b7378"))
	box(g, Vector3(-1, 7.4, -7.5), Vector3(0.4, 7.4, 0.4), Color("6b7378"))
	box(g, Vector3(-1, 11.2, -4.75), Vector3(0.5, 0.5, 6.2), Color("6b7378"))
	for z in [-2.0, -7.5]:
		var red := glow(g, Vector3(-1, 10.4, z), Vector3(0.45, 0.45, 0.14), Color("ff4a3f"))
		blink(red, 0.6, z)
		glow(g, Vector3(-1, 9.8, z), Vector3(0.45, 0.45, 0.14), Color("49e46b"))
	walker(g, Vector3(-26, 0.3, -4.75), Vector3(-10, 0.3, -4.75), Color("f2d23a"), 0.5, 6.0, 0.0)
	var service_car := vehicle(g, Color("f2c53a"), 2.6, 1.2, 0.85)
	shuttle(service_car, Vector3(-26, 0, -10.3), Vector3(-3, 0, -10.3), 3.5, 12.0, 14.0)

	# Repair depot: workshop, fuel tanks, parked locomotive, workers.
	g = module_groups[3]
	small_building(g, -25.5, -16.0, 4.6, 6.0, 3.2, Color("b9b2a0"), Color("6f5b4a"), 55, false)
	for n in range(2):
		cyl(g, Vector3(-6.0 + float(n) * 3.2, 1.7, -19.0), 1.4, 3.0, Color("d9d9d3"), 1.0, 14)
		cyl(g, Vector3(-6.0 + float(n) * 3.2, 3.3, -19.0), 1.4, 0.3, Color("c9503f"), 1.0, 14)
	walker(g, Vector3(6, 0.3, -6.0), Vector3(18, 0.3, -6.2), Color("f08a2a"), 0.6, 3.0, 2.0)
	walker(g, Vector3(10, 0.3, -6.4), Vector3(4, 0.3, -6.4), Color("f2d23a"), 0.5, 5.0, 5.0)
	var forklift := vehicle(g, Color("d9d34a"), 2.0, 1.0, 0.8)
	shuttle(forklift, Vector3(3.0, 0, -6.0), Vector3(20.0, 0, -6.0), 1.8, 4.0, 1.0)

# -------------------------------------------------------- energy complex

func hen_texture() -> ImageTexture:
	var rows := ["..rr....", ".wwwww.y", "wwwwwwwy", "wwwwwww.", ".wwwww..", "..y.y..."]
	return tex_from(rows, {"w": Color("f6efe0"), "r": Color("d63a30"), "y": Color("e0a93a")})

func small_animal(parent: Node3D, texture: ImageTexture, home: Vector3, area: float, pixel: float, seed_value: int) -> void:
	var sprite := make_sprite(parent, [texture], home + Vector3(0, 0.55, 0), pixel)
	anims.append({"k": "wander", "n": sprite, "home": home, "area": area, "target": home, "wait": float(seed_value % 4) * 0.4, "phase": float(seed_value), "y": 0.55})

func energy_details() -> void:
	var g := module_groups[0]
	make_sprite(g, board_frames(), Vector3(-24.5, 2.6, 14.0), 0.22, 1.1)
	label3d(g, "СОЛНЕЧНОЕ ПОЛЕ", Vector3(-12, 5.0, 14.0), 0.018)
	var cleaner := box(g, Vector3(-12, 1.55, -0.2), Vector3(0.6, 0.3, 2.4), Color("e0a93a"))
	shuttle(cleaner, Vector3(-18, 1.55, -0.2), Vector3(-6, 1.55, -0.2), 0.8, 2.0)
	walker(g, Vector3(-22, 0.3, 4), Vector3(-22, 0.3, 11), Color("f08a2a"), 0.6, 4.0, 0.0)
	walker(g, Vector3(-2, 0.3, 12), Vector3(-20, 0.3, 12.8), Color("f2d23a"), 0.6, 5.0, 3.0)
	var jeep := vehicle(g, Color("e9e9e4"), 2.8, 1.3, 1.0)
	shuttle(jeep, Vector3(-24, 0, 14.5), Vector3(-2, 0, 14.5), 3.0, 12.0, 5.0)
	for p in [Vector3(-26, 0.3, 2), Vector3(-26, 0.3, 8), Vector3(0, 0.3, 17)]:
		tree(g, p, 3.0)
	fence_line(g, Vector3(-27, 0, -1.5), Vector3(-27, 0, 12), Color("7c858a"))

	g = module_groups[1]
	small_building(g, 0.0, -20.0, 5.0, 3.0, 2.2, Color("e4e1d6"), Color("55636b"), 61, false)
	var mast := box(g, Vector3(-17, 4.0, -19.5), Vector3(0.18, 8.0, 0.18), Color("c9ccd0"))
	var cups := box(g, Vector3(-17, 8.2, -19.5), Vector3(1.6, 0.12, 0.12), Color("d9534f"))
	spin(cups, Vector3(0, 1, 0), 5.0)
	walker(g, Vector3(-14, 0.3, -8.0), Vector3(14, 0.3, -7.2), Color("f2d23a"), 0.7, 4.0, 1.0)
	var service := vehicle(g, Color("f2c53a"), 2.8, 1.3, 1.0)
	shuttle(service, Vector3(-24, 0, -6), Vector3(18, 0, -6), 3.5, 15.0, 9.0)
	flag_pole(g, flag_frames(Color("49a85f")), Vector3(-22.4, 4.2, -17.0), 0.18, 4.0)
	box(g, Vector3(-23.0, 2.4, -17.0), Vector3(0.18, 4.8, 0.18), Color("c9ccd0"))

	g = module_groups[2]
	for n in range(3):
		var ev := vehicle(g, palette_color(n + 3), 2.4, 1.1, 0.8)
		ev.position = Vector3(5.0 + float(n) * 3.0, 0, 17.4)
	var charging := vehicle(g, Color("e9e9e4"), 2.4, 1.1, 0.8)
	loop(charging, [Vector3(22, 0, 20), Vector3(22, 0, 4), Vector3(26, 0, 4), Vector3(26, 0, 20)], 3.0, 0.0)
	walker(g, Vector3(4, 0.3, 15.8), Vector3(16, 0.3, 15.8), Color("5aa9ff"), 0.6, 5.0, 2.0)
	for x in [4.0, 7.0, 10.0]:
		box(g, Vector3(x, 1.2, 16.3), Vector3(0.5, 1.8, 0.4), Color("3f6ea8"))
		glow(g, Vector3(x, 1.9, 16.1), Vector3(0.3, 0.3, 0.1), Color("49e46b"))
	tree(g, Vector3(21, 0.3, 14), 3.0)

	g = module_groups[3]
	for n in range(3):
		var tower := box(g, Vector3(-9.0 + float(n) * 5.5, 0.9, -13.0), Vector3(0.9, 1.6, 0.9), Color("8a949a"))
		glow(g, Vector3(-9.0 + float(n) * 5.5, 1.9, -12.5), Vector3(0.25, 0.25, 0.1), Color("49e46b"))
	var truck := vehicle(g, Color("e0a93a"), 4.0, 1.6, 1.4)
	shuttle(truck, Vector3(22, 0, -4), Vector3(22, 0, -18), 2.2, 20.0, 6.0)
	walker(g, Vector3(0, 0.3, -9.4), Vector3(18, 0.3, -9.4), Color("f08a2a"), 0.6, 6.0, 2.0)
	make_sprite(g, board_frames(), Vector3(-6.4, 3.2, -6.0), 0.2, 1.4)

func farm_details() -> void:
	var g := module_groups[0]
	small_building(g, 22.0, 17.0, 6.0, 4.4, 3.0, Color("e9d6b0"), Color("a9523a"), 71)
	for p in [Vector3(25.5, 0.3, 11), Vector3(25.5, 0.3, 14), Vector3(19, 0.3, 20), Vector3(26, 0.3, 20)]:
		tree(g, p, 3.0)
	for n in range(5):
		cyl(g, Vector3(14.0 + float(n) * 2.2, 0.9, 20.0), 0.8, 1.2, Color("d9b84a"), 1.0, 10).rotation_degrees.x = 90
	var scarecrow := box(g, Vector3(-15, 1.6, 5), Vector3(0.14, 2.6, 0.14), Color("6b4a2b"))
	box(g, Vector3(-15, 2.4, 5), Vector3(1.8, 0.14, 0.14), Color("6b4a2b"))
	box(g, Vector3(-15, 2.9, 5), Vector3(0.5, 0.5, 0.5), Color("e0c28a"))
	var hat := box(g, Vector3(-15, 3.3, 5), Vector3(0.9, 0.12, 0.9), Color("8b6842"))
	walker(g, Vector3(-26, 0.3, -3), Vector3(-4, 0.3, 6), Color("d8604a"), 0.5, 5.0, 0.0)
	walker(g, Vector3(-8, 0.3, -1), Vector3(-24, 0.3, -1), Color("5aa97a"), 0.5, 6.0, 4.0)
	var dog := make_sprite(g, [tex_from(["..d....", ".dddd.d", "ddddddd", ".d.d.d."], {"d": Color("8b5a3a")})], Vector3(-6, 0.7, 4), 0.14)
	anims.append({"k": "wander", "n": dog, "home": Vector3(-6, 0, 4), "area": 6.0, "target": Vector3(-6, 0, 4), "wait": 1.0, "phase": 2.0, "y": 0.6})
	flag_pole(g, flag_frames(Color("e0a93a")), Vector3(-27.0, 5.6, 14.0), 0.2, 4.0)
	box(g, Vector3(-28.0, 3.2, 14.0), Vector3(0.18, 6.4, 0.18), Color("c9ccd0"))
	label3d(g, "ФЕРМА", Vector3(22, 5.8, 18.5), 0.02)

	g = module_groups[1]
	for n in range(2):
		small_animal(g, hen_texture(), Vector3(8.0 + float(n) * 2.0, 0, 22.0), 2.0, 0.18, 5 + n)
	walker(g, Vector3(10, 0.3, 18.8), Vector3(26, 0.3, 17.0), Color("f2f2ee"), 0.6, 4.0, 1.0)
	for x in [6.0, 9.0, 12.0, 15.0]:
		box(g, Vector3(x, 0.8, 21.2), Vector3(2.4, 1.0, 1.0), Color("8b6842"))
		box(g, Vector3(x, 1.5, 21.2), Vector3(2.4, 0.4, 1.2), Color("d9534f") if int(x) % 6 == 0 else Color("4a9a68"))
	make_sprite(g, board_frames(), Vector3(18, 3.0, 15.8), 0.18, 1.2)

	g = module_groups[2]
	for n in range(6):
		small_animal(g, hen_texture(), Vector3(-26.0 + float(n % 3) * 1.4, 0, -16.0 + float(n / 3) * 1.4), 1.6, 0.18, n + 11)
	box(g, Vector3(-26, 0.5, -18.5), Vector3(5.0, 1.0, 0.2), Color("8b6842"))
	box(g, Vector3(-5, 0.7, -4.5), Vector3(8.0, 0.9, 1.2), Color("8b6842"))
	walker(g, Vector3(-16, 0.3, -4.0), Vector3(-10, 0.3, -14.0), Color("5aa97a"), 0.45, 5.0, 2.0)
	var hay := vehicle(g, Color("3d8a5f"), 3.6, 1.6, 1.3)
	box(hay, Vector3(0, 1.5, -1.8), Vector3(1.4, 1.1, 2.2), Color("d9b84a"))
	shuttle(hay, Vector3(-12, 0, 2.0), Vector3(-26, 0, 2.0), 2.0, 8.0, 3.0)

	g = module_groups[3]
	for n in range(4):
		cyl(g, Vector3(20.0 + float(n % 2) * 2.2, 0.9, -17.0 + float(n / 2) * 2.2), 0.8, 1.2, Color("d9b84a"), 1.0, 10).rotation_degrees.x = 90
	var pump := box(g, Vector3(24, 3.0, -4), Vector3(0.2, 6.0, 0.2), Color("8a949a"))
	var fan := Node3D.new()
	fan.position = Vector3(24, 6.2, -3.8)
	g.add_child(fan)
	for k in range(6):
		var vane := box(fan, Vector3.ZERO, Vector3(0.12, 2.0, 0.05), Color("c9ccd0"))
		vane.rotation.z = float(k) * PI / 3.0
	spin(fan, Vector3(0, 0, 1), 2.4)
	walker(g, Vector3(10, 0.3, -4.5), Vector3(24, 0.3, -4.5), Color("f08a2a"), 0.55, 4.0, 1.0)
	var loader := vehicle(g, Color("e0a93a"), 3.0, 1.4, 1.1)
	shuttle(loader, Vector3(8, 0, -8), Vector3(22, 0, -8), 2.2, 6.0, 2.0)

func build_energy() -> void:
	wind_rotors.clear()
	# Module 0: solar rows that slowly follow the sun.
	var g := module_groups[0]
	box(g, Vector3(-12, 0.3, 4), Vector3(18, 0.1, 15), Color("8f9b86"))
	for row in range(4):
		var rack := Node3D.new()
		rack.position = Vector3(-12, 1.2, -1.0 + float(row) * 3.4)
		g.add_child(rack)
		for col in range(5):
			var x := -7.5 + float(col) * 3.7
			box(rack, Vector3(x, 0, 0), Vector3(3.4, 0.12, 2.4), Color("294f78"))
			box(rack, Vector3(x, 0.08, 0), Vector3(3.2, 0.04, 2.2), Color("4a8bb8"))
			box(rack, Vector3(x, -0.6, 0), Vector3(0.14, 1.2, 0.14), Color("7c858a"))
		rack.rotation.x = -0.35
		dynamic(rack)
		anims.append({"k": "sway", "n": rack, "base": -0.35, "amp": 0.18, "s": 0.2, "p": float(row) * 0.6})
	box(g, Vector3(-20, 1.4, 11), Vector3(4, 2.4, 3), Color("c9c6b8"))
	glow(g, Vector3(-20, 2.0, 12.55), Vector3(1.2, 0.5, 0.06), Color("7dd3ff"))

	# Module 1: wind turbines with blinking aviation lights.
	g = module_groups[1]
	for n in range(4):
		var base := Vector3(-14.0 + float(n) * 9.5, 0, -14.0 + float(n % 2) * 5.0)
		cyl(g, base + Vector3(0, 6.5, 0), 0.8, 13.0, Color("e4e6e0"), 0.55, 10)
		box(g, base + Vector3(0, 13.2, 0), Vector3(1.5, 1.4, 3.2), Color("d4d8d2"))
		var rotor := Node3D.new()
		rotor.position = base + Vector3(0, 13.2, 1.8)
		g.add_child(rotor)
		for blade in range(3):
			var arm := Node3D.new()
			arm.rotation.z = TAU * float(blade) / 3.0
			rotor.add_child(arm)
			box(arm, Vector3(0, 3.4, 0), Vector3(0.5, 6.8, 0.16), Color("f2f4ee"))
		cyl(rotor, Vector3.ZERO, 0.55, 0.8, Color("c9ccc6"), 1.0, 8).rotation_degrees.x = 90
		wind_rotors.append(rotor)
		var warn := glow(g, base + Vector3(0, 14.2, 0), Vector3(0.4, 0.4, 0.4), Color("ff4a3f"))
		blink(warn, 1.8, float(n) * 0.7)

	# Module 2: battery containers with cooling fans and status lights.
	g = module_groups[2]
	box(g, Vector3(10, 0.3, 8), Vector3(18, 0.1, 10), Color("8f9b86"))
	for n in range(5):
		var x := 3.5 + float(n) * 3.4
		box(g, Vector3(x, 1.6, 8), Vector3(3.0, 2.6, 7.0), Color("dfe6e0"))
		for stripe in range(3):
			box(g, Vector3(x, 1.6, 4.45 + float(stripe) * 0.0), Vector3(2.6, 0.15, 0.06), Color("5f8f6d"))
		var fan := cyl(g, Vector3(x, 3.0, 6.5), 0.8, 0.12, Color("3f484d"), 1.0, 10)
		dynamic(fan)
		spin(fan, Vector3(0, 1, 0), 6.0)
		var led := glow(g, Vector3(x, 2.2, 4.43), Vector3(0.3, 0.3, 0.06), Color("49e46b"))
		blink(led, 1.4, float(n) * 0.9)
	var charger := box(g, Vector3(10, 1.2, 14), Vector3(8, 2.0, 2.4), Color("3f6ea8"))

	# Module 3: substation with transformers, pylons and flickering arcs.
	g = module_groups[3]
	box(g, Vector3(8, 0.3, -12), Vector3(20, 0.1, 12), Color("98a38e"))
	for n in range(3):
		box(g, Vector3(2.0 + float(n) * 5.5, 1.5, -12), Vector3(3.2, 2.6, 3.2), Color("7c8a92"))
		for fin in range(4):
			box(g, Vector3(2.0 + float(n) * 5.5 - 1.2 + float(fin) * 0.8, 1.5, -10.2), Vector3(0.2, 2.2, 0.5), Color("5a666c"))
		for post in [-0.9, 0.0, 0.9]:
			cyl(g, Vector3(2.0 + float(n) * 5.5 + post, 3.4, -12), 0.18, 1.4, Color("e8e2d0"), 1.0, 6)
	for x in [-1.0, 17.0]:
		box(g, Vector3(x, 5.5, -17), Vector3(0.5, 11.0, 0.5), Color("8a949a"))
		box(g, Vector3(x, 10.4, -17), Vector3(7.0, 0.35, 0.35), Color("8a949a"))
		box(g, Vector3(x, 8.4, -17), Vector3(5.0, 0.3, 0.3), Color("8a949a"))
	box(g, Vector3(8, 10.4, -17), Vector3(18, 0.1, 0.1), Color("3f4448"))
	for n in range(3):
		var arc := glow(g, Vector3(3.5 + float(n) * 5.5, 4.4, -12), Vector3(0.3, 1.0, 0.3), Color("a8e6ff"))
		blink(arc, 11.0, float(n) * 2.1)
	box(g, Vector3(-4, 2.0, -8), Vector3(5, 3.4, 4), Color("c9c6b8"))
	box(g, Vector3(-4, 3.9, -8), Vector3(5.6, 0.5, 4.6), Color("55636b"))
	Art.night_windows(g, [{"center": Vector3(-4, 2.0, -8), "size": Vector3(5, 3.4, 4), "floors": 1}], 3, 87, 0.8)
	energy_details()

# ------------------------------------------------------------ harbour
# Local frame (yaw PI): +z faces the city (gate), -z is the sea, -x the river.

func container_stack(parent: Node3D, origin: Vector3, columns: int, rows: int, levels: int, seed_value: int) -> void:
	var palette := [Color("c9503f"), Color("3f78b5"), Color("e0a93a"), Color("4f9a62"), Color("d9d4c4"), Color("8a5a3c")]
	for c in range(columns):
		for r in range(rows):
			for l in range(levels):
				var color: Color = palette[(c * 3 + r * 5 + l * 2 + seed_value) % palette.size()]
				box(parent, origin + Vector3(float(c) * 2.7, 0.7 + float(l) * 1.3, float(r) * 1.3), Vector3(2.5, 1.2, 1.15), color)

func boat(parent: Node3D, hull: Color, length: float, width: float) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	box(node, Vector3(0, 0.45, 0), Vector3(width, 0.8, length), hull)
	box(node, Vector3(0, 0.95, length * 0.5 + 0.3), Vector3(width * 0.6, 0.6, 1.0), hull)
	box(node, Vector3(0, 1.5, -length * 0.15), Vector3(width * 0.7, 0.9, length * 0.25), Color("f1efe6"))
	box(node, Vector3(0, 2.1, -length * 0.15), Vector3(width * 0.5, 0.35, length * 0.2), Color("3f6e9a"))
	return node

var channel_group: Node3D

# Line the harbour channel up with the real river (yaw PI mirrors local x).
func set_channel_world_x(world_x: float) -> void:
	if channel_group != null:
		channel_group.position.x = clampf(position.x - world_x, 34.0, 60.0)
		update_port_leg()

func build_port() -> void:
	# Water: sea beyond the south edge and a river mouth that widens into it.
	var water := Color("3f8fc2")
	var sea_edge := -size.y * 0.5 - 1.0
	box(self, Vector3(0, 0.0, sea_edge - 150.0), Vector3(900, 0.1, 300), water)
	channel_group = Node3D.new()
	channel_group.name = "RiverChannel"
	add_child(channel_group)
	var channel := [[9.6, 60.0], [10.0, 28.0], [14.0, 10.0], [22.0, -6.0]]
	for i in range(channel.size()):
		var width: float = channel[i][0]
		var z0: float = channel[i][1]
		box(channel_group, Vector3(0.0, 0.02, z0 - 8.0), Vector3(width, 0.1, 17.0 if i > 0 else 34.0), water)
	box(channel_group, Vector3(0.0, 0.02, -22.0), Vector3(26.0, 0.1, 12.0), water)
	channel_group.position.x = 37.0
	# Concrete quay along the sea edge and a short river wall.
	box(self, Vector3(0, 0.3, -size.y * 0.5 + 0.8), Vector3(size.x, 0.3, 2.4), Color("b9bcb4"))
	for n in range(12):
		cyl(self, Vector3(-size.x * 0.5 + 3.0 + float(n) * 4.8, 0.75, -size.y * 0.5 - 0.1), 0.25, 0.7, Color("3f4549"), 1.0, 6)

	# Module 0: wooden pier into the sea, fishing boats, fish stalls.
	var g := module_groups[0]
	box(g, Vector3(-12, 0.45, -31), Vector3(3.2, 0.25, 22), Color("8a6a46"))
	box(g, Vector3(-6, 0.45, -35), Vector3(9, 0.25, 2.4), Color("8a6a46"))
	for n in range(6):
		box(g, Vector3(-13.4, 0.2, -22.0 - float(n) * 3.6), Vector3(0.3, 1.0, 0.3), Color("5b4633"))
		box(g, Vector3(-10.6, 0.2, -22.0 - float(n) * 3.6), Vector3(0.3, 1.0, 0.3), Color("5b4633"))
	var fisher := boat(g, Color("c9503f"), 5.0, 1.8)
	fisher.position = Vector3(-16.0, 0.05, -32.0)
	dynamic(fisher)
	shuttle(fisher, Vector3(-18, 0.05, -34), Vector3(-18, 0.05, -90), 1.6, 20.0, 0.0)
	var fisher2 := boat(g, Color("3f78b5"), 4.2, 1.6)
	dynamic(fisher2)
	shuttle(fisher2, Vector3(2, 0.05, -34), Vector3(14, 0.05, -80), 1.3, 24.0, 12.0)
	for n in range(3):
		box(g, Vector3(-4.0 + float(n) * 2.6, 1.0, -17.0), Vector3(2.0, 1.2, 1.6), Color("e8e4d0"))
		box(g, Vector3(-4.0 + float(n) * 2.6, 2.0, -17.0), Vector3(2.4, 0.15, 2.0), Color("d9534f") if n % 2 == 0 else Color("3f78b5"))

	# Module 1: container terminal, portal crane on rails and a cargo ship.
	g = module_groups[1]
	container_stack(g, Vector3(2.0, 0.3, -8.0), 5, 3, 3, 0)
	container_stack(g, Vector3(2.0, 0.3, 0.0), 4, 2, 2, 2)
	for x in [10.0, 22.0]:
		box(g, Vector3(x, 4.2, -16.5), Vector3(0.7, 8.4, 0.7), Color("e0a93a"))
		box(g, Vector3(x, 4.2, -20.5), Vector3(0.7, 8.4, 0.7), Color("e0a93a"))
	var crane := Node3D.new()
	crane.position = Vector3(0, 0, 0)
	g.add_child(crane)
	for z in [-16.5, -20.5]:
		box(crane, Vector3(0, 4.2, z), Vector3(0.8, 8.4, 0.8), Color("d9a43a"))
		box(crane, Vector3(6, 4.2, z), Vector3(0.8, 8.4, 0.8), Color("d9a43a"))
	box(crane, Vector3(3, 8.6, -18.5), Vector3(7.0, 0.7, 5.5), Color("d9a43a"))
	box(crane, Vector3(3, 8.8, -29.0), Vector3(1.0, 0.5, 16.0), Color("d9a43a"))
	box(crane, Vector3(3, 6.8, -27.0), Vector3(0.12, 3.6, 0.12), Color("3f4549"))
	box(crane, Vector3(3, 5.0, -27.0), Vector3(2.4, 0.6, 1.2), Color("c9503f"))
	dynamic(crane)
	shuttle(crane, Vector3(-18, 0, 0), Vector3(8, 0, 0), 1.2, 6.0, 0.0)
	var ship := Node3D.new()
	g.add_child(ship)
	box(ship, Vector3(0, 0.7, 0), Vector3(7.5, 1.6, 30.0), Color("2f4a63"))
	box(ship, Vector3(0, 1.6, 0), Vector3(7.7, 0.25, 30.2), Color("c9503f"))
	box(ship, Vector3(0, 3.2, 11.0), Vector3(5.2, 3.0, 5.0), Color("f1efe6"))
	box(ship, Vector3(0, 5.0, 11.0), Vector3(4.2, 0.6, 3.6), Color("3f6e9a"))
	container_stack(ship, Vector3(-2.7, 1.7, -11.0), 2, 7, 2, 4)
	dynamic(ship)
	shuttle(ship, Vector3(8, 0.05, -120), Vector3(8, 0.05, -36), 3.0, 40.0, 0.0)

	# Module 2: fish market and refrigerated warehouse.
	g = module_groups[2]
	box(g, Vector3(18, 2.6, -8), Vector3(12, 5.0, 9), Color("dfe7ea"))
	box(g, Vector3(18, 5.3, -8), Vector3(12.6, 0.6, 9.6), Color("5d7f95"))
	box(g, Vector3(18, 1.6, -3.4), Vector3(4.0, 3.0, 0.14), Color("5b6a73"))
	box(g, Vector3(24.6, 1.0, -8), Vector3(0.8, 2.0, 8), Color("8fb4c9"))
	var truck := vehicle(g, Color("e9eef0"), 4.0, 1.7, 1.5)
	shuttle(truck, Vector3(10, 0, 4), Vector3(26, 0, 4), 2.6, 10.0, 3.0)
	for n in range(4):
		box(g, Vector3(5.0 + float(n) * 1.8, 0.9, -12.0), Vector3(1.4, 0.9, 1.0), Color("a9c7d6"))

	# Module 3: ferry terminal with a ferry that crosses the bay.
	g = module_groups[3]
	box(g, Vector3(-18, 2.0, 4), Vector3(11, 3.6, 8), Color("e8e4d0"))
	box(g, Vector3(-18, 4.1, 4), Vector3(12, 0.6, 9), Color("2f6ea8"))
	box(g, Vector3(-18, 1.2, 8.1), Vector3(5.0, 2.2, 0.14), Color("3f4549"))
	for n in range(4):
		walker(g, Vector3(-22.0 + float(n) * 2.0, 0.3, 10.0), Vector3(-22.0 + float(n) * 2.0, 0.3, -14.0), Color("f08a2a") if n % 2 == 0 else Color("e8e4d0"), 0.6, 4.0, float(n) * 2.5)
	var ferry := boat(g, Color("f1efe6"), 16.0, 4.6)
	box(ferry, Vector3(0, 2.2, 0), Vector3(3.8, 1.2, 9.0), Color("e8f1f6"))
	dynamic(ferry)
	shuttle(ferry, Vector3(-30, 0.05, -45), Vector3(-30, 0.05, -140), 2.4, 24.0, 6.0)
	port_details()

func port_details() -> void:
	var g := module_groups[0]
	for n in range(3):
		tree(g, Vector3(-22.0 + float(n) * 2.0, 0.3, 14.0), 3.0)
	flag_pole(g, flag_frames(Color("d9534f")), Vector3(26.0, 3.2, 12.0), 0.22, 3.2)

# ------------------------------------------------------------ farm campus

func farm_animal_texture(kind: String) -> ImageTexture:
	var image := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var body := Color("f4f1ea")
	var spot := Color("3a3330")
	var head := Color("f0d9d0")
	if kind == "sheep":
		body = Color("fbfaf5")
		spot = Color("e6e1d4")
		head = Color("3a3330")
	for x in range(2, 12):
		for y in range(3, 9):
			image.set_pixel(x, y, body)
	for x in range(11, 15):
		for y in range(2, 7):
			image.set_pixel(x, y, head)
	image.set_pixel(13, 3, Color("101010"))
	for x in [3, 5, 9, 11]:
		image.set_pixel(x, 9, Color("4a3f38"))
		image.set_pixel(x, 10, Color("4a3f38"))
	for point in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(8, 6), Vector2i(9, 6), Vector2i(9, 5), Vector2i(6, 7)]:
		image.set_pixelv(point, spot)
	return ImageTexture.create_from_image(image)

func farm_sprite(parent: Node3D, kind: String, home: Vector3, area: float, seed_value: int) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = farm_animal_texture(kind)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 0.2
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.position = home + Vector3(0, 1.2, 0)
	parent.add_child(sprite)
	anims.append({"k": "wander", "n": sprite, "home": home, "area": area, "target": home, "wait": float(seed_value % 5) * 0.5, "phase": float(seed_value)})

func build_farm() -> void:
	# Module 0: big crop fields, a centre-pivot irrigation arm and a tractor.
	var g := module_groups[0]
	var crops := [Color("c6aa48"), Color("8fbf4a"), Color("d9b84a"), Color("6aa84f")]
	for n in range(4):
		var cx := -22.0 + float(n % 2) * 14.5
		var cz := 2.0 + float(n / 2) * 0.0
		if n >= 2:
			continue
		box(g, Vector3(cx, 0.35, cz + 6.5), Vector3(13, 0.12, 12), Color("7a5a35"))
		for furrow in range(8):
			box(g, Vector3(cx - 5.2 + float(furrow) * 1.5, 0.5, cz + 6.5), Vector3(0.8, 0.16, 11), crops[(n + furrow) % crops.size()])
	cyl(g, Vector3(-7.5, 0.4, 14.0), 6.5, 0.12, Color("7fae56"), 1.0, 24)
	cyl(g, Vector3(-7.5, 1.2, 14.0), 0.25, 1.6, Color("8a949a"), 1.0, 6)
	var pivot := Node3D.new()
	pivot.position = Vector3(-7.5, 1.9, 14.0)
	g.add_child(pivot)
	var arm := box(pivot, Vector3(3.1, 0, 0), Vector3(6.2, 0.2, 0.2), Color("b9c0c4"))
	for k in range(3):
		box(pivot, Vector3(1.2 + float(k) * 2.0, -0.95, 0), Vector3(0.12, 1.9, 0.12), Color("8a949a"))
		box(pivot, Vector3(1.2 + float(k) * 2.0, -1.8, 0), Vector3(0.5, 0.12, 0.5), Color("5d6469"))
	spin(pivot, Vector3(0, 1, 0), 0.35)
	var tractor := vehicle(g, Color("3f8a4a"), 3.0, 1.6, 1.3)
	box(tractor, Vector3(0, 1.2, -0.9), Vector3(1.3, 1.0, 1.0), Color("2f6e3a"))
	loop(tractor, [Vector3(-26, 0, 4), Vector3(-17, 0, 4), Vector3(-17, 0, 12), Vector3(-26, 0, 12)], 2.4)
	var harvester := vehicle(g, Color("e0a93a"), 4.4, 2.2, 1.6)
	loop(harvester, [Vector3(-12, 0, 11), Vector3(-3, 0, 11), Vector3(-3, 0, 3), Vector3(-12, 0, 3)], 2.0, 6.0)

	# Module 1: mill with turning sails, bakery with chimney smoke.
	g = module_groups[1]
	var mill_tower := cyl(g, Vector3(6, 5.0, 14), 2.4, 10.0, Color("d8cfb2"), 0.7, 12)
	cyl(g, Vector3(6, 10.4, 14), 1.9, 1.4, Color("8a5a3c"), 0.5, 12)
	box(g, Vector3(6, 1.5, 16.1), Vector3(1.4, 2.4, 0.12), Color("5b4633"))
	var sails := Node3D.new()
	sails.position = Vector3(6, 8.8, 16.4)
	g.add_child(sails)
	for rot in [0.0, PI * 0.5]:
		var blade := box(sails, Vector3.ZERO, Vector3(0.5, 10.0, 0.14), Color("eee5cb"))
		blade.rotation.z = rot
		var slats := box(sails, Vector3.ZERO, Vector3(2.4, 8.8, 0.08), Color("f6efd9"))
		slats.rotation.z = rot
		slats.position.z = 0.1
	spin(sails, Vector3(0, 0, 1), 0.9)
	box(g, Vector3(18, 2.4, 12), Vector3(9, 4.4, 7), Color("d9a867"))
	box(g, Vector3(18, 4.9, 12), Vector3(10, 0.6, 8), Color("b0533a"))
	box(g, Vector3(14.5, 6.6, 10), Vector3(1.4, 3.4, 1.4), Color("7a4a3a"))
	box(g, Vector3(18, 1.9, 15.55), Vector3(2.6, 2.4, 0.12), Color("5b4633"))
	var awning := box(g, Vector3(18, 3.3, 16.2), Vector3(7.0, 0.14, 1.6), Color("d9534f"))
	awning.rotation.x = 0.3
	glow(g, Vector3(14.8, 2.6, 15.56), Vector3(1.2, 1.2, 0.06), Color("ffcf7a"))
	Art.night_windows(g, [{"center": Vector3(18, 2.4, 12), "size": Vector3(9, 4.4, 7), "floors": 1}], 3, 91, 0.7)
	var van := vehicle(g, Color("f2e9d8"), 2.8, 1.4, 1.1)
	loop(van, [Vector3(12, 0, 19), Vector3(25, 0, 19), Vector3(25, 0, 8), Vector3(12, 0, 8)], 3.0, 4.0)

	# Module 2: livestock barn and a pen with wandering animals.
	g = module_groups[2]
	box(g, Vector3(-20, 3.0, -10), Vector3(12, 5.4, 9), Color("a94f3f"))
	gable_roof(g, -20, -10, 12, 9, 5.7, 2.7, Color("5a4a44"))
	box(g, Vector3(-20, 2.2, -5.43), Vector3(3.6, 3.8, 0.12), Color("7a3a2f"))
	box(g, Vector3(-20, 2.2, -5.35), Vector3(0.12, 3.8, 0.06), Color("f3ead2"))
	box(g, Vector3(-9, 0.4, -8), Vector3(14, 0.12, 12), Color("7fae56"))
	for k in range(-3, 4):
		box(g, Vector3(-9.0 + float(k) * 2.0, 0.9, -14.0), Vector3(0.14, 1.0, 0.14), Color("6e4d2e"))
		box(g, Vector3(-9.0 + float(k) * 2.0, 0.9, -2.0), Vector3(0.14, 1.0, 0.14), Color("6e4d2e"))
	box(g, Vector3(-9, 1.2, -14.0), Vector3(14, 0.1, 0.08), Color("8b6842"))
	box(g, Vector3(-9, 1.2, -2.0), Vector3(14, 0.1, 0.08), Color("8b6842"))
	box(g, Vector3(-2.0, 1.2, -8), Vector3(0.08, 0.1, 12), Color("8b6842"))
	box(g, Vector3(-9, 0.5, -3.4), Vector3(4, 0.5, 1.2), Color("8b6842"))
	for n in range(5):
		farm_sprite(g, "cow" if n < 3 else "sheep", Vector3(-12.0 + float(n) * 2.4, 0, -10.0 + float(n % 2) * 3.0), 3.2, n * 3 + 1)

	# Module 3: grain elevator with silos, a conveyor and loading trucks.
	g = module_groups[3]
	for n in range(3):
		cyl(g, Vector3(6.0 + float(n) * 4.2, 5.2, -12), 1.9, 10.4, Color("c9ccd0"), 1.0, 14)
		cyl(g, Vector3(6.0 + float(n) * 4.2, 10.6, -12), 1.9, 0.7, Color("a9aeb2"), 0.5, 14)
	box(g, Vector3(12.5, 5.0, -8.8), Vector3(14.0, 0.4, 0.5), Color("8a949a"))
	var conveyor := box(g, Vector3(18, 1.5, -6.5), Vector3(0.6, 0.5, 8), Color("55636b"))
	box(g, Vector3(14, 2.2, -6), Vector3(6, 3.4, 3), Color("c9a468"))
	var truck := vehicle(g, Color("d9cf5a"), 5.0, 1.8, 1.5)
	shuttle(truck, Vector3(20, 0, 2), Vector3(20, 0, -6), 2.4, 4.0)
	var truck_two := vehicle(g, Color("c9503f"), 5.0, 1.8, 1.5)
	shuttle(truck_two, Vector3(24, 0, -6), Vector3(24, 0, 6), 2.0, 5.0, 5.0)
	farm_details()

# ---------------------------------------------------------------- state

# ------------------------------------------------------------ events
var event_kind: String = ""
var event_root: Node3D
var event_nodes: Dictionary = {}
var lightning_light: OmniLight3D
var lightning_clock: float = 0.0

func particle_box(amount: int, lifetime: float, gravity: Vector3, quad_size: Vector2, color: Color, velocity := 0.0) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(size.x * 0.6, 1.0, size.y * 0.6)
	particles.position = Vector3(0, 16.0, 0)
	particles.gravity = gravity
	particles.initial_velocity_min = velocity * 0.5
	particles.initial_velocity_max = velocity
	particles.direction = Vector3(1, 0, 0.3)
	particles.spread = 25.0
	var quad := QuadMesh.new()
	quad.size = quad_size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	particles.mesh = quad
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles

func mist_puffs() -> Node3D:
	var root := Node3D.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	var generator := RandomNumberGenerator.new()
	generator.seed = 91
	for n in range(16):
		var puff := Sprite3D.new()
		puff.texture = texture
		puff.pixel_size = 0.2
		puff.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		puff.modulate = Color(0.93, 0.95, 0.96, 0.8)
		puff.position = Vector3(generator.randf_range(-size.x * 0.55, size.x * 0.55), generator.randf_range(2.0, 9.0), generator.randf_range(-size.y * 0.55, size.y * 0.55))
		puff.scale = Vector3.ONE * generator.randf_range(0.8, 1.5)
		root.add_child(puff)
		anims.append({"k": "walk", "n": puff, "o": puff.position, "a": generator.randf_range(2.0, 5.0), "s": generator.randf_range(0.15, 0.35), "p": float(n)})
	return root

func set_event(kind: String) -> void:
	if kind == event_kind:
		return
	event_kind = kind
	if event_root == null:
		event_root = Node3D.new()
		event_root.name = "EventEffects"
		add_child(event_root)
	for key: String in event_nodes:
		(event_nodes[key] as Node3D).visible = key == kind
	if kind == "" or event_nodes.has(kind):
		return
	var node: Node3D
	match kind:
		"fog":
			node = mist_puffs()
		"snow":
			node = Node3D.new()
			node.add_child(particle_box(180, 4.5, Vector3(0, -2.6, 0), Vector2(0.28, 0.28), Color(1, 1, 1, 0.9), 1.5))
			box(node, Vector3(0, 0.34, 0), Vector3(size.x + 3.0, 0.1, size.y + 3.0), Color("eef3f5"))
		"storm":
			node = Node3D.new()
			node.add_child(particle_box(260, 0.8, Vector3(-6, -38.0, 0), Vector2(0.07, 1.0), Color(0.7, 0.8, 0.95, 0.6), 2.0))
			lightning_light = OmniLight3D.new()
			lightning_light.position = Vector3(0, 14, 0)
			lightning_light.omni_range = 70.0
			lightning_light.light_energy = 0.0
			lightning_light.light_color = Color("dfe8ff")
			node.add_child(lightning_light)
			node.add_child(mist_puffs())
			for child in node.get_children():
				if child is Node3D and child.get_child_count() > 0 and child.get_child(0) is Sprite3D:
					for puff in child.get_children():
						(puff as Sprite3D).modulate = Color(0.45, 0.48, 0.55, 0.7)
		"drought":
			node = Node3D.new()
			box(node, Vector3(0, 0.36, 0), Vector3(size.x * 0.9, 0.08, size.y * 0.9), Color("cfb872"))
	if node != null:
		event_root.add_child(node)
		event_nodes[kind] = node

func event_tick(delta: float) -> void:
	if event_kind == "storm" and lightning_light != null:
		lightning_clock -= delta
		if lightning_clock <= 0.0:
			lightning_clock = randf_range(2.5, 6.0)
			lightning_light.light_energy = 6.0
		else:
			lightning_light.light_energy = maxf(0.0, lightning_light.light_energy - delta * 25.0)

# Trim the access road against the city: it stops at the first building and
# becomes a bridge where it crosses the river.
func fit_road_to_city(territory: TerritoryGrid) -> void:
	if territory == null or road_segments.is_empty():
		return
	var blocked := false
	var any_hidden := false
	for entry in road_segments:
		var node: Node3D = entry.node
		var bridge: Node3D = entry.bridge
		var over_river := false
		var over_building := false
		for lateral in [0.0, -2.4, 2.4]:
			var world_point := to_global(Vector3(lateral, 0.0, float(entry.z)))
			var col := roundi((world_point.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE)
			var row := roundi((world_point.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE)
			if not territory.in_bounds(col, row):
				continue
			if territory.is_river_cell(col, row):
				over_river = true
			elif not territory.building_at(col, row).is_empty():
				over_building = true
		if over_building:
			blocked = true
		node.visible = not blocked
		bridge.visible = over_river and not blocked
		any_hidden = any_hidden or blocked
	for vehicle_node in road_vehicles:
		vehicle_node.visible = not any_hidden and road_linked

func apply_state(stage: int, locations: ExternalLocations, territory: TerritoryGrid = null) -> void:
	if territory != null:
		fit_road_to_city(territory)
	var road := locations.road_built(location_id)
	road_group.visible = road
	road_marker.visible = (not road) and stage >= locations.road_stage(location_id)
	link_marker.visible = road and not locations.is_linked(location_id)
	road_linked = road and locations.is_linked(location_id)
	gate_arch.visible = road_linked
	for vehicle_node in road_vehicles:
		vehicle_node.visible = vehicle_node.visible and road_linked
	for index in range(4):
		var built := locations.module_built(location_id, index)
		var group := module_groups[index]
		group.visible = built
		if built and not built_cache[index] and clock > 0.5:
			group.scale = Vector3(1, 0.02, 1)
			growing.append({"n": group, "t": 0.0})
		built_cache[index] = built
		plot_markers[index].visible = locations.module_state(location_id, index, stage) == "available"
	road_cache = road

# --------------------------------------------------------------- motion

func smooth_step(value: float) -> float:
	return value * value * (3.0 - 2.0 * value)

func animate(delta: float) -> void:
	clock += delta
	event_tick(delta)
	# Keep turbine motion explicit: newly revealed modules can be added after
	# the static batch pass, so their rotors must not depend on a baked mesh.
	for rotor in wind_rotors:
		if is_instance_valid(rotor) and rotor.is_visible_in_tree():
			rotor.rotation.z = fposmod(rotor.rotation.z + delta * 1.8, TAU)
	for entry in growing.duplicate():
		if entry.n == null or not is_instance_valid(entry.n):
			growing.erase(entry)
			continue
		entry.t += delta
		var progress: float = clampf(entry.t / 1.3, 0.0, 1.0)
		var overshoot := 1.0 + sin(progress * PI) * 0.12 * (1.0 - progress)
		(entry.n as Node3D).scale = Vector3(1, maxf(0.02, smooth_step(progress) * overshoot), 1)
		if progress >= 1.0:
			(entry.n as Node3D).scale = Vector3.ONE
			growing.erase(entry)
	for a in anims:
		var raw_node: Variant = a.n
		if raw_node == null or not is_instance_valid(raw_node):
			continue
		var node: Node3D = raw_node
		var host := node.get_parent() as Node3D
		if host != null and not host.is_visible_in_tree():
			continue
		match a.k:
			"spin":
				node.rotation += a.axis * a.s * delta
			"yaw":
				node.rotation.y = sin(clock * a.s) * a.amp
			"blink":
				var lit := sin(clock * a.s * TAU * 0.5 + a.p) > 0.0
				if a.get("night", false):
					lit = lit and Art.night_on
				node.visible = lit
			"pulse":
				var pulse := 1.0 + sin(clock * 3.0 + a.p) * 0.05
				node.scale = Vector3(pulse, 1.0 + sin(clock * 3.0 + a.p) * 0.12, pulse)
			"sway":
				node.rotation.x = a.base + sin(clock * a.s + a.p) * a.amp
			"walk":
				var offset: float = sin(clock * a.s + a.p) * a.a
				var origin: Vector3 = a.o
				if a.get("axis", "z") == "x":
					node.position = origin + Vector3(offset, 0, 0)
				else:
					node.position = origin + Vector3(offset, 0, 0)
			"puff":
				var life: float = fposmod(clock * 0.3 + a.p, 1.0)
				var origin: Vector3 = a.o
				node.position = origin + Vector3(life * 1.2, life * a.r, 0)
				node.scale = Vector3.ONE * (0.6 + life * 1.4) * (1.0 - smoothstep(0.7, 1.0, life))
			"shuttle":
				var from_point: Vector3 = a.a
				var to_point: Vector3 = a.b
				var distance := from_point.distance_to(to_point)
				var travel: float = distance / a.s
				var cycle: float = 2.0 * (travel + a.d)
				var t: float = fposmod(clock + a.p * 1.0, cycle)
				var direction := (to_point - from_point).normalized()
				var position := from_point
				var heading := direction
				if t < travel:
					position = from_point.lerp(to_point, smooth_step(t / travel))
				elif t < travel + a.d:
					position = to_point
				elif t < 2.0 * travel + a.d:
					position = to_point.lerp(from_point, smooth_step((t - travel - a.d) / travel))
					heading = -direction
				else:
					position = from_point
					heading = -direction
				node.position = Vector3(position.x, node.position.y, position.z)
				node.rotation.y = atan2(heading.x, heading.z)
			"loop":
				var points: Array = a.pts
				var total := 0.0
				for index in range(points.size()):
					total += (points[index] as Vector3).distance_to(points[(index + 1) % points.size()])
				var travelled: float = fposmod(clock * a.s + a.p * a.s, total)
				for index in range(points.size()):
					var p0: Vector3 = points[index]
					var p1: Vector3 = points[(index + 1) % points.size()]
					var leg := p0.distance_to(p1)
					if travelled <= leg:
						var position := p0.lerp(p1, travelled / maxf(leg, 0.001))
						node.position = Vector3(position.x, node.position.y, position.z)
						var heading := (p1 - p0).normalized()
						node.rotation.y = atan2(heading.x, heading.z)
						break
					travelled -= leg
			"train":
				var move_time: float = a.mt
				var cycle: float = move_time * 2.0 + a.dw + a.gap
				var t: float = fposmod(clock + a.p, cycle)
				var x: float = a.x0
				var visible_now := true
				if t < move_time:
					x = lerpf(a.x0, a.stop, 1.0 - pow(1.0 - t / move_time, 2.0))
				elif t < move_time + a.dw:
					x = a.stop
				elif t < move_time * 2.0 + a.dw:
					x = lerpf(a.stop, a.x1, pow((t - move_time - a.dw) / move_time, 2.0))
				else:
					visible_now = false
				node.visible = visible_now
				node.position = Vector3(x, node.position.y, a.z)
			"pass":
				var span: float = absf(a.x1 - a.x0)
				var run: float = span / a.s
				var pt: float = fposmod(clock + a.p, run + a.gap)
				node.visible = pt < run
				node.position = Vector3(a.x0 + signf(a.x1 - a.x0) * minf(pt, run) * a.s, node.position.y, a.z)
			"frames":
				var frames: Array = a.f
				(node as Sprite3D).texture = frames[int(clock * a.fps + a.p) % frames.size()]
			"swalk":
				var from_point: Vector3 = a.a
				var to_point: Vector3 = a.b
				var leg: float = maxf(0.1, from_point.distance_to(to_point) / a.s)
				var walk_t: float = fposmod(clock + a.p, (leg + a.d) * 2.0)
				var u := 0.0
				var moving := true
				var forward := true
				if walk_t < leg:
					u = walk_t / leg
				elif walk_t < leg + a.d:
					u = 1.0
					moving = false
				elif walk_t < leg * 2.0 + a.d:
					u = 1.0 - (walk_t - leg - a.d) / leg
					forward = false
				else:
					moving = false
				node.position = from_point.lerp(to_point, u)
				var person := node as Sprite3D
				var pf: Array = a.f
				person.texture = pf[int(clock * 5.0) % 2] if moving else pf[0]
				var dx := to_point.x - from_point.x
				person.flip_h = (dx < 0.0) if forward else (dx > 0.0)
			"flight":
				flight_pose(node, a, clock)
				if event_kind == "fog":
					node.visible = false
			"wander":
				wander_step(a, delta)

# One aircraft cycle (120 s of 240): land, roll out, taxi to the stand, wait,
# taxi back to the runway start, take off. Two aircraft alternate.
const RUNWAY_Z := -14.0
const STAND_X := 5.0
const STAND_Z := 1.0

func flight_pose(node: Node3D, a: Dictionary, time: float) -> void:
	var t: float = fposmod(time + a.p, 240.0)
	var x := STAND_X
	var y := 1.0
	var z := RUNWAY_Z
	var yaw := 0.0
	var pitch := 0.0
	var show := true
	if t < 9.0:
		var u := t / 9.0
		x = lerpf(-130.0, -24.0, u)
		y = lerpf(20.0, 1.0, smooth_step(u))
		pitch = 0.08 * (1.0 - u)
	elif t < 17.0:
		var u := (t - 9.0) / 8.0
		x = lerpf(-24.0, STAND_X, 1.0 - pow(1.0 - u, 2.0))
	elif t < 20.0:
		yaw = lerpf(0.0, -PI * 0.5, smooth_step((t - 17.0) / 3.0))
	elif t < 28.0:
		yaw = -PI * 0.5
		z = lerpf(RUNWAY_Z, STAND_Z, smooth_step((t - 20.0) / 8.0))
	elif t < 58.0:
		yaw = -PI * 0.5
		z = STAND_Z
	elif t < 61.0:
		z = STAND_Z
		yaw = lerpf(-PI * 0.5, PI * 0.5, smooth_step((t - 58.0) / 3.0))
	elif t < 69.0:
		yaw = PI * 0.5
		z = lerpf(STAND_Z, RUNWAY_Z, smooth_step((t - 61.0) / 8.0))
	elif t < 72.0:
		yaw = lerpf(PI * 0.5, PI, smooth_step((t - 69.0) / 3.0))
	elif t < 85.0:
		yaw = PI
		x = lerpf(STAND_X, -26.0, smooth_step((t - 72.0) / 13.0))
	elif t < 88.0:
		x = -26.0
		yaw = lerpf(PI, TAU, smooth_step((t - 85.0) / 3.0))
	elif t < 91.0:
		x = -26.0
	elif t < 103.0:
		var u := (t - 91.0) / 12.0
		x = lerpf(-26.0, 24.0, u * u)
	elif t < 113.0:
		var u := (t - 103.0) / 10.0
		x = lerpf(24.0, 120.0, u)
		y = lerpf(1.0, 32.0, u * u)
		pitch = 0.2 * smooth_step(minf(1.0, u * 2.0))
	else:
		show = false
	node.visible = show
	node.position = Vector3(x, y, z)
	node.rotation = Vector3(0.0, yaw, pitch)

func wander_step(a: Dictionary, delta: float) -> void:
	var node: Sprite3D = a.n
	a.phase += delta
	if a.wait > 0.0:
		a.wait -= delta
		node.position.y = a.get("y", 1.2) + absf(sin(a.phase * 2.4)) * 0.06
		if a.wait <= 0.0:
			var spread: float = a.area
			a.target = a.home + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		return
	var flat := Vector3(a.target.x - node.position.x, 0, a.target.z - node.position.z)
	if flat.length() < 0.15:
		a.wait = randf_range(1.5, 4.5)
		return
	node.position += flat.normalized() * 0.7 * delta
	node.position.y = a.get("y", 1.2) + absf(sin(a.phase * 7.0)) * 0.12
	if absf(flat.x) > 0.02:
		node.flip_h = flat.x < 0.0
