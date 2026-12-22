extends SceneTree

func _initialize() -> void:
	var game = preload("res://scripts/simulation.gd").new()
	game.save_path = "user://power_fault_test.json"
	game.start_empty_city()
	game.campaign_stage = 17
	game.territory.buildings.append({"type_id": "power_plant", "instance_id": "pp1", "col": 14, "row": 24, "width": 2, "height": 2, "level": 1})
	game.power_fault_rate_scale = 0.0
	var failures := 0
	var base: float = game.power_supply()
	if absf(base - 180.0) > 0.01: failures += 1; print("FAIL base supply ", base)
	if not game.trigger_power_fault("pp1") or game.trigger_power_fault("pp1"): failures += 1; print("FAIL trigger")
	if absf(game.power_supply() - 72.0) > 0.01: failures += 1; print("FAIL faulty supply")
	game.budget = 1000
	for i in 100:
		game.advance_power(1.0)
	if game.budget >= 1000: failures += 1; print("FAIL no loss")
	if game.power_supply() != 0.0: failures += 1; print("FAIL not stopped")
	game.budget = 10
	if game.repair_power_fault("pp1"): failures += 1; print("FAIL repaired without money")
	game.budget = 1000
	if not game.repair_power_fault("pp1") or game.power_supply() != 180.0: failures += 1; print("FAIL repair")
	game.territory.buildings.append({"type_id": "wind_turbine", "instance_id": "w1", "col": 20, "row": 24, "width": 2, "height": 2, "level": 1})
	game.territory.buildings.append({"type_id": "heat_plant", "instance_id": "h1", "col": 24, "row": 24, "width": 2, "height": 2, "level": 1})
	game.territory.buildings.append({"type_id": "solar_panel", "instance_id": "s1", "col": 28, "row": 24, "width": 2, "height": 2, "level": 1})
	for id in ["w1", "h1", "s1"]:
		if not game.trigger_power_fault(id): failures += 1; print("FAIL trigger ", id)
	var wind_before: float = game.power_supply()
	game.repair_power_fault("w1")
	if game.power_supply() < wind_before: failures += 1; print("FAIL wind repair")
	print("POWER FAULT CHECKS: ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures > 0 else 0)
