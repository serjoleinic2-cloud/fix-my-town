extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "hud"
	var out: String = args[1] if args.size() > 1 else "/tmp/shots/ui.png"
	var vp := SubViewport.new()
	vp.size = Vector2i(540, 1200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://shot_startup.json"
	vp.add_child(scene)
	scene.game = preload("res://scripts/simulation.gd").new()
	scene.game.save_path = "user://shot_test.json"
	scene.game.campaign_stage = 19
	scene.game.quest_next_unix = 1
	scene.game.budget = 5000
	scene.game.external_locations.build_road('rail_depot')
	scene.refresh()
	for i in range(8):
		await process_frame
	scene.close_sheet()
	var ov = scene.find_child('SubsidyOfferOverlay', true, false)
	if ov: ov.queue_free()
	for i in range(3): await process_frame
	if mode.find("event") >= 0:
		scene.game.external_locations.start_event('farm_campus')
		scene.sync_region_events()
		scene.update_mission_visibility()
	if mode.find("slide") >= 0:
		scene.toggle_mission()
		for i in range(40): await process_frame
	if mode.find("collapsed") >= 0:
		scene.hud_collapsed = true
		scene.update_layout()
		for i in range(4): await process_frame
	if mode.find("quest") >= 0:
		var q = preload('res://scripts/quest_game.gd').new()
		scene.screen.add_child(q)
		q.setup('pizza','ru')
		for i in range(10): await process_frame
	if mode.find("boost") >= 0:
		scene.open_boosts_sheet()
		for i in range(6): await process_frame
	if mode.find("region") >= 0:
		scene.toggle_region_overview()
		for i in range(6): await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	quit()
