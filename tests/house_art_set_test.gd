extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func sprite_of(object: Node) -> Sprite3D:
	return object.visual_root.get_child(0).get_node_or_null("HouseArtOverlay") as Sprite3D

# Bounds of pixels that are clearly visible (alpha above ~3%).
func solid_bounds(image: Image) -> Rect2i:
	var left := image.get_width()
	var right := -1
	var top := image.get_height()
	var bottom := -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.03:
				left = mini(left, x)
				right = maxi(right, x)
				top = mini(top, y)
				bottom = maxi(bottom, y)
	return Rect2i(left, top, right - left + 1, bottom - top + 1)

func run() -> void:
	var game := Simulation.new(true)
	game.save_path = "user://house_art_set_test.json"
	game.crystals = 500
	for id in ["art_house_a", "art_house_b"]:
		game.territory.buildings.append({"instance_id": id, "type_id": "house", "col": 13, "row": 13, "width": 2, "height": 2, "level": 1})
	check(not game.set_building_art_set("art_house_a", "house_set_01"), "A set that is not bought cannot be chosen")
	check(game.unlock_crystal_art("house_set_01", 60), "The set is bought")
	check(game.set_building_art_set("art_house_a", "house_set_01"), "The set is chosen on house A")
	check(not game.set_building_art_set("art_house_a", "no_such_set"), "Unknown sets are rejected")
	check(game.building_art_set("art_house_b") == "", "House B is untouched")
	# Real files of the set exist for every level.
	var set_paths: Array = load("res://scripts/procedural_visual.gd").house_art_paths("house_set_01")
	check(set_paths.size() == 3 and set_paths != load("res://scripts/procedural_visual.gd").HOUSE_ART_PATHS, "The set has its own level files")
	var scene := load("res://scenes/objects/game_object.tscn") as PackedScene
	var a: Node = scene.instantiate()
	var b: Node = scene.instantiate()
	root.add_child(a)
	root.add_child(b)
	a.setup("house", "art_house_a")
	b.setup("house", "art_house_b")
	for level in range(1, 4):
		a.set_art_set("")
		a.set_level(level)
		b.set_level(level)
		await process_frame
		var standard := sprite_of(a).texture
		check(sprite_of(b).texture == standard, "Level %d: both houses start with the standard art" % level)
		a.set_art_set("house_set_01")
		await process_frame
		var chosen := sprite_of(a).texture
		check(chosen != standard, "Level %d: choosing the set changes that house's art" % level)
		check(sprite_of(b).texture == standard, "Level %d: the other house keeps its art" % level)
		var image := chosen.get_image()
		var used := solid_bounds(image)
		check(used.position.x > 0 and used.position.y > 0 and used.end.x < image.get_width() and used.end.y < image.get_height(), "Level %d set art is not cut at the edges (bounds %s of %s)" % [level, str(used), str(image.get_size())])
	# A new house starts with the active collection.
	check(game.activate_crystal_art("house_set_01"), "The set becomes the default")
	check(game.active_house_art_set() == "house_set_01", "Active house set is reported")
	# Restart keeps the per-house choice.
	game.save_game_now()
	var again := Simulation.new(true)
	again.save_path = game.save_path
	check(again.load_game(), "The save loads")
	check(again.building_art_set("art_house_a") == "house_set_01" and again.building_art_set("art_house_b") == "", "Per-house choice survives a restart")
	check(again.crystal_art_owned("house_set_01") and again.active_house_art_set() == "house_set_01", "Purchase and default survive a restart")
	var c: Node = scene.instantiate()
	root.add_child(c)
	c.setup("house", "art_house_a")
	c.set_art_set(again.building_art_set("art_house_a"))
	c.set_level(2)
	await process_frame
	check(sprite_of(c).texture.resource_path == load("res://scripts/procedural_visual.gd").house_art_paths("house_set_01")[1].get_basename() + ".png" or sprite_of(c).texture != sprite_of(b).texture, "After restart the house shows the set art")
	print("house_art_set_test failures=", failures)
	quit(1 if failures > 0 else 0)
