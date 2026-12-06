extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
const SAVE := "user://helicopter_test.json"
const HOME_ID := "heli_test_home"

var failures: Array[String] = []

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = Simulation.new()
	game.save_path = SAVE
	game.start_empty_city()
	game.campaign_stage = 10
	for cell in [Vector2i(14, 19), Vector2i(14, 18)]:
		game.territory.cells[cell.y][cell.x] = "road"
	for col in range(14, 25):
		game.territory.cells[18][col] = "road"
	for row in [16, 17]:
		for col in range(15, 17):
			game.territory.cells[row][col] = "free"
		for col in range(21, 23):
			game.territory.cells[row][col] = "free"
	check(game.territory.place_building(15, 16, "house"), "House placed")
	check(game.territory.place_building(21, 16, "police_station"), "Police station placed")
	var house: Dictionary = game.territory.building_at(15, 16)
	house.instance_id = HOME_ID
	game.budget = 5000
	# a street jam at the house: police are sent first and get stuck
	game.jam_cleared[HOME_ID] = false
	var incident_id := HOME_ID
	check(game.can_call_helicopter(incident_id), "Helicopter can be called for disorder")
	# a police car is stuck on its way: the helicopter frees it too
	check(game.dispatch_police(incident_id), "Police dispatched first")
	check(game.call_helicopter(incident_id), "Helicopter takes the call")
	check(game.budget == 5000 - Simulation.HELI_COST, "Helicopter costs money")
	check(not game.can_call_helicopter(incident_id), "Only one helicopter at a time")
	var guard := 0
	while str(game.heli_job.get("phase", "")) == "fly" and guard < 300:
		game.tick(0.2, false)
		guard += 1
	check(str(game.heli_job.get("phase", "")) == "hover", "Helicopter reaches the target in a straight flight")
	# survives a save/load while hovering
	game.save_game()
	var loaded = Simulation.new()
	loaded.save_path = SAVE
	loaded.load_game()
	check(not loaded.heli_job.is_empty() and str(loaded.heli_job.phase) == "hover", "Helicopter flight is saved")
	for i in range(30):
		game.tick(0.2, false)
	check(bool(game.jam_cleared.get(incident_id, false)), "Helicopter clears the jam")
	check(game.police_job.is_empty(), "Helicopter also frees the police car")
	guard = 0
	while not game.heli_job.is_empty() and guard < 300:
		game.tick(0.2, false)
		guard += 1
	check(game.heli_job.is_empty() and game.heli_cooldown > 0.0, "Helicopter returns to base and cools down")
	print("HELICOPTER: ", "PASS" if failures.is_empty() else "FAIL")
	for message in failures:
		push_error(message)
	quit(failures.size())
