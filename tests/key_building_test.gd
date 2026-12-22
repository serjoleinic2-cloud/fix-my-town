extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var g = load("res://scripts/simulation.gd").new(true)
	var e := {"type_id": "pizzeria", "instance_id": "p1", "col": 1, "row": 1, "width": 2, "height": 2, "position": Vector3.ZERO}
	g.territory.buildings.append(e)
	var ok: bool = g.is_last_key_building(e)
	g.territory.buildings.append({"type_id": "pizzeria", "instance_id": "p2", "col": 5, "row": 5, "width": 2, "height": 2, "position": Vector3.ZERO})
	var ok2: bool = not g.is_last_key_building(e)
	print("key_building: ", "ok" if ok and ok2 else "FAIL")
	quit(0 if ok and ok2 else 1)
