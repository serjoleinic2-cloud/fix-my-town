extends Node3D

const Art = preload("res://scripts/art.gd")
const HOUSE_ART_PATHS := [
	"res://assets/town_art/house/house_level_1.png",
	"res://assets/town_art/house/house_level_2.png",
	"res://assets/town_art/house/house_level_3.png"
]
# Art collections by id; each lists level 1, 2 and 3. A set without its own
# files (or with files that fail to load) falls back to the standard art.
const HOUSE_SET_PATHS := {
	"house_set_01": [
		"res://assets/town_art/house/sets/house_set_01/house_level_1.png",
		"res://assets/town_art/house/sets/house_set_01/house_level_2.png",
		"res://assets/town_art/house/sets/house_set_01/house_level_3.png",
	],
}

static func house_art_paths(art_set: String) -> Array:
	return HOUSE_SET_PATHS.get(art_set, HOUSE_ART_PATHS)
@export var visual_type: String = "house"
@export var alternate: bool = false
@export_range(1, 3) var visual_level: int = 1
var windows: Array[MeshInstance3D] = []
var signs: Array[Label3D] = []
var helicopter_rng := RandomNumberGenerator.new()
var police_helicopter: Node3D
var helicopter_rotor: Node3D
var helicopter_state: String = "waiting"
var helicopter_timer: float = 0.0
var helicopter_elapsed: float = 0.0
var helicopter_departure_target := Vector3.ZERO
var helicopter_pad := Vector3(-0.9, 3.95, -0.7)
var delivery_cargo_height: float = 0.0
var delivery_cab_height: float = 0.0
var house_art_tween: Tween

func _ready() -> void:
	add_to_group("night_visuals")
	call_deferred("set_night", Art.night_on)
	var seed_value := absi(str(get_parent().get_parent().get("instance_id")).hash())
	if visual_type == "house":
		if not add_house_art_overlay():
			house(seed_value)
			rotation.y = (seed_value % 4) * PI / 2
	elif visual_type == "ruins":
		ruins(seed_value)
	elif visual_type == "shanty":
		shanty(seed_value)
	elif visual_type == "cafe":
		cafe()
		cafe_character(seed_value)
	elif visual_type == "supermarket":
		supermarket()
		shop_character(seed_value)
	elif visual_type == "depot":
		depot()
		parked_service_vehicle("work_vehicle")
	elif visual_type == "logistics_center":
		logistics_center()
	elif visual_type == "warehouse":
		warehouse()
	elif visual_type == "bridge":
		bridge()
	elif visual_type in ["field", "barn", "mill", "bakery", "pasture", "livestock_yard", "farm_warehouse"]:
		farm_building(visual_type)
	elif visual_type == "street_lamp":
		Art.box(self, Vector3(0, 0.06, 0), Vector3(2.0, 0.12, 2.0), Color("879d66"))
		Art.lamp(self, Vector3.ZERO, 5.4, 0.0, "night_lamps")
	elif visual_type in ["wind_turbine", "solar_panel", "power_plant", "heat_plant", "bus_depot", "battery", "fitness_club", "pizzeria", "theatre", "aquapark", "amusement_park"]:
		energy_leisure_building(visual_type)
	elif visual_type == "city_hall":
		city_hall()
	elif visual_type == "elite_residence":
		elite_residence()
	elif visual_type == "business_tower":
		business_tower()
	elif visual_type == "hotel":
		hotel()
	elif visual_type == "fire_station":
		fire_station()
		parked_service_vehicle("fire_engine", 0)
	elif visual_type == "police_station":
		service_station(Color("6f93ad"), Color("d9e5e6"), "ПОЛИЦИЯ", Color("8fb0c8"))
		police_helipad()
		parked_service_vehicle("police_car")
	elif visual_type == "hospital":
		service_station(Color("f1efe6"), Color("62a9a0"), "БОЛЬНИЦА", Color("c2d0d4"))
		medical_roof_emblem()
		parked_service_vehicle("ambulance")
	elif visual_type == "park":
		park()
	elif visual_type == "lawn":
		Art.box(self, Vector3(0, 0.05, 0), Vector3(4.25, 0.1, 4.25), Color("83ad62"))
	elif visual_type == "flower_bed":
		Art.box(self, Vector3(0, 0.08, 0), Vector3(4.2, 0.16, 3.6), Color("5c7550"))
		for x in [-1.4, -0.7, 0, 0.7, 1.4]:
			for z in [-0.9, 0, 0.9]:
				Art.cylinder(self, Vector3(x, 0.42, z), 0.12, 0.56, Color("4f8652"))
				var flower_colors := [Color("edc75b"), Color("d97f78"), Color("c58bc0")]
				var color_index := posmod(roundi(absf(x * 3 + z)), flower_colors.size())
				Art.sphere(self, Vector3(x, 0.77, z), 0.23, flower_colors[color_index])
	elif visual_type == "street_tree":
		Art.box(self, Vector3(0, 0.08, 0), Vector3(2.5, 0.16, 2.5), Color("879d66"))
		Art.tree(self, Vector3.ZERO, 0.85, false, seed_value % 4)
	elif visual_type == "bush":
		Art.box(self, Vector3(0, 0.06, 0), Vector3(3.9, 0.12, 3.9), Color("879d66"))
		for x in [-0.9, 0, 0.9]:
			for z in [-0.65, 0.45]:
				Art.hedge(self, Vector3(x, 0.45, z), Vector3(0.68, 0.62, 0.7))
	elif visual_type == "empty":
		for i in range(3):
			Art.hedge(self, Vector3(-3 + i * 2.5, 0.24, -3.6), Vector3(0.7, 0.45, 0.55))
	elif visual_type in ["excavator", "dump_truck", "work_vehicle"]:
		construction_vehicle()
	elif visual_type == "repair_van":
		van()
	elif visual_type == "fire_engine":
		fire_engine()
	elif visual_type == "police_car":
		build_police_car_model(self)
	elif visual_type == "ambulance":
		build_ambulance_model(self)
	elif visual_type == "traffic_signal":
		make_signals()
	elif visual_type == "bus_stop":
		bus_stop()
	elif visual_type in ["civilian_car", "city_bus"]:
		civilian_vehicle(visual_type == "city_bus", seed_value)
	elif visual_type == "delivery_truck":
		delivery_truck()
	elif visual_type == "water_leak":
		for i in range(5):
			var puddle := Art.cylinder(self, Vector3(sin(i * 1.7) * 0.9, 0.07, cos(i * 2.3) * 0.7), 0.8 + i * 0.1, 0.035, Color("63b5d4"))
			puddle.scale.x *= 1.25
		for i in range(9):
			var angle := TAU * i / 9
			var jet := Art.cylinder(self, Vector3(sin(angle) * 0.45, 0.75 + (i % 3) * 0.26, cos(angle) * 0.45), 0.065, 1.4, Color("83d2e5"), 0.45, 7)
			jet.rotation.z = sin(angle) * 0.45
			jet.rotation.x = cos(angle) * 0.45
		Art.cylinder(self, Vector3(1.45, 0.06, 0), 0.48, 0.1, Color("776d58"))
	Art.batch(self)
	if visual_type == "police_station":
		set_process(true)

func _process(delta: float) -> void:
	if not farm_animals.is_empty():
		animate_farm_animals(delta)
	if mill_blades != null:
		mill_blades.rotation.z += delta * 0.9
	if wind_rotor != null:
		wind_rotor.rotation.z -= delta * 1.6
	if police_helicopter == null or helicopter_rotor == null:
		return
	helicopter_rotor.rotation.y += delta * 16.0
	match helicopter_state:
		"waiting":
			helicopter_timer -= delta
			if helicopter_timer <= 0.0:
				helicopter_state = "landing"
				helicopter_elapsed = 0.0
				police_helicopter.visible = true
				police_helicopter.position = helicopter_pad + Vector3(0, 11, 0)
		"landing":
			helicopter_elapsed += delta
			var landing_progress := clampf(helicopter_elapsed / 4.0, 0.0, 1.0)
			police_helicopter.position = helicopter_pad + Vector3(0, lerpf(11.0, 0.48, landing_progress), 0)
			if landing_progress >= 1.0:
				helicopter_state = "landed"
				helicopter_timer = helicopter_rng.randf_range(7.0, 14.0)
		"landed":
			helicopter_timer -= delta
			if helicopter_timer <= 0.0:
				var angle := helicopter_rng.randf_range(0.0, TAU)
				var flight_direction := Vector3(sin(angle), 0, cos(angle))
				police_helicopter.rotation.y = angle
				helicopter_departure_target = helicopter_pad + flight_direction * 18.0 + Vector3(0, 12.0, 0)
				helicopter_state = "departing"
				helicopter_elapsed = 0.0
		"departing":
			helicopter_elapsed += delta
			var departure_progress := clampf(helicopter_elapsed / 5.0, 0.0, 1.0)
			police_helicopter.position = helicopter_pad + Vector3(0, 0.48, 0).lerp(helicopter_departure_target - helicopter_pad, departure_progress)
			if departure_progress >= 1.0:
				police_helicopter.visible = false
				helicopter_state = "waiting"
				helicopter_timer = helicopter_rng.randf_range(25.0, 55.0)

# Order: imported PNG (normal path), raw PNG bytes, then the base64 payload.
# Every step is allowed to fail; the procedural house stays visible then.
static var house_art_cache: Dictionary = {}

func _load_house_art(path: String) -> Texture2D:
	if house_art_cache.has(path):
		return house_art_cache[path]
	var texture: Texture2D = null
	var png_path := path.get_basename() + ".png"
	if ResourceLoader.exists(png_path):
		texture = ResourceLoader.load(png_path) as Texture2D
	if texture == null and FileAccess.file_exists(png_path):
		var image := Image.new()
		if image.load(png_path) == OK:
			texture = ImageTexture.create_from_image(image)
	if texture == null and FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var bytes := Marshalls.base64_to_raw(file.get_as_text().strip_edges())
			var payload := Image.new()
			if payload.load_png_from_buffer(bytes) == OK:
				texture = ImageTexture.create_from_image(payload)
	house_art_cache[path] = texture
	return texture

func add_house_art_overlay() -> bool:
	if visual_level < 1 or visual_level > HOUSE_ART_PATHS.size():
		return false
	var owner_object := get_parent().get_parent() if get_parent() != null else null
	var chosen_set := str(owner_object.get("art_set")) if owner_object != null and owner_object.get("art_set") != null else ""
	var paths := house_art_paths(chosen_set)
	var texture := _load_house_art(str(paths[visual_level - 1]))
	if texture == null and paths != HOUSE_ART_PATHS:
		texture = _load_house_art(HOUSE_ART_PATHS[visual_level - 1])
	if texture == null:
		push_warning("House art unavailable; procedural house used instead")
		return false
	var level := clampi(visual_level, 1, 3)
	if level == 1:
		var half := 4.8
		var edge := Color("d6c9a9")
		Art.box(self, Vector3(0, 0.12, -half), Vector3(9.6, 0.10, 0.14), edge)
		Art.box(self, Vector3(0, 0.12, half), Vector3(9.6, 0.10, 0.14), edge)
		Art.box(self, Vector3(-half, 0.12, 0), Vector3(0.14, 0.10, 9.6), edge)
		Art.box(self, Vector3(half, 0.12, 0), Vector3(0.14, 0.10, 9.6), edge)
		# The lot itself is authoritative; add a fence exactly on its 2x2 perimeter.
		Art.fence(self, Vector3(0, 0, -4.55), 9.1)
		Art.fence(self, Vector3(0, 0, 4.55), 9.1)
		Art.fence(self, Vector3(-4.55, 0, 0), 9.1, PI / 2.0)
		Art.fence(self, Vector3(4.55, 0, 0), 9.1, PI / 2.0)
		# Small yard details fill the unused corners without changing the footprint.
		var path_color := Color("d7c6a5")
		Art.box(self, Vector3(0, 0.09, 4.0), Vector3(1.25, 0.12, 1.25), path_color)
		Art.box(self, Vector3(0, 0.09, 4.55), Vector3(1.25, 0.12, 0.35), path_color)
		for corner in [Vector3(-3.65, 0.35, -3.55), Vector3(3.65, 0.35, -3.55), Vector3(-3.65, 0.35, 3.25), Vector3(3.65, 0.35, 3.25)]:
			Art.hedge(self, corner, Vector3(1.15, 0.7, 0.72))
		Art.cylinder(self, Vector3(-3.35, 0.62, 4.05), 0.10, 1.05, Color("7a604c"), 1.0, 8)
		Art.box(self, Vector3(-3.35, 1.12, 4.05), Vector3(0.42, 0.28, 0.16), Color("4c77a4"))
	if level > 1:
		# Levels 2–3 use the same procedural perimeter fence as level 1.
		Art.fence(self, Vector3(0, 0, -4.55), 9.1)
		Art.fence(self, Vector3(0, 0, 4.55), 9.1)
		Art.fence(self, Vector3(-4.55, 0, 0), 9.1, PI / 2.0)
		Art.fence(self, Vector3(4.55, 0, 0), 9.1, PI / 2.0)
	var sprite := Sprite3D.new()
	sprite.name = "HouseArtOverlay"
	sprite.texture = texture
	sprite.transparent = true
	sprite.double_sided = true
	sprite.shaded = false
	# House art participates in depth testing so citizens and vehicles can pass
	# behind the building or in front of it naturally.
	sprite.no_depth_test = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.render_priority = 30
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.pixel_size = 0.0125 * [1.625, 1.282, 1.282][level - 1]
	# The PNG includes an isometric ground diamond below its visual centre.
	# Anchor that diamond to the 2x2 plot centre instead of anchoring the canvas.
	var ground_anchor_y := 1.70 + float(level - 1) * 0.35
	if level == 2:
		# Keep the visual contour anchored to the shared 2x2 platform.
		sprite.scale = Vector3(1.0, 1.06, 1.0)
		ground_anchor_y -= 0.40
	elif level == 3:
		# Move toward the visible lower/front corner of the isometric lot.
		sprite.scale = Vector3(1.0, 1.06, 1.0)
		ground_anchor_y -= 0.75
	sprite.position = Vector3(0, ground_anchor_y, 0.35)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# The first collection currently reuses the verified PNGs, but it still
	# needs a visible, deterministic style difference from the default house.
	# This keeps the selection testable until dedicated collection PNGs arrive.
	# Dedicated collection PNGs are not present yet; make the selected set
	# visibly distinct while retaining the same verified art as a fallback.
	var collection_tint := Color("ffd19a") if chosen_set == "house_set_01" else Color.WHITE
	sprite.modulate = Color("53657b").lerp(collection_tint, 0.65) if night_state else collection_tint
	add_child(sprite)
	# A soft lamp on the front corner fills the gap between neighboring homes.
	Art.lamp(self, Vector3(-3.75, 0.05, 3.55), 4.4, PI / 2.0, "night_lamps", true)
	return true

func house(seed_value: int) -> void:
	if visual_level == 3:
		# Keep the fallback aligned with the lower/front lot corner too.
		scale = Vector3.ONE
		position.z = 0.35
	var lift := (visual_level - 1) * 1.5
	var creams := [Color("eee5ce"), Color("e6dfc7"), Color("e8dcc0"), Color("d9e1d2")]
	var color: Color = creams[seed_value % creams.size()]
	Art.box(self, Vector3(0, 0.27, 0), Vector3(5.1, 0.5, 3.9), Color("d2cbb5"))
	Art.box(self, Vector3(0, 1.92 + lift / 2, 0), Vector3(4.8, 3.3 + lift, 3.5), color)
	roof(2.7, 2.0, 3.52 + lift, 4.9 + lift, Color("e9a389"))
	Art.box(self, Vector3(1.3, 4.65 + lift, -0.75), Vector3(0.47, 1.6, 0.55), Color("c68d72"))
	Art.box(self, Vector3(1.3, 5.47 + lift, -0.75), Vector3(0.62, 0.18, 0.7), Color("e2c1a0"))
	Art.box(self, Vector3(0.5, 0.07, 3), Vector3(1.05, 0.12, 2.8), Color("d8d2bc"))
	Art.box(self, Vector3(0.5, 0.23, 2), Vector3(1.3, 0.3, 0.7), Color("d3cdb8"))
	Art.box(self, Vector3(0.5, 1.25, 1.78), Vector3(0.9, 2.2, 0.1), Color("797e6b"))
	Art.box(self, Vector3(0.78, 1.2, 1.86), Vector3(0.07, 0.07, 0.08), Color("d7bd83"))
	for x in [-1.5, 1.55]:
		window(Vector3(x, 2, 1.79), false)
	for z in [-0.85, 0.85]:
		window(Vector3(-2.42, 2, z), true)
	for floor_index in range(1, visual_level):
		for x in [-1.5, 1.55]:
			window(Vector3(x, 2 + floor_index * 1.5, 1.79), false)
		window(Vector3(-2.42, 2 + floor_index * 1.5, 0), true)
	if visual_level >= 2:
		Art.box(self, Vector3(0.5, 2.6, 2), Vector3(1.8, 0.15, 0.8), Color("d7ceb3"))
	if visual_level == 3:
		Art.box(self, Vector3(0.5, 3.15, 2.2), Vector3(1.8, 0.08, 0.08), Color("6a8984"))
		for x in [-0.3, 0.5, 1.3]:
			Art.box(self, Vector3(x, 2.9, 2.2), Vector3(0.06, 0.5, 0.06), Color("6a8984"))
	Art.fence(self, Vector3(0, 0, -4.3), 8.6)
	Art.fence(self, Vector3(-4.3, 0, 0), 8.6, PI / 2)
	Art.fence(self, Vector3(4.3, 0, 0), 8.6, PI / 2)
	Art.fence(self, Vector3(-2.4, 0, 4.3), 3.8)
	Art.fence(self, Vector3(3.0, 0, 4.3), 2.6)
	for i in range(5):
		Art.hedge(self, Vector3(-3.5 + i * 1.65, 0.4, -3.5), Vector3(1.05, 0.8, 0.8))
	Art.tree(self, Vector3(-3.25, 0, 2.15), 1.2, false, seed_value)
	Art.tree(self, Vector3(3.2, 0, -2.4), 1.05, false, seed_value + 1)
	for i in range(4):
		Art.hedge(self, Vector3(2.1 + (i % 2) * 1.1, 0.35, 2.6 + (i / 2) * 0.9), Vector3(0.8, 0.7, 0.7))

func shanty(seed_value: int) -> void:
	var wall_colors := [Color("82715c"), Color("746c5e"), Color("87745e"), Color("6c7164")]
	var wall: Color = wall_colors[seed_value % wall_colors.size()]
	Art.box(self, Vector3(0, 0.1, 0), Vector3(4.05, 0.2, 4.05), Color("b9a77e"))
	Art.box(self, Vector3(-0.75, 0.95, -1.05), Vector3(2.2, 1.65, 2.0), wall)
	Art.box(self, Vector3(-0.7, 1.82, -1.05), Vector3(2.55, 0.16, 2.3), Color("514e48"))
	for index in range(4):
		var panel := Art.box(self, Vector3(-1.62 + index * 0.62, 1.98, -1.05), Vector3(0.67, 0.08, 2.4), Color("79766b") if index % 2 == 0 else Color("8a7357"))
		panel.rotation.z = 0.03 if index % 2 == 0 else -0.04
	Art.box(self, Vector3(-0.3, 0.68, -0.02), Vector3(0.6, 1.16, 0.12), Color("493b30"))
	Art.box(self, Vector3(-1.35, 1.15, -0.04), Vector3(0.55, 0.42, 0.12), Color("59686a"))
	# Small, low-detail protesters read clearly at district scale without adding
	# animated characters or expensive skeletal rigs.
	for index in range(3):
		var x := -1.35 + index * 1.12
		var shirt: Color = [Color("b56c55"), Color("647d86"), Color("827a58")][index]
		Art.cylinder(self, Vector3(x, 0.58, 2.15), 0.18, 0.68, shirt, 0.72, 7)
		Art.sphere(self, Vector3(x, 1.05, 2.15), 0.16, Color("c99f78"))
		Art.cylinder(self, Vector3(x - 0.1, 0.28, 2.15), 0.055, 0.5, Color("3c4140"), 0.8, 6)
		Art.cylinder(self, Vector3(x + 0.1, 0.28, 2.15), 0.055, 0.5, Color("3c4140"), 0.8, 6)
		Art.box(self, Vector3(x, 1.34, 2.15), Vector3(0.76, 0.5, 0.08), Color("e4ddc8"))
		Art.box(self, Vector3(x, 1.34, 2.21), Vector3(0.025, 0.4, 0.025), Color("847d6c"))
		# Raised fist: protesters shout instead of standing quietly.
		var arm := Art.cylinder(self, Vector3(x + 0.2, 0.92, 2.15), 0.045, 0.42, Color("c99f78"), 0.8, 6)
		arm.rotation.z = -0.5
		Art.sphere(self, Vector3(x + 0.34, 1.14, 2.15), 0.06, Color("c99f78"))
		Art.box(self, Vector3(x, 1.34, 2.23), Vector3(0.5, 0.18, 0.02), Color("c0392b"))
	# Tents beside the shed.
	var tent_colors := [Color("d9872b"), Color("4f7fb5"), Color("7aa35a")]
	for index in range(2):
		var tx := 1.45
		var tc: Color = tent_colors[(seed_value + index) % 3]
		var tz := -1.3 + float(index) * 1.5
		Art.triangles(self, PackedVector3Array([
			Vector3(tx - 0.65, 0.2, tz - 0.55), Vector3(tx + 0.65, 0.2, tz - 0.55), Vector3(tx, 1.0, tz - 0.55),
			Vector3(tx - 0.65, 0.2, tz + 0.55), Vector3(tx, 1.0, tz + 0.55), Vector3(tx + 0.65, 0.2, tz + 0.55),
			Vector3(tx - 0.65, 0.2, tz - 0.55), Vector3(tx - 0.65, 0.2, tz + 0.55), Vector3(tx, 1.0, tz + 0.55),
			Vector3(tx - 0.65, 0.2, tz - 0.55), Vector3(tx, 1.0, tz + 0.55), Vector3(tx, 1.0, tz - 0.55),
			Vector3(tx + 0.65, 0.2, tz - 0.55), Vector3(tx, 1.0, tz - 0.55), Vector3(tx, 1.0, tz + 0.55),
			Vector3(tx + 0.65, 0.2, tz - 0.55), Vector3(tx, 1.0, tz + 0.55), Vector3(tx + 0.65, 0.2, tz + 0.55)]), tc)
		Art.box(self, Vector3(tx, 0.45, tz + 0.58), Vector3(0.3, 0.5, 0.04), Color("2b2a28"))
	# Garbage heaps and a burning barrel.
	var trash := [Color("5d6b55"), Color("b05646"), Color("d0c8b0"), Color("3b3f45")]
	for index in range(7):
		var gx := -1.8 + fmod(float(index) * 0.5 + float(seed_value % 5) * 0.1, 3.3)
		var gz := 0.55 + fmod(float(index) * 0.53, 1.0)
		var bag := Art.box(self, Vector3(gx, 0.3, gz), Vector3(0.38, 0.32, 0.34), trash[index % 4])
		bag.rotation.y = float(index) * 0.8
		bag.rotation.z = 0.2 * (1 if index % 2 == 0 else -1)
	Art.cylinder(self, Vector3(1.9, 0.45, 1.35), 0.22, 0.5, Color("6b3f2a"), 0.9, 8)
	Art.sphere(self, Vector3(1.9, 0.82, 1.35), 0.17, Color("ff8a2a"))
	Art.sphere(self, Vector3(1.9, 0.98, 1.35), 0.11, Color("ffd23a"))

func window(pos: Vector3, side: bool) -> void:
	var trim := Vector3(0.12, 1.42, 0.98) if side else Vector3(1.02, 1.42, 0.12)
	Art.box(self, pos, trim, Color("faf1d9"))
	var glass := Art.box(self, pos + Vector3(-0.07 if side else 0, 0, 0 if side else 0.07), trim * Vector3(0.55 if side else 0.75, 0.75, 0.75 if side else 0.55), Color("698b95"))
	glass.set_meta("dynamic", true)
	windows.append(glass)

func roof(x: float, z: float, low: float, high: float, color: Color) -> void:
	var a := Vector3(-x, low, -z)
	var b := Vector3(x, low, -z)
	var c := Vector3(-x, low, z)
	var d := Vector3(x, low, z)
	var e := Vector3(0, high, -z)
	var f := Vector3(0, high, z)
	Art.triangles(self, PackedVector3Array([a, c, f, a, f, e, b, e, f, b, f, d]), color)
	Art.triangles(self, PackedVector3Array([a, e, b, c, d, f]), Color("eee5ce"))
	Art.box(self, Vector3(0, high, 0), Vector3(0.14, 0.12, z * 2.05), color.lightened(0.12))

func cafe() -> void:
	if visual_level >= 2:
		var height_value := 1.7 if visual_level == 2 else 2.7
		Art.box(self, Vector3(0, 3.9 + height_value / 2, -0.8), Vector3(5.1, height_value, 3.6), Color("e7d7b6"))
		Art.box(self, Vector3(0, 4 + height_value, -0.8), Vector3(5.6, 0.22, 4.1), Color("bd8066"))
		for x in [-1.6, 0, 1.6]:
			Art.box(self, Vector3(x, 4.7, 1.04), Vector3(1.1, 1.05, 0.05), Color("638e9b"))
	if visual_level == 3:
		for x in [-2.4, 2.4]:
			Art.box(self, Vector3(x, 1.2, 2.5), Vector3(0.13, 2.4, 0.13), Color("719295"))
		Art.box(self, Vector3(0, 2.4, 3.8), Vector3(5.4, 0.16, 0.7), Color("bba782"))
	Art.box(self, Vector3(0, 0.14, 0.5), Vector3(7, 0.25, 7.5), Color("d9d4c2"))
	Art.box(self, Vector3(0, 1.95, -0.8), Vector3(5.3, 3.7, 3.8), Color("ebe3cb"))
	Art.box(self, Vector3(0, 3.9, -0.8), Vector3(5.6, 0.3, 4.1), Color("c47d62"))
	Art.box(self, Vector3(1.4, 4.2, -1.3), Vector3(0.45, 0.7, 0.45), Color("dfc5a4"))
	for x in [-1.6, 0, 1.6]:
		Art.box(self, Vector3(x, 1.5, 1.15), Vector3(1.4, 2.6, 0.09), Color("567f8a"))
		Art.box(self, Vector3(x - 0.72, 1.5, 1.22), Vector3(0.08, 2.7, 0.13), Color("555e58"))
	for i in range(10):
		var awning := Art.box(self, Vector3(-2.4 + i * 0.53, 2.9, 1.9), Vector3(0.53, 0.14, 1.6), Color("498faa") if i % 2 == 0 else Color("f8f3dd"))
		awning.rotation.x = 0.16
		Art.box(self, Vector3(-2.4 + i * 0.53, 2.65, 2.65), Vector3(0.53, 0.35, 0.1), Color("498faa") if i % 2 == 0 else Color("f8f3dd"))
	Art.box(self, Vector3(0, 3.8, 1.23), Vector3(3.8, 1, 0.16), Color("3f5860"))

	for x in [-1.7, 1.7]:
		Art.cylinder(self, Vector3(x, 0.6, 3.1), 0.07, 1.1, Color("726956"))
		Art.cylinder(self, Vector3(x, 1.2, 3.1), 0.67, 0.13, Color("f2eedc"))
		for dx in [-0.95, 0.95]:
			Art.box(self, Vector3(x + dx, 0.55, 3.1), Vector3(0.5, 0.1, 0.5), Color("927e60"))
			Art.box(self, Vector3(x + dx, 0.85, 3.35), Vector3(0.5, 0.6, 0.08), Color("927e60"))
		Art.cylinder(self, Vector3(x * 1.65, 0.4, 1.5), 0.3, 0.7, Color("a58b66"), 1.2)
		Art.tree(self, Vector3(x * 1.65, 0.4, 1.5), 0.35, false, 1)

func cafe_character(seed_value: int) -> void:
	# Stable per-building facade details; no randomization on reload.
	var style := posmod(seed_value, 3)
	if style == 0:
		# Corner coffee house: projecting copper roof and lanterns.
		Art.box(self, Vector3(0, 4.16, 1.1), Vector3(6.2, 0.18, 1.25), Color("9b684a"))
		for x in [-2.65, 2.65]:
			Art.cylinder(self, Vector3(x, 2.7, 2.3), 0.13, 0.4, Color("f3cf80"))
	elif style == 1:
		# Bakery terrace: planter edge and warm canopy.
		Art.box(self, Vector3(0, 0.25, 3.6), Vector3(5.9, 0.32, 0.42), Color("ad8266"))
		for x in [-2.4, 0, 2.4]:
			Art.box(self, Vector3(x, 0.62, 3.55), Vector3(0.55, 0.55, 0.55), Color("b56e52"))
			Art.sphere(self, Vector3(x, 1.0, 3.55), 0.42, Color("5d9965"))
	else:
		# Roadside diner: broad side sign and striped parapet.
		Art.box(self, Vector3(2.72, 2.8, -0.7), Vector3(0.18, 1.15, 2.4), Color("d7a54f"))
		for x in [-2.2, -1.1, 0, 1.1, 2.2]:
			Art.box(self, Vector3(x, 4.14, -0.8), Vector3(0.3, 0.26, 4.1), Color("f3eee0"))

func shop_character(seed_value: int) -> void:
	# Three readable low-rise retail exteriors: grocery, mini-market, village store.
	var style := posmod(seed_value, 3)
	if style == 0:
		# Grocery: produce stands and a broad green entrance canopy.
		Art.box(self, Vector3(0, 3.32, 2.45), Vector3(5.8, 0.16, 1.1), Color("60956a"))
		for x in [-2.5, 2.5]:
			Art.box(self, Vector3(x, 0.62, 3.15), Vector3(0.9, 0.8, 0.65), Color("a98156"))
			for z in [2.9, 3.2]:
				Art.sphere(self, Vector3(x, 1.13, z), 0.2, Color("77a44d"))
	elif style == 1:
		# Mini-market: blue roof stripe, bicycle stand and compact front kiosk.
		Art.box(self, Vector3(0, 3.65, -0.8), Vector3(7.9, 0.2, 5.9), Color("3e789d"))
		Art.box(self, Vector3(2.7, 1.0, 3.0), Vector3(1.35, 1.8, 0.65), Color("e9d5a4"))
		Art.box(self, Vector3(2.7, 2.0, 3.0), Vector3(1.55, 0.22, 0.85), Color("4a92ad"))
		for x in [-2.8, -2.1]:
			Art.cylinder(self, Vector3(x, 0.44, 3.25), 0.3, 0.06, Color("626e76"))
	else:
		# Village general store: timber front, porch posts and pitched sign silhouette.
		Art.box(self, Vector3(0, 3.7, 2.0), Vector3(7.4, 0.35, 1.35), Color("9c6d49"))
		for x in [-3.1, 3.1]:
			Art.box(self, Vector3(x, 1.55, 2.8), Vector3(0.2, 3.0, 0.2), Color("936747"))
		for x in [-2.9, -1.75, 1.75, 2.9]:
			Art.box(self, Vector3(x, 2.1, 2.15), Vector3(0.16, 1.2, 0.16), Color("9c704e"))
		Art.box(self, Vector3(0, 3.95, 2.2), Vector3(2.7, 0.5, 0.18), Color("d8b57a"))

func supermarket() -> void:
	# Distinct flat-roof grocery store; unlike the cafe it has a loading bay,
	# shopping-cart shelter and a wide glazed entrance.
	Art.box(self, Vector3(0, 0.16, 0), Vector3(8.1, 0.28, 8.2), Color("b7b7a9"))
	Art.box(self, Vector3(0, 1.65, -0.8), Vector3(7.2, 3.1, 5.5), Color("e2ded2"))
	Art.box(self, Vector3(0, 3.35, -0.8), Vector3(7.7, 0.35, 5.9), Color("7fb3b8"))
	Art.box(self, Vector3(0, 2.9, 2.02), Vector3(6.9, 0.72, 0.16), Color("e4aa55"))
	Art.night_windows(self, [{"center": Vector3(0, 1.65, -0.8), "size": Vector3(7.2, 3.1, 5.5), "floors": 1}], 4, 7, 0.9)
	for x in [-2.6, -1.35, 1.35, 2.6]:
		Art.box(self, Vector3(x, 1.35, 2.04), Vector3(1.12, 2.0, 0.1), Color("65969c"))
	Art.box(self, Vector3(0, 1.15, 2.12), Vector3(1.75, 2.3, 0.13), Color("8fc5c7"))
	Art.box(self, Vector3(0, 1.16, 2.2), Vector3(0.08, 2.3, 0.13), Color("e9e9db"))
	# Rear loading dock, visible from the isometric view.
	Art.box(self, Vector3(-2.35, 0.45, -3.5), Vector3(2.2, 0.55, 1.1), Color("8b9692"))
	Art.box(self, Vector3(-2.35, 1.55, -3.58), Vector3(1.8, 1.85, 0.1), Color("65767b"))
	# Cart shelter and parking markings distinguish this from a restaurant.
	Art.box(self, Vector3(2.7, 1.28, 3.38), Vector3(1.9, 0.12, 1.25), Color("668c91"))
	for x in [2.0, 3.4]:
		Art.box(self, Vector3(x, 0.67, 3.38), Vector3(0.09, 1.25, 0.09), Color("697778"))
	for x in [-2.7, -1.4, 0, 1.4]:
		Art.box(self, Vector3(x, 0.32, 3.5), Vector3(0.06, 0.03, 0.75), Color("f5f0d9"))

func service_building_shell(wall: Color, roof: Color, foundation: Color) -> void:
	# L-shaped plan leaves the front-right corner open as a real vehicle court.
	Art.box(self, Vector3(-0.9, 0.16, -0.7), Vector3(5.4, 0.24, 6.0), foundation)
	Art.box(self, Vector3(2.7, 0.16, -1.7), Vector3(1.8, 0.24, 4.0), foundation)
	Art.box(self, Vector3(-0.9, 1.8, -0.7), Vector3(5.4, 3.6, 6.0), wall)
	Art.box(self, Vector3(2.7, 1.8, -1.7), Vector3(1.8, 3.6, 4.0), wall)
	Art.box(self, Vector3(-0.9, 3.7, -0.7), Vector3(5.65, 0.3, 6.25), roof)
	Art.box(self, Vector3(2.7, 3.7, -1.7), Vector3(2.05, 0.3, 4.25), roof)
	Art.night_windows(self, [{"center": Vector3(-0.9, 1.8, -0.7), "size": Vector3(5.4, 3.6, 6.0), "floors": 1}, {"center": Vector3(2.7, 1.8, -1.7), "size": Vector3(1.8, 3.6, 4.0), "floors": 1}], 3, 5, 0.9)
	Art.glow(self, Vector3(0.6, 0.04, 3.4), Vector3(5.0, 0.02, 2.2), Color("ffd98a"), 0.16)
	var corner := Node3D.new()
	corner.name = "ServiceVehicleCornerCutout"
	corner.set_meta("vehicle_court_open", true)
	add_child(corner)
	Art.box(corner, Vector3(2.0, 0.13, 0.52), Vector3(1.1, 0.12, 0.12), Color("d7c6a2"))
	corner.rotation.y = -0.55

func depot() -> void:
	service_building_shell(Color("c58f72"), Color("999a88"), Color("8f8170"))
	for x in [-2.45, -0.15]:
		Art.box(self, Vector3(x, 1.3, 2.34), Vector3(2.0, 2.65, 0.08), Color("56666a"))
		for y in [0.3, 0.7, 1.1, 1.5, 1.9, 2.3]:
			Art.box(self, Vector3(x, y, 2.40), Vector3(1.94, 0.04, 0.04), Color("758483"))
	Art.box(self, Vector3(-1.3, 3.25, 2.42), Vector3(4.6, 0.8, 0.12), Color("9c5d49"))
	for x in [-2.8, -0.9, 1.0]:
		Art.box(self, Vector3(x, 0.03, 3.0), Vector3(0.06, 0.025, 2.2), Color("e5dfc9"))
	Art.box(self, Vector3(2.7, 5, -1.8), Vector3(1.3, 3.3, 1.3), Color("b7896e"))
	Art.box(self, Vector3(2.7, 6.7, -1.8), Vector3(1.6, 0.2, 1.6), Color("e3d0ae"))
	var repair_roof_badge := Art.cylinder(self, Vector3(2.7, 6.86, -1.8), 0.62, 0.08, Color("f5f2e9"), 1.0, 16)
	repair_roof_badge.set_meta("batch_feature", "RepairServiceRoofBadge")
	Art.box(self, Vector3(2.7, 6.92, -1.8), Vector3(0.13, 0.035, 0.68), Color("d99c34"))
	Art.box(self, Vector3(2.7, 6.92, -1.8), Vector3(0.5, 0.035, 0.13), Color("d99c34"))
	var wrench_grip := Art.box(self, Vector3(2.7, 6.92, -1.8), Vector3(0.13, 0.035, 0.28), Color("54768c"))
	wrench_grip.rotation.y = 0.7

func logistics_center() -> void:
	# Keep the campus model inside the shared 2x2 building footprint.
	scale = Vector3(0.68, 1.0, 0.68)
	# Higher levels visibly add operating capacity.
	Art.box(self, Vector3(0, 0.12, 0), Vector3(13.4, 0.22, 13.4), Color("9a9c91"))
	Art.box(self, Vector3(0, 1.7, -1.15), Vector3(8.6, 3.25, 7.0), Color("d5d4c7"))
	Art.box(self, Vector3(0, 3.4, -1.15), Vector3(8.95, 0.22, 7.25), Color("405c70"))
	Art.box(self, Vector3(0, 1.15, 2.42), Vector3(8.0, 2.3, 0.16), Color("e5e2d6"))
	for x in [-2.6, 0.0, 2.6]:
		Art.box(self, Vector3(x, 1.15, 2.53), Vector3(1.95, 2.0, 0.12), Color("566b73"))
		Art.box(self, Vector3(x, 2.22, 2.62), Vector3(2.0, 0.18, 0.1), Color("dea84e"))
	Art.box(self, Vector3(0, 3.05, 2.72), Vector3(6.6, 0.68, 0.18), Color("3e6d78"))
	logistics_loading_yard()

	Art.box(self, Vector3(-4.35, 0.42, -1.6), Vector3(0.5, 0.7, 5.6), Color("d7c78e"))
	Art.box(self, Vector3(4.35, 0.42, -1.6), Vector3(0.5, 0.7, 5.6), Color("d7c78e"))
	if visual_level >= 2:
		Art.box(self, Vector3(-5.1, 1.55, -1.15), Vector3(2.25, 2.95, 6.35), Color("b9c6bf"))
		Art.box(self, Vector3(-5.1, 3.08, -1.15), Vector3(2.45, 0.18, 6.55), Color("587588"))
		Art.box(self, Vector3(-5.1, 1.18, 2.1), Vector3(1.5, 1.8, 0.1), Color("667f88"))
	if visual_level >= 3:
		Art.box(self, Vector3(3.0, 4.35, -2.25), Vector3(2.6, 2.15, 2.5), Color("7ea0a2"))
		Art.box(self, Vector3(3.0, 5.5, -2.25), Vector3(2.85, 0.2, 2.75), Color("405c70"))
		for x in [1.95, 3.0, 4.05]:
			Art.box(self, Vector3(x, 4.35, -0.96), Vector3(0.08, 1.3, 0.05), Color("dce8dd"))

func logistics_loading_yard() -> void:
	var yard := Node3D.new()
	yard.name = "LogisticsLoadingYard"
	yard.set_meta("yard_role", "loading_area")
	add_child(yard)
	# A small paved apron sits in front of the loading bays, within the building footprint.
	Art.box(yard, Vector3(0, 0.18, 4.0), Vector3(12.0, 0.16, 5.4), Color("858a84"))
	for x in [-4.45, -1.25, 1.25, 4.45]:
		Art.box(yard, Vector3(x, 0.275, 4.0), Vector3(0.07, 0.025, 4.6), Color("e5d8b2"))
	add_logistics_loading_truck(yard, "ParkedDeliveryTruckLeft", Vector3(-2.65, 0.275, 4.25), Color("477681"))
	add_logistics_loading_truck(yard, "ParkedDeliveryTruckRight", Vector3(2.65, 0.275, 4.25), Color("b56d45"))
	add_logistics_pallet(yard, "UnloadingBoxesLeft", Vector3(-4.35, 0.29, 2.65))
	add_logistics_pallet(yard, "UnloadingBoxesRight", Vector3(4.35, 0.29, 2.65))

func add_logistics_loading_truck(parent: Node3D, truck_name: String, position_value: Vector3, cab_color: Color) -> void:
	var truck_root := Node3D.new()
	truck_root.name = truck_name
	truck_root.position = position_value
	truck_root.set_meta("yard_role", "parked_delivery_truck")
	parent.add_child(truck_root)
	Art.box(truck_root, Vector3(0, 0.62, -0.48), Vector3(1.62, 0.6, 2.65), Color("3f555a"))
	Art.box(truck_root, Vector3(0, 1.55, -0.55), Vector3(1.72, 1.75, 2.55), Color("d9e0d8"))
	Art.box(truck_root, Vector3(0, 2.44, -0.55), Vector3(1.76, 0.09, 2.60), Color("bcc9c5"))
	for side in [-1.0, 1.0]:
		Art.box(truck_root, Vector3(side * 0.87, 1.55, -0.55), Vector3(0.06, 1.62, 2.43), Color("bfcac4"))
	Art.box(truck_root, Vector3(0, 1.55, -1.84), Vector3(1.62, 1.62, 0.06), Color("aebcb7"))
	Art.box(truck_root, Vector3(0, 1.02, 0.92), Vector3(1.48, 1.15, 1.0), cab_color)
	Art.box(truck_root, Vector3(0, 1.22, 1.46), Vector3(1.18, 0.62, 0.06), Color("9fc7ca"))
	for side in [-1.0, 1.0]:
		Art.box(truck_root, Vector3(side * 0.52, 0.72, 1.49), Vector3(0.14, 0.12, 0.07), Color("fff1bf"))
		for z in [-1.38, 1.12]:
			var wheel := Art.cylinder(truck_root, Vector3(side * 0.78, 0.34, z), 0.34, 0.18, Color("374345"), 1, 10)
			wheel.rotation.z = PI / 2

func add_logistics_pallet(parent: Node3D, pallet_name: String, position_value: Vector3) -> void:
	var pallet := Node3D.new()
	pallet.name = pallet_name
	pallet.position = position_value
	pallet.set_meta("yard_role", "unloading_pallet")
	parent.add_child(pallet)
	for x in [-0.42, 0.0, 0.42]:
		Art.box(pallet, Vector3(x, 0.08, 0), Vector3(0.22, 0.16, 0.92), Color("9c7047"))
	for box_data: Dictionary in [
		{"position": Vector3(-0.24, 0.48, -0.19), "size": Vector3(0.42, 0.64, 0.42), "color": Color("b98752")},
		{"position": Vector3(0.22, 0.42, -0.19), "size": Vector3(0.44, 0.52, 0.42), "color": Color("c7965d")},
		{"position": Vector3(0.0, 0.39, 0.28), "size": Vector3(0.72, 0.46, 0.42), "color": Color("a97846")}
	]:
		Art.box(pallet, box_data.position, box_data.size, box_data.color)

func warehouse() -> void:
	# Compact 2x2 storage building with readable level upgrades.
	Art.box(self, Vector3(0, 0.12, 0), Vector3(8.7, 0.24, 8.7), Color("a4a08e"))
	Art.box(self, Vector3(0, 1.8, -0.2), Vector3(7.8, 3.35, 6.65), Color("c7c9bd"))
	Art.box(self, Vector3(0, 3.52, -0.2), Vector3(8.05, 0.22, 6.9), Color("587486"))
	Art.box(self, Vector3(0, 1.05, 3.14), Vector3(6.5, 1.95, 0.13), Color("596a70"))
	for x in [-2.15, 0.0, 2.15]:
		Art.box(self, Vector3(x, 1.05, 3.24), Vector3(1.7, 1.72, 0.1), Color("71858a"))
		Art.box(self, Vector3(x, 2.0, 3.31), Vector3(1.78, 0.13, 0.08), Color("e3ba62"))
	Art.box(self, Vector3(0, 2.95, 3.38), Vector3(4.5, 0.55, 0.15), Color("465f68"))

	for x in [-3.35, 3.35]:
		Art.box(self, Vector3(x, 0.32, 3.6), Vector3(0.08, 0.04, 0.65), Color("f0ead8"))
	if visual_level >= 2:
		Art.box(self, Vector3(-0.9, 4.15, -1.2), Vector3(3.0, 0.8, 2.6), Color("e0e3d9"))
		for x in [-1.75, -0.9, -0.05]:
			Art.box(self, Vector3(x, 4.58, -1.2), Vector3(0.42, 0.08, 0.42), Color("9faaa1"))
	if visual_level >= 3:
		Art.cylinder(self, Vector3(2.55, 2.0, -2.1), 1.05, 4.1, Color("d6d9cf"), 0.92, 12)
		Art.cylinder(self, Vector3(2.55, 4.25, -2.1), 1.12, 0.72, Color("718b91"), 0.08, 12)

func fire_station() -> void:
	service_building_shell(Color("d9795e"), Color("b05646"), Color("b5a891"))
	Art.box(self, Vector3(-0.9, 1.3, 2.34), Vector3(3.5, 2.6, 0.08), Color("48565a"))
	for y in [0.35, 0.75, 1.15, 1.55, 1.95, 2.35]:
		Art.box(self, Vector3(-0.9, y, 2.40), Vector3(3.42, 0.045, 0.04), Color("99a5a0"))
	Art.box(self, Vector3(-0.9, 3.15, 2.42), Vector3(4.6, 0.75, 0.13), Color("a9503e"))
	for x in [-2.55, 0.75]:
		Art.box(self, Vector3(x, 1.15, 2.48), Vector3(0.12, 2.3, 0.12), Color("d7c6a2"))
	var fire_badge := Art.cylinder(self, Vector3(-0.9, 3.99, -0.7), 0.82, 0.08, Color("f7f5ef"), 1.0, 20)
	fire_badge.set_meta("batch_feature", "FireStation911Badge")
	var emergency_911 := Label3D.new()
	emergency_911.name = "FireStation911"
	emergency_911.text = "911"
	emergency_911.font_size = 86
	emergency_911.modulate = Color("d83b34")
	emergency_911.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emergency_911.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emergency_911.position = Vector3(-0.9, 4.045, -0.7)
	emergency_911.rotation.x = -PI / 2.0
	add_child(emergency_911)

func medical_roof_emblem() -> void:
	var medical_badge := Art.cylinder(self, Vector3(-0.9, 3.99, -0.7), 0.76, 0.08, Color("fbfaf6"), 1.0, 20)
	medical_badge.set_meta("batch_feature", "HospitalRoofBadge")
	Art.box(self, Vector3(-0.9, 4.07, -0.7), Vector3(0.18, 0.045, 0.68), Color("d44343"))
	Art.box(self, Vector3(-0.9, 4.07, -0.7), Vector3(0.56, 0.045, 0.18), Color("d44343"))

func add_vehicle_lights(half_width: float, front_z: float, y: float, rear_z: float) -> void:
	for side in [-1.0, 1.0]:
		Art.box(self, Vector3(side * half_width, y, front_z), Vector3(0.22, 0.14, 0.08), Color("fff1bf"))
		Art.box(self, Vector3(side * half_width, y * 0.78, rear_z), Vector3(0.18, 0.12, 0.08), Color("e45e4f"))
		Art.glow(self, Vector3(side * half_width, y, front_z + 0.06), Vector3(0.26, 0.16, 0.08), Color("fff3c4"))
		Art.glow(self, Vector3(side * half_width, y * 0.78, rear_z - 0.05), Vector3(0.2, 0.12, 0.06), Color("ff4a3a"))
	Art.glow(self, Vector3(0, 0.03, front_z + 2.2), Vector3(half_width * 2.6, 0.02, 3.6), Color("fff0b8"), 0.16)

func parked_service_vehicle(kind: String, slot: int = 0) -> void:
	# The visible vehicle uses the exact road model so its parked and dispatched
	# dimensions match. A second logical fire crew is kept inside the depot.
	var parking_position := Vector3(3.0, 0.27, 2.55) if slot == 0 else Vector3(0.25, 0.27, 3.15)
	Art.box(self, Vector3(parking_position.x, 0.19, parking_position.z), Vector3(2.55, 0.12, 4.45), Color("697276"))
	var vehicle := Node3D.new()
	vehicle.name = "ParkedServiceVehicle" if slot == 0 else "ParkedServiceVehicle2"
	vehicle.position = parking_position
	add_child(vehicle)
	if kind == "fire_engine":
		build_fire_engine_model(vehicle)
		Art.batch(vehicle)
		return
	if kind == "police_car":
		build_police_car_model(vehicle)
		Art.batch(vehicle)
		return
	if kind == "ambulance":
		build_ambulance_model(vehicle)
		Art.batch(vehicle)
		return
	var body_color := Color("d64f3e") if kind == "fire_engine" else (Color("f4f0df") if kind in ["police_car", "ambulance"] else Color("e5a932"))
	var ambulance := kind == "ambulance"
	var body_size := Vector3(1.95, 1.1, 2.75) if ambulance else Vector3(1.85, 0.62, 2.6)
	var body_y := 0.9 if ambulance else 0.72
	var cabin_size := Vector3(1.8, 0.82, 1.18) if ambulance else Vector3(1.68, 0.86, 1.0)
	var cabin_y := 1.72 if ambulance else 1.24
	Art.box(vehicle, Vector3(0, body_y, -0.15), body_size, body_color)
	Art.box(vehicle, Vector3(0, cabin_y, 0.68), cabin_size, body_color.darkened(0.04))
	Art.box(vehicle, Vector3(0, cabin_y + (0.14 if ambulance else 0.10), 1.2), Vector3(1.42, 0.58, 0.06), Color("8bb6c0"))
	if kind == "ambulance":
		# Red cross on white roof circle and on both sides of the minibus body.
		Art.box(vehicle, Vector3(0, 1.0, -0.18), Vector3(0.18, 0.44, 0.06), Color("d95046"))
		Art.box(vehicle, Vector3(0, 1.0, -0.18), Vector3(0.52, 0.16, 0.06), Color("d95046"))
		Art.box(vehicle, Vector3(0, 0.7, 0), Vector3(1.9, 0.12, 2.5), Color("4aa4a0"))
		var ambulance_roof_badge := Art.cylinder(vehicle, Vector3(0, 2.20, -0.28), 0.34, 0.06, Color("fffdf8"), 1.0, 16)
		ambulance_roof_badge.set_meta("batch_feature", "AmbulanceRoofBadge")
		Art.box(vehicle, Vector3(0, 2.25, -0.28), Vector3(0.13, 0.04, 0.46), Color("d44343"))
		Art.box(vehicle, Vector3(0, 2.25, -0.28), Vector3(0.40, 0.04, 0.13), Color("d44343"))
		for side in [-1.0, 1.0]:
			var side_disc := Art.cylinder(vehicle, Vector3(side * 0.99, 1.08, -0.2), 0.31, 0.06, Color("fffdf8"), 1.0, 16)
			side_disc.set_meta("batch_feature", "AmbulanceSideBadge")
			side_disc.rotation.z = PI / 2
			Art.box(vehicle, Vector3(side * 1.03, 1.08, -0.2), Vector3(0.04, 0.10, 0.42), Color("d44343"))
			Art.box(vehicle, Vector3(side * 1.03, 1.08, -0.2), Vector3(0.04, 0.36, 0.10), Color("d44343"))
	else:
		Art.box(vehicle, Vector3(0, 1.18, -0.64), Vector3(1.35, 0.42, 1.15), Color("d79626"))
		var repair_vehicle_badge := Art.cylinder(vehicle, Vector3(0, 1.48, -0.64), 0.31, 0.06, Color("fffdf8"), 1.0, 16)
		repair_vehicle_badge.set_meta("batch_feature", "RepairVehicleRoofBadge")
		Art.box(vehicle, Vector3(0, 1.53, -0.64), Vector3(0.10, 0.04, 0.38), Color("d99c34"))
		Art.box(vehicle, Vector3(0, 1.53, -0.64), Vector3(0.34, 0.04, 0.10), Color("d99c34"))
	for side in [-1.0, 1.0]:
		for z in [-0.88, 0.88]:
			var wheel := Art.cylinder(vehicle, Vector3(side * 0.9, 0.39, z), 0.34, 0.2, Color("343a3b"), 0.0, 10)
			wheel.rotation.z = PI / 2
	for side in [-1.0, 1.0]:
		Art.box(vehicle, Vector3(side * 0.55, 0.75, 1.34), Vector3(0.2, 0.14, 0.07), Color("fff1bf"))
	if kind == "work_vehicle":
		var amber := Art.cylinder(vehicle, Vector3(0, 1.72, 0.18), 0.2, 0.14, Color("ff9b24"), 0.0, 10)
		amber.name = "BeaconLamp"
		amber.set_meta("dynamic", true)
		amber.material_override = Art.material(Color("755827"))
	if kind in ["fire_engine", "police_car", "ambulance"]:
		var red := Art.box(vehicle, Vector3(-0.22, 1.76, 0.25), Vector3(0.2, 0.12, 0.13), Color("dc4242"))
		red.name = "BeaconRed"
		red.set_meta("dynamic", true)
		var blue := Art.box(vehicle, Vector3(0.22, 1.76, 0.25), Vector3(0.2, 0.12, 0.13), Color("438ee8"))
		blue.name = "BeaconBlue"
		blue.set_meta("dynamic", true)
		red.material_override = Art.material(Color("7f3838"))
		blue.material_override = Art.material(Color("344d75"))
	# Keep the vehicle's geometry grouped under this node so dispatch can hide it
	# while the matching service vehicle is out on a call.
	Art.batch(vehicle)

func set_parked_service_vehicle_visible(value: bool) -> void:
	set_parked_service_vehicle_count(1 if value else 0)

func set_parked_service_vehicle_count(available: int) -> void:
	var first := find_child("ParkedServiceVehicle", false, false) as Node3D
	var second := find_child("ParkedServiceVehicle2", false, false) as Node3D
	if first != null:
		first.visible = available >= 1
	if second != null:
		second.visible = available >= 2

func police_helipad() -> void:
	# Roof pad stays within the police station's standard 2x2 lot.
	Art.cylinder(self, helicopter_pad, 1.25, 0.08, Color("53646a"), 1.0, 20)
	# A continuous white annulus reads as a helipad circle from every camera angle.
	Art.cylinder(self, helicopter_pad + Vector3(0, 0.055, 0), 1.13, 0.025, Color("f4f4eb"), 1.0, 32)
	Art.cylinder(self, helicopter_pad + Vector3(0, 0.068, 0), 0.94, 0.026, Color("53646a"), 1.0, 32)
	for x in [-0.28, 0.28]:
		var stem := Art.box(self, helicopter_pad + Vector3(x, 0.092, 0), Vector3(0.16, 0.025, 0.9), Color("fff4d8"))
		stem.set_meta("batch_feature", "HelipadH")
	var bar := Art.box(self, helicopter_pad + Vector3(0, 0.092, 0), Vector3(0.56, 0.025, 0.16), Color("fff4d8"))
	bar.set_meta("batch_feature", "HelipadH")

	police_helicopter = Node3D.new()
	police_helicopter.name = "PoliceHelicopter"
	police_helicopter.position = helicopter_pad + Vector3(0, 11, 0)
	police_helicopter.visible = false
	add_child(police_helicopter)
	var fuselage := Art.box(police_helicopter, Vector3(0, 0, 0), Vector3(0.78, 0.42, 1.55), Color("354b57"))
	fuselage.set_meta("dynamic", true)
	var cabin := Art.box(police_helicopter, Vector3(0, 0.12, 0.3), Vector3(0.76, 0.48, 0.7), Color("78aebe"))
	cabin.set_meta("dynamic", true)
	var tail := Art.box(police_helicopter, Vector3(0, 0.06, -1.35), Vector3(0.14, 0.14, 1.35), Color("354b57"))
	tail.set_meta("dynamic", true)
	for side in [-1.0, 1.0]:
		var skid := Art.box(police_helicopter, Vector3(side * 0.38, -0.34, 0), Vector3(0.08, 0.08, 1.65), Color("aebcc0"))
		skid.set_meta("dynamic", true)
		var strut := Art.box(police_helicopter, Vector3(side * 0.3, -0.2, 0), Vector3(0.06, 0.3, 0.06), Color("aebcc0"))
		strut.set_meta("dynamic", true)
	helicopter_rotor = Node3D.new()
	helicopter_rotor.name = "MainRotor"
	helicopter_rotor.position = Vector3(0, 0.38, 0)
	police_helicopter.add_child(helicopter_rotor)
	var blade_a := Art.box(helicopter_rotor, Vector3.ZERO, Vector3(2.6, 0.035, 0.1), Color("202c32"))
	blade_a.set_meta("dynamic", true)
	var blade_b := Art.box(helicopter_rotor, Vector3.ZERO, Vector3(0.1, 0.035, 2.6), Color("202c32"))
	blade_b.set_meta("dynamic", true)
	helicopter_rng.seed = absi(str(get_parent().get_parent().get("instance_id")).hash()) + 9271
	helicopter_timer = helicopter_rng.randf_range(20.0, 45.0)

func service_station(wall: Color, accent: Color, sign_text: String, roof_colour: Color = Color("b9c3c6")) -> void:
	service_building_shell(wall, roof_colour, Color("b5a891"))
	Art.box(self, Vector3(-0.9, 1.25, 2.34), Vector3(3.2, 2.5, 0.08), Color("56666a"))
	Art.box(self, Vector3(-0.9, 3.1, 2.42), Vector3(4.5, 0.72, 0.13), accent)
	for x in [-2.4, -0.9, 0.6]:
		Art.box(self, Vector3(x, 1.6, 2.40), Vector3(0.72, 1.0, 0.08), Color("9bc7d0"))

# Service vehicles share one size class with civilian cars (1.4 x 2.5), the
# delivery van (1.65 x 2.6) and the bus (1.7 x 4.6): the models below were drawn
# larger, so each is scaled to its class. Keep in sync with
# TrafficSystem.SERVICE_VEHICLE_SIZES.
const SERVICE_MODEL_SCALE := {"fire_engine": 0.88, "police_car": 0.86, "ambulance": 0.85}

func build_fire_engine_model(parent: Node3D) -> void:
	parent.scale = Vector3.ONE * SERVICE_MODEL_SCALE.fire_engine
	Art.box(parent, Vector3(0, 0.72, -0.45), Vector3(2.2, 1.15, 4.2), Color("d64f3e"))
	Art.box(parent, Vector3(0, 1.32, 1.08), Vector3(2.12, 1.15, 1.15), Color("c94334"))
	Art.box(parent, Vector3(0, 1.38, 1.68), Vector3(1.72, 0.62, 0.06), Color("9bc7d0"))
	Art.box(parent, Vector3(0, 1.31, -2.56), Vector3(1.78, 0.9, 0.08), Color("dce2db"))
	Art.box(parent, Vector3(0, 1.38, -0.65), Vector3(0.15, 0.18, 2.65), Color("f3d463"))
	# Fire-specific roof equipment: a full ladder instead of the medical-style
	# cross that used to make the engine look like an ambulance.
	for side in [-1.0, 1.0]:
		var rail := Art.box(parent, Vector3(side * 0.57, 1.98, -0.58), Vector3(0.10, 0.10, 2.75), Color("d7ddd7"))
		rail.set_meta("batch_feature", "FireEngineLadder")
	for rung_z in [-1.72, -1.28, -0.84, -0.40, 0.04, 0.48]:
		var rung := Art.box(parent, Vector3(0, 2.02, rung_z), Vector3(1.24, 0.08, 0.09), Color("e4e7df"))
		rung.set_meta("batch_feature", "FireEngineLadder")
	# Coiled yellow hoses are mounted on both sides of the equipment body.
	for side in [-1.0, 1.0]:
		var reel := Art.cylinder(parent, Vector3(side * 1.12, 1.16, -0.72), 0.37, 0.10, Color("4e5552"), 1.0, 16)
		reel.rotation.z = PI / 2
		reel.set_meta("batch_feature", "FireEngineHoseReel")
		var hose := Art.cylinder(parent, Vector3(side * 1.18, 1.16, -0.72), 0.27, 0.07, Color("e0b43c"), 1.0, 16)
		hose.rotation.z = PI / 2
		hose.set_meta("batch_feature", "FireEngineHoseReel")
	Art.cylinder(parent, Vector3(0, 2.02, 0.85), 0.13, 0.12, Color("4c9de0"), 1, 8)
	var beacon_left := Art.box(parent, Vector3(-0.28, 2.02, 0.85), Vector3(0.22, 0.12, 0.14), Color("dc4242"))
	beacon_left.name = "BeaconRed"
	beacon_left.set_meta("dynamic", true)
	var beacon_right := Art.box(parent, Vector3(0.28, 2.02, 0.85), Vector3(0.22, 0.12, 0.14), Color("438ee8"))
	beacon_right.name = "BeaconBlue"
	beacon_right.set_meta("dynamic", true)
	for side in [-1.0, 1.0]:
		Art.box(parent, Vector3(side * 0.62, 1.35, 1.72), Vector3(0.22, 0.14, 0.08), Color("fff1bf"))
		Art.box(parent, Vector3(side * 0.62, 1.02, -2.58), Vector3(0.2, 0.12, 0.08), Color("e45e4f"))
	for x in [-0.92, 0.92]:
		for z in [-1.55, 1.35]:
			var wheel := Art.cylinder(parent, Vector3(x, 0.43, z), 0.4, 0.24, Color("3a3b3a"), 0.8, 12)
			wheel.rotation.z = PI / 2

func build_police_car_model(parent: Node3D) -> void:
	parent.scale = Vector3.ONE * SERVICE_MODEL_SCALE.police_car
	var white := Color("f4f3ed")
	var police_blue := Color("285d91")
	Art.box(parent, Vector3(0, 0.58, 0), Vector3(1.8, 0.62, 3.0), white)
	Art.box(parent, Vector3(0, 1.08, -0.12), Vector3(1.58, 0.62, 1.48), white.darkened(0.03))
	Art.box(parent, Vector3(0, 1.12, 0.64), Vector3(1.32, 0.4, 0.06), Color("9fc1ca"))
	Art.box(parent, Vector3(0, 1.12, -0.89), Vector3(1.32, 0.4, 0.06), Color("7699a6"))
	# A continuous blue belt and door panels make the patrol visually distinct
	# from civilian white cars from every camera direction.
	for side in [-1.0, 1.0]:
		var belt := Art.box(parent, Vector3(side * 0.91, 0.72, 0), Vector3(0.07, 0.32, 2.7), police_blue)
		belt.name = "PoliceLiverySide"
		Art.sphere(parent, Vector3(side * 0.95, 0.78, 0.04), 0.13, Color("dfc95d"))
	Art.box(parent, Vector3(0, 0.74, 1.42), Vector3(1.45, 0.28, 0.08), police_blue)
	Art.box(parent, Vector3(0, 0.74, -1.42), Vector3(1.45, 0.28, 0.08), police_blue)
	for side in [-1.0, 1.0]:
		for z in [-0.92, 0.92]:
			var wheel := Art.cylinder(parent, Vector3(side * 0.82, 0.34, z), 0.32, 0.18, Color("30383b"), 1.0, 10)
			wheel.rotation.z = PI / 2
	for side in [-1.0, 1.0]:
		Art.box(parent, Vector3(side * 0.56, 0.65, 1.48), Vector3(0.22, 0.14, 0.08), Color("fff1bf"))
		Art.box(parent, Vector3(side * 0.56, 0.51, -1.48), Vector3(0.18, 0.12, 0.08), Color("e45e4f"))
	var beacon_red := Art.box(parent, Vector3(-0.24, 1.48, 0.08), Vector3(0.22, 0.12, 0.14), Color("dc4242"))
	beacon_red.name = "BeaconRed"
	beacon_red.set_meta("dynamic", true)
	var beacon_blue := Art.box(parent, Vector3(0.24, 1.48, 0.08), Vector3(0.22, 0.12, 0.14), Color("438ee8"))
	beacon_blue.name = "BeaconBlue"
	beacon_blue.set_meta("dynamic", true)

func build_ambulance_model(parent: Node3D) -> void:
	parent.scale = Vector3.ONE * SERVICE_MODEL_SCALE.ambulance
	var white := Color("f6f5f0")
	var red := Color("d8443c")
	Art.box(parent, Vector3(0, 0.62, -0.1), Vector3(2.0, 0.78, 3.0), white)
	Art.box(parent, Vector3(0, 1.28, -0.35), Vector3(1.84, 0.7, 2.3), white.darkened(0.03))
	Art.box(parent, Vector3(0, 1.16, 1.0), Vector3(1.5, 0.42, 0.07), Color("9fc1ca"))
	for side in [-1.0, 1.0]:
		Art.box(parent, Vector3(side * 1.01, 0.74, -0.1), Vector3(0.06, 0.2, 2.8), red)
		var cross_h := Art.box(parent, Vector3(side * 1.02, 1.28, -0.5), Vector3(0.05, 0.42, 0.14), red)
		cross_h.name = "AmbulanceCrossVertical"
		Art.box(parent, Vector3(side * 1.02, 1.28, -0.5), Vector3(0.05, 0.14, 0.42), red)
		for z in [-1.0, 0.9]:
			var wheel := Art.cylinder(parent, Vector3(side * 0.9, 0.34, z), 0.32, 0.18, Color("30383b"), 1.0, 10)
			wheel.rotation.z = PI / 2
		Art.box(parent, Vector3(side * 0.6, 0.66, 1.42), Vector3(0.22, 0.14, 0.08), Color("fff1bf"))
		Art.box(parent, Vector3(side * 0.6, 0.55, -1.62), Vector3(0.18, 0.12, 0.08), Color("e45e4f"))
	var beacon_red := Art.box(parent, Vector3(-0.28, 1.7, 0.45), Vector3(0.24, 0.12, 0.16), Color("dc4242"))
	beacon_red.name = "BeaconRed"
	beacon_red.set_meta("dynamic", true)
	var beacon_blue := Art.box(parent, Vector3(0.28, 1.7, 0.45), Vector3(0.24, 0.12, 0.16), Color("438ee8"))
	beacon_blue.name = "BeaconBlue"
	beacon_blue.set_meta("dynamic", true)

func fire_engine() -> void:
	build_fire_engine_model(self)

func ruins(seed_value: int) -> void:
	Art.box(self, Vector3(0, 0.12, 0), Vector3(7.8, 0.22, 7.8), Color("827b70"))
	for i in range(12):
		var x := float((i * 17 + seed_value) % 65) / 10.0 - 3.2
		var z := float((i * 23 + seed_value / 3) % 65) / 10.0 - 3.2
		var height := 0.28 + float(i % 4) * 0.16
		var rubble := Art.box(self, Vector3(x, 0.24 + height / 2, z), Vector3(0.6 + float(i % 3) * 0.2, height, 0.45 + float(i % 2) * 0.24), Color("9a8978") if i % 2 == 0 else Color("6e716d"))
		rubble.rotation.y = float(i * 11 % 40) * PI / 180.0

func set_emergency_lights(enabled: bool, time_value: float = 0.0) -> void:
	var red := get_node_or_null("BeaconRed") as MeshInstance3D
	var blue := get_node_or_null("BeaconBlue") as MeshInstance3D
	var red_flash := enabled and int(time_value * 8.0) % 2 == 0
	var blue_flash := enabled and not red_flash
	if red != null:
		red.visible = true
		red.material_override = Art.material(Color("ff3e35") if red_flash else (Color("7f3838") if not enabled else Color("362a2b")))
	if blue != null:
		blue.visible = true
		blue.material_override = Art.material(Color("398bff") if blue_flash else (Color("344d75") if not enabled else Color("29313b")))
	var amber := get_node_or_null("BeaconLamp") as MeshInstance3D
	if amber != null:
		amber.visible = true
		amber.material_override = Art.material(Color("ff9b24") if enabled and int(time_value * 6.0) % 2 == 0 else Color("755827"))

func park() -> void:
	if visual_level >= 2:
		for x in [-2.7, 2.7]:
			for z in [-1.8, 1.8]:
				Art.box(self, Vector3(x, 0.25, z), Vector3(1.2, 0.4, 0.9), Color("c8b68d"))
				for i in range(3):
					Art.cylinder(self, Vector3(x - 0.35 + i * 0.35, 0.5, z), 0.14, 0.2, Color("d6868e"), 1, 8)
	if visual_level == 3:
		Art.cylinder(self, Vector3(2.6, 0.25, -2.6), 1.4, 0.45, Color("d4c6a6"), 1, 6)
		for x in [1.7, 3.5]:
			for z in [-3.5, -1.7]:
				Art.box(self, Vector3(x, 1.2, z), Vector3(0.12, 2, 0.12), Color("c9c2a7"))
		Art.cylinder(self, Vector3(2.6, 2.5, -2.6), 1.6, 0.8, Color("709e95"), 0, 6)
	Art.box(self, Vector3(0, 0.02, 0), Vector3(8.6, 0.08, 8.6), Color("a6b879"))
	Art.box(self, Vector3(0, 0.09, 0), Vector3(1.1, 0.06, 8.6), Color("d9d2ab"))
	Art.box(self, Vector3(0, 0.09, 0), Vector3(8.6, 0.06, 1.1), Color("d9d2ab"))
	Art.cylinder(self, Vector3(0, 0.25, 0), 1.7, 0.5, Color("cecbb7"), 1, 20)
	var fountain_water := Art.cylinder(self, Vector3(0, 0.52, 0), 1.4, 0.04, Color("7ab7c7"), 1, 20)
	fountain_water.name = "FountainWaterSurface"
	for x in [-3, 3]:
		for z in [-3, 3]:
			if visual_level < 3 or x != 3 or z != -3:
				Art.tree(self, Vector3(x, 0, z), 1.0, false, int(x + z))
	for i in range(2):
		var x := -1.4 if i == 0 else 1.4
		var bench := Art.bench(self, Vector3(x, 0, 2.7), 0, 0.7)
		bench.name = "ParkBench%d" % i

func van() -> void:
	Art.box(self, Vector3(0, 0.87, -0.35), Vector3(1.65, 1.35, 1.85), Color("218fb9"))
	Art.box(self, Vector3(0, 0.8, 0.85), Vector3(1.55, 1.2, 0.8), Color("389fca"))
	Art.box(self, Vector3(0, 1.42, 0.72), Vector3(1.52, 0.12, 1.03), Color("6bbde0"))
	Art.box(self, Vector3(0, 1.15, 1.29), Vector3(1.27, 0.53, 0.04), Color("a2ccd3"))
	for x in [-0.85, 0.85]:
		Art.box(self, Vector3(x, 0.9, -0.4), Vector3(0.025, 0.14, 1.6), Color("e8eee1"))
		for z in [-0.85, 0.9]:
			var wheel := Art.cylinder(self, Vector3(x, 0.37, z), 0.36, 0.21, Color("35454a"), 1, 12)
			wheel.rotation.z = PI / 2
			var hub := Art.cylinder(self, Vector3(x * 1.12, 0.37, z), 0.16, 0.03, Color("aeb5b0"), 1, 10)
			hub.rotation.z = PI / 2
	for x in [-0.56, 0.56]:
		Art.box(self, Vector3(x, 0.7, 1.29), Vector3(0.28, 0.23, 0.06), Color("fff0be"))
	Art.box(self, Vector3(0, 0.37, 1.35), Vector3(1.65, 0.18, 0.13), Color("566971"))
	add_vehicle_lights(0.58, 1.3, 0.78, -1.25)
	var beacon_red := Art.box(self, Vector3(-0.18, 1.7, 0.7), Vector3(0.16, 0.12, 0.14), Color("dc4242"))
	beacon_red.name = "BeaconRed"
	beacon_red.set_meta("dynamic", true)
	var beacon_blue := Art.box(self, Vector3(0.18, 1.7, 0.7), Vector3(0.16, 0.12, 0.14), Color("438ee8"))
	beacon_blue.name = "BeaconBlue"
	beacon_blue.set_meta("dynamic", true)

func construction_vehicle() -> void:
	var yellow := Color("e5a932")
	var work_car := visual_type == "work_vehicle"
	Art.box(self, Vector3(0, 0.72, 0), Vector3(2.0, 0.52, 3.7), yellow)
	Art.box(self, Vector3(0, 1.35, 0.45), Vector3(1.75, 1.1, 1.65), yellow)
	Art.box(self, Vector3(0, 1.48, 1.28), Vector3(1.36, 0.62, 0.08), Color("91b6bf"))
	Art.box(self, Vector3(0, 1.13, -0.85), Vector3(1.5, 0.35, 1.55), Color("d79626"))
	if not work_car:
		Art.box(self, Vector3(0, 1.48, -1.45), Vector3(1.85, 0.65, 1.8), Color("efb83f"))
		Art.box(self, Vector3(0, 1.84, -1.45), Vector3(1.92, 0.08, 1.88), Color("f4c852"))
	for side in [-1, 1]:
		for z in [-1.15, 1.05]:
			var wheel := Art.cylinder(self, Vector3(float(side) * 1.0, 0.46, z), 0.42, 0.22, Color("343a3b"), 0.0, 12)
			wheel.rotation.z = PI / 2
			var hub := Art.cylinder(self, Vector3(float(side) * 1.13, 0.46, z), 0.2, 0.04, Color("a5a8a6"), 0.0, 10)
			hub.rotation.z = PI / 2
	add_vehicle_lights(0.72, 1.3, 0.78, -1.8)
	if work_car:
		var beacon := Art.cylinder(self, Vector3(0, 2.03, 0.5), 0.23, 0.2, Color("ff8c24"), 0.0, 10)
		beacon.name = "BeaconLamp"
		beacon.set_meta("dynamic", true)
		beacon.material_override = Art.material(Color("ff8c24"))

var serviced_state: bool = true
var night_state: bool = Art.night_on

# Called by main.gd when day turns to night: serviced homes light their windows.
func set_night(value: bool) -> void:
	night_state = value
	var house_art := get_node_or_null("HouseArtOverlay") as Sprite3D
	if house_art != null:
		var target_color := Color("53657b") if value else Color.WHITE
		if house_art_tween != null:
			house_art_tween.kill()
		house_art_tween = create_tween()
		house_art_tween.tween_property(house_art, "modulate", target_color, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	set_serviced(serviced_state)

func set_serviced(value: bool) -> void:
	serviced_state = value
	if night_state and value and visual_type == "house":
		for item: MeshInstance3D in windows:
			item.material_override = Art.glow_material(Color("ffd98a"))
		return
	for item: MeshInstance3D in windows:
		item.material_override = Art.material(Color("7fbbb4") if value else Color("6a8790")) if visual_type != "traffic_signal" else Art.material(Color("6bad67") if value else Color("ef9b43"))

func set_language(language: String) -> void:
	for sign: Label3D in signs:
		if visual_type == "supermarket":
			sign.text = "МАГАЗИН" if language == "ru" else "MARKET"
		elif visual_type == "cafe":
			sign.text = "КАФЕ" if language == "ru" else "CAFE"
		elif visual_type == "city_hall":
			sign.text = "МЭРИЯ" if language == "ru" else "CITY HALL"
		elif visual_type == "fire_station":
			sign.text = "ПОЖАРНЫЕ" if language == "ru" else "FIRE"
		elif visual_type == "logistics_center":
			sign.text = "ЛОГИСТИКА" if language == "ru" else "LOGISTICS"
		elif visual_type == "warehouse":
			sign.text = "СКЛАД" if language == "ru" else "WAREHOUSE"
		else:
			sign.text = "СЛУЖБЫ" if language == "ru" else "SERVICE"

func city_hall() -> void:
	# Monumental low-poly civic hall: stone forecourt, broad wings and a clear
	# classical silhouette that reads from the fixed isometric camera.
	Art.box(self, Vector3(0, 0.18, 0), Vector3(9.1, 0.28, 9.1), Color("b8b49f"))
	Art.box(self, Vector3(0, 0.38, -0.15), Vector3(8.35, 0.36, 7.7), Color("e6dfcc"))
	Art.box(self, Vector3(0, 2.98, -0.55), Vector3(5.15, 5.05, 5.65), Color("e8e1d1"))
	Art.box(self, Vector3(-3.18, 2.55, -0.68), Vector3(1.25, 4.15, 5.15), Color("d7d2c3"))
	Art.box(self, Vector3(3.18, 2.55, -0.68), Vector3(1.25, 4.15, 5.15), Color("d7d2c3"))
	# Deep blue rooflines distinguish the civic building from ordinary houses.
	Art.box(self, Vector3(0, 5.62, -0.52), Vector3(5.65, 0.34, 6.15), Color("455f78"))
	Art.night_windows(self, [{"center": Vector3(0, 2.98, -0.55), "size": Vector3(5.15, 5.05, 5.65), "floors": 3}, {"center": Vector3(-3.18, 2.55, -0.68), "size": Vector3(1.25, 4.15, 5.15), "floors": 2}, {"center": Vector3(3.18, 2.55, -0.68), "size": Vector3(1.25, 4.15, 5.15), "floors": 2}], 4, 3, 0.7)
	Art.box(self, Vector3(-3.18, 4.72, -0.68), Vector3(1.55, 0.28, 5.45), Color("637b8c"))
	Art.box(self, Vector3(3.18, 4.72, -0.68), Vector3(1.55, 0.28, 5.45), Color("637b8c"))
	# Grand portico, repeated stone columns, and a broad public staircase.
	Art.box(self, Vector3(0, 5.1, 2.48), Vector3(6.6, 0.42, 1.55), Color("e9e3d4"))
	for x in [-2.55, -1.53, -0.51, 0.51, 1.53, 2.55]:
		Art.cylinder(self, Vector3(x, 2.72, 3.12), 0.19, 4.35, Color("f2ecdc"), 0.82, 10)
		Art.cylinder(self, Vector3(x, 0.58, 3.12), 0.29, 0.22, Color("c4bba5"), 0.94, 10)
	for step in range(3):
		Art.box(self, Vector3(0, 0.26 + step * 0.19, 3.64 + step * 0.43), Vector3(4.4 + step * 0.75, 0.24, 0.72), Color("c9c3b3"))
	# Pediment with an inset blue clock medallion.
	Art.triangles(self, PackedVector3Array([
		Vector3(-3.35, 5.25, 3.02), Vector3(3.35, 5.25, 3.02), Vector3(0, 7.15, 3.02)
	]), Color("eee7d8"))
	var clock := Art.cylinder(self, Vector3(0, 5.93, 3.105), 0.43, 0.12, Color("b49b62"), 1.0, 20)
	clock.rotation.x = PI / 2
	var clock_face := Art.cylinder(self, Vector3(0, 5.93, 3.19), 0.33, 0.035, Color("344d64"), 1.0, 20)
	clock_face.rotation.x = PI / 2
	Art.box(self, Vector3(0, 6.02, 3.22), Vector3(0.045, 0.19, 0.035), Color("f2e9cd"))
	Art.box(self, Vector3(0.07, 5.91, 3.22), Vector3(0.17, 0.045, 0.035), Color("f2e9cd"))
	# A blue-green dome and flag form the city-centre landmark.
	Art.cylinder(self, Vector3(0, 6.0, -0.58), 1.6, 0.62, Color("b6ad98"), 1.0, 16)
	var dome := Art.sphere(self, Vector3(0, 6.78, -0.58), 1.42, Color("527b87"))
	dome.scale = Vector3(1.0, 0.68, 1.0)
	Art.cylinder(self, Vector3(0, 7.9, -0.58), 0.13, 1.45, Color("b89d5c"), 0.8, 8)
	Art.box(self, Vector3(0.55, 8.2, -0.58), Vector3(1.0, 0.48, 0.055), Color("3f7e81"))
	Art.box(self, Vector3(0.55, 8.2, -0.545), Vector3(0.16, 0.16, 0.025), Color("e4c675"))
	# Tall blue entrance doors and front-facing windows make the facade legible.
	Art.box(self, Vector3(0, 1.56, 3.2), Vector3(1.25, 2.3, 0.16), Color("3c596d"))
	Art.box(self, Vector3(0, 1.52, 3.3), Vector3(0.05, 2.0, 0.035), Color("b6a56f"))
	for x in [-3.16, -2.12, 2.12, 3.16]:
		Art.box(self, Vector3(x, 3.05, 1.94), Vector3(0.58, 1.35, 0.12), Color("7fabb4"))
		Art.box(self, Vector3(x, 3.05, 2.02), Vector3(0.66, 0.09, 0.07), Color("f0e7d6"))
	Art.box(self, Vector3(0, 0.34, -3.8), Vector3(5.7, 0.12, 0.36), Color("71915f"))
	for x in [-2.0, 2.0]:
		Art.tree(self, Vector3(x, 0.38, -3.8), 0.42, false, 2)

func set_elite_arch_axis(axis: String, lane_offset: int = 0) -> void:
	if visual_type != "elite_residence" or axis not in ["horizontal", "vertical"]:
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	elite_residence(axis, lane_offset)
	Art.batch(self)

func set_neglect_stage(stage: int) -> void:
	if visual_type != "house":
		return
	var old_details := get_node_or_null("NeglectDetails")
	if old_details != null:
		remove_child(old_details)
		old_details.queue_free()
	if stage <= 0:
		return
	var details := Node3D.new()
	details.name = "NeglectDetails"
	add_child(details)
	for index in range(mini(stage, 3)):
		var x: float = [-1.5, 1.55, -1.5][index]
		var y: float = [2.0, 2.0, 3.5][index]
		var z := 1.87 if index < 2 else 1.8
		Art.box(details, Vector3(x, y, z), Vector3(0.9, 0.12, 0.1), Color("736756"))
		if index < 2:
			Art.box(details, Vector3(x, y - 0.34, z), Vector3(0.12, 0.68, 0.1), Color("736756"))
	Art.batch(details)

func elite_residence(arch_axis: String = "", lane_offset: int = 0) -> void:
	scale = Vector3(0.48, 1.0, 0.48) if arch_axis == "" else Vector3.ONE
	if arch_axis != "":
		elite_residence_arch(arch_axis, lane_offset)
		return
	# A compact 2x2 luxury lot. Each upgrade adds a richer silhouette.
	var stone := Color("e8e1d3")
	var trim := Color("a88757")
	var glass := Color("79b7c5")
	var dark_glass := Color("355766")
	Art.box(self, Vector3(0, 0.12, 0), Vector3(18.4, 0.18, 18.4), Color("79956b"))
	Art.box(self, Vector3(-6.9, 0.22, -3.6), Vector3(3.2, 0.12, 7.8), Color("626d72"))
	for x in [-7.7, -6.9, -6.1]:
		Art.box(self, Vector3(x, 0.30, -3.6), Vector3(0.06, 0.025, 7.2), Color("eee6d5"))
	Art.box(self, Vector3(0, 0.34, 0.2), Vector3(14.2, 0.34, 12.2), Color("d1c5ae"))
	Art.box(self, Vector3(0, 1.78, -0.15), Vector3(13.2, 2.55, 10.8), stone)
	Art.box(self, Vector3(0, 3.85, -0.35), Vector3(11.7, 2.0, 9.6), Color("eee9df"))
	Art.box(self, Vector3(0, 4.93, -0.35), Vector3(12.1, 0.24, 10.0), dark_glass)
	for x in [-4.5, -2.7, 2.7, 4.5]:
		Art.box(self, Vector3(x, 1.9, 5.28), Vector3(1.18, 1.38, 0.10), glass)
		Art.box(self, Vector3(x, 4.0, 4.46), Vector3(1.35, 1.05, 0.10), glass)
		Art.box(self, Vector3(x - 0.7, 1.9, 5.35), Vector3(0.08, 1.52, 0.08), trim)
		Art.box(self, Vector3(x + 0.7, 1.9, 5.35), Vector3(0.08, 1.52, 0.08), trim)
	Art.box(self, Vector3(0, 1.55, 5.38), Vector3(1.42, 2.12, 0.14), Color("354653"))
	Art.box(self, Vector3(0.42, 1.6, 5.48), Vector3(0.12, 0.12, 0.04), Color("e9c779"))
	Art.box(self, Vector3(0, 2.74, 5.95), Vector3(3.7, 0.18, 1.72), trim)
	for x in [-1.48, 1.48]:
		Art.box(self, Vector3(x, 1.72, 5.95), Vector3(0.2, 2.1, 0.2), stone)
	Art.box(self, Vector3(0, 0.50, 6.28), Vector3(4.3, 0.18, 2.5), Color("c8baa0"))
	# Fir trees sit on the green perimeter, leaving the entrance and drive clear.
	var fir_positions := [
		Vector3(-8.0, 0.2, 5.5), Vector3(8.0, 0.2, -5.5),
		Vector3(8.0, 0.2, 0.0), Vector3(8.0, 0.2, 5.5),
		Vector3(-4.0, 0.2, -8.0), Vector3(4.0, 0.2, -8.0)
	]
	for index in range(fir_positions.size()):
		elite_fir(fir_positions[index], index)
	for x in [-3.2, 3.2]:
		Art.box(self, Vector3(x, 3.05, 5.18), Vector3(3.25, 0.16, 1.32), Color("cfc5b4"))
		Art.box(self, Vector3(x, 3.48, 5.78), Vector3(3.25, 0.08, 0.07), glass)
		for post in [-1.5, 1.5]:
			Art.box(self, Vector3(x + post, 3.27, 5.78), Vector3(0.07, 0.48, 0.07), glass)
	if visual_level >= 2:
		Art.box(self, Vector3(0, 6.15, -0.55), Vector3(9.3, 2.25, 7.2), Color("e8e4dc"))
		Art.box(self, Vector3(0, 7.32, -0.55), Vector3(9.7, 0.22, 7.6), Color("7c8581"))
		for x in [-3.15, -1.05, 1.05, 3.15]:
			Art.box(self, Vector3(x, 6.22, 3.12), Vector3(1.3, 1.1, 0.10), glass)
		Art.box(self, Vector3(0, 5.22, -3.2), Vector3(8.0, 0.12, 3.1), Color("a99878"))
		for x in [-3.8, 3.8]:
			Art.box(self, Vector3(x, 5.55, -3.2), Vector3(0.07, 0.7, 2.9), glass)
		for x in [-4.5, -2.25, 0.0, 2.25, 4.5]:
			Art.box(self, Vector3(x, 4.0, -5.22), Vector3(0.14, 4.0, 0.12), trim)
		Art.tree(self, Vector3(-3.15, 7.45, -2.8), 0.28, false, 13)
		Art.tree(self, Vector3(3.15, 7.45, -2.8), 0.28, false, 29)
	if visual_level >= 3:
		Art.box(self, Vector3(0, 8.7, -0.7), Vector3(7.8, 2.3, 6.1), dark_glass)
		Art.box(self, Vector3(0, 9.95, -0.7), Vector3(8.25, 0.24, 6.5), trim)
		for x in [-3.0, -1.0, 1.0, 3.0]:
			Art.box(self, Vector3(x, 8.7, 2.42), Vector3(0.92, 1.48, 0.10), Color("b4d9d7"))
		Art.box(self, Vector3(0, 10.18, -0.7), Vector3(10.1, 0.12, 8.0), Color("637e6d"))
		Art.box(self, Vector3(0, 10.68, -0.7), Vector3(6.8, 0.14, 5.2), Color("b8aa8c"))
		for x in [-2.85, 2.85]:
			Art.box(self, Vector3(x, 10.42, -0.7), Vector3(0.08, 0.55, 5.0), glass)
		Art.box(self, Vector3(0, 10.31, -0.7), Vector3(3.2, 0.08, 1.3), Color("4ca4b9"))
		for x in [-3.3, 3.3]:
			Art.box(self, Vector3(x, 11.02, -0.7), Vector3(0.10, 1.4, 0.10), trim)
		Art.box(self, Vector3(0, 11.68, -0.7), Vector3(6.7, 0.12, 0.12), trim)
	for x in [-8.0, 8.0]:
		Art.tree(self, Vector3(x, 0.1, -7.7), 0.42, false, absi(roundi(x * 10)))

func elite_fir(position_value: Vector3, seed_value: int) -> void:
	var fir := Node3D.new()
	fir.name = "EliteFir_%d" % seed_value
	fir.set_meta("species", "fir")
	fir.position = position_value
	add_child(fir)
	Art.tree(fir, Vector3.ZERO, 1.1, true, seed_value)

func elite_residence_arch(axis: String, lane_offset: int) -> void:
	# Two private halves frame a public road; the elevated connector forms a visible arch.
	var lane_shift := float(lane_offset) * 2.4
	if axis == "horizontal":
		for side in [-1.0, 1.0]:
			var z: float = lane_shift + side * 7.0
			Art.box(self, Vector3(0, 0.12, z), Vector3(18.5, 0.18, 4.2), Color("8e9f78"))
			Art.box(self, Vector3(0, 2.35, z), Vector3(12.8, 4.3, 4.1), Color("f2eee2"))
			Art.box(self, Vector3(0, 4.6, z), Vector3(13.2, 0.25, 4.35), Color("39586a"))
			for window_x in [-4.4, -1.5, 1.5, 4.4]:
				Art.box(self, Vector3(window_x, 2.35, z + side * 2.08), Vector3(1.0, 1.25, 0.08), Color("7fabb4"))
		# Four edge piers leave the 2.8 m roadway clear; the bridge deck crosses overhead.
		for x in [-8.45, 8.45]:
			for side in [-1.0, 1.0]:
				Art.box(self, Vector3(x, 2.0, lane_shift + side * 2.25), Vector3(0.62, 4.0, 0.62), Color("d7d7cd"))
		Art.box(self, Vector3(0, 4.15, lane_shift), Vector3(18.3, 0.9, 4.45), Color("d8d5c8"))
		Art.box(self, Vector3(0, 4.64, lane_shift), Vector3(18.4, 0.18, 4.55), Color("39586a"))
		Art.box(self, Vector3(-5.7, 0.24, lane_shift - 7.1), Vector3(4.8, 0.22, 4.2), Color("666f72"))
		Art.box(self, Vector3(5.6, 0.22, lane_shift + 7.1), Vector3(4.5, 0.2, 3.5), Color("72b5c4"))
	else:
		for side in [-1.0, 1.0]:
			var x: float = lane_shift + side * 7.0
			Art.box(self, Vector3(x, 0.12, 0), Vector3(4.2, 0.18, 18.5), Color("8e9f78"))
			Art.box(self, Vector3(x, 2.35, 0), Vector3(4.1, 4.3, 12.8), Color("f2eee2"))
			Art.box(self, Vector3(x, 4.6, 0), Vector3(4.35, 0.25, 13.2), Color("39586a"))
			for window_z in [-4.4, -1.5, 1.5, 4.4]:
				Art.box(self, Vector3(x + side * 2.08, 2.35, window_z), Vector3(0.08, 1.25, 1.0), Color("7fabb4"))
		for z in [-8.45, 8.45]:
			for side in [-1.0, 1.0]:
				Art.box(self, Vector3(lane_shift + side * 2.25, 2.0, z), Vector3(0.62, 4.0, 0.62), Color("d7d7cd"))
		Art.box(self, Vector3(lane_shift, 4.15, 0), Vector3(4.45, 0.9, 18.3), Color("d8d5c8"))
		Art.box(self, Vector3(lane_shift, 4.64, 0), Vector3(4.55, 0.18, 18.4), Color("39586a"))
		Art.box(self, Vector3(lane_shift - 7.1, 0.24, -5.7), Vector3(4.2, 0.22, 4.8), Color("666f72"))
		Art.box(self, Vector3(lane_shift + 7.1, 0.22, 5.6), Vector3(3.5, 0.2, 4.5), Color("72b5c4"))

func hotel() -> void:
	# A compact resort hotel: lobby, stacked rooms, balconies and a lit sign.
	var tier := clampi(visual_level, 1, 3)
	var floors := 3 + tier * 2
	var height := 1.15 + tier * 0.18
	Art.box(self, Vector3(0, 0.12, 0), Vector3(8.7, 0.18, 8.7), Color("b8ad91"))
	Art.box(self, Vector3(0, 0.55, 0), Vector3(7.5, 0.75, 6.8), Color("d9d0bb"))
	for floor_index in range(floors):
		var y := 1.25 + floor_index * height
		var tone := Color("d17d68") if floor_index % 2 == 0 else Color("e6c19a")
		Art.box(self, Vector3(0, y, 0), Vector3(6.7, height - 0.08, 5.9), tone)
		for x in [-2.4, -0.8, 0.8, 2.4]:
			Art.box(self, Vector3(x, y, 3.02), Vector3(0.75, 0.42, 0.08), Color("77a9b5"))
			Art.box(self, Vector3(x, y, -3.02), Vector3(0.75, 0.42, 0.08), Color("77a9b5"))
	Art.box(self, Vector3(0, 1.6, 3.12), Vector3(3.0, 1.8, 0.18), Color("456d7d"))
	Art.box(self, Vector3(0, 0.72, 3.45), Vector3(5.2, 0.12, 1.1), Color("c5b28f"))
	Art.box(self, Vector3(0, 1.2 + floors * height, 0), Vector3(7.0, 0.22, 6.2), Color("527f91"))
	Art.box(self, Vector3(0, 1.2 + floors * height + 0.28, 0), Vector3(2.2, 0.18, 1.2), Color("f0c86c"))
	var tiers: Array = []
	for floor_index in range(floors):
		tiers.append({"center": Vector3(0, 1.25 + floor_index * height, 0), "size": Vector3(6.7, height - 0.08, 5.9), "floors": 1})
	Art.night_windows(self, tiers, 4, 17, 0.55)

func business_tower() -> void:
	# Keep the 12-floor silhouette while fitting on a standard 2x2 lot.
	scale = Vector3(0.48, 1.0, 0.48)
	Art.box(self, Vector3(0, 0.12, 0), Vector3(18.6, 0.18, 18.6), Color("a6a88f"))
	Art.box(self, Vector3(0, 0.55, 0), Vector3(13.4, 0.8, 13.4), Color("d5d0c0"))
	for floor_index in range(12):
		var y := 1.25 + floor_index * 1.16
		var taper := 1.0 - float(floor_index) * 0.018
		Art.box(self, Vector3(0, y, 0), Vector3(10.2 * taper, 1.08, 10.2 * taper), Color("527f91") if floor_index % 3 else Color("8eb7bd"))
		for side in [-1.0, 1.0]:
			Art.box(self, Vector3(side * 5.15 * taper, y, 0), Vector3(0.12, 0.85, 9.8 * taper), Color("c9e3df"))
	Art.box(self, Vector3(0, 15.4, 0), Vector3(5.8, 1.2, 5.8), Color("37566c"))
	var tower_tiers: Array = []
	for floor_index in range(12):
		var tier_taper := 1.0 - float(floor_index) * 0.018
		tower_tiers.append({"center": Vector3(0, 1.25 + floor_index * 1.16, 0), "size": Vector3(10.2 * tier_taper, 1.08, 10.2 * tier_taper), "floors": 1})
	Art.night_windows(self, tower_tiers, 4, 11, 0.5)
	for x in [-7.0, 7.0]:
		for z in [-7.0, 7.0]:
			Art.tree(self, Vector3(x, 0.1, z), 0.42, false, absi(roundi(x * 13 + z)))

var signal_bulbs: MultiMesh
var signal_bulb_transforms: Array[Transform3D] = []

func make_signals() -> void:
	signal_bulbs = MultiMesh.new()
	signal_bulbs.transform_format = MultiMesh.TRANSFORM_3D
	signal_bulbs.use_colors = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.3
	sphere.radial_segments = 8
	sphere.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	sphere.material = material
	signal_bulbs.mesh = sphere
	signal_bulbs.instance_count = 12
	var positions := [Vector3(-2.65, 0, 2.65), Vector3(2.65, 0, -2.65), Vector3(2.65, 0, 2.65), Vector3(-2.65, 0, -2.65)]
	var rotations := [-PI / 2, PI / 2, 0.0, PI]
	for i in range(4):
		var pole := Node3D.new()
		pole.name = "SignalPole%d" % i
		add_child(pole)
		pole.position = positions[i]
		pole.rotation.y = rotations[i]
		Art.cylinder(pole, Vector3(0, 1.8, 0), 0.08, 3.6, Color("93999d"))
		Art.box(pole, Vector3(0, 3.6, 0), Vector3(0.48, 1.2, 0.36), Color("858b90"))
		for lamp in range(3):
			var point: Vector3 = pole.transform * Vector3(0, 3.94 - lamp * 0.34, 0.22)
			var bulb_transform := Transform3D(Basis(), point)
			signal_bulb_transforms.append(bulb_transform)
			signal_bulbs.set_instance_transform(i * 3 + lamp, bulb_transform)
	var display := MultiMeshInstance3D.new()
	display.multimesh = signal_bulbs
	add_child(display)
	set_signal_states("red", "red")

func configure_signal_links(links: Array[Vector2i]) -> void:
	if visual_type != "traffic_signal" or signal_bulbs == null or links.size() >= 4:
		return
	var active_poles := [true, true, true, true]
	var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for direction in directions:
		if direction in links:
			continue
		var hidden: Array[int] = []
		if direction == Vector2i.LEFT:
			hidden = [0, 3]
		elif direction == Vector2i.RIGHT:
			hidden = [1, 2]
		elif direction == Vector2i.UP:
			hidden = [1, 3]
		else:
			hidden = [0, 2]
		for pole_index in hidden:
			active_poles[pole_index] = false
	for pole_index in range(4):
		var pole := get_node_or_null("SignalPole%d" % pole_index) as Node3D
		if pole != null:
			pole.visible = bool(active_poles[pole_index])
		for lamp in range(3):
			var bulb_index := pole_index * 3 + lamp
			var transform := signal_bulb_transforms[bulb_index]
			if not bool(active_poles[pole_index]):
				transform.basis = Basis().scaled(Vector3.ZERO)
			signal_bulbs.set_instance_transform(bulb_index, transform)

func set_signal_states(horizontal: String, vertical: String) -> void:
	if signal_bulbs == null:
		return
	var colors := [Color("f34c41"), Color("ffbd3e"), Color("5eec78")]
	var names := ["red", "yellow", "green"]
	for i in range(12):
		var active := horizontal if i < 6 else vertical
		signal_bulbs.set_instance_color(i, colors[i % 3] if active == names[i % 3] else Color("253335"))

func civilian_vehicle(bus: bool, seed_value: int) -> void:
	var colors := [Color("76a5bc"), Color("d37952"), Color("e4dfc7"), Color("dfb458"), Color("839aa0")]
	var color: Color = Color("e4b455") if bus else colors[seed_value % colors.size()]
	if bus:
		Art.box(self, Vector3(0, 1.1, 0), Vector3(1.7, 1.7, 4.6), color)
		Art.box(self, Vector3(0, 1.9, 0), Vector3(1.74, 0.18, 4.65), Color("f1e9d3"))
		Art.box(self, Vector3(0, 1.45, 2.33), Vector3(1.5, 0.7, 0.04), Color("557d8a"))
		for x in [-0.86, 0.86]:
			for z in [-1.7, -0.8, 0.1, 1.0]:
				Art.box(self, Vector3(x, 1.45, z), Vector3(0.03, 0.65, 0.75), Color("557d8a"))
		Art.box(self, Vector3(-0.87, 0.85, 1.8), Vector3(0.03, 1.5, 0.55), Color("486d79"))
		Art.box(self, Vector3(0, 1.95, 0.4), Vector3(1.1, 0.22, 1.4), Color("d4d7ca"))
	else:
		Art.box(self, Vector3(0, 0.55, 0), Vector3(1.4, 0.6, 2.5), color)
		Art.box(self, Vector3(0, 1, -0.2), Vector3(1.25, 0.55, 1.35), color.lightened(0.1))
		Art.box(self, Vector3(0, 1.02, 0.5), Vector3(1.05, 0.37, 0.03), Color("aac4c5"))
	add_vehicle_lights(0.58 if bus else 0.48, 2.3 if bus else 1.22, 0.66 if bus else 0.62, -2.28 if bus else -1.22)
	for x in [-0.85 if bus else -0.73, 0.85 if bus else 0.73]:
		for z in [-1.5 if bus else -0.8, 1.5 if bus else 0.8]:
			var wheel := Art.cylinder(self, Vector3(x, 0.3, z), 0.3, 0.15, Color("3f4c4d"), 1, 10)
			wheel.rotation.z = PI / 2

func delivery_truck() -> void:
	# Closed cargo box is taller than the cab, with distinct roof and side panels.
	Art.box(self, Vector3(0, 0.62, -0.48), Vector3(1.62, 0.9, 2.65), Color("3f555a"))
	var cargo_box := Art.box(self, Vector3(0, 1.55, -0.55), Vector3(1.72, 1.75, 2.55), Color("d9e0d8"))
	cargo_box.set_meta("batch_feature", "DeliveryCargoBox")
	delivery_cargo_height = 1.75
	Art.box(self, Vector3(0, 2.44, -0.55), Vector3(1.76, 0.09, 2.60), Color("bcc9c5"))
	Art.box(self, Vector3(-0.87, 1.55, -0.55), Vector3(0.06, 1.62, 2.43), Color("bfcac4"))
	Art.box(self, Vector3(0.87, 1.55, -0.55), Vector3(0.06, 1.62, 2.43), Color("bfcac4"))
	Art.box(self, Vector3(0, 1.55, -1.84), Vector3(1.62, 1.62, 0.06), Color("aebcb7"))
	var cab := Art.box(self, Vector3(0, 1.02, 0.92), Vector3(1.48, 1.15, 1.0), Color("4a7c86"))
	cab.set_meta("batch_feature", "DeliveryCab")
	delivery_cab_height = 1.15
	Art.box(self, Vector3(0, 1.22, 1.46), Vector3(1.18, 0.62, 0.06), Color("9fc7ca"))
	add_vehicle_lights(0.52, 1.49, 0.72, -1.8)
	for x in [-0.78, 0.78]:
		for z in [-1.38, 1.12]:
			var wheel := Art.cylinder(self, Vector3(x, 0.34, z), 0.34, 0.18, Color("374345"), 1, 10)
			wheel.rotation.z = PI / 2

func bus_stop() -> void:
	# Парные платформы для обоих направлений, за пределами проезжей части.
	for side in [-1, 1]:
		var platform := Node3D.new()
		add_child(platform)
		platform.position.x = side * 2.48
		Art.box(platform, Vector3(0, 0.06, 0), Vector3(0.65, 0.12, 4.8), Color("e3d9be"))
		for z in [-1.6, 1.6]:
			Art.box(platform, Vector3(side * 0.15, 1.25, z), Vector3(0.08, 2.5, 0.08), Color("677f84"))
		Art.box(platform, Vector3(0, 2.5, 0), Vector3(0.9, 0.16, 4), Color("6c9ca8"))
		Art.box(platform, Vector3(0, 0.7, 0), Vector3(0.45, 0.12, 2.4), Color("ad9978"))
		Art.box(platform, Vector3(0, 2, 2.1), Vector3(0.65, 0.8, 0.12), Color("328cb8"))

func bridge() -> void:
	# The saved bridge footprint remains a passable 2x2 road surface. The deck
	# spans the full two-cell river width and carries both roadway and sidewalks.
	Art.box(self, Vector3(0, 0.28, 0), Vector3(9.55, 0.38, 7.2), Color("70777a"))
	for sidewalk_z in [-3.05, 3.05]:
		Art.box(self, Vector3(0, 0.53, sidewalk_z), Vector3(9.55, 0.22, 0.92), Color("c9c2ad"))
	for side in [-1.0, 1.0]:
		Art.box(self, Vector3(0, 0.75, side * 3.7), Vector3(9.55, 0.55, 0.28), Color("d7d0bb"))
		for x in [-3.6, -1.8, 0.0, 1.8, 3.6]:
			Art.box(self, Vector3(x, 1.25, side * 3.7), Vector3(0.16, 1.2, 0.16), Color("56636a"))
	for x in [-3.7, -1.85, 0.0, 1.85, 3.7]:
		Art.box(self, Vector3(x, 0.5, 0), Vector3(0.92, 0.04, 0.10), Color("e7dfc5"))

func energy_leisure_building(kind: String) -> void:
	Art.box(self, Vector3(0, 0.1, 0), Vector3(8.4, 0.2, 8.4), Color("9aa096"))
	match kind:
		"wind_turbine":
			Art.cylinder(self, Vector3(0, 4.6, 0), 0.35, 9.0, Color("e8ecef"), 0.6)
			Art.box(self, Vector3(0, 9.3, 0.4), Vector3(0.9, 0.9, 1.6), Color("d5dade"))
			wind_rotor = Node3D.new()
			wind_rotor.position = Vector3(0, 9.3, 1.3)
			add_child(wind_rotor)
			for angle in [0.0, 120.0, 240.0]:
				var blade := Node3D.new()
				blade.rotation_degrees.z = angle
				wind_rotor.add_child(blade)
				var blade_mesh := Art.box(blade, Vector3(0, 2.2, 0), Vector3(0.28, 4.4, 0.08), Color("f4f6f7"))
				blade_mesh.set_meta("dynamic", true)
			var wind_hub := Art.sphere(wind_rotor, Vector3(0, 0, 0.1), 0.35, Color("d5dade"))
			wind_hub.set_meta("dynamic", true)
			set_process(true)
		"solar_panel":
			for x in [-2.4, 0.0, 2.4]:
				for z in [-1.8, 1.8]:
					var panel := Node3D.new()
					panel.position = Vector3(x, 1.1, z)
					panel.rotation_degrees.x = -25
					add_child(panel)
					Art.box(panel, Vector3.ZERO, Vector3(2.1, 0.12, 2.6), Color("27456b"))
					Art.box(self, Vector3(x, 0.55, z), Vector3(0.18, 1.0, 0.18), Color("777d82"))
		"power_plant":
			Art.box(self, Vector3(-1.2, 2.2, 1.2), Vector3(5.6, 4.0, 4.4), Color("e2d9ca"))
			Art.box(self, Vector3(-1.2, 4.3, 1.2), Vector3(5.9, 0.4, 4.7), Color("8fa6b3"))
			Art.box(self, Vector3(-1.2, 2.7, 3.42), Vector3(4.8, 0.9, 0.1), Color("7fb6d6"))
			Art.box(self, Vector3(-1.2, 1.0, 3.42), Vector3(1.6, 1.8, 0.1), Color("5d6f7c"))
			# chimney with a red band
			Art.cylinder(self, Vector3(2.6, 4.6, -1.8), 0.9, 9.0, Color("d4d8dc"), 0.8)
			Art.cylinder(self, Vector3(2.6, 7.6, -1.8), 0.88, 0.7, Color("c9534a"), 0.95)
			Art.cylinder(self, Vector3(2.6, 9.4, -1.8), 0.95, 0.5, Color("c9534a"))
			# cooling block
			Art.box(self, Vector3(2.9, 1.3, 2.4), Vector3(2.4, 2.6, 2.4), Color("b9c7cf"))
			Art.box(self, Vector3(2.9, 2.7, 2.4), Vector3(2.6, 0.2, 2.6), Color("8fa6b3"))
			# transformer blocks with insulators: the part that sparks when it fails
			for x in [-3.5, 0.5]:
				Art.box(self, Vector3(x, 0.9, 4.05), Vector3(1.6, 1.8, 1.3), Color("6f879a"))
				Art.box(self, Vector3(x, 1.9, 4.05), Vector3(1.8, 0.2, 1.5), Color("94a9b8"))
				for dx in [-0.45, 0.0, 0.45]:
					Art.cylinder(self, Vector3(x + dx, 2.4, 4.05), 0.12, 0.9, Color("f2efe6"))
		"bus_depot":
			# garage hall with three bays, a coloured stripe and a parked bus
			Art.box(self, Vector3(0, 1.9, -1.2), Vector3(8.4, 3.6, 4.6), Color("e9e4d6"))
			Art.box(self, Vector3(0, 3.85, -1.2), Vector3(8.8, 0.35, 5.0), Color("5f8fb3"))
			Art.box(self, Vector3(0, 3.2, 1.12), Vector3(8.4, 0.5, 0.1), Color("2f8fd8"))
			for x in [-2.7, 0.0, 2.7]:
				Art.box(self, Vector3(x, 1.4, 1.14), Vector3(2.3, 2.6, 0.12), Color("4a5963"))
				Art.box(self, Vector3(x, 2.3, 1.2), Vector3(2.0, 0.12, 0.05), Color("9fb3c0"))
			Art.box(self, Vector3(0, 0.1, 3.1), Vector3(9.0, 0.12, 3.0), Color("575c60"))
			# the bus waiting in front
			Art.box(self, Vector3(0.0, 1.05, 3.2), Vector3(5.2, 1.5, 1.8), Color("f0b83a"))
			Art.box(self, Vector3(0.0, 1.4, 3.2), Vector3(4.9, 0.55, 1.84), Color("3a4f63"))
			Art.box(self, Vector3(0.0, 0.62, 3.2), Vector3(5.3, 0.12, 1.85), Color("c0392b"))
			for x in [-1.6, 1.6]:
				Art.cylinder(self, Vector3(x, 0.45, 2.2), 0.45, 0.3, Color("202428"))
			Art.box(self, Vector3(-3.6, 4.6, 1.1), Vector3(1.8, 0.7, 0.15), Color("2f8fd8"))
		"heat_plant":
			Art.box(self, Vector3(-1.0, 1.9, 1.0), Vector3(6.2, 3.4, 4.6), Color("b0795b"))
			Art.box(self, Vector3(-1.0, 3.8, 1.0), Vector3(6.5, 0.4, 4.9), Color("5c4b44"))
			Art.box(self, Vector3(-1.0, 1.3, 3.34), Vector3(2.0, 2.2, 0.12), Color("4a3a33"))
			for x in [2.4, 4.0]:
				Art.cylinder(self, Vector3(x, 4.2, -2.0), 0.7, 8.2, Color("c9c1b8"), 0.8)
				Art.cylinder(self, Vector3(x, 8.4, -2.0), 0.78, 0.5, Color("c4572f"))
				var steam := Art.glow(self, Vector3(x, 9.2, -2.0), Vector3(0.9, 0.5, 0.9), Color("ffb36b"), 0.55)
			Art.glow(self, Vector3(-1.0, 1.7, 3.36), Vector3(1.4, 0.9, 0.05), Color("ff9a4a"), 0.9)
			Art.night_windows(self, [{"center": Vector3(-1.0, 1.9, 1.0), "size": Vector3(6.2, 3.4, 4.6), "floors": 1}], 3, 61, 0.7)
		"battery":
			for x in [-2.4, 0.0, 2.4]:
				Art.cylinder(self, Vector3(x, 1.9, 0), 1.0, 3.4, Color("5f8f6d"))
				Art.cylinder(self, Vector3(x, 3.75, 0), 0.4, 0.3, Color("d8d8c8"))
			Art.box(self, Vector3(0, 0.7, 2.8), Vector3(6.4, 1.0, 1.4), Color("6a7075"))
		"fitness_club":
			Art.box(self, Vector3(0, 1.8, 0), Vector3(6.8, 3.4, 5.6), Color("6fa38e"))
			Art.box(self, Vector3(0, 3.7, 0), Vector3(7.2, 0.4, 6.0), Color("4a5d57"))
			Art.box(self, Vector3(0, 1.8, 2.82), Vector3(5.6, 1.8, 0.1), Color("bfe3e8"))
			Art.sign_text(self, Vector3(0, 3.0, 2.95), "FIT", 48)
			Art.night_windows(self, [{"center": Vector3(0, 1.8, 0), "size": Vector3(6.8, 3.4, 5.6), "floors": 1}], 4, 21, 0.9)
		"pizzeria":
			Art.box(self, Vector3(0, 1.7, 0), Vector3(6.0, 3.2, 5.2), Color("d96c4a"))
			Art.box(self, Vector3(0, 3.5, 0), Vector3(6.4, 0.4, 5.6), Color("5a3b30"))
			Art.box(self, Vector3(0, 1.4, 2.7), Vector3(4.2, 1.6, 0.1), Color("f6e6b8"))
			Art.cylinder(self, Vector3(2.2, 4.2, -1.0), 0.45, 1.6, Color("7a4a3a"))
			Art.sign_text(self, Vector3(0, 2.8, 2.85), "PIZZA", 44)
			Art.night_windows(self, [{"center": Vector3(0, 1.7, 0), "size": Vector3(6.0, 3.2, 5.2), "floors": 1}], 3, 22, 0.9)
		"theatre":
			Art.box(self, Vector3(0, 2.0, 0), Vector3(7.4, 3.8, 6.2), Color("d8cdb8"))
			Art.box(self, Vector3(0, 4.1, 0), Vector3(7.9, 0.5, 6.7), Color("8c3a45"))
			for x in [-2.6, -0.9, 0.9, 2.6]:
				Art.cylinder(self, Vector3(x, 1.9, 3.3), 0.3, 3.6, Color("f1ebdc"))
			Art.box(self, Vector3(0, 4.6, 3.3), Vector3(7.0, 0.5, 0.8), Color("8c3a45"))
			Art.sign_text(self, Vector3(0, 4.9, 3.75), "ТЕАТР", 44)
			Art.night_windows(self, [{"center": Vector3(0, 2.0, 0), "size": Vector3(7.4, 3.8, 6.2), "floors": 2}], 4, 23, 0.85)
		"aquapark":
			Art.box(self, Vector3(-1.4, 0.25, 1.0), Vector3(5.2, 0.3, 4.2), Color("5ec0d8"))
			Art.box(self, Vector3(2.8, 3.0, -1.6), Vector3(1.6, 5.8, 1.6), Color("e8c34e"))
			Art.box(self, Vector3(1.2, 4.6, -1.6), Vector3(3.6, 0.35, 1.0), Color("d9534f"))
			Art.box(self, Vector3(-0.2, 3.6, -1.6), Vector3(3.2, 0.35, 1.0), Color("4f9bd9"))
			Art.sphere(self, Vector3(-3.2, 1.4, -2.6), 0.9, Color("77b255"))
		"amusement_park":
			Art.cylinder(self, Vector3(-2.2, 4.5, 0), 0.25, 9.0, Color("8c9aa4"))
			Art.cylinder(self, Vector3(-2.2, 8.6, 0), 3.0, 0.3, Color("e0b84a"), 1.0, 20)
			for angle in range(0, 360, 60):
				var gondola := Node3D.new()
				gondola.position = Vector3(-2.2 + 3.0 * cos(deg_to_rad(angle)), 8.6 + 3.0 * sin(deg_to_rad(angle)), 0)
				add_child(gondola)
				Art.box(gondola, Vector3.ZERO, Vector3(0.8, 0.8, 0.8), Color("d9534f") if angle % 120 == 0 else Color("4f9bd9"))
			Art.box(self, Vector3(2.8, 1.5, 1.4), Vector3(2.6, 2.6, 2.6), Color("9b59b6"))
			Art.box(self, Vector3(2.8, 3.2, 1.4), Vector3(3.0, 0.5, 3.0), Color("f2c14e"))

var farm_animals: Array = []
var mill_blades: Node3D
var wind_rotor: Node3D

func farm_roof(center: Vector3, width: float, depth: float, rise: float, color: Color) -> void:
	# Gabled roof along X: two slopes plus triangular gable ends.
	var hw := width * 0.5 + 0.3
	var hd := depth * 0.5 + 0.3
	var a := center + Vector3(-hw, 0, -hd)
	var b := center + Vector3(hw, 0, -hd)
	var c := center + Vector3(hw, 0, hd)
	var d := center + Vector3(-hw, 0, hd)
	var r1 := center + Vector3(-hw, rise, 0)
	var r2 := center + Vector3(hw, rise, 0)
	Art.triangles(self, PackedVector3Array([a, b, r2, a, r2, r1, d, r1, r2, d, r2, c, a, r1, d, b, c, r2]), color)
	Art.triangles(self, PackedVector3Array([a, r1, d, r2, c, b, a, d, r1, b, r2, c]), color.darkened(0.12))

func farm_window(pos: Vector3, size_value := Vector3(0.9, 0.9, 0.1)) -> void:
	Art.box(self, pos, size_value, Color("f3ead2"))
	Art.box(self, pos + Vector3(0, 0, size_value.z * 0.5), Vector3(size_value.x - 0.2, size_value.y - 0.2, 0.05), Color("7ea6c4"))

func animal_texture(kind: String) -> ImageTexture:
	var img := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body := Color("f4f1ea")
	var spot := Color("2f2b28")
	var head := Color("3a3330")
	match kind:
		"cow":
			body = Color("f4f1ea"); spot = Color("3a3330"); head = Color("f0d9d0")
		"sheep":
			body = Color("fbfaf5"); spot = Color("e6e1d4"); head = Color("3a3330")
		"chicken":
			body = Color("f7f0e0"); spot = Color("d9482f"); head = Color("f7f0e0")
	if kind == "chicken":
		for x in range(4, 11):
			for y in range(4, 9):
				img.set_pixel(x, y, body)
		for x in range(10, 13):
			for y in range(2, 6):
				img.set_pixel(x, y, head)
		img.set_pixel(13, 4, Color("e8a33a"))
		img.set_pixel(11, 1, spot)
		img.set_pixel(12, 1, spot)
		img.set_pixel(5, 9, Color("e8a33a")); img.set_pixel(8, 9, Color("e8a33a"))
		img.set_pixel(3, 4, body); img.set_pixel(3, 5, body)
	else:
		for x in range(2, 12):
			for y in range(3, 9):
				img.set_pixel(x, y, body)
		for x in range(11, 15):
			for y in range(2, 7):
				img.set_pixel(x, y, head)
		img.set_pixel(13, 3, Color("101010"))
		for x in [3, 5, 9, 11]:
			img.set_pixel(x, 9, Color("4a3f38")); img.set_pixel(x, 10, Color("4a3f38"))
		for p in [Vector2i(4, 4), Vector2i(5, 4), Vector2i(8, 6), Vector2i(9, 6), Vector2i(9, 5), Vector2i(6, 7)]:
			img.set_pixelv(p, spot)
	return ImageTexture.create_from_image(img)

func add_farm_animal(kind: String, home: Vector3, area: float, seed_value: int) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = animal_texture(kind)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 0.07 if kind == "chicken" else 0.085
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = true
	sprite.position = home + Vector3(0, 0.55, 0)
	add_child(sprite)
	farm_animals.append({"node": sprite, "home": home, "area": area, "target": home, "wait": float(seed_value % 5) * 0.4, "phase": float(seed_value), "hop": 0.0, "kind": kind})

func animate_farm_animals(delta: float) -> void:
	for animal in farm_animals:
		var node: Sprite3D = animal.node
		var pos := node.position
		animal.phase += delta
		if animal.wait > 0.0:
			animal.wait -= delta
			# Grazing: a slow head-bob in place.
			node.position.y = 0.55 + absf(sin(animal.phase * 2.4)) * 0.03
			if animal.wait <= 0.0:
				var spread: float = animal.area
				animal.target = animal.home + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
			continue
		var flat := Vector3(animal.target.x - pos.x, 0, animal.target.z - pos.z)
		if flat.length() < 0.12:
			animal.wait = randf_range(1.5, 4.5)
			continue
		var speed := 1.1 if animal.kind == "chicken" else 0.6
		node.position += flat.normalized() * speed * delta
		node.position.y = 0.55 + absf(sin(animal.phase * (11.0 if animal.kind == "chicken" else 7.0))) * (0.12 if animal.kind == "chicken" else 0.06)
		if absf(flat.x) > 0.02:
			node.flip_h = flat.x < 0.0

func farm_building(kind: String) -> void:
	var soil := Color("9d875a") if kind in ["field", "pasture"] else Color("75945c")
	Art.box(self, Vector3(0, 0.06, 0), Vector3(8.8, 0.12, 8.8), soil)
	if kind == "field":
		# Furrows with green crop rows, a scarecrow and a haystack.
		for i in range(7):
			var x := -3.2 + i * 1.07
			Art.box(self, Vector3(x, 0.14, 0), Vector3(0.7, 0.14, 7.4), Color("7a5a35"))
			Art.box(self, Vector3(x, 0.34, 0), Vector3(0.36, 0.34, 7.2), Color("c6aa48") if i % 2 == 0 else Color("b8c14e"))
			for z in range(-3, 4):
				Art.sphere(self, Vector3(x, 0.52, z * 1.0), 0.2, Color("d8bb4f"))
		Art.cylinder(self, Vector3(3.9, 0.9, 3.9), 0.06, 1.8, Color("6b4a2b"))
		Art.box(self, Vector3(3.9, 1.5, 3.9), Vector3(1.1, 0.08, 0.08), Color("6b4a2b"))
		Art.sphere(self, Vector3(3.9, 1.95, 3.9), 0.22, Color("e5c46a"))
		Art.box(self, Vector3(3.9, 2.18, 3.9), Vector3(0.6, 0.06, 0.6), Color("8b6842"))
		Art.sphere(self, Vector3(-3.9, 0.5, -3.9), 0.7, Color("e0c25a"))
		return
	if kind == "pasture":
		for edge in [-4.0, 4.0]:
			for k in range(-4, 5):
				Art.box(self, Vector3(edge, 0.55, k * 0.95), Vector3(0.14, 1.0, 0.14), Color("6e4d2e"))
				Art.box(self, Vector3(k * 0.95, 0.55, edge), Vector3(0.14, 1.0, 0.14), Color("6e4d2e"))
			Art.box(self, Vector3(edge, 0.85, 0), Vector3(0.08, 0.1, 8.0), Color("8b6842"))
			Art.box(self, Vector3(edge, 0.5, 0), Vector3(0.08, 0.1, 8.0), Color("8b6842"))
			Art.box(self, Vector3(0, 0.85, edge), Vector3(8.0, 0.1, 0.08), Color("8b6842"))
			Art.box(self, Vector3(0, 0.5, edge), Vector3(8.0, 0.1, 0.08), Color("8b6842"))
		Art.box(self, Vector3(0, 0.1, 0), Vector3(8.0, 0.1, 8.0), Color("7fae56"))
		for tuft in [Vector3(-2.5, 0.2, 2.8), Vector3(2.9, 0.2, -2.6), Vector3(0.2, 0.2, -3.0)]:
			Art.sphere(self, tuft, 0.35, Color("5f9140"))
		Art.cylinder(self, Vector3(3.2, 0.3, 3.2), 0.8, 0.45, Color("6aa7c9"))
		for k in range(4):
			add_farm_animal("cow" if k < 2 else "sheep", Vector3(-2.0 + k * 1.3, 0, -1.5 + (k % 2) * 2.6), 2.2, k * 3 + 1)
		add_farm_animal("chicken", Vector3(-2.8, 0, 2.6), 1.4, 7)
		add_farm_animal("chicken", Vector3(2.6, 0, -2.8), 1.4, 11)
		set_process(true)
		return
	var wall := Color("a94f3f") if kind in ["barn", "livestock_yard"] else (Color("d9a867") if kind == "bakery" else Color("d0c29e"))
	var size := Vector3(6.8, 3.5, 5.8) if kind != "farm_warehouse" else Vector3(7.8, 3.2, 6.8)
	var roof_color := Color("594f49") if kind != "bakery" else Color("b0533a")
	Art.box(self, Vector3(0, 0.2, 0), Vector3(size.x + 0.5, 0.2, size.z + 0.5), Color("8d8a80"))
	Art.box(self, Vector3(0, size.y * 0.5 + 0.3, 0), size, wall)
	farm_roof(Vector3(0, size.y + 0.3, 0), size.x, size.z, 1.8, roof_color)
	Art.box(self, Vector3(0, 1.35, size.z * 0.5 + 0.03), Vector3(1.5, 2.4, 0.12), Color("5b4633"))
	if kind in ["barn", "livestock_yard", "farm_warehouse"]:
		# Big double door with white X braces, hay loft hatch.
		Art.box(self, Vector3(0, 1.55, size.z * 0.5 + 0.08), Vector3(2.6, 2.7, 0.12), Color("7a3a2f"))
		Art.box(self, Vector3(0, 1.55, size.z * 0.5 + 0.16), Vector3(0.12, 2.7, 0.06), Color("f3ead2"))
		var brace := Art.box(self, Vector3(0, 1.55, size.z * 0.5 + 0.17), Vector3(0.1, 3.3, 0.05), Color("f3ead2"))
		brace.rotation.z = 0.7
		var brace2 := Art.box(self, Vector3(0, 1.55, size.z * 0.5 + 0.17), Vector3(0.1, 3.3, 0.05), Color("f3ead2"))
		brace2.rotation.z = -0.7
		Art.box(self, Vector3(0, size.y + 0.9, size.z * 0.5 - 0.1), Vector3(1.1, 1.1, 0.1), Color("3b2a22"))
		farm_window(Vector3(-2.4, 2.1, size.z * 0.5 + 0.05))
		farm_window(Vector3(2.4, 2.1, size.z * 0.5 + 0.05))
		Art.box(self, Vector3(size.x * 0.5 + 0.1, 1.0, 0), Vector3(0.1, 1.2, 2.4), Color("f3ead2"))
	if kind == "barn":
		Art.cylinder(self, Vector3(size.x * 0.5 + 1.4, 3.0, -1.2), 0.9, 5.8, Color("c9ccd0"), 1.0, 16)
		Art.sphere(self, Vector3(size.x * 0.5 + 1.4, 6.0, -1.2), 0.9, Color("b3b7bc"))
	if kind == "livestock_yard":
		for k in range(-2, 3):
			Art.box(self, Vector3(k * 1.5, 0.5, size.z * 0.5 + 2.2), Vector3(0.12, 1.0, 0.12), Color("6e4d2e"))
		Art.box(self, Vector3(0, 0.9, size.z * 0.5 + 2.2), Vector3(6.0, 0.1, 0.08), Color("8b6842"))
		Art.box(self, Vector3(0, 0.5, size.z * 0.5 + 2.2), Vector3(6.0, 0.1, 0.08), Color("8b6842"))
		Art.box(self, Vector3(-2.0, 0.35, size.z * 0.5 + 1.2), Vector3(1.8, 0.4, 0.6), Color("8b6842"))
		add_farm_animal("cow", Vector3(-1.5, 0, size.z * 0.5 + 1.4), 0.9, 2)
		add_farm_animal("sheep", Vector3(1.6, 0, size.z * 0.5 + 1.4), 0.9, 5)
		add_farm_animal("chicken", Vector3(3.0, 0, size.z * 0.5 + 1.3), 0.7, 9)
		set_process(true)
	if kind == "farm_warehouse":
		for k in range(3):
			Art.box(self, Vector3(-2.4 + k * 0.95, 0.75, size.z * 0.5 + 0.9), Vector3(0.8, 0.8, 0.8), Color("c99b5a"))
		Art.box(self, Vector3(-1.9, 1.5, size.z * 0.5 + 0.9), Vector3(0.8, 0.7, 0.8), Color("d6ab68"))
		Art.cylinder(self, Vector3(3.0, 0.7, size.z * 0.5 + 0.9), 0.5, 0.9, Color("8aa5b8"))
	if kind == "bakery":
		var chimney := Vector3(-2.2, size.y + 1.9, -1.4)
		Art.box(self, chimney, Vector3(1.0, 2.6, 1.0), Color("7a4a3a"))
		Art.box(self, chimney + Vector3(0, 1.4, 0), Vector3(1.25, 0.2, 1.25), Color("5e3a2e"))
		Art.box(self, Vector3(2.0, 1.9, size.z * 0.5 + 0.1), Vector3(2.2, 1.0, 0.15), Color("e9b96a"))
		Art.box(self, Vector3(2.0, 1.2, size.z * 0.5 + 0.35), Vector3(2.4, 0.15, 0.7), Color("8b6842"))
		for k in range(3):
			Art.box(self, Vector3(1.3 + k * 0.7, 1.45, size.z * 0.5 + 0.35), Vector3(0.5, 0.25, 0.4), Color("d89a4a"))
		var awning := Art.box(self, Vector3(0, 3.0, size.z * 0.5 + 0.6), Vector3(5.6, 0.12, 1.4), Color("d9534f"))
		awning.rotation.x = 0.35
		for k in range(-2, 3):
			Art.box(self, Vector3(k * 1.12, 3.04, size.z * 0.5 + 0.62), Vector3(0.56, 0.13, 1.42), Color("fbf3e6"))
		Art.glow(self, Vector3(-2.4, 2.2, size.z * 0.5 + 0.12), Vector3(0.9, 0.9, 0.06), Color("ffcf7a"))
		farm_window(Vector3(-2.4, 2.2, size.z * 0.5 + 0.05))
	if kind == "mill":
		Art.cylinder(self, Vector3(0, 5.0, 0), 1.05, 3.0, Color("d8cfb2"))
		mill_blades = Node3D.new()
		mill_blades.position = Vector3(0, 5.2, size.z * 0.5 + 0.6)
		add_child(mill_blades)
		for rot in [0.0, PI * 0.5]:
			var blade := Art.box(mill_blades, Vector3.ZERO, Vector3(0.38, 5.0, 0.12), Color("eee5cb"))
			blade.rotation.z = rot
			blade.set_meta("dynamic", true)
			var slat := Art.box(mill_blades, Vector3.ZERO, Vector3(1.2, 4.4, 0.06), Color("f6efd9"))
			slat.rotation.z = rot
			slat.position = Vector3(0, 0, 0.06)
			slat.set_meta("dynamic", true)
		var hub := Art.sphere(mill_blades, Vector3(0, 0, 0.1), 0.3, Color("5b4633"))
		hub.set_meta("dynamic", true)
		for k in range(3):
			Art.box(self, Vector3(-2.6 + k * 0.75, 0.6, size.z * 0.5 + 0.8), Vector3(0.6, 0.9, 0.6), Color("f1ead4"))
		farm_window(Vector3(2.4, 2.1, size.z * 0.5 + 0.05))
		set_process(true)
	if kind in ["barn", "mill", "bakery", "farm_warehouse", "livestock_yard"]:
		Art.night_windows(self, [{"center": Vector3(0, size.y * 0.5 + 0.3, 0), "size": size, "floors": 2}], 3, 41, 0.35)
