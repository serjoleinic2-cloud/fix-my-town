extends "res://scripts/ambulance_drive.gd"

# 3D mini game: pick up a hot pizza at the pizzeria in the middle of town and
# deliver it to the marked house before the order goes cold. Then back for the
# next one. Same API as the ambulance game.

var has_pizza := false
var pizza_box: Node3D

func _init() -> void:
	goal = 8
	max_missed = 3
	duration = 150.0
	infection_life = 45.0
	max_active = 1
	marker_glyph = "🍕"
	marker_color = Color("ffb02e")
	marker_emission = Color("ff8a00")
	score_glyph = "🍕"

static func title_of(_kind: String, lang: String) -> String:
	return "Курьер пиццерии" if lang == "ru" else "Pizza courier"

func hint_text() -> String:
	return "Заберите пиццу в центре города 🍕 и довезите до дома с меткой: просто въезжайте в круг. На заказ — 45 сек. Доставьте %d." % goal if language == "ru" else "Pick up the pizza in the town centre 🍕 and bring it to the marked house: just drive into the circle. 45 s per order. Deliver %d." % goal

func setup(kind_id: String, lang: String) -> void:
	super.setup(kind_id, lang)
	add_pickup()

func add_pickup() -> void:
	var pickup := {"id": -1, "centre": Vector3.ZERO, "stop": Vector3(0, 0, 0), "height": 0.0, "infected": false, "age": 0.0, "node": null, "ring": null}
	ignite(pickup)
	if is_instance_valid(pickup.node):
		(pickup.node as Node3D).scale = Vector3.ONE * 1.6

func spawn_infection() -> void:
	if not has_pizza:
		return
	super.spawn_infection()

func make_marker() -> Node3D:
	var pizza := Node3D.new()
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.3
	disc.bottom_radius = 1.3
	disc.height = 0.3
	disc.radial_segments = 16
	base.mesh = disc
	var dough := StandardMaterial3D.new()
	dough.albedo_color = Color("f0b94d")
	dough.emission_enabled = true
	dough.emission = Color("c98a1a")
	dough.emission_energy_multiplier = 0.8
	base.material_override = dough
	pizza.add_child(base)
	var topping := StandardMaterial3D.new()
	topping.albedo_color = Color("d8312b")
	for i in range(6):
		var dot := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.22
		mesh.bottom_radius = 0.22
		mesh.height = 0.34
		mesh.radial_segments = 8
		dot.mesh = mesh
		dot.material_override = topping
		var a := float(i) / 6.0 * TAU
		dot.position = Vector3(cos(a) * 0.75, 0.05, sin(a) * 0.75)
		pizza.add_child(dot)
	pizza.rotation.x = 0.5
	return pizza

func build_car() -> void:
	car = Node3D.new()
	car.name = "PizzaCar"
	viewport_3d.get_child(0).add_child(car)
	car_body = Node3D.new()
	car.add_child(car_body)
	body_part(car_body, Vector3(0, 0.95, -0.1), Vector3(2.2, 1.2, 3.5), Color("f2b632"))
	body_part(car_body, Vector3(0, 0.7, 1.8), Vector3(2.1, 0.8, 1.3), Color("f2b632"))
	body_part(car_body, Vector3(0, 1.5, 1.2), Vector3(1.9, 0.6, 0.9), Color("2a3744"))
	body_part(car_body, Vector3(0, 1.0, -0.1), Vector3(2.24, 0.2, 3.52), Color("d8312b"))
	body_part(car_body, Vector3(0, 0.5, 2.48), Vector3(2.2, 0.35, 0.2), Color("6c747c"))
	for sx in [-0.7, 0.7]:
		body_part(car_body, Vector3(sx, 0.6, 2.48), Vector3(0.36, 0.2, 0.06), Color("fff2a8"))
	body_part(car_body, Vector3(0, 1.95, -0.2), Vector3(1.2, 0.45, 0.5), Color("d8312b"))
	pizza_box = Node3D.new()
	pizza_box.position = Vector3(0, 1.85, -0.9)
	body_part(pizza_box, Vector3(0, 0.15, 0), Vector3(1.3, 0.3, 1.3), Color("f4efe2"))
	body_part(pizza_box, Vector3(0, 0.4, 0), Vector3(1.0, 0.2, 1.0), Color("f0b94d"))
	pizza_box.visible = false
	car_body.add_child(pizza_box)
	for corner in [Vector3(-1.05, 0.42, 1.5), Vector3(1.05, 0.42, 1.5), Vector3(-1.05, 0.42, -1.4), Vector3(1.05, 0.42, -1.4)]:
		var wheel := Node3D.new()
		wheel.position = corner
		car.add_child(wheel)
		var tyre := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.45
		cyl.bottom_radius = 0.45
		cyl.height = 0.35
		cyl.radial_segments = 10
		tyre.mesh = cyl
		tyre.rotation_degrees = Vector3(0, 0, 90)
		var tyre_material := StandardMaterial3D.new()
		tyre_material.albedo_color = Color("22262b")
		tyre.material_override = tyre_material
		wheel.add_child(tyre)
		body_part(wheel, Vector3(0, 0, 0), Vector3(0.38, 0.5, 0.2), Color("b8bec4"))
		wheels.append(wheel)
	apply_car_transform()

func update_cure(_dt: float, _input: Vector2) -> void:
	for entry in active.duplicate():
		var stop: Vector3 = entry.stop
		if Vector2(stop.x, stop.z).distance_to(car_pos) > STOP_RADIUS + 0.6:
			continue
		if int(entry.id) == -1 and not has_pizza:
			clear_infection(entry)
			has_pizza = true
			spawn_clock = 0.0
			spawn_infection()
		elif int(entry.id) != -1:
			clear_infection(entry)
			has_pizza = false
			score += 1
			add_pickup()

func update_world(dt: float) -> void:
	super.update_world(dt)
	pizza_box.visible = has_pizza
	for entry in active:
		if int(entry.id) == -1:
			entry.age = 0.0

func refresh_labels() -> void:
	timer_label.text = "⏱ %d" % ceili(time_left)
	var order := ""
	for entry in active:
		if int(entry.id) != -1:
			order = "  ⏱%d" % ceili(infection_life - float(entry.age))
	score_label.text = "%s %d/%d%s   %s%s" % [score_glyph, score, goal, order, "●".repeat(maxi(0, max_missed - missed)), "○".repeat(mini(missed, max_missed))]
