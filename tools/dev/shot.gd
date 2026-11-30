extends SceneTree
const Art = preload("res://scripts/art.gd")
func _initialize():
	call_deferred("run")
func run():
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "city"
	var out: String = args[1] if args.size() > 1 else "/tmp/shots/a.png"
	var vp := SubViewport.new()
	vp.size = Vector2i(900, 1600)
	vp.size_2d_override = Vector2i(540, 960)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://shot_startup.json"
	vp.add_child(scene)
	scene.set_process(false)
	scene.game = preload("res://scripts/simulation.gd").new()
	scene.game.save_path = "user://shot_test.json"
	scene.elapsed = 8
	scene.scenery.animate(8)
	if mode.begins_with("full") or mode.begins_with("partial"):
		scene.game.campaign_stage = 19
		scene.game.territory.river_frontier_enabled = true
		scene.game.territory.river_cols = Vector2i(30, 31)
		for id in scene.game.external_locations.entries:
			scene.game.external_locations.build_road(id)
			var count := 4 if mode.begins_with("full") else 1
			for i in range(count):
				scene.game.external_locations.build_module(id, i)
		scene.refresh_regional_campuses()
		for c in scene.regional_campuses.values():
			c.clock = float(OS.get_environment("CLK") if OS.get_environment("CLK") != "" else "5")
			c.animate(0.1)
		if OS.get_environment("EVENT") != "":
			for loc in scene.regional_campuses.keys():
				scene.regional_campuses[loc].set_event(OS.get_environment("EVENT"))
				scene.regional_campuses[loc].animate(0.2)
		scene.toggle_region_overview()
		if OS.get_environment("NIGHT") != "":
			Art.night_on = true
			Art.lamps_on = true
			scene.get_tree().call_group("night_glow", "set_visible", true)
			scene.get_tree().call_group("night_lamps", "set_visible", true)
			scene.apply_day_night()
		if mode.find(":") > 0:
			var q := mode.split(":")[1].split(",")
			scene.camera.size = float(q[2])
			scene.set_camera_focus(Vector3(float(q[0]), 0, float(q[1])))
	elif mode == "region":
		scene.toggle_region_overview()
	elif mode == "wide":
		scene.camera.size = 330.0
		scene.set_camera_focus(Vector3(0, 0, 0))
	elif mode.begins_with("focus:"):
		var p := mode.substr(6).split(",")
		scene.camera.size = 70.0
		scene.set_camera_focus(Vector3(float(p[0]), 0, float(p[1])))
	for c in scene.screen.get_children():
		c.visible = false
	scene.viewport_container.visible = true
	if scene.campaign_intro_dialog != null:
		scene.campaign_intro_dialog.visible = false
	for i in 12:
		await process_frame
	await create_timer(0.5).timeout
	var img: Image = scene.viewport_container.get_child(0).get_texture().get_image()
	img.save_png(out)
	print("SHOT ", out, " ", img.get_size())
	quit()
