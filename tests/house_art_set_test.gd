extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := Simulation.new(true)
	game.save_path = "user://house_art_set_test.json"
	game.crystals = 500
	var house := {"instance_id": "art_test_house", "type_id": "house", "col": 13, "row": 13, "width": 2, "height": 2, "level": 1}
	game.territory.buildings.append(house)
	check(not game.set_building_art_set("art_test_house", "house_set_01"), "A set that is not bought cannot be chosen")
	check(game.unlock_crystal_art("house_set_01", 60), "The house set can be bought with crystals")
	check(game.set_building_art_set("art_test_house", "house_set_01"), "The bought set can be chosen")
	check(game.building_art_set("art_test_house") == "house_set_01", "The choice is stored on the building")
	check(not game.set_building_art_set("art_test_house", "no_such_set"), "Unknown sets are rejected")
	game.save_game_now()
	var again := Simulation.new(true)
	again.save_path = game.save_path
	check(again.load_game(), "The save loads")
	check(again.crystal_art_owned("house_set_01"), "The purchase survives a restart")
	check(again.building_art_set("art_test_house") == "house_set_01", "The chosen set survives a restart")
	var scene := load("res://scenes/objects/game_object.tscn") as PackedScene
	check(scene != null, "Game object scene loads")
	for set_id in ["", "house_set_01"]:
		for level in range(1, 4):
			var object: Node = scene.instantiate()
			root.add_child(object)
			object.setup("house", "visual_test_%s_%d" % [set_id, level])
			object.art_set = set_id
			object.set_level(level)
			object.set_art_set(set_id)
			await process_frame
			var visual: Node = object.visual_root.get_child(0)
			var sprite := visual.get_node_or_null("HouseArtOverlay") as Sprite3D
			check(sprite != null, "Level %d (set '%s') shows the art, not the procedural house" % [level, set_id])
			if sprite != null:
				var image := sprite.texture.get_image()
				var rect := image.get_used_rect()
				var half_w := float(sprite.texture.get_width()) * 0.5
				var half_h := float(sprite.texture.get_height()) * 0.5
				var bottom_y := sprite.position.y + (half_h - float(rect.end.y)) * sprite.pixel_size * sprite.scale.y
				var left_x := (float(rect.position.x) - half_w) * sprite.pixel_size
				var right_x := (float(rect.end.x) - half_w) * sprite.pixel_size
				print("level ", level, " set '", set_id, "' bottom_y=", snappedf(bottom_y, 0.01), " x=[", snappedf(left_x, 0.01), ",", snappedf(right_x, 0.01), "]")
				check(rect.position.x > 0 and rect.end.x < image.get_width(), "Level %d art is not cut at the left or right edge" % level)
				check(rect.end.y < image.get_height(), "Level %d art is not cut at the bottom edge" % level)
				check(left_x > -8.0 and right_x < 8.0, "Level %d art fits the lot width" % level)
			object.queue_free()
	var a := Simulation.new(true)
	check(a.building_art_set("nope") == "", "Unknown buildings have no set")
	print("house_art_set_test failures=", failures)
	quit(1 if failures > 0 else 0)
