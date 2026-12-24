Warning: truncated output (original token count: 117712)
Total output lines: 8706

extends Node3D

const GameObjectScene = preload("res://scenes/objects/game_object.tscn")
const Art = preload("res://scripts/art.gd")
const Catalog = preload("res://scripts/asset_catalog.gd")
const AudioManager = preload("res://scripts/audio_manager.gd")
const Simulation = preload("res://scripts/simulation.gd")
const Transit = preload("res://scripts/transit.gd")
const DistrictWorld = preload("res://scripts/district_world.gd")
const TerritoryGrid = preload("res://scripts/territory_grid.gd")
const GroundRoadVisuals = preload("res://scripts/ground_road_visuals.gd")
const CitizenPool = preload("res://scripts/citizen_pool.gd")
const WorldStatusIndicators = preload("res://scripts/world_status_indicators.gd")
const ExternalLocations = preload("res://scripts/external_locations.gd")
const SaveTransfer = preload("res://scripts/save_transfer.gd")
const CitizenBubbles = preload("res://scripts/citizen_bubbles.gd")
const QuestGame = preload("res://scripts/quest_game.gd")
const AmbulanceDrive = preload("res://scripts/ambulance_drive.gd")
const HelicopterModel = preload("res://scripts/helicopter_model.gd")
const PoliceChase = preload("res://scripts/police_chase.gd")
const FireRescue = preload("res://scripts/fire_rescue.gd")
const PizzaCourier = preload("res://scripts/pizza_courier.gd")
const RegionalFog = preload("res://scripts/regional_fog.gd")
const RegionalCampus = preload("res://scripts/regional_campus.gd")
const TownArt = preload("res://scripts/town_art.gd")
const INK = Color("102b51")
const BLUE = Color("087fc9")
const PAPER = Color("f6fbff")
const SETTINGS_PATH = "user://graphics_settings.json"
const TIPS_PATH = "user://tips_seen.json"
var game = Simulation.new(false)
var audio: Node
var camera: Camera3D
var world: Node3D
var scenery: Node3D
var plots: Node3D
var territory_visuals: Node3D
var external_location_visuals: Node3D
var regional_fog: Node3D
var regional_refresh_clock: float = 0.0
var backup_clock: float = 20.0
var tips_seen: Dictionary = {}
var tips_loaded := false
…116712 tokens truncated…RAP_WORD_SMART
	var claim := button(column, tr_text("Пропустить · получить награду", "Skip · receive reward"), func():
		if game.grant_debug_rewarded_placeholder() > 0:
			close_rewarded_placeholder()
			refresh(), true)
	var cancel := button(column, tr_text("Закрыть без награды", "Close without reward"), close_rewarded_placeholder)
	for action: Button in [claim, cancel]:
		action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		action.clip_text = true
	layout_rewarded_placeholder()

func layout_rewarded_placeholder() -> void:
	if not is_instance_valid(rewarded_dialog):
		return
	var center := rewarded_dialog.get_node("DebugRewardedSafeArea") as CenterContainer
	center.offset_left = safe_left + 16
	center.offset_right = -safe_right - 16
	center.offset_top = safe_top + 16
	center.offset_bottom = -safe_bottom - 16
	var panel := center.get_node("DebugRewardedPlaceholderCard") as PanelContainer
	panel.custom_minimum_size.x = minf(500, maxf(1, screen.size.x - safe_left - safe_right - 32))

func close_rewarded_placeholder() -> void:
	if rewarded_dialog != null and is_instance_valid(rewarded_dialog):
		rewarded_dialog.queue_free()
	rewarded_dialog = null

func choose_subsidy(amount: int) -> void:
	if game.take_subsidy(amount):
		close_subsidy_offer()
		refresh()

func close_subsidy_offer() -> void:
	if subsidy_dialog != null and is_instance_valid(subsidy_dialog):
		subsidy_dialog.queue_free()
	subsidy_dialog = null

func layout_subsidy_offer() -> void:
	if subsidy_dialog == null or not is_instance_valid(subsidy_dialog) or screen == null:
		return
	var panel := subsidy_dialog.get_node_or_null("SubsidyOfferCard") as Control
	if panel == null:
		return
	var available := screen.size - Vector2(32, safe_top + safe_bottom + 48)
	var panel_size := Vector2(minf(500, available.x), minf(460, available.y))
	panel.position = Vector2((screen.size.x - panel_size.x) * 0.5, safe_top + (available.y - panel_size.y) * 0.5)
	panel.size = panel_size

