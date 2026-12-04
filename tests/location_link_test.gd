extends SceneTree

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var Sim := preload("res://scripts/simulation.gd")
	var Loc := preload("res://scripts/external_locations.gd")
	var game := Sim.new()
	game.empty_city_mode = true
	game.reset_game() if game.has_method("reset_game") else null
	var id := "rail_depot"
	game.external_locations.build_road(id)
	game.external_locations.build_module(id, 0)
	var full: float = 25.0
	game.refresh_location_links()
	check(not game.external_locations.is_linked(id), "Depot without a city street is not linked")
	var halved := game.external_locations.total_of("income")
	check(is_equal_approx(halved, full * 0.5), "Unlinked location pays half (%s)" % halved)
	var cell := Loc.gate_cell(id)
	check(game.territory.in_bounds(cell.x, cell.y), "Gate cell lies inside the grid")
	game.territory.cells[cell.y][cell.x] = "forest"
	game.territory.cells[cell.y][cell.x + 1] = "road"
	game.refresh_location_links()
	check(game.territory.cells[cell.y][cell.x] == "road", "Linking paves the gate cell so the road networks merge")
	game.territory.cells[cell.y][cell.x] = "road"
	game.refresh_location_links()
	var linked: bool = game.external_locations.is_linked(id)
	var reachable: bool = game.territory.connected_road(cell.x, cell.y)
	check(linked == reachable, "Link follows connected_road")
	if reachable:
		check(is_equal_approx(game.external_locations.total_of("income"), full), "Linked location pays in full")
	print("LOCATION LINK: ", "PASS" if failures == 0 else "FAIL", " reachable=", reachable)
	quit(failures)
