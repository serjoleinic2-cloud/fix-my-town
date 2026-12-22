extends SceneTree
const Pool = preload("res://scripts/citizen_pool.gd")
const Bubbles = preload("res://scripts/citizen_bubbles.gd")
var failed := false
func check(c: bool, m: String) -> void:
	if not c:
		failed = true
		push_error("FAILED: " + m)
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for key in ["food", "transit", "drop", "happy", "unknown"]:
		for tone in ["angry", "annoyed", "happy"]:
			var tex := Bubbles.texture(key, tone)
			check(tex != null and tex.get_width() == 64, "bubble " + key)
	var game = load("res://scripts/simulation.gd").new(true)
	game.buildings[3] = "cafe"
	var pool := Pool.new()
	root.add_child(pool)
	pool.setup(game, "high", Callable(load("res://scripts/district_world.gd"), "world_position"))
	check(not pool.walkers.is_empty(), "walkers exist")
	if not pool.walkers.is_empty():
		var w: Dictionary = pool.walkers[0]
		w.tone = "angry"
		w.wishes = ["food"]
		w.next_emote = 0.0
		w.state = "walk_dest"
		pool.walkers[0] = w
		for i in 5:
			pool.tick(0.1)
		check(float(pool.walkers[0].grumble_left) > 0.0, "angry walker grumbles")
		check(pool.walkers[0].bubble.visible, "bubble visible")
		for i in 50:
			pool.tick(0.1)
		check(not pool.walkers[0].bubble.visible, "bubble hides")
	print("citizen_emotions: ", "FAIL" if failed else "ok")
	quit(1 if failed else 0)
