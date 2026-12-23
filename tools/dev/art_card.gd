extends SceneTree
# Isolated layout probe. With a display, pass -- <path.png> to capture the real viewport.
const Gallery = preload("res://scripts/town_art.gd")
const Catalog = preload("res://scripts/asset_catalog.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for key in Catalog.TYPES:
		if Catalog.TYPES[key].has("icon"):
			assert(Gallery.art(key) != null, key)
	var vp := SubViewport.new()
	vp.size = Vector2i(540, 1200)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene = load("res://main.tscn").instantiate()
	scene.game.save_path = "user://art_card_preview_only.json"
	vp.add_child(scene)
	scene.game.language = "en"
	scene.game.campaign_intro_acknowledged_stage = scene.game.campaign_stage
	scene.close_sheet()
	scene.citizen_pool.walkers.append({"person":0, "residence":{"instance_id":"preview"}, "mood":82, "wishes":[]})
	scene.selected_citizen = scene.citizen_pool.walkers.size() - 1
	scene.selection_kind = "citizen"
	scene.build_sheet()
	scene.update_layout()
	scene.set_process(false)
	for i in 6:
		await process_frame
	var picture = scene.sheet.find_child("ResidentPortrait", true, false)
	var bar = scene.sheet.find_child("CitizenMoodBar", true, false)
	assert(picture != null and bar != null and bar.value == 82)
	print("Portrait ", picture.get_global_rect(), " mood ", bar.get_global_rect(), " card ", scene.sheet.get_global_rect())
	assert(not picture.get_global_rect().intersects(bar.get_global_rect()))
	assert(scene.sheet.get_global_rect().encloses(picture.get_global_rect()))
	for person in 20:
		for emotion in 5:
			assert(Gallery.resident(person, emotion).get_width() > 200)
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
