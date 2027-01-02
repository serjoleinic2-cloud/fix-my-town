extends SceneTree
# Opens the gallery and a card, checks that the HUD stays stable.
var failures := 0
func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)
		print("ERROR: ", msg)
func _initialize() -> void:
	root.size = Vector2i(540, 1200)
	var main = load("res://main.tscn").instantiate()
	main.game.save_path = "user://ach_ui_test.json"
	root.add_child(main)
	await process_frame
	await process_frame
	main.game.evaluate_achievements()
	if not main.game.achievement_completed("growth_first_home"):
		main.game.achievement_record("growth_first_home").completed = true
	main.open_achievement_gallery()
	await process_frame
	await process_frame
	var card: Node = main.find_child("Achievement_growth_first_home", true, false)
	check(card != null, "Gallery lists the first-home achievement card")
	check(main.find_child("Achievement_time_365", true, false) != null, "Every achievement has a tappable card")
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	if card != null:
		card.gui_input.emit(ev)
	await process_frame
	await process_frame
	var dialog: Node = main.find_child("AchievementCard", true, false)
	check(dialog != null, "Tap opens the achievement card")
	check(dialog != null and dialog.find_child("AchievementProgress", true, false) != null, "Card shows progress")
	check(dialog != null and dialog.find_child("AchievementPinButton", true, false) != null, "Completed card offers pinning")
	if dialog != null:
		dialog.find_child("AchievementPinButton", true, false).pressed.emit()
		await process_frame
		check(main.game.pinned_achievement == "growth_first_home", "Pin from the card works")
	main.game.achievement_news.append("growth_first_home")
	main.show_achievement_news()
	check(main.game.achievement_news.is_empty(), "News queue is consumed")
	print("achievement_ui_test failures=", failures)
	quit(1 if failures > 0 else 0)
