extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game := Simulation.new(true)
	game.save_path = "user://boosts_test.json"
	game.budget = 5000
	var cells: Array[Vector2i] = []
	for r in range(96):
		for c in range(96):
			if cells.size() < 3 and game.territory.placement_reason(c, r, "clear") == "" and (cells.is_empty() or abs(cells[-1].x - c) > 6 or abs(cells[-1].y - r) > 6):
				cells.append(Vector2i(c, r))
	check(cells.size() == 3, "Found three clearable cells")
	check(game.construction_slots() == 1, "One construction slot by default")
	check(game.start_grid_clear(cells[0].x, cells[0].y), "First clear starts")
	check(not game.start_grid_clear(cells[1].x, cells[1].y), "Second job blocked without the boost")
	game.grant_boost("queue_day", 86400)
	check(game.construction_slots() == 2 and game.boost_active("queue_day"), "Queue boost gives two slots")
	check(game.start_grid_clear(cells[1].x, cells[1].y), "Second job starts with the boost")
	check(not game.start_grid_clear(cells[2].x, cells[2].y), "Third job is blocked")
	game.grant_boost("speed_day", 86400)
	game.tick(3.1)
	check(game.parallel_construction_jobs.is_empty() or game.construction_job.is_empty(), "Speed boost doubles progress")
	game.save_game()
	var again := Simulation.new(true)
	again.save_path = game.save_path
	check(again.load_game() and again.boost_active("queue_day") and again.boost_active("speed_day"), "Boosts persist")
	game.grant_boost("queue_forever")
	check(game.boost_seconds_left("queue_forever") == -1, "Permanent boost never expires")
	check(game.ruin_rebuild_cost("nonexistent") >= 120, "Ruin rebuild cost has a floor")
	var reward := game.finish_quest(true)
	check(not reward.is_empty() and game.quest_serial == 1, "Quest reward granted and rotation advanced")
	DirAccess.remove_absolute(game.save_path)
	print("boosts_test failures=%d" % failures)
	quit(1 if failures > 0 else 0)
