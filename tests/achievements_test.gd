extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
const Achievements = preload("res://scripts/achievements.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func fresh() -> Simulation:
	var game := Simulation.new(true)
	game.save_path = "user://achievements_test.json"
	return game

func add_house(game: Simulation, index: int, level: int = 1) -> void:
	game.territory.buildings.append({"instance_id": "ach_house_%d" % index, "type_id": "house", "col": 13 + index * 3, "row": 13, "width": 2, "height": 2, "level": level, "position": Vector3(float(index) * 12.0, 0, 0)})

func run() -> void:
	# Catalogue
	var ids := {}
	var categories := {}
	for def: Dictionary in Achievements.DEFS:
		check(not ids.has(def.id), "Achievement id %s is unique" % def.id)
		ids[def.id] = true
		categories[def.category] = true
		check(Achievements.CATEGORIES.has(def.category), "%s has a known category" % def.id)
		check(Achievements.RARITY_COLORS.has(def.rarity), "%s has a known rarity" % def.id)
		check(str(def.reward.kind) in ["frame", "decor", "art", "title", "mood", "income"], "%s has a real reward kind" % def.id)
		check(float(def.target) > 0.0 and str(def.ru) != "" and str(def.en_d) != "", "%s is fully described" % def.id)
	for category in Achievements.CATEGORY_ORDER:
		check(categories.has(category), "Category %s has achievements" % category)
	# Triggers and progress
	var game := fresh()
	# The starter city already has homes, a service and a bus line, so an
	# existing city earns those achievements the first time it is evaluated.
	var baseline := game.evaluate_achievements()
	check(baseline >= 1, "An existing city earns its achievements retroactively (%d)" % baseline)
	check(game.local_account_id.begins_with("local-"), "A local account id is created")
	check(game.achievement_completed("growth_first_home") and game.achievement_completed("growth_street"), "Existing homes complete the home achievements")
	check(game.achievement_news.has("growth_first_home"), "A news entry is queued for the notice")
	check(game.evaluate_achievements() == 0, "Nothing is awarded twice")
	var record := game.achievement_record("growth_first_home")
	check(str(record.received_at) != "" and str(record.rarity) == "common", "Receipt time and rarity are stored")
	check(str(record.sync_status) == "local" and str(record.server_serial) == "" and str(record.owner_account_id) == "", "Server fields stay empty and local")
	check(game.mayor_title == "newcomer", "The first title is given to the mayor")
	check(not game.achievement_completed("growth_level3"), "No level 3 home yet")
	var slot := -1
	for index in range(24):
		if str(game.buildings[index]) == "house":
			slot = index
			break
	check(slot >= 0, "The starter city has a legacy house")
	var old_level := int(game.levels[slot])
	game.levels[slot] = 3
	game.evaluate_achievements()
	game.levels[slot] = old_level
	check(game.achievement_completed("growth_level3"), "A level 3 home completes the dream home achievement")
	var partial := game.achievement_record("farm_village")
	check(not bool(partial.completed) and float(partial.progress) == 0.0, "Unmet achievements keep progress")
	# Counters
	game.bump_stat("fires_out", 1.0)
	game.evaluate_achievements()
	check(game.achievement_completed("rescue_first_fire"), "A put-out fire counts")
	check(not game.achievement_completed("rescue_ten_fires"), "Ten fires are not reached yet")
	game.bump_stat("fires_out", 4.0)
	game.evaluate_achievements()
	check(float(game.achievement_record("rescue_ten_fires").progress) == 5.0, "Progress counts up towards ten fires")
	# Calm time resets on incidents
	game.track_calm_time(600.0)
	check(game.achievement_stat("calm_minutes") >= 10.0, "Ten quiet minutes are counted")
	game.fires["ach_house_0"] = {"phase": "warning"}
	game.track_calm_time(1.0)
	check(game.achievement_stat("calm_minutes") == 0.0, "A fire resets the quiet time")
	game.fires.clear()
	# Rewards and the bonus cap
	var income_before := game.income()
	game.achievements["time_30"].completed = true
	check(game.achievement_bonus("income") > 0.0, "An income reward gives a small bonus")
	for index in range(10):
		game.achievements["bonus_%d" % index] = {"completed": true, "reward": {"kind": "income", "value": 0.02}}
	check(game.achievement_bonus("income") <= Achievements.BONUS_CAP + 0.0001, "Bonuses are capped")
	for index in range(10):
		game.achievements.erase("bonus_%d" % index)
	check(game.income() >= income_before, "The bonus never lowers income")
	# Pinning and equipping
	check(not game.pin_achievement("time_365"), "An unfinished achievement cannot be pinned")
	check(game.pin_achievement("growth_first_home") and game.pinned_achievement == "growth_first_home", "A finished achievement can be pinned")
	game.achievements["growth_street"].completed = true
	check(game.equip_achievement_reward("growth_street") and game.profile_frame == "frame_green", "A profile frame can be equipped")
	check(not game.equip_achievement_reward("services_full"), "A reward from an unfinished achievement cannot be equipped")
	# Restart
	game.save_game_now()
	var again := fresh()
	check(again.load_game(), "The save loads")
	check(again.achievement_completed("growth_first_home") and again.achievement_completed("growth_level3"), "Completed achievements survive a restart")
	check(float(again.achievement_record("rescue_ten_fires").progress) == 5.0, "Progress survives a restart")
	check(again.local_account_id == game.local_account_id and again.pinned_achievement == "growth_first_home" and again.profile_frame == "frame_green" and again.mayor_title == "newcomer", "Account, pin, frame and title survive")
	check(str(again.achievement_record("growth_first_home").received_at) == str(record.received_at), "The receipt date survives")
	check(float(again.achievement_stats.get("fires_out", 0.0)) == 5.0, "Counters survive a restart")
	# Old saves without achievements still load
	var old := fresh()
	old.decode_achievements({})
	check(old.achievements.is_empty() and old.local_account_id == "", "A save without achievements decodes to empty")
	old.decode_achievements("garbage")
	check(old.achievements.is_empty(), "A broken block does not crash")
	old.evaluate_achievements()
	check(old.achievements.size() == Achievements.DEFS.size() and old.local_account_id != "", "Evaluation fills in the records for an old save")
	print("achievements_test failures=", failures)
	quit(1 if failures > 0 else 0)
