extends SceneTree
func _initialize():
	var g = preload("res://scripts/simulation.gd").new()
	g.save_path = "user://demo_city_test.json"
	g.start_empty_city()
	print("placed ", g.debug_build_demo(), " total ", g.territory.buildings.size())
	var kinds := {}
	for b in g.territory.buildings: kinds[b.type_id] = kinds.get(b.type_id, 0) + 1
	print("DEMO CITY: ", "PASS" if g.territory.buildings.size() >= 20 and kinds.has("bus_depot") and kinds.has("power_plant") else "FAIL")
	quit(0 if g.territory.buildings.size() >= 20 else 1)
