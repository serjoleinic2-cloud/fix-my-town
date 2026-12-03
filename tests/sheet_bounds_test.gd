extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")

var failures: int = 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func inside(scene: Node, label: String) -> void:
	check(scene.sheet.visible, "%s is open" % label)
	var rect: Rect2 = scene.sheet.get_global_rect()
	var view: Vector2 = scene.screen.size
	overflow_x(scene.sheet, rect.end.x, label)
	check(rect.position.y >= -0.5 and rect.end.y <= view.y + 0.5 and rect.position.x >= -0.5 and rect.end.x <= view.x + 0.5, "%s stays on screen: %s in %s" % [label, rect, view])

func overflow_x(node: Node, limit: float, label: String) -> void:
	for child in node.get_children():
		if child is Control and child.is_visible_in_tree():
			var r: Rect2 = child.get_global_rect()
			if r.end.x > limit + 1.0 and r.size.x > 1.0:
				check(false, "%s: %s %s sticks out right (%s > %s) text=%s" % [label, child.get_class(), child.name, r.end.x, limit, str(child.get("text"))])
		overflow_x(child, limit, label)

func run() -> void:
	for resolution: Vector2i in [Vector2i(540, 1200), Vector2i(360, 800)]:
		var viewport := SubViewport.new()
		viewport.size = resolution
		viewport.size_2d_override = Vector2i(540, roundi(540.0 * resolution.y / resolution.x))
		viewport.size_2d_override_stretch = true
		root.add_child(viewport)
		var scene = load("res://main.tscn").instantiate()
		scene.game.save_path = "user://test_bounds.json"
		scene.settings_path = "user://test_bounds_graphics.json"
		viewport.add_child(scene)
		scene.set_process(false)
		await process_frame
		scene.game.language = "ru"
		scene.game.budget = 999999
		for variant in ["ru_partial", "en_partial", "ru_done", "en_done"]:
			scene.game.language = "ru" if variant.begins_with("ru") else "en"
			for location_id: String in scene.game.external_locations.DEFINITIONS:
				scene.game.external_locations.build_road(location_id)
				if variant.ends_with("done"):
					var count: int = scene.game.external_locations.module_count(location_id)
					for index in range(count):
						scene.game.external_locations.build_module(location_id, index)
				scene.game.external_locations.start_event(location_id)
				scene.open_region_sheet(location_id)
				await process_frame
				await process_frame
				inside(scene, "Region sheet %s %s at %s" % [location_id, variant, resolution])
				scene.close_sheet() if scene.has_method("close_sheet") else null
		scene.open_boosts_sheet()
		await process_frame
		inside(scene, "Boosts sheet at %s" % resolution)
		scene.open_orders_sheet()
		await process_frame
		inside(scene, "Orders at %s" % resolution)
		viewport.queue_free()
		await process_frame
	print("SHEET BOUNDS: ", "PASS" if failures == 0 else "FAIL")
	quit(failures)
