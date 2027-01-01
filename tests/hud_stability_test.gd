extends SceneTree

var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func snapshot(scene: Node) -> Dictionary:
	var result := {}
	for name in ["day_panel", "budget_card", "rating_card", "audio_button", "energy_panel", "state_button", "orders_button", "boosts_button", "hud_toggle_button"]:
		var node := scene.get(name) as Control
		if node != null:
			result[name] = Rect2(node.global_position, node.size)
	return result

func run() -> void:
	root.size = Vector2i(540, 1200)
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://hud_test_startup.json"
	root.add_child(scene)
	for i in 6:
		await process_frame
	scene.set_process(false)
	var before := snapshot(scene)
	check(before.size() >= 8, "HUD cells exist (%d)" % before.size())
	# The cell above and below share a column, so both rows must be identical.
	var columns := [["day_panel", "energy_panel"], ["budget_card", "state_button"], ["rating_card", "orders_button"], ["audio_button", "boosts_button"]]
	for pair in columns:
		var top: Rect2 = before[pair[0]]
		var bottom: Rect2 = before[pair[1]]
		check(absf(top.size.x - bottom.size.x) < 1.0 and absf(top.size.y - bottom.size.y) < 1.0, "%s and %s have the same size (%s vs %s)" % [pair[0], pair[1], str(top.size), str(bottom.size)])
		check(absf(top.position.x - bottom.position.x) < 1.0, "%s and %s line up" % [pair[0], pair[1]])
	check(absf((before["day_panel"] as Rect2).size.y - (before["boosts_button"] as Rect2).size.y) < 1.0, "Every HUD cell has the same height")
	var screen_rect := Rect2(Vector2.ZERO, Vector2(540, 1200))
	for name in before:
		check(screen_rect.encloses(before[name] as Rect2), "%s stays on screen" % name)
	# Open and close every window that hides the HUD; it must come back unchanged.
	var openers := ["open_boosts_sheet", "open_crystal_info", "open_crystal_shop", "open_art_collection", "open_catalog", "open_district_status"]
	for opener in openers:
		if scene.has_method(opener):
			scene.call(opener)
			for i in 3:
				await process_frame
			scene.close_sheet()
			for i in 6:
				await process_frame
			var after := snapshot(scene)
			for name in before:
				var a: Rect2 = before[name]
				var b: Rect2 = after[name]
				check(a.position.distance_to(b.position) < 1.5 and a.size.distance_to(b.size) < 1.5, "%s unchanged after %s (%s -> %s)" % [name, opener, str(a), str(b)])
	print("hud_stability_test failures=", failures)
	quit(1 if failures > 0 else 0)
