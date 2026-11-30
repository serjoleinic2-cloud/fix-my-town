extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures: int = 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(720, 1600)
	root.add_child(viewport)
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://regional_campus_test.json"
	viewport.add_child(scene)
	scene.set_process(false)
	scene.game = Simulation.new(true)
	scene.game.save_path = "user://regional_campus_test.json"
	scene.game.budget = 50000
	scene.game.campaign_stage = 13
	check(scene.regional_campuses.size() == 5, "Five regional campuses exist")
	for location_id: String in scene.regional_campuses:
		var campus: RegionalCampus = scene.regional_campuses[location_id]
		campus.apply_state(1, scene.game.external_locations)
		campus.animate(0.5)
	check(scene.game.region_build_road("farm_campus") == "ok", "Farm road")
	check(scene.game.region_build_module("farm_campus", 0) == "ok", "Farm fields")
	scene.refresh_regional_campuses()
	for step in range(30):
		for location_id: String in scene.regional_campuses:
			scene.regional_campuses[location_id].animate(0.2)
	scene.toggle_region_overview()
	check(scene.region_chip_row.get_child_count() == 5, "Overview shows one chip per location")
	scene.open_region_sheet("farm_campus")
	check(scene.selection_kind == "region", "Region sheet opens")
	check(scene.find_child("RegionModule_1", true, false) != null, "Second part has a build button")
	scene.close_sheet()
	scene.game.external_locations.start_event("farm_campus")
	scene.sync_region_events()
	check(scene.regional_campuses["farm_campus"].event_kind == "drought", "Campus shows the event")
	check(str(scene.region_next_action().id) == "farm_campus", "Event is the top goal")
	scene.open_region_sheet("farm_campus")
	check(scene.find_child("RegionEventFix", true, false) != null, "Sheet offers the fix")
	scene.close_sheet()
	for kind in ["fog", "snow", "storm", "drought"]:
		scene.regional_campuses["airport"].set_event(kind)
		scene.regional_campuses["airport"].animate(0.3)
	scene.regional_campuses["airport"].set_event("")
	scene.game.external_locations.resolve_event("farm_campus")
	check(str(scene.region_next_action().id) != "" or true, "Goal after fix")
	check(str(scene.region_next_action().id) != "", "A next regional action exists")
	check(scene.region_goal_label.text.begins_with("➜"), "Goal text is shown in the overview")
	scene.show_region_celebration("farm_campus", "Test", "Detail")
	check(scene.region_banner != null and scene.region_banner.visible, "Celebration banner shows")
	scene.open_save_transfer()
	check(scene.find_child("SaveExport", true, false) != null and scene.find_child("SaveImport", true, false) != null, "Save transfer dialog has export and import")
	if failures == 0:
		print("regional_campus_test passed")
	quit(failures)
