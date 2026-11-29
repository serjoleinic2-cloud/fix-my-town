extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures: int = 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var game := Simulation.new(true)
	game.save_path = "user://regional_events_test.json"
	game.budget = 90000
	game.campaign_stage = 12
	check(game.external_locations.tick_events(10000.0) == "", "No event before anything is built")
	check(game.region_build_road("farm_campus") == "ok", "road")
	check(game.region_build_module("farm_campus", 0) == "ok", "module")
	var boost_before := game.external_locations.total_of("farm_boost")
	var started := game.external_locations.tick_events(10000.0)
	check(started == "farm_campus", "Event starts on the only productive campus")
	check(game.external_locations.event_kind("farm_campus") == "drought", "Drought kind")
	check(is_equal_approx(game.external_locations.total_of("farm_boost"), boost_before * 0.5), "Event halves the bonus")
	check(game.external_locations.start_event("farm_campus") == false, "Only one event at a time")
	var saved := game.external_locations.data()
	var restored := Simulation.new(true)
	restored.external_locations.load_data(saved)
	check(restored.external_locations.event_active("farm_campus"), "Event survives save/load")
	var money := game.budget
	check(game.region_resolve_event("farm_campus") == "ok", "Resolve")
	check(game.budget == money - 250, "Fix costs 400 and refunds 150")
	check(is_equal_approx(game.external_locations.total_of("farm_boost"), boost_before), "Bonus restored")
	game.external_locations.start_event("farm_campus")
	var ended := ""
	for step in range(30):
		var result := game.external_locations.tick_events(10.0)
		if result.begins_with("ended:"):
			ended = result
	check(ended == "ended:farm_campus", "Event ends by itself")
	if failures == 0:
		print("regional_events_test passed")
	quit(failures)
