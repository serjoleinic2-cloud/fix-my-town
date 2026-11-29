extends SceneTree

const Simulation = preload("res://scripts/simulation.gd")
const SaveTransfer = preload("res://scripts/save_transfer.gd")
var failures: int = 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1

func _initialize() -> void:
	var game := Simulation.new(true)
	game.save_path = "user://transfer_test_a.json"
	game.budget = 12345
	game.campaign_stage = 7
	game.save_game()
	var text := SaveTransfer.read_text(game.save_path)
	check(text != "", "Save text exists")
	var info := SaveTransfer.inspect(text)
	check(bool(info.ok) and info.stage == 7, "Valid save is inspected")
	check(not bool(SaveTransfer.inspect("{broken").get("ok", false)), "Garbage is rejected")
	check(not bool(SaveTransfer.inspect("{\"version\": 12}").get("ok", false)), "Incomplete save is rejected")
	var out := "user://transfer_test_export.json"
	check(SaveTransfer.export_to(out, game.save_path), "Export writes a file")
	var other := Simulation.new(true)
	other.save_path = "user://transfer_test_b.json"
	other.campaign_stage = 2
	other.save_game()
	var result := SaveTransfer.import_text(SaveTransfer.read_text(out), other.save_path)
	check(bool(result.get("ok", false)), "Import succeeds")
	var loaded := Simulation.new(true)
	loaded.save_path = other.save_path
	check(loaded.load_game() and loaded.campaign_stage == 7 and loaded.budget == 12345, "Imported save loads with the exported progress")
	var bad := SaveTransfer.import_text("nope", other.save_path)
	check(not bool(bad.ok), "Bad import is refused")
	var untouched := Simulation.new(true)
	untouched.save_path = other.save_path
	check(untouched.load_game() and untouched.campaign_stage == 7, "Refused import leaves the save intact")
	var before := SaveTransfer.backups().size()
	for n in range(9):
		SaveTransfer.make_backup(game.save_path, "auto")
		OS.delay_msec(1100)
	var auto_count := 0
	for name: String in SaveTransfer.backups():
		if name.begins_with("auto"):
			auto_count += 1
	check(auto_count <= SaveTransfer.KEEP_BACKUPS, "Backups are rotated")
	check(SaveTransfer.backups().size() >= 1, "Backups exist")
	if failures == 0:
		print("save_transfer_test passed")
	quit(failures)
