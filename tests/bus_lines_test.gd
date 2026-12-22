extends SceneTree

func _initialize() -> void:
	var game = preload("res://scripts/simulation.gd").new()
	game.save_path = "user://bus_lines_test.json"
	game.start_empty_city()
	game.campaign_stage = 8
	game.budget = 5000
	for col in range(15, 27):
		game.territory.cells[18][col] = "road"
	var failures := 0
	var checks := func(ok: bool, text: String) -> void:
		if not ok:
			print("FAIL ", text)
			failures += 1
	checks.call(not game.can_add_line(), "no extra line without depot")
	game.territory.buildings.append({"type_id": "bus_depot", "instance_id": "bd1", "col": 30, "row": 30, "width": 2, "height": 2, "level": 1})
	checks.call(game.max_lines() == 3 and game.can_add_line(), "depot opens two more lines")
	checks.call(game.add_line() == 1, "line 2 created")
	for col in [18, 20, 22, 24]:
		checks.call(game.place_stop(Vector2i(col, 18), 1), "stop %d on line 2" % col)
	checks.call(game.line_at(1).stops.size() == 4, "line 2 has 4 stops")
	checks.call(game.place_stop(Vector2i(18, 18), 0), "same cell allowed on another line")
	checks.call(not game.valid_stop_cell(Vector2i(18, 18), -1, 1), "duplicate stop on same line rejected")
	checks.call(game.start_transit(1), "line 2 starts")
	var line = game.line_at(1)
	var before: int = game.budget
	game.territory.buildings.append({"type_id": "cafe", "instance_id": "c1", "col": 24, "row": 20, "width": 2, "height": 2, "level": 1})
	for i in 4000:
		line.tick_free(0.1, game.territory)
	checks.call(line.trips >= 2, "bus completes trips: %d" % line.trips)
	game.collect_transit_fares()
	checks.call(line.trip_events == 0, "fares collected")
	var data: Dictionary = game.transit_lines()[1].data()
	var restored := preload("res://scripts/transit.gd").new()
	checks.call(restored.restore(data) and restored.stops.size() == 4, "line round-trips through save data")
	checks.call(game.remove_line(1) and game.extra_lines.is_empty(), "line closes")
	print("BUS LINES CHECKS: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures > 0 else 0)
