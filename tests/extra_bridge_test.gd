extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := Simulation.new(false)
	game.save_path = "user://extra_bridge_%s.json" % str(Time.get_ticks_usec())
	game.start_empty_city()
	game.campaign_stage = 11
	game.territory.set_expansion_level(11)
	var t = game.territory
	var site: Vector2i = t.bridge_site
	check(t.place_bridge(site.x, site.y), "first bridge")
	check(not t.place_bridge(site.x, site.y), "same site cannot be rebuilt")
	# Find a second crossing row: bank road must exist on the west side.
	var row := site.y + 4
	for cx in range(t.river_cols.x - 1, t.river_cols.x):
		for ry in range(site.y + 3, site.y + 7):
			if t.state_at(cx, ry) in ["forest", "free"]:
				t.cells[ry][cx] = "road"
	for ry in range(site.y, site.y + 7):
		if t.state_at(t.river_cols.x - 1, ry) == "road" or ry == site.y + 4:
			t.cells[ry][t.river_cols.x - 1] = "road"
	check(t.placement_reason(t.river_cols.x, row, "bridge") == "" or not t.connected_road(t.river_cols.x - 1, row), "reason consistent")
	if t.connected_road(t.river_cols.x - 1, row):
		check(t.place_bridge(t.river_cols.x, row), "second bridge built")
		check(t.is_bridge_road_cell(t.river_cols.x, row), "second bridge row is a bridge road")
		check(t.state_at(t.river_cols.y + 1, row) == "road", "east landing is road")
		var data: Dictionary = t.to_dict() if t.has_method("to_dict") else {}
		check(t.buildings.size() >= 2, "two bridge entries")
	check(not t.place_bridge(t.river_cols.x, site.y + 1), "adjacent row refused")
	print("EXTRA BRIDGE: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures > 0 else 0)
