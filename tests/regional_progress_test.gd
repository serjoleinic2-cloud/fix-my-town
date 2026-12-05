extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
const ExternalLocations = preload("res://scripts/external_locations.gd")

var failures: Array[String] = []

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := Simulation.new(false)
	game.save_path = "user://regional_progress_%s.json" % str(Time.get_ticks_usec())
	game.start_empty_city()
	game.budget = 100000
	var base_supply := game.power_supply()
	var locations: ExternalLocations = game.external_locations
	check(locations.module_state("airport", 0, 1) == "locked", "Airport terminal is locked at stage 1")
	check(game.region_build_road("airport") == "locked", "No road before its stage")
	game.campaign_stage = 8
	check(locations.module_state("airport", 0, 8) == "needs_road", "Needs the access road first")
	check(game.region_build_module("airport", 0) == "needs_road", "Cannot build a part without the road")
	check(game.region_build_road("airport") == "ok" and locations.road_built("airport"), "The access road is built")
	check(game.budget == 100000 - ExternalLocations.ROAD_COST, "The road costs money")
	check(game.region_build_module("airport", 1) in ["locked", "needs_previous"], "Parts open in order")
	var income_before := game.income()
	check(game.region_build_module("airport", 0) == "ok" and locations.module_built("airport", 0), "Terminal is built")
	check(game.income() == income_before + 15, "The terminal brings half income until it is linked to the city")
	check(locations.is_active("airport"), "Airport becomes active")
	# Energy parts feed the grid.
	game.campaign_stage = 19
	check(game.region_build_road("energy_complex") == "ok", "Energy road")
	check(game.region_build_module("energy_complex", 0) == "ok", "Solar field")
	check(game.power_supply() > base_supply, "Solar field adds power")
	check(game.region_build_module("energy_complex", 1) == "ok", "Wind park")
	check(game.region_build_module("energy_complex", 2) == "ok" and game.battery_capacity() >= 3000.0, "Storage adds reserve")
	# Farm and orders.
	check(game.region_build_road("farm_campus") == "ok", "Farm road")
	check(game.region_build_module("farm_campus", 0) == "ok", "Large fields")
	check(locations.total_of("farm_boost") > 0.0, "Fields boost the farm")
	game.budget = 0
	check(game.region_build_module("farm_campus", 1) == "money", "Not enough money is reported")
	game.budget = 100000
	# Save and load.
	game.save_game()
	var loaded := Simulation.new(false)
	loaded.save_path = game.save_path
	check(loaded.load_game() == true, "Save loads")
	check(loaded.external_locations.road_built("airport") and loaded.external_locations.module_built("energy_complex", 1), "Regional progress survives save/load")
	print("REGIONAL PROGRESS CHECKS: ", "PASS" if failures.is_empty() else "FAIL")
	for f in failures:
		print(f)
	quit(0 if failures.is_empty() else 1)
