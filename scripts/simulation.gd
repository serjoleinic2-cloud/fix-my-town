extends RefCounted

const Transit = preload("res://scripts/transit.gd")
const TerritoryGrid = preload("res://scripts/territory_grid.gd")
const ExternalLocations = preload("res://scripts/external_locations.gd")
var transit = Transit.new()
# Lines 2-4 (line 1 is `transit`). Each extra pair of lines needs a bus depot.
var extra_lines: Array = []
const MAX_LINES := 4
const BUS_DEST_TYPES := ["cafe", "depot", "supermarket", "hospital", "theatre", "fitness_club"]
var transit_dest_cache: Dictionary = {}
var territory = TerritoryGrid.new()
var link_clock := 0.0
var link_events: Array[String] = []
var external_locations = ExternalLocations.new()
const WATER_AFFECTED_HOMES = [12, 16, 20]
const AMENITY_RADIUS: float = 22.0
const MAX_SAVED_BUDGET: int = 1000000000
const MAX_CAMPAIGN_STAGE: int = 20

const Catalog = preload("res://scripts/asset_catalog.gd")
const DistrictWorld = preload("res://scripts/district_world.gd")

const SAVE_PATH = "user://progress.json"
var budget: int = 300
var empty_city_mode: bool = false
var city_layout_version: int = 0
const Achievements = preload("res://scripts/achievements.gd")
var campaign_stage: int = 1
var campaign_elapsed_seconds: float = 0.0
var campaign_complete_pending: bool = false
var campaign_completed_stage: int = 0
var campaign_star_rating: int = 0
var campaign_reward_granted_stage: int = 0
var campaign_finished: bool = false
var campaign_intro_acknowledged_stage: int = 0
# Persistent post-campaign progression. It never removes buildings or resets the city.
var post_campaign_mode: bool = false
var post_campaign_cycle: int = 0
var city_prestige: int = 0
var post_campaign_goal_target: int = 0

func tr_text(ru: String, en: String) -> String:
	return ru if language == "ru" else en
var post_campaign_goal_reward: int = 2
var post_campaign_goal_claimed: bool = false
# Local long-term history. A day is counted only after a real session threshold.
const ACTIVE_DAY_MIN_SECONDS := 60.0
const TIME_ACHIEVEMENT_DAYS := [7, 30, 100, 365, 730, 1825]
var active_play_seconds: float = 0.0
var active_day_keys: Array[String] = []
var active_day_key: String = ""
var active_day_session_seconds: float = 0.0
var renewal_credits: int = 0
var subsidy_debt: int = 0
var subsidy_threshold: int = 0
var subsidy_installment: int = 0
var subsidy_income_accumulated: int = 0
var language: String = "ru"
var leak_fixed: bool = false
var signal_fixed: bool = false
var buildings: Array = []
var levels: Array = []
var job: String = ""
var job_phase: String = "travel"
var route: Array = []
var route_index: int = 0
var vehicle: Vector3 = Vector3(3, 0, -6)
var repair_left: float = 4.0
var income_clock: float = 0.0
var service_neglect_clock: float = 0.0
var housing_neglect_clock: float = 0.0
var housing_neglect: Dictionary = {}
var public_discontent_clock: float = 0.0
var completed: bool = false
var target_instance_id: String = ""
var depot_instance_id: String = "pine_district_legacy_2"
var job_vehicle_id: String = ""
const FIRE_STATION_ID := "pine_district_fire_station"
const FIRST_FIRE_TARGET := "pine_district_legacy_0"
const FIRST_FIRE_NEIGHBOR := "pine_district_legacy_4"
const LOGISTICS_TARGET_TYPES := ["house", "cafe", "park", "elite_residence", "business_tower", "field", "barn", "mill", "pasture", "livestock_yard", "farm_warehouse", "bakery", "supermarket"]
var fire_triggered: bool = false
var fires: Dictionary = {}
var fire_damage: Dictionary = {}
# Power plant breakdowns: instance id -> seconds since the fault began.
var power_faults: Dictionary = {}
var power_fault_loss_carry: float = 0.0
var power_fault_rate_scale: float = 1.0
var fire_ruins: Dictionary = {}
var fire_jobs: Dictionary = {}
var jam_cleared: Dictionary = {}
var police_job: Dictionary = {}
# The police helicopter flies straight to a heavy case, ignoring roads and
# traffic, clears it (including a stuck police car) and flies home.
const HELI_COST := 600
const HELI_SPEED := 9.0
const HELI_HOVER := 2.5
const HELI_COOLDOWN := 30.0
var heli_job: Dictionary = {}
var heli_cooldown := 0.0
var construction_job: Dictionary = {}
var parallel_construction_jobs: Array[Dictionary] = []
var construction_batch := false
var incident_seed: int = 48291
var incident_clock: float = 0.0
var incident_rng := RandomNumberGenerator.new()
var incidents: Dictionary = {}
# Offline achievements (see achievements.gd). Records are saved with the city.
var achievements: Dictionary = {}
var achievement_stats: Dictionary = {}
var local_account_id: String = ""
var pinned_achievement: String = ""
var mayor_title: String = ""
var profile_frame: String = ""
var achievement_news: Array = []
var achievement_clock: float = 0.0
var incident_notification_serial: int = 0
var last_incident_type: String = ""
var incident_type_cooldowns: Dictionary = {}
var fire_cooldown_left: float = 0.0
var farm_stock: float = 0.0
var farm_grain: float = 0.0
var farm_flour: float = 0.0
# Farm buildings the player demolished: {type_id, col, row}. Lets the farm be
# restored in one tap and keeps the plan of the district visible.
var farm_blueprint: Array = []
var job_problem_id: String = ""
var problem_test_hooks_enabled: bool = false
var _logistics_coverage_cache_signature: int = -1
var _logistics_coverage_cache: Dictionary = {}
var _food_access_cache_signature: int = -1
var _food_access_cache: Dictionary = {}
var _food_access_stats: Dictionary = {"calls": 0, "hits": 0, "misses": 0, "buildings_checked": 0, "logistics_hits": 0, "logistics_misses": 0}
var _service_assignment_cache_signature: int = -1
var _service_assignment_cache: Dictionary = {}
const PROBLEM_TYPES := ["leak", "supply", "electricity", "disease", "traffic_jam", "neglect", "strike"]
const FIRE_COOLDOWN_SECONDS := 420.0
const DISORDER_MINIMUM_SECONDS := 120.0
var district_house_limit: int = 8
var district_tasks: Array = [
	{"id": "clear_3", "title": "Расчистить 3 участка", "done": false},
	{"id": "build_4", "title": "Построить 4 дома", "done": false},
	{"id": "fire_station", "title": "Построить пожарное депо", "done": false},
	{"id": "quality_60", "title": "Довести качество до 60", "done": false}
]
var save_path: String = SAVE_PATH

func _init(legacy_test_fixture: bool = false) -> void:
	incident_rng.seed = incident_seed
	if not legacy_test_fixture:
		return
	for i in range(24):
		levels.append(1)
		buildings.append("empty" if i in [3, 7, 9, 14] else "house")
	buildings[2] = "depot"
	territory = TerritoryGrid.new()
	territory.initialize_legacy_road_network()
	territory.migrate_legacy(buildings)
	# Legacy fixture creation is explicitly requested by automated scenario tests;
	# normal app construction and New Game use the empty default.

func start_empty_city() -> void:
	# Start from a permanent civic center and grow the city outward from its
	# connected street ring.
	budget = 0
	empty_city_mode = true
	city_layout_version = 4
	campaign_stage = 1
	campaign_elapsed_seconds = 0.0
	campaign_complete_pending = false
	campaign_completed_stage = 0
	campaign_star_rating = 0
	campaign_reward_granted_stage = 0
	campaign_finished = false
	campaign_intro_acknowledged_stage = 0
	post_campaign_mode = false
	post_campaign_cycle = 0
	city_prestige = 0
	post_campaign_goal_target = 0
	post_campaign_goal_reward = 2
	post_campaign_goal_claimed = false
	active_play_seconds = 0.0
	active_day_keys.clear()
	active_day_key = ""
	active_day_session_seconds = 0.0
	renewal_credits = 0
	subsidy_debt = 0
	subsidy_threshold = 0
	subsidy_installment = 0
	subsidy_income_accumulated = 0
	leak_fixed = false
	signal_fixed = false
	completed = false
	buildings.clear()
	levels.clear()
	for i in range(24):
		buildings.append("empty")
		levels.append(1)
	territory = TerritoryGrid.new()
	# The player sees a small starting pocket around the prebuilt city hall;
	# surrounding land remains in white fog until the town expands.
	territory.initialize_natural_terrain(12, 20, 3)
	if not territory.install_starting_city_hall():
		push_error("Could not place the starting City Hall foundation")
	territory.set_expansion_level(1)
	incident_seed = 48291
	incident_rng.seed = incident_seed
	income_clock = 0.0
	service_neglect_clock = 0.0
	housing_neglect_clock = 0.0
	housing_neglect.clear()
	public_discontent_clock = 0.0
	job = ""
	job_phase = "travel"
	target_instance_id = ""
	job_problem_id = ""
	depot_instance_id = "pine_district_legacy_2"
	job_vehicle_id = ""
	vehicle = Vector3.ZERO
	repair_left = 4.0
	route.clear()
	route_index = 0
	fires.clear()
	fire_damage.clear()
	power_faults.clear()
	power_fault_loss_carry = 0.0
	fire_ruins.clear()
	fire_jobs.clear()
	police_job.clear()
	heli_job.clear()
	heli_cooldown = 0.0
	jam_cleared.clear()
	construction_job.clear()
	parallel_construction_jobs.clear()
	fire_jobs.clear()
	incidents.clear()
	incident_notification_serial = 0
	incident_clock = 0.0
	last_incident_type = ""
	incident_type_cooldowns.clear()
	fire_cooldown_left = 0.0
	farm_stock = 0.0
	farm_grain = 0.0
	farm_flour = 0.0
	farm_blueprint = []
	market_order_amount = 0
	market_order_reward = 0
	market_order_days_left = 0
	market_order_fresh = false
	market_order_id = ""
	market_order_serial = 0
	market_order_history.clear()
	notification_history.clear()
	external_locations.reset()
	external_locations.linked.clear()
	links_ready = false
	season_days = 0
	season_notice = ""
	day_time = 0.35
	power_ratio = 1.0
	battery_charge = 0.0
	fire_triggered = false
	transit = Transit.new()
	extra_lines.clear()
	district_tasks = [
		{"id": "first_home", "title": "Построить первый дом", "done": false},
		{"id": "first_service", "title": "Построить первую службу", "done": false}
	]

func plot_position(index: int) -> Vector3:
	return Vector3(-9 + (index % 4) * 6, 0, -7.5 + (index / 4) * 3)

func food_shortage_penalty() -> int:
	var penalty := 0
	for incident: Dictionary in incidents.values():
		if str(incident.get("type", "")) != "supply" or str(incident.get("state", "new")) != "overdue":
			continue
		var progress := clampf(float(incident.get("progress", 0.0)), 0.0, 1.0)
		# 6 points at the start of a crisis, up to 20 when fully ignored.
		penalty += roundi(6.0 + progress * 14.0)
	return penalty

func happiness() -> int:
	var value := 38 + (18 if leak_fixed else 0) + (14 if signal_fixed else 0)
	for i in range(24):
		if buildings[i] in ["cafe", "park"]:
			value += Catalog.level_data(buildings[i], building_level(i)).mood + placement_bonus(i, buildings[i])
	for entry: Dictionary in territory.buildings:
		if entry.type_id in ["cafe", "park"]:
			value += Catalog.level_data(entry.type_id, int(entry.get("level", 1))).mood + record_placement_bonus(entry)
	for incident: Dictionary in incidents.values():
		if str(incident.get("type", "")) == "strike" and str(incident.get("state", "new")) == "overdue":
			value -= ceili((12.0 + float(incident.get("progress", 0.0)) * 8.0) * clampf(float(incident.get("progress", 0.0)), 0.0, 1.0))
	# An active emergency is immediately visible in the rating. Persistent fire
	# damage is normalized by the residential stock below, so a badly damaged
	# city remains recoverable one completed restoration at a time.
	for fire: Dictionary in fires.values():
		value -= 4 if str(fire.get("phase", "warning")) == "warning" else 8
	value -= fire_damage_rating_penalty()
	value -= food_shortage_penalty()
	return clampi(value + (3 if transit_metrics().served > 0 else -5), 0, 100)

func fire_damage_rating_penalty() -> int:
	var residential_count := 0
	var accumulated_damage := 0.0
	var ruined_count := 0
	for entry: Dictionary in all_buildings():
		if not is_residential_type(str(entry.get("type_id", ""))):
			continue
		residential_count += 1
		var identifier := str(entry.get("instance_id", ""))
		accumulated_damage += clampf(float(fire_damage.get(identifier, 0.0)), 0.0, 100.0)
		if is_ruined(identifier):
			ruined_count += 1
	if residential_count <= 0:
		return 0
	var damage_share := accumulated_damage / (100.0 * float(residential_count))
	var ruin_share := float(ruined_count) / float(residential_count)
	return roundi(damage_share * 20.0 + ruin_share * 30.0)

func city_level() -> int:
	var score := happiness()
	var level := 3 if score >= 82 else (2 if score >= 60 else 1)
	# The campaign opens genuinely more land every stage, even before happiness
	# catches up with the old three-tier district score.
	territory.set_expansion_level(maxi(level, campaign_stage))
	return level

func campaign_population_count(type_id: String) -> int:
	var total := 0
	for entry: Dictionary in all_buildings():
		if entry.type_id == type_id:
			total += 1
	return total

func logistics_center_entry() -> Dictionary:
	for entry: Dictionary in territory.buildings:
		if entry.type_id == "logistics_center":
			return entry
	return {}

func logistics_warehouse_count() -> int:
	var total := 0
	for entry: Dictionary in territory.buildings:
		if entry.type_id == "warehouse":
			total += 1
	return total

func logistics_warehouse_limit(center_level: int = -1) -> int:
	var center := logistics_center_entry()
	if center.is_empty():
		return 0
	var level_value: int = int(center.get("level", 1)) if center_level < 0 else clampi(center_level, 1, 3)
	return int(Catalog.level_data("logistics_center", level_value).warehouse_limit)

func logistics_center_range(center_level: int = -1) -> int:
	var center := logistics_center_entry()
	if center.is_empty():
		return 0
	var level_value: int = int(center.get("level", 1)) if center_level < 0 else clampi(center_level, 1, 3)
	return int(Catalog.level_data("logistics_center", level_value).delivery_range)

func logistics_warehouse_range(warehouse: Dictionary) -> int:
	return int(Catalog.level_data("warehouse", int(warehouse.get("level", 1))).delivery_range)

func can_build_logistics_center() -> bool:
	return logistics_center_entry().is_empty() and maxi(city_level(), campaign_stage) >= Catalog.unlock_level("logistics_center")

func can_build_warehouse() -> bool:
	return maxi(city_level(), campaign_stage) >= Catalog.unlock_level("warehouse") and not logistics_center_entry().is_empty() and logistics_warehouse_count() < logistics_warehouse_limit()

func logistics_building_allowed(type_id: String) -> bool:
	if type_id == "logistics_center":
		return can_build_logistics_center()
	if type_id == "warehouse":
		return can_build_warehouse()
	return true

func logistics_site_allowed(type_id: String, col: int, row: int) -> bool:
	if not logistics_building_allowed(type_id):
		return false
	if type_id != "warehouse":
		return true
	var center := logistics_center_entry()
	var candidate := {"col": col, "row": row, "width": 2, "height": 2}
	return not center.is_empty() and territory.road_distance_between_buildings(center, candidate, logistics_center_range()) >= 0

func logistics_upgrade_allowed(entry: Dictionary) -> bool:
	if entry.is_empty() or entry.type_id != "warehouse":
		return true
	var center := logistics_center_entry()
	return not center.is_empty() and int(center.get("level", 1)) >= int(entry.get("level", 1)) + 1

func is_logistics_delivery_target(entry: Dictionary) -> bool:
	return str(entry.get("type_id", "")) in LOGISTICS_TARGET_TYPES and entry.has("col")

func _logistics_network_signature() -> int:
	var state: Array = [territory.get_instance_id(), territory.routing_revision()]
	for entry: Dictionary in territory.buildings:
		state.append([str(entry.get("instance_id", "")), str(entry.get("type_id", "")), int(entry.get("col", -1)), int(entry.get("row", -1)), int(entry.get("width", 0)), int(entry.get("height", 0)), int(entry.get("level", 1))])
	return hash(state)

func _food_access_state_signature() -> int:
	var state: Array = [_logistics_network_signature()]
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) in ["cafe", "supermarket"]:
			state.append([str(entry.get("instance_id", "")), food_stock_for(entry)])
	return hash(state)

func reset_food_access_stats() -> void:
	_food_access_stats = {"calls": 0, "hits": 0, "misses": 0, "buildings_checked": 0, "logistics_hits": 0, "logistics_misses": 0}
	territory.reset_routing_cache_stats()

func food_access_stats() -> Dictionary:
	var result := _food_access_stats.duplicate(true)
	result["routing"] = territory.routing_cache_stats()
	return result

func logistics_covered_buildings(source_id: String) -> Array[Dictionary]:
	var signature := _logistics_network_signature()
	if signature != _logistics_coverage_cache_signature:
		_logistics_coverage_cache_signature = signature
		_logistics_coverage_cache.clear()
	if _logistics_coverage_cache.has(source_id):
		_food_access_stats.logistics_hits = int(_food_access_stats.logistics_hits) + 1
		return _logistics_coverage_cache[source_id].duplicate(true)
	_food_access_stats.logistics_misses = int(_food_access_stats.logistics_misses) + 1
	var covered: Array[Dictionary] = []
	var center := logistics_center_entry()
	var source := territory.building_by_id(source_id)
	if center.is_empty() or source.is_empty() or source.type_id not in ["logistics_center", "warehouse"]:
		_logistics_coverage_cache[source_id] = covered
		return covered
	var center_range := logistics_center_range()
	if source.type_id == "warehouse" and territory.road_distance_between_buildings(center, source, center_range) < 0:
		_logistics_coverage_cache[source_id] = covered
		return covered
	var eligible_warehouses: Array[Dictionary] = []
	if source.type_id == "logistics_center":
		for entry: Dictionary in territory.buildings:
			if entry.type_id == "warehouse" and territory.road_distance_between_buildings(center, entry, center_range) >= 0:
				eligible_warehouses.append(entry)
	for entry: Dictionary in territory.buildings:
		if not is_logistics_delivery_target(entry):
			continue
		var reachable := false
		if source.type_id == "logistics_center":
			reachable = territory.road_distance_between_buildings(center, entry, center_range) >= 0
			if not reachable:
				for warehouse: Dictionary in eligible_warehouses:
					if territory.road_distance_between_buildings(warehouse, entry, logistics_warehouse_range(warehouse)) >= 0:
						reachable = true
						break
		else:
			reachable = territory.road_distance_between_buildings(source, entry, logistics_warehouse_range(source)) >= 0
		if reachable:
			covered.append(entry)
	_logistics_coverage_cache[source_id] = covered.duplicate(true)
	return covered

func logistics_vehicle_routes(source_id: String) -> Array:
	var routes: Array = []
	var source := territory.building_by_id(source_id)
	var center := logistics_center_entry()
	if source.is_empty() or center.is_empty() or source.type_id not in ["logistics_center", "warehouse"]:
		return routes
	var destinations: Array[Dictionary] = []
	if source.type_id == "logistics_center":
		for entry: Dictionary in territory.buildings:
			if entry.type_id == "warehouse" and territory.road_distance_between_buildings(source, entry, logistics_center_range()) >= 0:
				destinations.append(entry)
			elif is_logistics_delivery_target(entry) and territory.road_distance_between_buildings(source, entry, logistics_center_range()) >= 0:
				destinations.append(entry)
	else:
		destinations = logistics_covered_buildings(source_id)
	for destination: Dictionary in destinations:
		var max_range := logistics_center_range() if source.type_id == "logistics_center" else logistics_warehouse_range(source)
		var road_route := territory.road_route_between_buildings(source, destination, max_range)
		if road_route.size() < 2:
			continue
		# The truck returns over a separately routed legal path. Reversing the
		# delivery array would make it turn around in the destination's road cell,
		# which is often the middle of a straight segment.
		var return_route := territory.road_route_legal_return(road_route)
		if return_route.size() < 2:
			continue
		var complete_route: Array[Vector2i] = road_route.duplicate()
		for cell_index in range(1, return_route.size()):
			complete_route.append(return_route[cell_index])
		# Begin one road cell past the source and close the patrol cycle by
		# continuing through the source onto that same outbound edge. This keeps
		# position and heading continuous when the animation wraps around.
		if complete_route.size() >= 3 and complete_route[0] == complete_route[complete_route.size() - 1]:
			var continuous_route: Array[Vector2i] = []
			for route_index in range(1, complete_route.size()):
				continuous_route.append(complete_route[route_index])
			continuous_route.append(complete_route[1])
			complete_route = continuous_route
		var world_route: Array[Vector3] = []
		for cell: Vector2i in complete_route:
			world_route.append(territory.cell_world(cell.x, cell.y) + Vector3(0, 0.32, 0))
		routes.append(world_route)
	return routes

func campaign_level_count(type_id: String, minimum_level: int) -> int:
	var total := 0
	for entry: Dictionary in all_buildings():
		if entry.type_id == type_id and not bool(entry.get("shanty", false)) and int(entry.get("level", 1)) >= minimum_level:
			total += 1
	return total

func campaign_stage_title(stage: int = -1) -> String:
	var value := campaign_stage if stage < 0 else stage
	var titles_ru := ["", "Первый квартал", "Живой район", "Городские службы", "Элитная застройка", "Деловой центр", "Растущий горизонт", "Новый центр", "Большой город", "Мегаполис", "Город будущего", "За рекой", "Первые фермы", "Зерно и пастбища", "Животноводство", "Фермерская логистика", "Вечерний город", "Досуг и аппетит", "Большая сцена", "Курорт", "Зима близко"]
	var titles_en := ["", "First neighborhood", "A living district", "City services", "Elite development", "Business center", "Growing skyline", "New center", "Big city", "Metropolis", "City of tomorrow", "Across the river", "First farms", "Grain and pastures", "Livestock", "Farm logistics", "Evening city", "Leisure and appetite", "The big stage", "Resort", "Winter is coming"]
	var index := clampi(value, 1, titles_ru.size() - 1)
	return titles_ru[index] if language == "ru" else titles_en[index]

func campaign_mood() -> int:
	var score := int(district_happiness_report().get("score", -1))
	return score if score >= 0 else happiness()

func campaign_stage_goal_met(stage: int = -1) -> bool:
	var value := campaign_stage if stage < 0 else stage
	match value:
		1: return has_city_hall() and district_house_count() >= 1 and campaign_population_count("fire_station") + campaign_population_count("depot") >= 1
		2: return district_house_count() >= 3 and campaign_population_count("cafe") + campaign_population_count("park") >= 1 and campaign_level_count("house", 2) >= 1
		3: return district_house_count() >= 5 and campaign_population_count("fire_station") + campaign_population_count("police_station") + campaign_population_count("hospital") >= 2 and campaign_level_count("house", 3) >= 1
		4: return campaign_population_count("elite_residence") >= 1
		5: return campaign_population_count("business_tower") >= 1
		6: return campaign_population_count("business_tower") >= 2 and campaign_population_count("elite_residence") >= 2 and not logistics_center_entry().is_empty() and logistics_warehouse_count() >= 1
		7: return campaign_population_count("business_tower") >= 3 and campaign_mood() >= 65
		8: return campaign_population_count("business_tower") >= 4 and campaign_mood() >= 72
		9: return campaign_population_count("business_tower") >= 6 and campaign_mood() >= 78
		10: return campaign_population_count("business_tower") >= 8 and campaign_mood() >= 85
		11: return territory.river_frontier_ready() and territory.bridge_built
		12: return farm_module_built(0)
		13: return farm_module_built(1)
		14: return farm_module_built(2)
		15: return farm_module_built(3)
		16: return campaign_population_count("street_lamp") >= 3 and campaign_population_count("wind_turbine") >= 1
		17: return campaign_population_count("fitness_club") >= 1 and campaign_population_count("pizzeria") >= 1
		18: return campaign_population_count("theatre") >= 1 and campaign_population_count("battery") >= 1
		19: return campaign_population_count("aquapark") >= 1 and campaign_population_count("amusement_park") >= 1
		20: return campaign_population_count("heat_plant") >= 1 and campaign_mood() >= 60
		_: return false

# Farm chapters 12-15 are built inside the "Ферма" location (its four modules),
# not on the city grid.
func farm_module_built(index: int) -> bool:
	return external_locations.module_built("farm_campus", index)

func campaign_stage_progress() -> float:
	match campaign_stage:
		1: return minf(1.0, float(int(has_city_hall()) + int(district_house_count() >= 1) + int(campaign_population_count("fire_station") + campaign_population_count("depot") >= 1)) / 3.0)
		2: return minf(1.0, float(int(district_house_count() >= 3) + int(campaign_population_count("cafe") + campaign_population_count("park") >= 1) + int(campaign_level_count("house", 2) >= 1)) / 3.0)
		3: return minf(1.0, float(int(district_house_count() >= 5) + int(campaign_population_count("fire_station") + campaign_population_count("police_station") + campaign_population_count("hospital") >= 2) + int(campaign_level_count("house", 3) >= 1)) / 3.0)
		4: return minf(1.0, float(campaign_population_count("elite_residence")))
		5: return minf(1.0, float(campaign_population_count("business_tower")))
		6: return minf(1.0, float(mini(2, campaign_population_count("business_tower")) + mini(2, campaign_population_count("elite_residence")) + int(not logistics_center_entry().is_empty()) + mini(1, logistics_warehouse_count())) / 6.0)
		11: return 1.0 if territory.river_frontier_ready() and territory.bridge_built else 0.0
		12: return float(int(farm_module_built(0)))
		13: return float(int(farm_module_built(1)))
		14: return float(int(farm_module_built(2)))
		15: return float(int(farm_module_built(3)))
		16: return minf(1.0, float(mini(3, campaign_population_count("street_lamp")) + mini(1, campaign_population_count("wind_turbine"))) / 4.0)
		17: return minf(1.0, float(mini(1, campaign_population_count("fitness_club")) + mini(1, campaign_population_count("pizzeria"))) / 2.0)
		18: return minf(1.0, float(mini(1, campaign_population_count("theatre")) + mini(1, campaign_population_count("battery"))) / 2.0)
		19: return minf(1.0, float(mini(1, campaign_population_count("aquapark")) + mini(1, campaign_population_count("amusement_park"))) / 2.0)
		20: return minf(1.0, float(mini(1, campaign_population_count("heat_plant"))) * 0.7 + minf(1.0, float(campaign_mood()) / 60.0) * 0.3)
		_:
			var tower_goal := 3 if campaign_stage == 7 else (4 if campaign_stage == 8 else (6 if campaign_stage == 9 else 8))
			var mood_goal := 65 if campaign_stage == 7 else (72 if campaign_stage == 8 else (78 if campaign_stage == 9 else 85))
			var tower_progress := minf(1.0, float(campaign_population_count("business_tower")) / float(tower_goal))
			var mood_progress := minf(1.0, float(campaign_mood()) / float(mood_goal))
			return tower_progress * 0.8 + mood_progress * 0.2

func campaign_stars_for_time(seconds: float) -> int:
	return 3 if seconds <= 600.0 else (2 if seconds <= 1800.0 else 1)

func campaign_stage_reward(stage: int = -1) -> int:
	var value := campaign_stage if stage < 0 else stage
	if value < 1 or value > MAX_CAMPAIGN_STAGE:
		return 0
	match value:
		1: return 400
		2: return 600
		3: return 1400
		4: return 1200
		5: return 1500
		6: return 1800
		11: return 2500
		12: return 1400
		13: return 1800
		14: return 2200
		15: return 2800
		16: return 3000
		17: return 3200
		18: return 3600
		19: return 4200
		20: return 4800
		_: return 1200 + maxi(0, value - 7) * 200

func grant_campaign_stage_reward(stage: int) -> int:
	if stage <= 0 or stage > MAX_CAMPAIGN_STAGE or campaign_reward_granted_stage >= stage:
		return 0
	var reward := campaign_stage_reward(stage)
	budget = mini(MAX_SAVED_BUDGET, budget + reward)
	campaign_reward_granted_stage = stage
	return reward

# Crystals: earned in the mini games, paid to finish a campaign stage.
# Stages 1-3 (tutorial) are free. CRYSTAL_NEED_SCALE is kept small while the
# game is being tested; raise it (x6..x10) before release so later stages
# take hours instead of minutes.
const CRYSTAL_NEED_SCALE := 1.0
var crystals := 0

func campaign_crystal_need(stage: int = -1) -> int:
	var value := campaign_stage if stage < 0 else stage
	if value <= 3:
		return 0
	return int(round(float(value - 1) * CRYSTAL_NEED_SCALE))

func campaign_crystals_ok() -> bool:
	return crystals >= campaign_crystal_need()

func campaign_total_progress() -> float:
	var need := campaign_crystal_need()
	if need <= 0:
		return campaign_stage_progress()
	return (campaign_stage_progress() + minf(1.0, float(crystals) / float(need))) * 0.5

# Tester menu helpers (hidden in Settings behind 7 taps on the quality caption).
func debug_set_stage(stage: int) -> void:
	campaign_stage = clampi(stage, 1, MAX_CAMPAIGN_STAGE)
	campaign_completed_stage = campaign_stage - 1
	campaign_complete_pending = false
	campaign_finished = false
	campaign_elapsed_seconds = 0.0
	territory.set_expansion_level(campaign_stage)
	save_game()

# Tester helper: a long road with one row of every useful building on each side.
func _debug_clear(col: int, row: int, fp: Vector2i) -> void:
	for dy in range(fp.y):
		for dx in range(fp.x):
			if territory.in_bounds(col + dx, row + dy):
				territory.revealed[row + dy][col + dx] = true
				if territory.cells[row + dy][col + dx] in ["forest", "free"]:
					territory.cells[row + dy][col + dx] = "free"

func _debug_place(type_id: String, cursor: int, road_row: int, north: bool) -> int:
	# Returns the column after the placed building, or -1 when nothing fit.
	var fp: Vector2i = Catalog.footprint_cells(type_id)
	var pitch_x := fp.x + 1
	var pitch_y := fp.y + 1
	var col := cursor
	while posmod(col - territory.CITY_HALL_SITE.x, pitch_x) != 0:
		col += 1
	for gap in range(0, 4):
		var row := (road_row - fp.y - gap) if north else (road_row + 1 + gap)
		if posmod(row - territory.CITY_HALL_SITE.y, pitch_y) != 0:
			continue
		_debug_clear(col, row, fp)
		if territory.place_building(col, row, type_id):
			return col + fp.x + 1
	return -1

func debug_build_demo() -> int:
	debug_set_stage(MAX_CAMPAIGN_STAGE)
	budget += 100000
	add_crystals(200)
	var road_row := 36
	# Spur south from the City Hall road ring, then a long street east.
	var road_cells: Array[Vector2i] = []
	for row in range(21, road_row + 1):
		road_cells.append(Vector2i(11, row))
	for col in range(12, 84):
		road_cells.append(Vector2i(col, road_row))
	for road_cell: Vector2i in road_cells:
		_debug_clear(road_cell.x, road_cell.y, Vector2i(1, 1))
		if territory.cells[road_cell.y][road_cell.x] == "free":
			territory.place_road(road_cell.x, road_cell.y)
	var north := ["house", "house", "house", "house", "cafe", "supermarket", "park", "pizzeria", "hospital", "fitness_club", "theatre", "house"]
	var south := ["house", "house", "house", "fire_station", "police_station", "depot", "power_plant", "wind_turbine", "solar_panel", "heat_plant", "bus_depot", "house"]
	var placed := 0
	var cursor := 12
	for type_id: String in north:
		var next := _debug_place(type_id, cursor, road_row, true)
		if next >= 0:
			placed += 1
			cursor = next
	cursor = 12
	for type_id: String in south:
		var next2 := _debug_place(type_id, cursor, road_row, false)
		if next2 >= 0:
			placed += 1
			cursor = next2
	save_game()
	return placed

func debug_break_power() -> int:
	var count := 0
	for entry: Dictionary in territory.buildings:
		if trigger_power_fault(str(entry.get("instance_id", ""))):
			count += 1
	return count

func add_crystals(amount: int) -> void:
	crystals = maxi(0, crystals + amount)

# Crystals are a scarce long-term upgrade currency.  Every building upgrade
# consumes them in addition to coins, so late-game crystals remain useful.
func upgrade_crystal_cost(level: int) -> int:
	if level <= 0 or level >= 3:
		return 0
	return 2 if level == 1 else 4

func evaluate_campaign_stage() -> void:
	if not empty_city_mode or campaign_complete_pending or campaign_finished or not campaign_stage_goal_met():
		return
	if not campaign_crystals_ok():
		return
	crystals -= campaign_crystal_need()
	campaign_complete_pending = true
	campaign_completed_stage = campaign_stage
	campaign_star_rating = campaign_stars_for_time(campaign_elapsed_seconds)
	grant_campaign_stage_reward(campaign_completed_stage)
	save_game()

func continue_campaign() -> void:
	if not campaign_complete_pending:
		return
	# Backfill rewards for a saved completion created before stage payouts existed.
	grant_campaign_stage_reward(campaign_completed_stage)
	if campaign_completed_stage >= MAX_CAMPAIGN_STAGE:
		campaign_finished = true
		post_campaign_mode = true
		post_campaign_cycle += 1
		refresh_city_prestige()
	else:
		campaign_stage = campaign_completed_stage + 1
	campaign_elapsed_seconds = 0.0
	campaign_complete_pending = false
	territory.set_expansion_level(campaign_stage)
	save_game()

# Post-campaign progression is deliberately additive: it rewards a healthy,
# developed city while keeping the main campaign and existing buildings intact.
func refresh_city_prestige() -> int:
	var happiness_score := maxi(0, campaign_mood())
	var quality_score := maxi(0, int(round(district_quality())))
	var buildings_score := mini(100, all_buildings().size() * 2)
	var solved_score := mini(100, maxi(0, 100 - active_problem_count() * 10))
	city_prestige = clampi(happiness_score * 2 + quality_score + buildings_score + solved_score + post_campaign_cycle * 25, 0, 10000)
	ensure_post_campaign_goal()
	return city_prestige

func ensure_post_campaign_goal() -> void:
	if not post_campaign_available() or post_campaign_goal_target > 0:
		return
	post_campaign_goal_target = city_prestige + 100
	post_campaign_goal_reward = clampi(2 + post_campaign_cycle, 2, 10)
	post_campaign_goal_claimed = false

func track_local_active_day(delta: float) -> void:
	var today := Time.get_date_string_from_system()
	if active_day_key != today:
		active_day_key = today
		active_day_session_seconds = 0.0
	active_play_seconds += maxf(0.0, delta)
	active_day_session_seconds += maxf(0.0, delta)
	if active_day_session_seconds >= ACTIVE_DAY_MIN_SECONDS and today not in active_day_keys:
		active_day_keys.append(today)
		active_day_keys.sort()
		save_game()

func active_days_count() -> int:
	return active_day_keys.size()

func time_achievement_level() -> int:
	var count := active_days_count()
	var level := 0
	for required in TIME_ACHIEVEMENT_DAYS:
		if count >= required:
			level += 1
	return level

func next_time_achievement_days() -> int:
	var count := active_days_count()
	for required in TIME_ACHIEVEMENT_DAYS:
		if count < required:
			return required
	return TIME_ACHIEVEMENT_DAYS[-1]

func time_achievement_status() -> String:
	var level := time_achievement_level()
	if level >= TIME_ACHIEVEMENT_DAYS.size():
		return tr_text("Летопись города · максимальный уровень", "City Chronicle · maximum level")
	var next_days := next_time_achievement_days()
	return tr_text("Летопись города · %d/%d активных дней", "City Chronicle · %d/%d active days") % [active_days_count(), next_days]

func post_campaign_goal_text() -> String:
	if not post_campaign_available():
		return ""
	ensure_post_campaign_goal()
	if post_campaign_goal_claimed:
		return tr_text("Новая цель готовится", "A new goal is being prepared")
	return tr_text("Следующая цель: престиж %d · награда ◆%d", "Next goal: prestige %d · reward ◆%d") % [post_campaign_goal_target, post_campaign_goal_reward]

func post_campaign_goal_progress() -> float:
	if not post_campaign_available():
		return 0.0
	ensure_post_campaign_goal()
	return clampf(float(city_prestige) / maxf(1.0, float(post_campaign_goal_target)), 0.0, 1.0)

func claim_post_campaign_goal_if_ready() -> bool:
	if not post_campaign_available():
		return false
	ensure_post_campaign_goal()
	if post_campaign_goal_claimed or city_prestige < post_campaign_goal_target:
		return false
	add_crystals(post_campaign_goal_reward)
	post_campaign_goal_claimed = true
	post_campaign_cycle += 1
	post_campaign_goal_target = city_prestige + 100
	post_campaign_goal_reward = clampi(2 + post_campaign_cycle, 2, 10)
	post_campaign_goal_claimed = false
	save_game()
	return true

func post_campaign_available() -> bool:
	return post_campaign_mode or campaign_finished

func acknowledge_campaign_intro() -> void:
	if campaign_intro_acknowledged_stage >= campaign_stage:
		return
	campaign_intro_acknowledged_stage = campaign_stage
	save_game()

func district_house_count() -> int:
	var total := 0
	for entry: Dictionary in all_buildings():
		if entry.type_id == "house" and not bool(entry.get("shanty", false)):
			total += 1
	return total

func district_task_progress() -> int:
	var done := 0
	var cleared := 0
	for row in territory.cells:
		for state in row:
			if state == "free":
				cleared += 1
	for task: Dictionary in district_tasks:
		var complete := bool(task.get("done", false))
		match str(task.id):
			"city_hall": complete = has_city_hall()
			"first_home": complete = district_house_count() >= 1
			"first_service":
				for entry: Dictionary in territory.buildings:
					if Catalog.is_service(entry.type_id):
						complete = true
						break
			"clear_3": complete = cleared >= 3
			"build_4": complete = district_house_count() >= 4
			"fire_station": complete = has_service_building("fire_station")
			"quality_60": complete = district_quality() >= 60.0
		task.done = complete
		if complete:
			done += 1
	return done

func record_placement_bonus(target: Dictionary) -> int:
	var bonus := 0
	var target_position: Vector3 = target.get("position", territory.building_center(territory.building_by_id(str(target.get("instance_id", "")))))
	for entry: Dictionary in all_buildings():
		if entry.instance_id == target.instance_id or entry.position.distance_to(target_position) >= AMENITY_RADIUS:
			continue
		if entry.type_id == "house":
			bonus += 2 * int(entry.get("level", 1))
		elif entry.type_id in ["cafe", "park"] and entry.type_id != target.type_id:
			bonus += 3 * int(entry.get("level", 1))
	return bonus

func placement_bonus(index: int, kind: String) -> int:
	var bonus := 0
	for entry: Dictionary in all_buildings():
		if entry.get("legacy_plot", -1) != index and entry.position.distance_to(building_world(index)) < AMENITY_RADIUS:
			if entry.type_id == "house":
				bonus += 2 * entry.level
			if (kind == "cafe" and entry.type_id == "park") or (kind == "park" and entry.type_id == "cafe"):
				bonus += 3 * entry.level
	return bonus

func house_residents(index: int) -> int:
	return record_residents(legacy_record(index))

func legacy_record(index: int) -> Dictionary:
	return {"instance_id": "pine_district_legacy_%d" % index, "type_id": buildings[index], "legacy_plot": index, "level": building_level(index), "position": building_world(index)}

func all_buildings() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(24):
		if buildings[index] != "empty":
			result.append(legacy_record(index))
	for entry: Dictionary in territory.buildings:
		if not entry.has("legacy_plot"):
			var record := entry.duplicate(true)
			record.position = territory.building_center(entry)
			record.level = int(entry.get("level", 1))
			result.append(record)
	return result

func record_water(entry: Dictionary) -> bool:
	if entry.has("legacy_plot"):
		return has_water(entry.legacy_plot)
	for incident: Dictionary in incidents.values():
		# A leak warning identifies the damaged line but does not cut the home off
		# before the player's reaction window expires.
		if str(incident.get("type", "")) == "leak" and str(incident.get("target_id", "")) == str(entry.get("instance_id", "")) and str(incident.get("state", "new")) == "overdue":
			return false
	return true

func food_stock_capacity(type_id: String, level_value: int = 1) -> float:
	var base := 240.0 if type_id == "cafe" else (600.0 if type_id == "supermarket" else 0.0)
	return base * float(clampi(level_value, 1, 3))

func food_stock_for(entry: Dictionary) -> float:
	var type_id := str(entry.get("type_id", ""))
	if type_id not in ["cafe", "supermarket"]:
		return 0.0
	return clampf(float(entry.get("food_stock", food_stock_capacity(type_id, int(entry.get("level", 1))))), 0.0, food_stock_capacity(type_id, int(entry.get("level", 1))))

func initialize_food_stocks() -> void:
	for entry: Dictionary in territory.buildings:
		if entry.type_id in ["cafe", "supermarket"] and not entry.has("food_stock"):
			entry.food_stock = food_stock_capacity(str(entry.type_id), int(entry.get("level", 1)))

func food_delivery_covers(entry: Dictionary) -> bool:
	var center := logistics_center_entry()
	if center.is_empty():
		return false
	for supplied: Dictionary in logistics_covered_buildings(str(center.instance_id)):
		if str(supplied.get("instance_id", "")) == str(entry.get("instance_id", "")):
			return true
	return false

func food_access_for(entry: Dictionary) -> bool:
	_food_access_stats.calls = int(_food_access_stats.calls) + 1
	if not entry.has("col") or not is_residential_type(str(entry.get("type_id", ""))):
		return false
	var signature := _food_access_state_signature()
	if signature != _food_access_cache_signature:
		_food_access_cache_signature = signature
		_food_access_cache.clear()
	var identifier := str(entry.get("instance_id", ""))
	if _food_access_cache.has(identifier):
		_food_access_stats.hits = int(_food_access_stats.hits) + 1
		return bool(_food_access_cache[identifier])
	_food_access_stats.misses = int(_food_access_stats.misses) + 1
	var point := territory.building_center(entry)
	for neighbor: Dictionary in all_buildings():
		_food_access_stats.buildings_checked = int(_food_access_stats.buildings_checked) + 1
		if neighbor.type_id in ["cafe", "supermarket"] and food_stock_for(neighbor) > 0.0 and neighbor.position.distance_to(point) <= AMENITY_RADIUS and territory.road_distance_between_buildings(entry, neighbor) >= 0:
			_food_access_cache[identifier] = true
			return true
	var accessible := food_delivery_covers(entry)
	_food_access_cache[identifier] = accessible
	return accessible

func connected_to_residential_network(entry: Dictionary) -> bool:
	if not entry.has("col"):
		return false
	var hall: Dictionary = {}
	for candidate: Dictionary in territory.buildings:
		if str(candidate.get("type_id", "")) == TerritoryGrid.CITY_HALL_TYPE:
			hall = candidate
			break
	return not hall.is_empty() and territory.road_distance_between_buildings(entry, hall) >= 0

# Farm production. Fields, pastures and livestock yards grow goods inside the
# building itself; the player taps a ready building to bring the goods to the
# farm warehouse. Field grain feeds the mill, which turns it into flour worth
# 1.5x. A collection made soon after the building filled up pays a bonus, and a
# level 2 barn sends a crew to collect full buildings automatically (no bonus).
# Barns and the farm warehouse set the storage limit; shops served by logistics
# refill faster from the farm warehouse.
const FARM_OUTPUT_PER_MINUTE := {"field": 10.0, "pasture": 6.0, "livestock_yard": 10.0}
const FARM_STORAGE_PER_BUILDING := {"barn": 300.0, "farm_warehouse": 600.0}
const FARM_SHOP_BONUS := 0.03
const FARM_FILL_MINUTES := 6.0
const FARM_READY_SHARE := 0.5
const FARM_TIMELY_MINUTES := 3.0
const FARM_TIMELY_BONUS := 1.2
const MILL_THROUGHPUT_PER_MINUTE := 12.0
const MILL_FLOUR_RATIO := 1.5
const BAKERY_THROUGHPUT_PER_MINUTE := 8.0
const BAKERY_BREAD_RATIO := 2.0
const AUTO_COLLECT_BARN_LEVEL := 2

func is_farm_producer(type_id: String) -> bool:
	return FARM_OUTPUT_PER_MINUTE.has(type_id) or type_id in ["mill", "bakery"]

func farm_building_rate(entry: Dictionary) -> float:
	var type_id := str(entry.get("type_id", ""))
	var boost := 1.0 + external_locations.total_of("farm_boost")
	var level_value := float(clampi(int(entry.get("level", 1)), 1, 3))
	if type_id == "mill":
		return MILL_THROUGHPUT_PER_MINUTE * level_value * boost
	if type_id == "bakery":
		return BAKERY_THROUGHPUT_PER_MINUTE * level_value * boost
	return float(FARM_OUTPUT_PER_MINUTE.get(type_id, 0.0)) * level_value * boost

func farm_building_capacity(entry: Dictionary) -> float:
	return farm_building_rate(entry) * FARM_FILL_MINUTES * farm_output_ratio(str(entry.get("type_id", "")))

# Goods produced per unit of input: mill 1.5 flour per grain, bakery 2 bread per flour.
func farm_output_ratio(type_id: String) -> float:
	if type_id == "mill":
		return MILL_FLOUR_RATIO
	if type_id == "bakery":
		return BAKERY_BREAD_RATIO
	return 1.0

func farm_has_type(type_id: String) -> bool:
	return farm_type_count(type_id) > 0

func farm_ready_amount(entry: Dictionary) -> float:
	return clampf(float(entry.get("ready", 0.0)), 0.0, farm_building_capacity(entry))

func farm_is_ready(entry: Dictionary) -> bool:
	var capacity := farm_building_capacity(entry)
	return capacity > 0.0 and farm_ready_amount(entry) >= capacity * FARM_READY_SHARE

func farm_has_mill() -> bool:
	return farm_has_type("mill")

func farm_auto_collect_enabled() -> bool:
	return territory.buildings.any(func(entry: Dictionary) -> bool: return str(entry.get("type_id", "")) == "barn" and int(entry.get("level", 1)) >= AUTO_COLLECT_BARN_LEVEL)

func farm_production_per_minute() -> float:
	var total := 0.0
	for entry: Dictionary in territory.buildings:
		if FARM_OUTPUT_PER_MINUTE.has(str(entry.get("type_id", ""))):
			total += farm_building_rate(entry)
	return total

func farm_storage_capacity() -> float:
	var capacity := 0.0
	var has_farm := false
	for entry: Dictionary in territory.buildings:
		var type_id := str(entry.get("type_id", ""))
		if Catalog.is_farm(type_id):
			has_farm = true
		if FARM_STORAGE_PER_BUILDING.has(type_id):
			capacity += float(FARM_STORAGE_PER_BUILDING[type_id]) * float(clampi(int(entry.get("level", 1)), 1, 3))
	return (300.0 + capacity) if has_farm else 0.0

func farm_free_space() -> float:
	return maxf(0.0, farm_storage_capacity() - farm_stock - farm_grain - farm_flour)

# Why a farm building is not producing or cannot be collected right now.
# Empty string means everything is fine.
func farm_building_issue(entry: Dictionary) -> String:
	var type_id := str(entry.get("type_id", ""))
	if not is_farm_producer(type_id):
		return ""
	if is_ruined(str(entry.get("instance_id", ""))) or house_damage(str(entry.get("instance_id", ""))) > 0:
		return "damaged"
	var capacity := farm_building_capacity(entry)
	if type_id == "mill" and farm_grain < 1.0 and farm_ready_amount(entry) < capacity:
		return "no_grain"
	if type_id == "bakery" and farm_flour < 1.0 and farm_ready_amount(entry) < capacity:
		return "no_flour"
	if farm_ready_amount(entry) >= capacity and farm_free_space() < 1.0:
		return "storage_full"
	return ""

# ---- Day and night, power --------------------------------------------------
const DAY_LENGTH_SECONDS := 480.0
const NIGHT_DARKNESS_BELOW := 0.15
const LAMP_RADIUS_CELLS := 5.0
const BATTERY_CAPACITY := 6000.0
const POWER_FAULT_TYPES := ["power_plant", "wind_turbine", "solar_panel", "heat_plant"]
const POWER_FAULT_MEAN_SECONDS := 480.0
const POWER_FAULT_DEGRADE_SECONDS := 90.0
const POWER_FAULT_LOSS_PER_SECOND := 1.2
const POWER_SUPPLY := {"wind_turbine": 60.0, "solar_panel": 45.0, "power_plant": 180.0}
const POWER_DEMAND := {"house": 3.0, "elite_residence": 8.0, "business_tower": 14.0, "cafe": 5.0, "supermarket": 9.0, "fire_station": 6.0, "police_station": 6.0, "hospital": 12.0, "depot": 4.0, "logistics_center": 10.0, "warehouse": 4.0, "mill": 6.0, "bakery": 8.0, "livestock_yard": 4.0, "farm_warehouse": 3.0, "fitness_club": 8.0, "pizzeria": 8.0, "theatre": 18.0, "aquapark": 30.0, "amusement_park": 40.0, "street_lamp": 1.0, "heat_plant": 20.0}
const LEISURE_ENVIRONMENT := {"fitness_club": 4, "pizzeria": 2, "theatre": 6, "aquapark": 7, "amusement_park": 8}
var day_time: float = 0.35

# Seasons (from stage 20): three days each, starting in autumn so the first winter
# is a visible deadline. Winter needs heat: homes lose happiness when it is short.
const SEASON_DAYS := 3
const HEAT_SUPPLY_PER_PLANT := 80.0
const HEAT_DEMAND := {"house": 5.0, "elite_residence": 10.0, "business_tower": 14.0, "cafe": 4.0, "supermarket": 4.0, "hospital": 8.0}
var season_days: int = 0
var season_notice: String = ""

func seasons_enabled() -> bool:
	return empty_city_mode and campaign_stage >= 20

# 0 spring, 1 summer, 2 autumn, 3 winter
func season_index() -> int:
	return (int(season_days / SEASON_DAYS) + 2) % 4

func is_winter() -> bool:
	return seasons_enabled() and season_index() == 3

func season_key() -> String:
	return ["spring", "summer", "autumn", "winter"][season_index()]

func heat_demand() -> float:
	var total := 0.0
	for entry: Dictionary in territory.buildings:
		if bool(entry.get("shanty", false)):
			continue
		total += float(HEAT_DEMAND.get(str(entry.get("type_id", "")), 0.0))
	return total

func heat_supply() -> float:
	var plants := farm_type_count("heat_plant")
	if plants <= 0:
		return 0.0
	# A heat plant runs on electricity: a blackout cools the city too.
	var powered := 1.0 if not power_enabled() else clampf(power_ratio / 0.6, 0.0, 1.0)
	return HEAT_SUPPLY_PER_PLANT * float(plants) * powered

func heat_ratio() -> float:
	var demand := heat_demand()
	return 1.0 if demand <= 0.0 else clampf(heat_supply() / demand, 0.0, 1.0)

func advance_season_day() -> void:
	if not seasons_enabled():
		return
	var before := season_index()
	season_days += 1
	var after := season_index()
	if after != before:
		season_notice = season_key()
	elif after == 2 and int(season_days % SEASON_DAYS) == SEASON_DAYS - 1 and heat_ratio() < 1.0:
		season_notice = "winter_soon"

# Daily market order: the city asks for farm goods; delivering in time pays a premium.
const MARKET_ORDER_REWARD_PER_UNIT := 3
const MARKET_ORDER_DAYS := 2
var market_order_amount: int = 0
var market_order_reward: int = 0
var market_order_days_left: int = 0
var market_order_fresh: bool = false
var market_order_id: String = ""
var market_order_serial: int = 0
var market_order_history: Array[Dictionary] = []
var notification_history: Array[Dictionary] = []

func _trim_history(entries: Array[Dictionary], limit: int = 10) -> void:
	# Keep unread entries even when the visible history is full. This prevents a
	# notification from disappearing before the player has had a chance to read it.
	while entries.size() > limit:
		var removable := -1
		for i in range(entries.size()):
			if bool(entries[i].get("read", false)):
				removable = i
				break
		if removable < 0:
			break
		entries.remove_at(removable)

func record_notification(kind: String, title: String, message: String, metadata: Dictionary = {}) -> void:
	notification_history.append({"id": "notice_%d" % Time.get_ticks_usec(), "kind": kind, "title": title, "message": message, "read": false, "metadata": metadata.duplicate(true)})
	_trim_history(notification_history)

func unread_order_count() -> int:
	var count := 0
	for entry: Dictionary in market_order_history:
		if not bool(entry.get("read", false)):
			count += 1
	for entry: Dictionary in notification_history:
		if not bool(entry.get("read", false)):
			count += 1
	return count

func mark_order_read(identifier: String) -> void:
	for entry: Dictionary in market_order_history:
		if str(entry.get("id", "")) == identifier:
			entry["read"] = true
	for entry: Dictionary in notification_history:
		if str(entry.get("id", "")) == identifier:
			entry["read"] = true

func _set_market_order_status(status: String) -> void:
	for entry: Dictionary in market_order_history:
		if str(entry.get("id", "")) == market_order_id:
			entry["status"] = status
			entry["days_left"] = market_order_days_left
			return

func new_day_market() -> void:
	advance_season_day()
	if market_order_amount > 0:
		market_order_days_left -= 1
		if market_order_days_left <= 0:
			_set_market_order_status("expired")
			market_order_amount = 0
			market_order_reward = 0
			market_order_id = ""
	if market_order_amount == 0 and farm_storage_capacity() > 0.0:
		market_order_amount = maxi(10, int(round(farm_storage_capacity() * 0.3 / 5.0)) * 5)
		market_order_reward = int(round(float(market_order_amount * MARKET_ORDER_REWARD_PER_UNIT) * (1.0 + external_locations.total_of("order_bonus"))))
		market_order_days_left = MARKET_ORDER_DAYS
		market_order_serial += 1
		market_order_id = "order_%d" % market_order_serial
		market_order_history.append({"id": market_order_id, "status": "active", "amount": market_order_amount, "reward": market_order_reward, "days_left": market_order_days_left, "read": false})
		_trim_history(market_order_history)
		market_order_fresh = true

func market_order_ready() -> bool:
	return market_order_amount > 0 and farm_stock >= float(market_order_amount)

func market_order_fulfill() -> bool:
	if not market_order_ready():
		return false
	var paid := market_order_reward
	farm_stock -= float(market_order_amount)
	budget += paid
	_set_market_order_status("completed")
	market_order_amount = 0
	market_order_reward = 0
	market_order_days_left = 0
	market_order_id = ""
	return true
var power_ratio: float = 1.0
var battery_charge: float = 0.0

func game_hour() -> float:
	return day_time * 24.0

func daylight() -> float:
	var hour := game_hour()
	if hour < 6.0 or hour > 20.0:
		return 0.0
	return clampf(sin((hour - 6.0) / 14.0 * PI) * 1.4, 0.0, 1.0)

func is_night() -> bool:
	return daylight() < NIGHT_DARKNESS_BELOW

func wind_strength() -> float:
	return clampf(0.55 + 0.45 * sin(day_time * TAU * 2.3), 0.1, 1.0)

# Regional campuses: access road first, then four parts in order.
var region_event_log: Array = []

func region_resolve_event(location_id: String) -> String:
	if not external_locations.event_active(location_id):
		return "none"
	if budget < ExternalLocations.EVENT_FIX_COST:
		return "money"
	budget -= ExternalLocations.EVENT_FIX_COST
	external_locations.resolve_event(location_id)
	budget += ExternalLocations.EVENT_FIX_REWARD
	save_game()
	return "ok"

var links_ready := false

func river_axis_x() -> float:
	return TerritoryGrid.ORIGIN.x + (float(territory.river_cols.x) + float(territory.river_cols.y)) * 0.5 * TerritoryGrid.CELL_SIZE

func refresh_location_links() -> void:
	for location_id: String in ExternalLocations.DEFINITIONS:
		var now: bool = territory.gate_linked(ExternalLocations.gate_cell(location_id, river_axis_x())) if external_locations.road_built(location_id) else false
		var before: bool = external_locations.is_linked(location_id)
		external_locations.linked[location_id] = now
		if now and not before:
			# The gate cell itself becomes a city road tile, so the city road and
			# the location road form one continuous network.
			territory.pave_gate_cell(ExternalLocations.gate_cell(location_id, river_axis_x()))
			if links_ready:
				link_events.append(location_id)
	links_ready = true

func region_build_road(location_id: String) -> String:
	if not ExternalLocations.DEFINITIONS.has(location_id):
		return "unknown"
	if external_locations.road_built(location_id):
		return "done"
	if campaign_stage < external_locations.road_stage(location_id):
		return "locked"
	if budget < ExternalLocations.ROAD_COST:
		return "money"
	budget -= ExternalLocations.ROAD_COST
	external_locations.build_road(location_id)
	save_game()
	return "ok"

func region_module_cost(location_id: String, index: int) -> int:
	var base := int(external_locations.module_def(location_id, index).get("cost", 0))
	return int(round(float(base) * Catalog.price_factor(maxi(1, campaign_stage - 4))))

func region_build_module(location_id: String, index: int) -> String:
	var state := external_locations.module_state(location_id, index, campaign_stage)
	if state != "available":
		return state
	var cost := region_module_cost(location_id, index)
	if budget < cost:
		return "money"
	budget -= cost
	external_locations.build_module(location_id, index)
	evaluate_campaign_stage()
	save_game()
	return "ok"

func power_enabled() -> bool:
	if campaign_stage >= 16 or campaign_finished:
		return true
	for type_id: String in Catalog.ENERGY_TYPES:
		if campaign_population_count(type_id) > 0:
			return true
	return false

func power_supply() -> float:
	var total := 0.0
	for entry: Dictionary in territory.buildings:
		var type_id := str(entry.get("type_id", ""))
		if not POWER_SUPPLY.has(type_id):
			continue
		var factor := 1.0
		if type_id == "wind_turbine":
			factor = wind_strength()
		elif type_id == "solar_panel":
			factor = daylight()
		if power_faults.has(str(entry.get("instance_id", ""))):
			# A broken plant gives 40% at first and nothing if it is left alone.
			factor *= 0.4 if float(power_faults[str(entry.get("instance_id", ""))]) < POWER_FAULT_DEGRADE_SECONDS else 0.0
		total += float(POWER_SUPPLY[type_id]) * factor
	# Regional solar and substation parts: solar only by day.
	total += external_locations.total_of("power") * (0.4 + 0.6 * daylight())
	return total

func power_demand() -> float:
	var total := 0.0
	for entry: Dictionary in territory.buildings:
		if bool(entry.get("shanty", false)):
			continue
		total += float(POWER_DEMAND.get(str(entry.get("type_id", "")), 0.0))
	return total * (1.0 + (1.0 - daylight()) * 0.5)

func battery_capacity() -> float:
	return BATTERY_CAPACITY * float(farm_type_count("battery")) + external_locations.total_of("battery")

func advance_power(delta: float) -> void:
	if not power_enabled():
		power_ratio = 1.0
		battery_charge = 0.0
		return
	advance_power_faults(delta)
	var supply := power_supply()
	var demand := power_demand()
	if demand <= 0.0:
		power_ratio = 1.0
	elif supply >= demand:
		battery_charge = minf(battery_capacity(), battery_charge + (supply - demand) * delta)
		power_ratio = 1.0
	else:
		var take := minf(battery_charge, (demand - supply) * maxf(delta, 0.001))
		battery_charge -= take
		power_ratio = clampf((supply + take / maxf(delta, 0.001)) / demand, 0.0, 1.0)
	battery_charge = minf(battery_charge, battery_capacity())

func power_fault_active(identifier: String) -> bool:
	return power_faults.has(identifier)

func power_fault_repair_cost(identifier: String) -> int:
	return 120 + mini(180, int(float(power_faults.get(identifier, 0.0)) * 1.5))

func power_fault_loss_per_minute() -> int:
	return int(round(POWER_FAULT_LOSS_PER_SECOND * 60.0))

func trigger_power_fault(identifier: String) -> bool:
	var entry: Dictionary = territory.building_by_id(identifier)
	if entry.is_empty() or str(entry.get("type_id", "")) not in POWER_FAULT_TYPES or power_faults.has(identifier):
		return false
	power_faults[identifier] = 0.0
	return true

func repair_power_fault(identifier: String) -> bool:
	if not power_faults.has(identifier):
		return false
	var cost := power_fault_repair_cost(identifier)
	if budget < cost:
		return false
	budget -= cost
	power_faults.erase(identifier)
	save_game()
	return true

# Plants wear out at random. A fault drains coins every second and, if it is
# left alone, cuts the plant's output to zero.
func advance_power_faults(delta: float) -> void:
	var alive := {}
	for entry: Dictionary in territory.buildings:
		var identifier := str(entry.get("instance_id", ""))
		if str(entry.get("type_id", "")) not in POWER_FAULT_TYPES:
			continue
		alive[identifier] = true
		if power_faults.has(identifier):
			continue
		if power_fault_rate_scale > 0.0 and randf() < delta * power_fault_rate_scale / POWER_FAULT_MEAN_SECONDS:
			power_faults[identifier] = 0.0
	for identifier in power_faults.keys():
		if not alive.has(identifier):
			power_faults.erase(identifier)
	if power_faults.is_empty():
		power_fault_loss_carry = 0.0
		return
	power_fault_loss_carry += delta * POWER_FAULT_LOSS_PER_SECOND * power_faults.size()
	var coins := int(power_fault_loss_carry)
	if coins > 0:
		power_fault_loss_carry -= float(coins)
		budget = maxi(0, budget - coins)
	for identifier in power_faults.keys():
		power_faults[identifier] = float(power_faults[identifier]) + delta

func lamp_lit() -> bool:
	return power_ratio >= 0.3 or battery_charge > 0.0

# A home counts as lit at night when a working lamp stands close by.
func home_has_street_light(point: Vector3) -> bool:
	if not lamp_lit():
		return false
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) == "street_lamp" and territory.building_center(entry).distance_to(point) <= TerritoryGrid.CELL_SIZE * LAMP_RADIUS_CELLS:
			return true
	return false

func leisure_environment(entry: Dictionary) -> int:
	var type_id := str(entry.get("type_id", ""))
	var value: int = int(LEISURE_ENVIRONMENT.get(type_id, 0))
	if value == 0:
		return 0
	if power_enabled() and power_ratio < 0.5 and type_id in ["aquapark", "amusement_park", "theatre", "fitness_club"]:
		return 0
	if type_id == "pizzeria" and farm_stock < 2.0:
		return 1
	if type_id == "theatre" and daylight() > 0.5:
		return value / 2
	return value

const FARM_BUILD_ORDER := ["field", "barn", "mill", "bakery", "pasture", "livestock_yard", "farm_warehouse"]

func farm_type_count(type_id: String) -> int:
	var count := 0
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) == type_id:
			count += 1
	return count

func farm_site_for(type_id: String) -> Vector2i:
	if not territory.bridge_built or maxi(city_level(), campaign_stage) < Catalog.unlock_level(type_id):
		return Vector2i(-1, -1)
	for site: Vector2i in territory.farm_campaign_sites():
		if territory.placement_reason(site.x, site.y, type_id) == "":
			return site
	return Vector2i(-1, -1)

# The next farm building worth building and why. Returns {} when the farm is
# complete (one of each) or farming is not open yet. Keys: type_id, reason
# ("start", "chain", "storage", "variety", "restore"), site (Vector2i, or
# (-1,-1) when no free lot exists), price, affordable.
func farm_next_suggestion() -> Dictionary:
	if not territory.bridge_built or maxi(city_level(), campaign_stage) < 12:
		return {}
	var wanted := ""
	var reason := "variety"
	if farm_type_count("field") == 0:
		wanted = "field"
		reason = "start"
	elif farm_type_count("barn") == 0:
		wanted = "barn"
		reason = "storage"
	elif farm_type_count("mill") == 0 and maxi(city_level(), campaign_stage) >= Catalog.unlock_level("mill"):
		wanted = "mill"
		reason = "chain"
	elif farm_storage_capacity() > 0.0 and farm_stock + farm_grain >= farm_storage_capacity() * 0.8 and farm_type_count("farm_warehouse") == 0 and maxi(city_level(), campaign_stage) >= Catalog.unlock_level("farm_warehouse"):
		wanted = "farm_warehouse"
		reason = "storage"
	else:
		for type_id: String in FARM_BUILD_ORDER:
			if farm_type_count(type_id) == 0 and maxi(city_level(), campaign_stage) >= Catalog.unlock_level(type_id):
				wanted = type_id
				break
	if wanted == "":
		return {}
	var price: int = Catalog.cost(wanted)
	return {"type_id": wanted, "reason": reason, "site": farm_site_for(wanted), "price": price, "affordable": budget >= price}

func farm_build_suggestion() -> bool:
	var suggestion := farm_next_suggestion()
	if suggestion.is_empty() or suggestion.site == Vector2i(-1, -1) or not suggestion.affordable:
		return false
	return build_grid_building(suggestion.site.x, suggestion.site.y, str(suggestion.type_id))

# Demolished farm buildings that can be put back right now.
func farm_restorable() -> Array:
	var result: Array = []
	for item: Dictionary in farm_blueprint:
		if territory.placement_reason(int(item.col), int(item.row), str(item.type_id)) == "":
			result.append(item)
	return result

func farm_restore_cost() -> int:
	var total := 0
	for item: Dictionary in farm_restorable():
		total += Catalog.cost(str(item.type_id))
	return total

# Rebuilds demolished farm buildings (level 1) while the budget lasts.
func farm_restore_all() -> int:
	var built := 0
	for item: Dictionary in farm_restorable():
		if budget >= Catalog.cost(str(item.type_id)) and build_grid_building(int(item.col), int(item.row), str(item.type_id)):
			farm_blueprint.erase(item)
			built += 1
	return built

func advance_farm_stock(minutes: int) -> bool:
	var changed := false
	var auto_collect := farm_auto_collect_enabled()
	# Pizzerias bake from farm goods: 2 per minute each while stock lasts.
	var pizzerias := farm_type_count("pizzeria")
	if pizzerias > 0 and farm_stock > 0.0:
		farm_stock = maxf(0.0, farm_stock - 2.0 * float(pizzerias) * float(minutes))
		changed = true
	var mill_present := farm_has_mill()
	# Grain without a mill goes straight to the warehouse as raw goods.
	if not mill_present and farm_grain > 0.0:
		var moved := minf(farm_grain, maxf(0.0, farm_storage_capacity() - farm_stock))
		farm_stock += moved
		farm_grain = 0.0
		changed = true
	if not farm_has_type("bakery") and farm_flour > 0.0:
		var moved_flour := minf(farm_flour, maxf(0.0, farm_storage_capacity() - farm_stock))
		farm_stock += moved_flour
		farm_flour = 0.0
		changed = true
	for entry: Dictionary in territory.buildings:
		var type_id := str(entry.get("type_id", ""))
		if not is_farm_producer(type_id) or farm_building_issue(entry) == "damaged":
			continue
		var capacity := farm_building_capacity(entry)
		var ready := farm_ready_amount(entry)
		var old_ready := ready
		if type_id == "mill":
			var take := minf(minf(farm_grain, farm_building_rate(entry) * float(minutes)), (capacity - ready) / MILL_FLOUR_RATIO)
			if take > 0.0:
				ready += take * MILL_FLOUR_RATIO
				farm_grain -= take
		elif type_id == "bakery":
			var flour_take := minf(minf(farm_flour, farm_building_rate(entry) * float(minutes)), (capacity - ready) / BAKERY_BREAD_RATIO)
			if flour_take > 0.0:
				ready += flour_take * BAKERY_BREAD_RATIO
				farm_flour -= flour_take
		else:
			ready = minf(capacity, ready + farm_building_rate(entry) * float(minutes))
		var full_before := old_ready >= capacity
		var age := float(entry.get("ready_age", 0.0))
		if ready >= capacity:
			var overflow := float(minutes) if full_before else maxf(0.0, float(minutes) - (capacity - old_ready) / maxf(0.001, farm_building_rate(entry) * farm_output_ratio(type_id)))
			age += overflow
		else:
			age = 0.0
		if not is_equal_approx(ready, old_ready) or not is_equal_approx(age, float(entry.get("ready_age", 0.0))):
			entry["ready"] = ready
			entry["ready_age"] = age
			changed = true
		if auto_collect and ready >= capacity:
			if not farm_collect(str(entry.get("instance_id", "")), false).is_empty():
				changed = true
	return changed

# Brings the goods of one building to the warehouse. Returns {} when nothing
# was collected, otherwise {"amount", "bonus", "kind"}.
func farm_collect(identifier: String, allow_bonus: bool = true) -> Dictionary:
	var entry: Dictionary = territory.building_by_id(identifier)
	if entry.is_empty() or not is_farm_producer(str(entry.get("type_id", ""))) or farm_building_issue(entry) == "damaged":
		return {}
	var type_id := str(entry.get("type_id", ""))
	var capacity := farm_building_capacity(entry)
	var ready := farm_ready_amount(entry)
	var timely := allow_bonus and ready >= capacity and float(entry.get("ready_age", 0.0)) <= FARM_TIMELY_MINUTES
	var multiplier := FARM_TIMELY_BONUS if timely else 1.0
	var space := farm_free_space()
	var taken := minf(ready, space / multiplier)
	if taken < 1.0:
		return {}
	var gained := taken * multiplier
	if type_id == "field" and farm_has_mill():
		farm_grain += gained
	elif type_id == "mill" and farm_has_type("bakery"):
		farm_flour += gained
	else:
		farm_stock += gained
	entry["ready"] = ready - taken
	entry["ready_age"] = 0.0
	return {"amount": gained, "bonus": gained - taken, "kind": type_id}

func farm_collect_all() -> Dictionary:
	var total := 0.0
	var count := 0
	var bonus := 0.0
	var by_resource: Dictionary = {}
	# Fields first so the mill gets grain, mills last so flour is collected too.
	for pass_index in range(3):
		for entry: Dictionary in territory.buildings:
			var entry_type := str(entry.get("type_id", ""))
			var entry_pass := 1 if entry_type == "mill" else (2 if entry_type == "bakery" else 0)
			if not is_farm_producer(entry_type) or entry_pass != pass_index or not farm_is_ready(entry):
				continue
			var result := farm_collect(str(entry.get("instance_id", "")))
			if not result.is_empty():
				total += float(result.amount)
				bonus += float(result.bonus)
				count += 1
				var resource := str(result.get("kind", entry_type))
				by_resource[resource] = float(by_resource.get(resource, 0.0)) + float(result.amount)
	return {"amount": total, "bonus": bonus, "count": count, "by_resource": by_resource}

func farm_ready_count() -> int:
	var count := 0
	for entry: Dictionary in territory.buildings:
		if is_farm_producer(str(entry.get("type_id", ""))) and farm_is_ready(entry) and farm_building_issue(entry) == "":
			count += 1
	return count

func advance_food_stocks(minutes: int = 1) -> bool:
	var changed := advance_farm_stock(minutes)
	initialize_food_stocks()
	if not territory.buildings.any(func(entry: Dictionary) -> bool: return entry.type_id in ["cafe", "supermarket"]):
		return true
	# Every shop/home in this tick sees the same road and delivery network.
	# Calculate its coverage once instead of rebuilding it for every demand test.
	var supplied_ids: Dictionary = {}
	var center := logistics_center_entry()
	if not center.is_empty():
		for supplied: Dictionary in logistics_covered_buildings(str(center.instance_id)):
			supplied_ids[str(supplied.get("instance_id", ""))] = true
	for shop: Dictionary in territory.buildings:
		if shop.type_id not in ["cafe", "supermarket"]:
			continue
		var demand := 0.0
		for home: Dictionary in all_buildings():
			if not is_residential_type(str(home.get("type_id", ""))) or is_ruined(str(home.get("instance_id", ""))) or supplied_ids.has(str(home.get("instance_id", ""))):
				continue
			if territory.road_distance_between_buildings(home, shop) < 0 or territory.building_center(home).distance_to(territory.building_center(shop)) > AMENITY_RADIUS:
				continue
			# Demand is proportional to occupied residents; one simulation minute
			# is intentionally a small drain so empty shops do not fail instantly.
			demand += float(record_residents(home)) * 0.02 * float(minutes)
		var old_stock := food_stock_for(shop)
		var new_stock := maxf(0.0, old_stock - demand)
		# A connected logistics delivery route replenishes a local shop gradually.
		if supplied_ids.has(str(shop.get("instance_id", ""))):
			var shop_capacity := food_stock_capacity(str(shop.type_id), int(shop.get("level", 1)))
			new_stock = minf(shop_capacity, new_stock + shop_capacity * 0.05 * float(minutes))
			# Farm goods add a bonus refill while the farm warehouse has any.
			var bonus := minf(farm_stock, shop_capacity * FARM_SHOP_BONUS * float(minutes))
			if bonus > 0.0 and new_stock < shop_capacity:
				bonus = minf(bonus, shop_capacity - new_stock)
				new_stock += bonus
				farm_stock -= bonus
				changed = true
		if not is_equal_approx(old_stock, new_stock):
			shop.food_stock = new_stock
			changed = true
	return changed

func record_residents(entry: Dictionary) -> int:
	if entry.type_id not in ["house", "elite_residence", "business_tower"]:
		return 0
	var capacity: int = Catalog.level_data("house", entry.level).residents if entry.type_id == "house" else int(Catalog.TYPES[entry.type_id].get("residents", 0))
	var damage := int(fire_damage.get(entry.instance_id, 0))
	if damage >= 100:
		return 0
	if bool(entry.get("shanty", false)):
		return 3
	var occupied := capacity if record_water(entry) else capacity / 2
	var supply_problem := active_problem_for(str(entry.get("instance_id", "")), "supply")
	if not supply_problem.is_empty() and str(supply_problem.get("state", "new")) == "overdue":
		var shortage_progress := clampf(float(supply_problem.get("progress", 0.0)), 0.0, 1.0)
		if shortage_progress > 0.0:
			occupied = maxi(0, occupied - mini(occupied, maxi(1, ceili(float(occupied) * 0.2 * shortage_progress))))
	return int(occupied * (1.0 - float(damage) / 140.0))

func population() -> int:
	var total := 0
	for entry: Dictionary in all_buildings():
		total += record_residents(entry)
	return total

func has_water(index: int) -> bool:
	return leak_fixed or index not in WATER_AFFECTED_HOMES

func building_world(index: int) -> Vector3:
	return preload("res://scripts/district_world.gd").world_position(plot_position(index))

func transit_lines() -> Array:
	var lines: Array = [transit]
	lines.append_array(extra_lines)
	return lines

func line_at(index: int) -> RefCounted:
	return transit if index <= 0 or index > extra_lines.size() else extra_lines[index - 1]

func depot_count() -> int:
	var count := 0
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) == "bus_depot":
			count += 1
	return count

# One line comes free; every bus depot allows two more, up to four lines.
func max_lines() -> int:
	return mini(MAX_LINES, 1 + 2 * depot_count())

func can_add_line() -> bool:
	return transit_available() and transit_lines().size() < max_lines()

func add_line() -> int:
	if not can_add_line():
		return -1
	var line := Transit.new()
	line.color_index = transit_lines().size()
	extra_lines.append(line)
	save_game()
	return extra_lines.size()

func remove_line(index: int) -> bool:
	if index <= 0 or index > extra_lines.size():
		return false
	extra_lines.remove_at(index - 1)
	for number in range(extra_lines.size()):
		extra_lines[number].color_index = number + 1
	transit_dest_cache.clear()
	save_game()
	return true

func line_serves_stop(line: RefCounted, point: Vector3) -> int:
	for index in range(line.stops.size()):
		if line.in_range(point, line.stops[index], territory):
			return index
	return -1

# Best destination level reachable from each stop of a line (cafe, shop,
# hospital...). Cached: the result only changes with stops or buildings.
func stop_destination_levels(line: RefCounted) -> Array:
	var key := str(line.stops) + ":" + str(territory.buildings.size()) + ":" + str(buildings.hash())
	var cached: Variant = transit_dest_cache.get(line.get_instance_id(), null)
	if cached is Dictionary and cached.key == key:
		return cached.levels
	var levels: Array = []
	var destinations: Array = []
	for destination: Dictionary in all_buildings():
		if str(destination.type_id) in BUS_DEST_TYPES:
			destinations.append(destination)
	for stop in line.stops:
		var best := 0
		for destination: Dictionary in destinations:
			if line.in_range(destination.position, stop, territory):
				best = maxi(best, int(destination.get("level", 1)))
		levels.append(best)
	transit_dest_cache[line.get_instance_id()] = {"key": key, "levels": levels}
	return levels

func line_running(line: RefCounted) -> bool:
	return line.active and line.funded and line.stops.size() >= 2

func transit_metrics(line_index: int = -1) -> Dictionary:
	var covered := 0
	var served := 0
	var demand := 0.0
	var lines: Array = transit_lines() if line_index < 0 else [line_at(line_index)]
	for entry: Dictionary in all_buildings():
		if entry.type_id != "house":
			continue
		var residents := record_residents(entry)
		var in_range := false
		for line: RefCounted in lines:
			if line_serves_stop(line, entry.position) >= 0:
				in_range = true
		if in_range:
			covered += residents
		var destination := record_destination_level(entry, line_index)
		if destination > 0:
			served += residents
			demand += residents * (0.25 + 0.05 * (destination - 1))
	return {"covered": covered, "served": served, "demand": ceili(demand), "load": mini(Transit.CAPACITY, ceili(demand)), "capacity": Transit.CAPACITY}

func house_transit(index: int) -> bool:
	return house_destination_level(index) > 0

func house_destination_level(index: int) -> int:
	return record_destination_level(legacy_record(index))

func record_destination_level(entry: Dictionary, line_index: int = -1) -> int:
	var best := 0
	var point: Vector3 = entry.position
	var lines: Array = transit_lines() if line_index < 0 else [line_at(line_index)]
	for line: RefCounted in lines:
		if not line_running(line):
			continue
		var levels := stop_destination_levels(line)
		for j in range(line.stops.size()):
			if not line.in_range(point, line.stops[j], territory):
				continue
			for k in range(levels.size()):
				if k != j:
					best = maxi(best, int(levels[k]))
	return best

# 0-10 for the happiness "transit" part: any stop in reach, a useful
# destination, a second line (a choice of routes) and reliable service.
func transit_score(entry: Dictionary) -> int:
	var point: Vector3 = entry.position
	var lines_in_reach := 0
	var late := false
	for line: RefCounted in transit_lines():
		if line_serves_stop(line, point) < 0:
			continue
		if line_running(line):
			lines_in_reach += 1
			if maxf(line.delay, line.last_delay) > 25.0:
				late = true
		elif line.stops.size() >= 2:
			pass
	if lines_in_reach == 0:
		return 0
	var score := 4
	if record_destination_level(entry) > 0:
		score += 3
	if lines_in_reach >= 2:
		score += 2
	if not late:
		score += 1
	return score

func transit_issue(entry: Dictionary) -> String:
	var point: Vector3 = entry.position
	var any_stop := false
	var late := false
	for line: RefCounted in transit_lines():
		if line_serves_stop(line, point) >= 0:
			any_stop = true
			if line_running(line) and maxf(line.delay, line.last_delay) > 25.0:
				late = true
	if not any_stop:
		return "no_stop"
	if record_destination_level(entry) <= 0:
		return "no_destination"
	if late:
		return "late"
	return ""

func valid_stop_cell(cell: Vector2i, ignore_index: int = -1, line_index: int = 0) -> bool:
	if territory.state_at(cell.x, cell.y) != "road":
		return false
	var links := 0
	var has_horizontal := false
	var has_vertical := false
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if territory.state_at(cell.x + offset.x, cell.y + offset.y) == "road":
			links += 1
			if offset.x != 0:
				has_horizontal = true
			else:
				has_vertical = true
	# Т-, Х- и внешние угловые клетки запрещены: остановка должна стоять вдоль прямого участка.
	if links == 0 or links >= 3 or (links == 2 and has_horizontal and has_vertical) or territory.path_to_city(cell.x, cell.y).is_empty():
		return false
	var line := line_at(line_index)
	for index in range(line.stops.size()):
		if index != ignore_index and line.stop_cell(line.stops[index], territory) == cell:
			return false
	return true

func stop_orientation(stop: Variant) -> String:
	if stop is Dictionary and str(stop.get("orientation", "")) in ["horizontal", "vertical"]:
		return str(stop.orientation)
	var cell := transit.stop_cell(stop, territory)
	return territory.road_orientation(cell.x, cell.y) if cell.x >= 0 else "vertical"

func transit_available() -> bool:
	if empty_city_mode:
		return campaign_stage >= 2 and has_city_hall() and has_service_building("bus_depot")
	return completed and has_service_building("bus_depot")

func place_stop(location: Variant, line_index: int = 0) -> bool:
	var line := line_at(line_index)
	if not transit_available() or line.stops.size() >= Transit.MAX_STOPS or budget < Transit.STOP_COST:
		return false
	var stop: Variant = int(location) if location is int else {"col": location.x, "row": location.y} if location is Vector2i else {}
	if stop is Dictionary:
		if not valid_stop_cell(Vector2i(stop.col, stop.row), -1, line_index):
			return false
	elif not (stop is int and stop >= 0 and stop < 6) or line.stops.has(stop):
		return false
	budget -= Transit.STOP_COST
	line.stops.append(stop)
	if line.active:
		line.route_dirty = true
	transit_dest_cache.clear()
	save_game()
	return true

func remove_stop(index: int, line_index: int = 0) -> bool:
	var line := line_at(line_index)
	if index < 0 or index >= line.stops.size() or (line.active and line.stops.size() <= 2):
		return false
	line.stops.remove_at(index)
	line.current_target = clampi(line.current_target, 0, maxi(0, line.stops.size() - 1))
	line.route_points.clear()
	line.route_index = 0
	transit_dest_cache.clear()
	save_game()
	return true

func move_stop(index: int, location: Variant, line_index: int = 0) -> bool:
	var line := line_at(line_index)
	if not transit_available() or index < 0 or index >= line.stops.size():
		return false
	var stop: Variant = int(location) if location is int else {"col": location.x, "row": location.y} if location is Vector2i else {}
	if stop is Dictionary:
		if not valid_stop_cell(Vector2i(stop.col, stop.row), index, line_index):
			return false
	elif not (stop is int and stop >= 0 and stop < 6):
		return false
	if typeof(line.stops[index]) == typeof(stop) and line.stops[index] == stop:
		return false
	for other_index in range(line.stops.size()):
		if other_index == index:
			continue
		if typeof(line.stops[other_index]) == typeof(stop) and line.stops[other_index] == stop:
			return false
		if stop is Dictionary and line.stop_cell(line.stops[other_index], territory) == Vector2i(stop.col, stop.row):
			return false
	line.stops[index] = stop
	if line.active:
		line.route_dirty = true
	transit_dest_cache.clear()
	save_game()
	return true

func start_transit(line_index: int = 0) -> bool:
	var line := line_at(line_index)
	if not transit_available() or line.active or line.stops.size() < 2 or budget < Transit.BUS_COST:
		return false
	budget -= Transit.BUS_COST
	line.active = true
	line.funded = true
	line.route_points.clear()
	line.route_index = 0
	line.current_target = 1
	line.stop_step = 1
	line.route_dirty = false
	if not line.make_leg(territory, 0, 1):
		budget += Transit.BUS_COST
		line.active = false
		return false
	line.coordinate = line.bus_position.z
	line.direction = 1
	line.visual_direction = 1
	line.initial_dwell = true
	line.target_z = line.bus_position.z
	line.dwell = 3
	transit_dest_cache.clear()
	save_game()
	return true

# Fare income for finished trips and upkeep for running lines.
func collect_transit_fares() -> void:
	var lines := transit_lines()
	for number in range(lines.size()):
		var line: RefCounted = lines[number]
		if line.trip_events <= 0:
			continue
		var riders: int = transit_metrics(number)["load"]
		budget += int(round(float(riders) * line.trip_events * Transit.FARE_PER_RIDER))
		line.trip_events = 0

func house_quality(index: int) -> Dictionary:
	return record_quality(legacy_record(index))

func record_quality(entry: Dictionary) -> Dictionary:
	var water := record_water(entry)
	var point: Vector3 = entry.position
	var services := signal_fixed or point.x >= 0 or point.z < 0
	if not entry.has("legacy_plot"):
		services = not service_route(entry.instance_id).is_empty() and services
	var transport := record_destination_level(entry) > 0
	var environment := 12
	for neighbor: Dictionary in all_buildings():
		if neighbor.type_id in ["cafe", "park"] and neighbor.position.distance_to(point) < AMENITY_RADIUS:
			environment += Catalog.level_data(neighbor.type_id, neighbor.level).environment
		elif LEISURE_ENVIRONMENT.has(str(neighbor.type_id)) and neighbor.position.distance_to(point) < AMENITY_RADIUS:
			environment += leisure_environment(neighbor)
	var damage := house_damage(entry.instance_id) if is_residential_type(entry.type_id) else 0
	var score := (30 if water else 0) + (20 if services else 10) + (20 if transport else 0) + mini(environment, 30) - int(damage * 0.35)
	var neglect := housing_neglect_percent(str(entry.get("instance_id", ""))) if entry.type_id == "house" else 0
	score -= int(float(neglect) * 0.2)
	var supply_problem := active_problem_for(str(entry.get("instance_id", "")), "supply")
	if not supply_problem.is_empty() and str(supply_problem.get("state", "new")) == "overdue":
		score -= ceili(12.0 * clampf(float(supply_problem.get("progress", 0.0)), 0.0, 1.0))
	if bool(entry.get("shanty", false)):
		score -= 28
	for neighbor: Dictionary in territory.buildings:
		if bool(neighbor.get("shanty", false)) and neighbor.instance_id != entry.get("instance_id", "") and territory.building_center(neighbor).distance_to(point) <= TerritoryGrid.CELL_SIZE * 3.0:
			score -= 10
	if not water:
		score = mini(score, 19)
	return {"score": clampi(score, 0, 100), "water": water, "services": services, "transport": transport, "environment": mini(environment, 30), "maintenance": neglect}

func district_quality() -> float:
	var total := 0
	var weighted := 0
	for entry: Dictionary in all_buildings():
		var residents := record_residents(entry)
		weighted += residents * record_quality(entry).score
		total += residents
	return float(weighted) / total if total > 0 else -1.0

# Resident happiness (0-100): computed per home from concrete, fixable causes.
# It is separate from the mayor rating (happiness) and from the building quality.
const HAPPINESS_MAX := {"base": 20, "food": 25, "home": 20, "utilities": 15, "safety": 10, "leisure": 15, "transit": 10, "work": 5}
const HAPPINESS_LABELS := {
	"base": ["Крыша над головой", "A roof overhead"],
	"food": ["Нет еды рядом: привезите товар в магазин", "No food nearby: deliver goods to a shop"],
	"home": ["Дом обветшал или повреждён: почините", "The home is worn or damaged: repair it"],
	"utilities": ["Нет воды или связи", "No water or services"],
	"safety": ["Мало служб: нужны пожарные, полиция, больница", "Few services: fire, police and hospital are needed"],
	"leisure": ["Мало зелени и досуга рядом", "Little greenery and leisure nearby"],
	"transit": ["Нет остановки рядом", "No transit stop nearby"],
	"work": ["Нет работы рядом", "No work nearby"],
	"shanty": ["Рядом палаточные места", "Shanties nearby"],
	"fire": ["Недавний пожар", "A recent fire"],
	"supply": ["Перебои со снабжением", "Supply interruptions"],
	"blackout": ["Не хватает электричества: постройте станции", "Not enough electricity: build power stations"],
	"cold": ["Зимой холодно: нужна теплостанция", "Cold winter: a heat plant is needed"],
	"dark": ["Тёмная улица ночью: нужен фонарь рядом", "A dark street at night: a lamp is needed nearby"],
	"traffic_jam": ["Пробка на дороге: вызовите полицию", "Traffic jam: call the police"],
}
const HAPPINESS_JOB_TYPES := ["supermarket", "cafe", "warehouse", "logistics_center", "business_tower", "depot", "fire_station", "police_station", "hospital"]
var _happiness_report_cache: Dictionary = {"msec": -100000, "report": {}}

func house_happiness(entry: Dictionary) -> Dictionary:
	var identifier := str(entry.get("instance_id", ""))
	var point: Vector3 = entry.position
	var quality := record_quality(entry)
	var parts: Dictionary = {"base": 20}
	var food := 0.0
	for shop: Dictionary in all_buildings():
		if str(shop.type_id) not in ["cafe", "supermarket"] or shop.position.distance_to(point) > AMENITY_RADIUS:
			continue
		if shop.has("legacy_plot") != entry.has("legacy_plot") and not entry.has("legacy_plot") and not shop.has("col"):
			continue
		if entry.has("col") and shop.has("col") and territory.road_distance_between_buildings(entry, shop) < 0:
			continue
		var capacity := food_stock_capacity(str(shop.type_id), int(shop.get("level", 1)))
		if capacity > 0.0:
			food = maxf(food, 25.0 * clampf(food_stock_for(shop) / capacity * 2.0, 0.0, 1.0))
	if food <= 0.0 and entry.has("col") and food_delivery_covers(entry):
		food = 12.0
	parts.food = roundi(food)
	var damage := house_damage(identifier) if is_residential_type(str(entry.type_id)) else 0
	var home := 20.0 - float(damage) * 0.2
	if str(entry.type_id) == "house":
		home -= float(housing_neglect_percent(identifier)) * 0.2
	if bool(entry.get("shanty", false)) or damage >= 100:
		home = 0.0
	parts.home = clampi(roundi(home), 0, 20)
	parts.utilities = (10 if quality.water else 0) + (5 if quality.services else 0)
	parts.safety = (4 if has_service_building("fire_station") else 0) + (3 if has_service_building("police_station") else 0) + (3 if has_service_building("hospital") else 0)
	parts.leisure = roundi(clampf((float(quality.environment) - 12.0) / 18.0, 0.0, 1.0) * 15.0)
	parts.transit = transit_score(entry)
	var has_work := false
	for neighbor: Dictionary in all_buildings():
		if str(neighbor.type_id) in HAPPINESS_JOB_TYPES and neighbor.position.distance_to(point) <= AMENITY_RADIUS * 2.0:
			has_work = true
			break
	parts.work = 5 if has_work else 0
	var penalties: Dictionary = {}
	var shanties := 0
	for neighbor: Dictionary in territory.buildings:
		if bool(neighbor.get("shanty", false)) and str(neighbor.get("instance_id", "")) != identifier and territory.building_center(neighbor).distance_to(point) <= TerritoryGrid.CELL_SIZE * 3.0:
			shanties += 1
	if shanties > 0:
		penalties.shanty = mini(15, shanties * 5)
	if fires.has(identifier):
		penalties.fire = 10
	var supply_problem := active_problem_for(identifier, "supply")
	if not supply_problem.is_empty() and str(supply_problem.get("state", "new")) == "overdue":
		penalties.supply = 8
	var traffic_problem := active_problem_for(identifier, "traffic_jam")
	if not traffic_problem.is_empty() and str(traffic_problem.get("state", "new")) != "resolved":
		var jam_progress := clampf(float(traffic_problem.get("progress", 0.0)), 0.0, 1.0)
		penalties.traffic_jam = 8 + roundi(jam_progress * 10.0)
	if power_enabled() and entry.has("col"):
		if power_ratio < 0.6:
			penalties.blackout = 6
		elif is_night() and not home_has_street_light(point):
			penalties.dark = 4
	if seasons_enabled() and is_winter() and entry.has("col"):
		var warmth := heat_ratio()
		if warmth < 0.5:
			penalties.cold = 8
		elif warmth < 0.85:
			penalties.cold = 4
	var total := 0
	for key: String in parts:
		total += int(parts[key])
	for key: String in penalties:
		total -= int(penalties[key])
	total += roundi(100.0 * achievement_bonus("mood"))
	return {"score": clampi(total, 0, 100), "parts": parts, "penalties": penalties}

# Up to `limit` causes of lost happiness for one home, biggest loss first.
func happiness_issues(mood: Dictionary, limit: int = 2) -> Array[String]:
	var losses: Array = []
	for key: String in HAPPINESS_MAX:
		if key == "base":
			continue
		var loss: int = int(HAPPINESS_MAX[key]) - int(mood.parts.get(key, 0))
		if loss >= 3:
			losses.append([key, loss])
	for key: String in mood.penalties:
		losses.append([key, int(mood.penalties[key])])
	losses.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	var result: Array[String] = []
	for item: Array in losses:
		if result.size() >= limit:
			break
		result.append(str(item[0]))
	return result

func happiness_label(key: String) -> String:
	var labels: Array = HAPPINESS_LABELS.get(key, ["", ""])
	return str(labels[0] if language == "ru" else labels[1])

# City-wide average weighted by residents, plus the most common causes of loss.
# Recomputed at most every `max_age_msec` because it scans every home.
func district_happiness_report(max_age_msec: int = 2000) -> Dictionary:
	var now := Time.get_ticks_msec()
	if max_age_msec > 0 and now - int(_happiness_report_cache.msec) < max_age_msec and not _happiness_report_cache.report.is_empty():
		return _happiness_report_cache.report
	var weighted := 0.0
	var total := 0
	var shortfall: Dictionary = {}
	for entry: Dictionary in all_buildings():
		var residents := record_residents(entry)
		if residents <= 0 or not is_residential_type(str(entry.type_id)):
			continue
		var mood := house_happiness(entry)
		weighted += float(residents) * float(mood.score)
		total += residents
		for key: String in HAPPINESS_MAX:
			if key != "base":
				shortfall[key] = float(shortfall.get(key, 0.0)) + float(residents * (int(HAPPINESS_MAX[key]) - int(mood.parts.get(key, 0))))
		for key: String in mood.penalties:
			shortfall[key] = float(shortfall.get(key, 0.0)) + float(residents * int(mood.penalties[key]))
	var causes: Array = []
	for key: String in shortfall:
		var average := float(shortfall[key]) / float(maxi(1, total))
		if average >= 3.0:
			causes.append([key, average])
	causes.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var reasons: Array[String] = []
	for item: Array in causes:
		if reasons.size() >= 3:
			break
		reasons.append(str(item[0]))
	var report := {"score": roundi(weighted / float(total)) if total > 0 else happiness(), "reasons": reasons, "residents": total}
	_happiness_report_cache = {"msec": now, "report": report}
	return report

static func quality_band(score: float) -> int:
	return clampi(int(score) / 20, 0, 4)

func income() -> int:
	var total := external_locations.total_income()
	for entry: Dictionary in all_buildings():
		total += record_income(entry)
	var shortage_penalty := food_shortage_penalty()
	if shortage_penalty > 0:
		total = maxi(0, roundi(float(total) * (1.0 - minf(0.35, float(shortage_penalty) / 100.0))))
	total = roundi(float(total) * (1.0 + achievement_bonus("income")))
	return total


# ---------------------------------------------------------------- achievements

func bump_stat(name: String, amount: float = 1.0) -> void:
	achievement_stats[name] = float(achievement_stats.get(name, 0.0)) + amount

func achievement_stat(stat: String) -> float:
	match stat:
		"houses":
			return float(campaign_population_count("house"))
		"house_l3":
			return float(campaign_level_count("house", 3))
		"stage":
			return float(campaign_completed_stage)
		"service_types":
			var kinds := 0
			for service_type in ["fire_station", "police_station", "hospital", "depot"]:
				if campaign_population_count(service_type) > 0:
					kinds += 1
			return float(kinds)
		"fires_out":
			return float(achievement_stats.get("fires_out", 0.0))
		"problems_fixed":
			return float(achievement_stats.get("problems_fixed", 0.0))
		"bus_lines":
			return float(transit_lines().size())
		"bridge":
			return 1.0 if territory.bridge_built else 0.0
		"farm_buildings":
			var farms := 0
			for entry: Dictionary in territory.buildings:
				if Catalog.is_farm(str(entry.get("type_id", ""))):
					farms += 1
			return float(farms)
		"production_buildings":
			var kinds := 0
			for production_type in ["mill", "bakery", "farm_warehouse"]:
				if campaign_population_count(production_type) > 0:
					kinds += 1
			return float(kinds)
		"happy_houses":
			var happy := 0
			for entry: Dictionary in territory.buildings:
				if str(entry.get("type_id", "")) == "house" and entry.has("position") and int(house_happiness(entry).score) >= 70:
					happy += 1
			return float(happy)
		"expansion":
			return float(maxi(0, campaign_stage - 1))
		"calm_minutes":
			return float(achievement_stats.get("calm_seconds", 0.0)) / 60.0
		"active_days":
			return float(active_days_count())
	return 0.0

func achievement_record(id: String) -> Dictionary:
	return achievements.get(id, {})

func achievement_completed(id: String) -> bool:
	return bool(achievement_record(id).get("completed", false))

func achievement_progress_text(id: String) -> String:
	var def := Achievements.definition(id)
	if def.is_empty():
		return ""
	var record := achievement_record(id)
	var value := float(record.get("progress", 0.0))
	return "%d / %d" % [int(minf(value, float(def.target))), int(def.target)]

# Updates progress for every achievement and completes the ones that reached
# their target. Returns the number of newly completed achievements.
func evaluate_achievements() -> int:
	if local_account_id == "":
		local_account_id = Achievements.make_account_id()
	var fresh := 0
	for def: Dictionary in Achievements.DEFS:
		var id := str(def.id)
		if not achievements.has(id):
			achievements[id] = Achievements.new_record(def, local_account_id)
		var record: Dictionary = achievements[id]
		if bool(record.completed):
			continue
		var value := achievement_stat(str(def.stat))
		record.progress = maxf(float(record.progress), minf(value, float(def.target)))
		if value >= float(def.target):
			record.completed = true
			record.received_at = Time.get_datetime_string_from_system(false, true)
			record.progress = float(def.target)
			if str(record.reward.get("kind", "")) == "title" and mayor_title == "":
				mayor_title = str(record.reward.id)
			fresh += 1
			achievement_news.append(id)
	if fresh > 0:
		save_game()
	return fresh

func pin_achievement(id: String) -> bool:
	if not achievement_completed(id):
		return false
	pinned_achievement = "" if pinned_achievement == id else id
	save_game()
	return true

# Applies the reward of a completed achievement: frame and title are equipped.
func equip_achievement_reward(id: String) -> bool:
	if not achievement_completed(id):
		return false
	var reward: Dictionary = achievement_record(id).reward
	match str(reward.get("kind", "")):
		"frame":
			profile_frame = str(reward.id)
		"title":
			mayor_title = str(reward.id)
		_:
			return false
	save_game()
	return true

func achievement_bonus(kind: String) -> float:
	var total := 0.0
	for id: String in achievements:
		var record: Dictionary = achievements[id]
		if bool(record.get("completed", false)) and str(record.reward.get("kind", "")) == kind:
			total += float(record.reward.get("value", 0.0))
	return minf(total, Achievements.BONUS_CAP)

func unlocked_rewards(kind: String) -> Array:
	var result: Array = []
	for id: String in achievements:
		var record: Dictionary = achievements[id]
		if bool(record.get("completed", false)) and str(record.reward.get("kind", "")) == kind:
			result.append(str(record.reward.get("id", "")))
	return result

func completed_achievement_count() -> int:
	var count := 0
	for id: String in achievements:
		if bool(achievements[id].get("completed", false)):
			count += 1
	return count

func track_calm_time(delta: float) -> void:
	if fires.is_empty() and active_problem_count() == 0:
		bump_stat("calm_seconds", delta)
	else:
		achievement_stats["calm_seconds"] = 0.0

func encode_achievements() -> Dictionary:
	return {"records": achievements, "stats": achievement_stats, "account": local_account_id, "pinned": pinned_achievement, "title": mayor_title, "frame": profile_frame}

func decode_achievements(raw: Variant) -> void:
	achievements.clear()
	achievement_stats.clear()
	pinned_achievement = ""
	mayor_title = ""
	profile_frame = ""
	local_account_id = ""
	if raw is Dictionary:
		var records: Variant = raw.get("records", {})
		if records is Dictionary:
			for id: Variant in records:
				var def := Achievements.definition(str(id))
				var saved: Variant = records[id]
				if def.is_empty() or not saved is Dictionary:
					continue
				var record: Dictionary = Achievements.new_record(def, str(raw.get("account", "")))
				for key: String in record:
					if saved.has(key):
						record[key] = saved[key]
				record.completed = bool(record.completed)
				record.progress = float(record.progress)
				achievements[str(id)] = record
		var stats: Variant = raw.get("stats", {})
		if stats is Dictionary:
			for key: Variant in stats:
				achievement_stats[str(key)] = float(stats[key])
		local_account_id = str(raw.get("account", ""))
		pinned_achievement = str(raw.get("pinned", ""))
		mayor_title = str(raw.get("title", ""))
		profile_frame = str(raw.get("frame", ""))

func can_offer_subsidy() -> bool:
	return budget <= 0 and net_income() <= 0 and subsidy_debt <= 0

func take_subsidy(amount: int) -> bool:
	if not can_offer_subsidy() or amount not in [500, 1000]:
		return false
	budget += amount
	subsidy_debt = amount
	subsidy_threshold = 1000 if amount == 500 else 2000
	subsidy_installment = 100 if amount == 500 else 200
	subsidy_income_accumulated = 0
	save_game()
	return true

func debug_rewarded_placeholder_amount() -> int:
	if not OS.is_debug_build():
		return 0
	return mini(500, 100 + (maxi(1, campaign_stage) - 1) * 100)

func grant_debug_rewarded_placeholder() -> int:
	var reward := debug_rewarded_placeholder_amount()
	if reward <= 0:
		return 0
	budget += reward
	save_game()
	return reward

func subsidy_payment_for_income(gross_income: int) -> int:
	if subsidy_debt <= 0 or subsidy_threshold <= 0 or subsidy_installment <= 0 or gross_income <= 0:
		return 0
	var accrued := subsidy_income_accumulated + gross_income
	var installments := floori(float(accrued) / float(subsidy_threshold))
	return mini(subsidy_debt, installments * subsidy_installment)

func incident_penalty() -> int:
	# Unresolved failures drain the treasury every accounting period. Fires are
	# more expensive than routine service failures, so ignoring them has a clear
	# escalating cost even before a building becomes a ruin.
	var penalty := 0
	if legacy_problem_available("leak"):
		penalty += 3
	if legacy_problem_available("signal"):
		penalty += 2
	penalty += fires.size() * 4
	for identifier in fire_ruins:
		if bool(fire_ruins[identifier]):
			penalty += 2
	return penalty

func net_income() -> int:
	var gross := income()
	return gross - incident_penalty() - subsidy_payment_for_income(gross)

func apply_service_neglect_damage(amount: int, identifiers: Array) -> void:
	for identifier in identifiers:
		if not is_house_id(str(identifier)) or is_ruined(str(identifier)):
			continue
		var key := str(identifier)
		fire_damage[key] = minf(100.0, float(fire_damage.get(key, 0.0)) + amount)
		if float(fire_damage[key]) >= 100.0:
			fire_ruins[key] = true

const CONSTRUCTION_DURATION := 6.0

# Purchased boosts: id -> unix expiry (0 = permanent).
const BOOST_IDS := ["queue_day", "queue_forever", "speed_day", "fire_shield", "income_day"]
var boosts: Dictionary = {}
# Permanent visual collections purchased with crystals.
var crystal_art_unlocks: Dictionary = {}
var crystal_art_active: Dictionary = {}
const CRYSTAL_ART_IDS := ["house_set_01", "hotel_set_01", "business_set_01", "landscape_set_01"]
var parallel_finished: Array[Dictionary] = []

# Timed arcade quests: next one becomes available at this unix time.
# Only the 3D ambulance game is active for now; fire and pizza quests need rework.
const QUEST_ROTATION := ["ambulance", "police", "fire", "pizza"]
const QUEST_COOLDOWN := 240
var quest_serial := 0

# A mini game appears only when its service or building has been built.
const QUEST_BUILDINGS := {"ambulance": "hospital", "police": "police_station", "fire": "fire_station", "pizza": "pizzeria"}
var quest_ready: Dictionary = {}
var quest_current := ""

func quest_unlocked(kind: String) -> bool:
	var type_id: String = QUEST_BUILDINGS.get(kind, "")
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) == type_id:
			return true
	return false

func quest_kind() -> String:
	var now := int(Time.get_unix_time_from_system())
	for step in range(QUEST_ROTATION.size()):
		var kind: String = QUEST_ROTATION[(quest_serial + step) % QUEST_ROTATION.size()]
		if quest_unlocked(kind) and int(quest_ready.get(kind, 0)) <= now:
			quest_current = kind
			return kind
	return ""

func quest_available() -> bool:
	return quest_kind() != ""

const QUEST_HONEST_PLAY_SECONDS := 45.0

func quest_crystal_reward(success: bool, played_seconds: float = 0.0) -> int:
	# A win pays in full. A loss pays one crystal only when the game was really
	# played to its end, so opening and dropping a game cannot farm crystals.
	if success:
		return 4 + campaign_stage / 4
	return 1 if played_seconds >= QUEST_HONEST_PLAY_SECONDS else 0

func quest_reward(kind: String) -> Dictionary:
	match kind:
		"pizza": return {"boost": "income_day", "seconds": 3600}
		"ambulance": return {"boost": "speed_day", "seconds": 3600}
		"police": return {"boost": "queue_day", "seconds": 3600}
		"fire": return {"boost": "fire_shield", "seconds": 3600}
	return {"cash": 400 + 60 * maxi(1, city_level())}

func finish_quest(success: bool, played_seconds: float = 0.0) -> Dictionary:
	var kind := quest_current if quest_current != "" else quest_kind()
	var reward := quest_reward(kind) if success else {}
	reward["crystals"] = quest_crystal_reward(success, played_seconds)
	add_crystals(int(reward.crystals))
	quest_serial += 1
	quest_ready[kind] = int(Time.get_unix_time_from_system()) + (QUEST_COOLDOWN if success else QUEST_COOLDOWN / 2)
	quest_current = ""
	evaluate_campaign_stage()
	if reward.has("cash"):
		budget += int(reward.cash)
	elif reward.has("boost"):
		grant_boost(str(reward.boost), int(reward.seconds))
	save_game()
	return reward

func crystal_art_owned(id: String) -> bool:
	return bool(crystal_art_unlocks.get(id, false))

func building_art_set(identifier: String) -> String:
	var entry := territory.building_by_id(identifier)
	return str(entry.get("art_set", "")) if not entry.is_empty() else ""

func set_building_art_set(identifier: String, art_set: String) -> bool:
	if art_set not in CRYSTAL_ART_IDS or not crystal_art_owned(art_set):
		return false
	for index in range(territory.buildings.size()):
		if str(territory.buildings[index].get("instance_id", "")) == identifier:
			territory.buildings[index]["art_set"] = art_set
			save_game_now()
			return true
	return false

func active_house_art_set() -> String:
	for id: String in CRYSTAL_ART_IDS:
		if id.begins_with("house_") and crystal_art_is_active(id) and crystal_art_owned(id):
			return id
	return ""

func crystal_art_is_active(id: String) -> bool:
	return bool(crystal_art_active.get(id, false))

func activate_crystal_art(id: String) -> bool:
	if id not in CRYSTAL_ART_IDS or not crystal_art_owned(id):
		return false
	crystal_art_active.clear()
	crystal_art_active[id] = true
	save_game()
	return true

func unlock_crystal_art(id: String, price: int) -> bool:
	if id not in CRYSTAL_ART_IDS or crystal_art_owned(id):
		return false
	if crystals < price:
		return false
	crystals -= price
	crystal_art_unlocks[id] = true
	save_game()
	return true

func boost_active(id: String) -> bool:
	if not boosts.has(id):
		return false
	var expiry := int(boosts[id])
	return expiry == 0 or expiry > int(Time.get_unix_time_from_system())

func boost_seconds_left(id: String) -> int:
	if not boosts.has(id):
		return 0
	var expiry := int(boosts[id])
	if expiry == 0:
		return -1
	return maxi(0, expiry - int(Time.get_unix_time_from_system()))

func grant_boost(id: String, seconds: int = 0) -> void:
	if id not in BOOST_IDS:
		return
	if seconds <= 0:
		boosts[id] = 0
	elif boost_active(id) and int(boosts.get(id, 0)) == 0:
		return
	else:
		var base := maxi(int(Time.get_unix_time_from_system()), int(boosts.get(id, 0)))
		boosts[id] = base + seconds
	save_game()

func construction_slots() -> int:
	return 2 if (boost_active("queue_forever") or boost_active("queue_day")) else 1

func construction_speed() -> float:
	return 2.0 if boost_active("speed_day") else 1.0

func construction_busy() -> bool:
	if construction_slots() <= 1:
		return not construction_job.is_empty() or not parallel_construction_jobs.is_empty()
	var running := 0
	for task in active_construction_jobs():
		if str(task.get("kind", "")) != "departing":
			running += 1
	return running >= construction_slots()

func active_construction_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not construction_job.is_empty():
		result.append(construction_job)
	for task in parallel_construction_jobs:
		if not task.is_empty():
			result.append(task)
	return result

func construction_cells(task: Dictionary, grid: RefCounted = null) -> Array[Vector2i]:
	if grid == null:
		grid = territory
	var result: Array[Vector2i] = []
	var kind := str(task.get("kind", ""))
	if kind == "departing":
		return result
	if kind.ends_with("legacy"):
		var world_point := building_world(int(task.get("index", 0)))
		var point := Vector2i(floori((world_point.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE), floori((world_point.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE))
		for dy in range(2):
			for dx in range(2):
				result.append(point + Vector2i(dx, dy))
		return result
	var col := int(task.get("col", -1))
	var row := int(task.get("row", -1))
	var type_id := str(task.get("type_id", ""))
	var size := Vector2i.ONE if kind in ["clear", "road", "demolish_road"] else Catalog.footprint_cells(type_id)
	for dy in range(size.y):
		for dx in range(size.x):
			result.append(Vector2i(col + dx, row + dy))
	if kind == "build_grid" and not Catalog.is_landscaping(type_id):
		result.append_array(grid.building_contour({"col": col, "row": row, "width": size.x, "height": size.y}))
	return result

func construction_conflict(task: Dictionary) -> bool:
	var cells := construction_cells(task)
	for existing in active_construction_jobs():
		for cell in construction_cells(existing):
			if cell in cells:
				return true
	return false

func grid_work_busy(col: int, row: int, type_id: String, kind: String = "build_grid") -> bool:
	return construction_conflict({"col": col, "row": row, "type_id": type_id, "kind": kind})

func start_legacy_construction(index: int, type_id: String) -> bool:
	if construction_busy() or index < 0 or index >= 24 or buildings[index] != "empty" or type_id not in ["house", "cafe", "park"] or budget < Catalog.cost(type_id) or city_level() < Catalog.unlock_level(type_id):
		return false
	return _start_construction({"kind": "build_legacy", "type_id": type_id, "index": index, "col": -1, "row": -1, "cost": Catalog.cost(type_id)})

func start_grid_construction(col: int, row: int, type_id: String) -> bool:
	if construction_busy() or budget < Catalog.cost(type_id):
		return false
	if Catalog.is_farm(type_id) and not territory.bridge_built:
		return false
	if not logistics_site_allowed(type_id, col, row):
		return false
	if not initial_building_allowed(col, row, type_id):
		return false
	var placement_kind := "landscaping" if Catalog.is_landscaping(type_id) else type_id
	if territory.placement_reason(col, row, placement_kind) != "" or maxi(city_level(), campaign_stage) < Catalog.unlock_level(type_id):
		return false
	return _start_construction({"kind": "build_grid", "type_id": type_id, "col": col, "row": row, "cost": Catalog.cost(type_id)})

func has_city_hall() -> bool:
	for entry: Dictionary in territory.buildings:
		if entry.type_id == TerritoryGrid.CITY_HALL_TYPE:
			return true
	return false

func initial_building_allowed(col: int, row: int, type_id: String) -> bool:
	if not empty_city_mode or has_city_hall():
		return type_id != TerritoryGrid.CITY_HALL_TYPE
	return type_id == TerritoryGrid.CITY_HALL_TYPE and Vector2i(col, row) == TerritoryGrid.CITY_HALL_SITE

func start_grid_upgrade(identifier: String) -> bool:
	if construction_busy():
		return false
	var entry := territory.building_by_id(identifier)
	if entry.is_empty() or entry.has("legacy_plot") or not Catalog.LEVELS.has(entry.type_id) or is_ruined(identifier) or bool(entry.get("shanty", false)) or not logistics_upgrade_allowed(entry):
		return false
	var level_value := int(entry.get("level", 1))
	if empty_city_mode and campaign_stage <= level_value and entry.type_id != "house":
		return false
	var price: int = Catalog.level_data(entry.type_id, level_value).upgrade_cost
	var crystal_price := 0 if str(entry.type_id) == "house" else upgrade_crystal_cost(level_value)
	if level_value >= 3 or price <= 0 or budget < price or crystals < crystal_price:
		return false
	return _start_construction({"kind": "upgrade_grid", "type_id": entry.type_id, "identifier": identifier,
		"col": entry.col, "row": entry.row, "level": level_value, "cost": price, "crystal_cost": crystal_price})

func start_legacy_upgrade(index: int) -> bool:
	var identifier := "pine_district_legacy_%d" % index
	if index < 0 or index >= 24:
		return false
	var crystal_price := 0 if buildings[index] == "house" else upgrade_crystal_cost(building_level(index))
	if construction_busy() or upgrade_cost(index) <= 0 or budget < upgrade_cost(index) or crystals < crystal_price or is_ruined(identifier):
		return false
	return _start_construction({"kind": "upgrade_legacy", "type_id": buildings[index], "index": index,
		"level": building_level(index), "col": -1, "row": -1, "cost": upgrade_cost(index), "crystal_cost": crystal_price})

func start_grid_clear(col: int, row: int) -> bool:
	if construction_busy() or budget < 5 or territory.placement_reason(col, row, "clear") != "":
		return false
	return _start_construction({"kind": "clear", "type_id": "", "col": col, "row": row, "cost": 5})

func start_grid_road(col: int, row: int) -> bool:
	if construction_busy() or (empty_city_mode and not has_city_hall()) or budget < 12 or territory.placement_reason(col, row, "road") != "":
		return false
	return _start_construction({"kind": "road", "type_id": "", "col": col, "row": row, "cost": 12})

func start_grid_demolition(identifier: String) -> bool:
	if construction_busy() or not can_demolish_grid_building(identifier):
		return false
	var entry := territory.building_by_id(identifier)
	return _start_construction({"kind": "demolish_grid", "type_id": entry.type_id, "identifier": identifier, "col": entry.col, "row": entry.row, "cost": 0})

func start_legacy_demolition(index: int) -> bool:
	if construction_busy() or index < 0 or index >= 24 or not Catalog.LEVELS.has(buildings[index]) or (job != "" and (target_instance_id == "pine_district_legacy_%d" % index or depot_instance_id == "pine_district_legacy_%d" % index)):
		return false
	return _start_construction({"kind": "demolish_legacy", "type_id": buildings[index], "index": index, "col": -1, "row": -1, "cost": 0})

func start_road_demolition(col: int, row: int) -> bool:
	if construction_busy() or not can_demolish_road(col, row):
		return false
	return _start_construction({"kind": "demolish_road", "type_id": "", "col": col, "row": row, "cost": 0})

func _start_construction(fields: Dictionary) -> bool:
	var crystal_cost := int(fields.get("crystal_cost", 0))
	if construction_conflict(fields) or budget < int(fields.get("cost", 0)) or crystals < crystal_cost:
		return false
	var data := fields.duplicate(true)
	data.work_id = "%s_%d" % [str(fields.kind), Time.get_ticks_usec()]
	budget -= int(data.get("cost", 0))
	crystals -= crystal_cost
	data.total = CONSTRUCTION_DURATION
	data.remaining = CONSTRUCTION_DURATION
	data.position = _construction_position(data)
	var site := Vector3(data.position[0], data.position[1], data.position[2])
	var road_cell: Vector2i = territory.nearest_road(site)
	var truck_target := territory.cell_world(road_cell.x, road_cell.y) if road_cell.x >= 0 else site
	var truck_start_cell := road_cell
	var access_path: Array[Vector2i] = []
	if road_cell.x >= 0:
		access_path = territory.path_to_city(road_cell.x, road_cell.y)
	if access_path.size() > 1:
		truck_start_cell = access_path[access_path.size() - 2]
	elif road_cell.x >= 0:
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var candidate := road_cell + offset
			if territory.state_at(candidate.x, candidate.y) == "road" and territory.connected_road(candidate.x, candidate.y):
				truck_start_cell = candidate
				break
	var truck_start := territory.cell_world(truck_start_cell.x, truck_start_cell.y) if truck_start_cell.x >= 0 else truck_target
	var road_route: Array = []
	if road_cell.x >= 0:
		for route_cell: Vector2i in territory.path_to_city(road_cell.x, road_cell.y):
			var route_point := territory.cell_world(route_cell.x, route_cell.y)
			road_route.append([route_point.x, route_point.y, route_point.z])
	if road_route.size() < 2:
		var truck_from := site + Vector3(-8.0, 0.0, -1.0)
		var truck_to := site + Vector3(2.8, 0.0, -1.0)
		var work_from := site + Vector3(-8.0, 0.0, 1.0)
		var work_to := site + Vector3(-2.8, 0.0, 1.0)
		road_route = [[truck_from.x, truck_from.y, truck_from.z], [truck_to.x, truck_to.y, truck_to.z]]
		data.work_vehicle_route = [[work_from.x, work_from.y, work_from.z], [work_to.x, work_to.y, work_to.z]]
	data.truck_route = road_route
	data.truck_start_position = road_route[0].duplicate()
	data.truck_target_position = road_route[road_route.size() - 1].duplicate()
	data.truck_position = data.truck_start_position.duplicate()
	truck_start = Vector3(data.truck_start_position[0], data.truck_start_position[1], data.truck_start_position[2])
	truck_target = Vector3(data.truck_target_position[0], data.truck_target_position[1], data.truck_target_position[2])
	var work_route: Array = data.get("work_vehicle_route", []).duplicate(true)
	if work_route.is_empty():
		var lateral := Vector3(0, 0, 0.82) if truck_start_cell.y == road_cell.y else Vector3(0.82, 0, 0)
		for point: Array in road_route:
			var shifted := Vector3(float(point[0]), float(point[1]), float(point[2])) + lateral
			work_route.append([shifted.x, shifted.y, shifted.z])
	data.excavator_route = work_route
	data.excavator_start_position = work_route[0].duplicate()
	data.excavator_target_position = work_route[-1].duplicate()
	data.excavator_position = data.excavator_start_position.duplicate()
	data.arrival_duration = 0.8
	if construction_job.is_empty():
		construction_job = data
	else:
		parallel_construction_jobs.append(data)
	# Persist the construction job immediately. A phone can be killed while the
	# first truck is still leaving; losing the job would make the plot look reset.
	save_game_now()
	return true

func _construction_position(data: Dictionary) -> Array:
	if str(data.get("kind", "")) in ["demolish_legacy", "build_legacy"]:
		var index := int(data.get("index", -1))
		var point := building_world(index) if index in range(24) else Vector3.ZERO
		return [point.x, point.y, point.z]
	var point := territory.cell_world(int(data.get("col", 0)), int(data.get("row", 0)))
	if str(data.get("kind", "")) in ["build_grid", "upgrade_grid", "restore_grid", "demolish_grid"]:
		var size := Catalog.footprint_cells(str(data.get("type_id", "house")))
		point += Vector3((size.x - 1) * TerritoryGrid.CELL_SIZE * 0.5, 0.0, (size.y - 1) * TerritoryGrid.CELL_SIZE * 0.5)
	return [point.x, point.y, point.z]

func normalize_construction_vehicle_paths(task: Dictionary, grid: RefCounted) -> void:
	if task.is_empty():
		return
	var stored_site: Array = task.get("position", [])
	if stored_site.size() != 3:
		return
	var site := Vector3(float(stored_site[0]), float(stored_site[1]), float(stored_site[2]))
	var road_cell: Vector2i = grid.nearest_road(site)
	if road_cell.x < 0:
		return
	var road_target: Vector3 = grid.cell_world(road_cell.x, road_cell.y)
	var start_cell := road_cell
	var path: Array = grid.path_to_city(road_cell.x, road_cell.y)
	if path.size() > 1:
		start_cell = path[path.size() - 2]
	else:
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var candidate := road_cell + offset
			if grid.state_at(candidate.x, candidate.y) == "road" and grid.connected_road(candidate.x, candidate.y):
				start_cell = candidate
				break
	var road_start: Vector3 = grid.cell_world(start_cell.x, start_cell.y)
	var truck_start := road_start
	var truck_target := road_target
	var excavator_start := road_start
	var excavator_target := road_target
	if start_cell.x != road_cell.x or start_cell.y != road_cell.y:
		var lateral := Vector3(0, 0, 0.82) if start_cell.y == road_cell.y else Vector3(0.82, 0, 0)
		excavator_start += lateral
		excavator_target += lateral
	var rebuilt := {
		"truck_start_position": [truck_start.x, truck_start.y, truck_start.z],
		"truck_target_position": [truck_target.x, truck_target.y, truck_target.z],
		"excavator_start_position": [excavator_start.x, excavator_start.y, excavator_start.z],
		"excavator_target_position": [excavator_target.x, excavator_target.y, excavator_target.z]
	}
	var road_route: Array = []
	for route_cell: Vector2i in path:
		var route_point: Vector3 = grid.cell_world(route_cell.x, route_cell.y)
		road_route.append([route_point.x, route_point.y, route_point.z])
	if road_route.size() < 2:
		road_route = [[truck_start.x, truck_start.y, truck_start.z], [truck_target.x, truck_target.y, truck_target.z]]
	rebuilt.truck_route = road_route
	rebuilt.excavator_route = road_route.duplicate(true)
	var arrival_ratio := clampf((float(task.get("total", 0.0)) - float(task.get("remaining", 0.0))) / maxf(0.1, float(task.get("arrival_duration", 0.8))), 0.0, 1.0)
	for machine in [
		["truck_position", "truck_start_position", "truck_target_position", "truck_route"],
		["excavator_position", "excavator_start_position", "excavator_target_position", "excavator_route"]
	]:
		var from: Array = rebuilt[machine[1]]
		var to: Array = rebuilt[machine[2]]
		var current: Vector3
		var route: Array = rebuilt[machine[3]]
		if route.size() >= 2:
			var route_index_float := arrival_ratio * float(route.size() - 1)
			var route_index := mini(int(floor(route_index_float)), route.size() - 2)
			var route_fraction := route_index_float - float(route_index)
			current = Vector3(route[route_index][0], route[route_index][1], route[route_index][2]).lerp(Vector3(route[route_index + 1][0], route[route_index + 1][1], route[route_index + 1][2]), route_fraction)
		else:
			current = Vector3(float(from[0]), float(from[1]), float(from[2])).lerp(Vector3(float(to[0]), float(to[1]), float(to[2])), arrival_ratio)
		task[machine[0]] = [current.x, current.y, current.z]
		task[machine[1]] = from
		task[machine[2]] = to
		task[machine[3]] = route

func construction_progress() -> float:
	if construction_job.is_empty():
		return 0.0
	return 1.0 - float(construction_job.remaining) / maxf(0.01, float(construction_job.total))

func _finish_construction() -> bool:
	var task := construction_job.duplicate(true)
	if str(task.get("kind", "")) == "departing":
		construction_job.clear()
		save_game()
		return true
	construction_job = {}
	var result := _apply_construction(task)
	if not result:
		construction_job = task
		construction_job.failed = true
		save_game()
		return false
	evaluate_campaign_stage()
	var departure_started := _begin_departure(task)
	# Construction completion is a durable state transition. Write it immediately
	# even when runtime autosaves are deferred, so a crash during vehicle departure
	# cannot restore the previous empty plot.
	save_game_now()
	return departure_started

func _apply_construction(task: Dictionary) -> bool:
	var kind := str(task.get("completed_kind", task.get("kind", "")))
	var result := false
	match kind:
		"build_legacy": result = build(int(task.index), str(task.type_id), true)
		"build_grid": result = build_grid_building(int(task.col), int(task.row), str(task.type_id), true)
		"upgrade_legacy": result = upgrade(int(task.index), true)
		"upgrade_grid": result = upgrade_grid_house(str(task.identifier), true)
		"restore_legacy": result = restore_legacy_ruin(int(task.index), true)
		"restore_grid": result = restore_grid_ruin(str(task.identifier), true)
		"clear": result = clear_grid_cell(int(task.col), int(task.row), true)
		"road": result = build_grid_road(int(task.col), int(task.row), true)
		"demolish_grid": result = demolish_grid_building(str(task.identifier))
		"demolish_legacy": result = demolish(int(task.index))
		"demolish_road": result = demolish_road(int(task.col), int(task.row))
	return result

func _begin_departure(task: Dictionary) -> bool:
	# Preserve the worksite until the two vehicles visibly roll away.
	var departure := task.duplicate(true)
	departure.kind = "departing"
	departure.completed_kind = str(task.get("kind", ""))
	departure.total = 1.25
	departure.remaining = 1.25
	for route_key in ["truck_route", "excavator_route"]:
		var exit_route: Array = departure.get(route_key, []).duplicate(true)
		exit_route.reverse()
		departure[route_key] = exit_route
	if not departure.get("truck_route", []).is_empty():
		departure.truck_start_position = departure.truck_route[0].duplicate()
		departure.truck_target_position = departure.truck_route[-1].duplicate()
		departure.truck_position = departure.truck_start_position.duplicate()
	if not departure.get("excavator_route", []).is_empty():
		departure.excavator_start_position = departure.excavator_route[0].duplicate()
		departure.excavator_target_position = departure.excavator_route[-1].duplicate()
		departure.excavator_position = departure.excavator_start_position.duplicate()
	construction_job = departure
	save_game()
	return true

func record_income(entry: Dictionary) -> int:
	if bool(entry.get("shanty", false)):
		return 0
	var amount: int = int(Catalog.level_data(entry.type_id, entry.level).get("income", 0)) if Catalog.LEVELS.has(entry.type_id) else int(Catalog.TYPES.get(entry.type_id, {}).get("income", 0))
	if entry.type_id == "house":
		if not record_water(entry):
			amount /= 2
	if is_residential_type(entry.type_id):
		amount = int(amount * float(100 - house_damage(entry.instance_id)) / 100.0)
	if boost_active("income_day"):
		amount *= 2
	return amount

func clear_grid_cell(col: int, row: int, reserved: bool = false) -> bool:
	if (not reserved and budget < 5) or territory.placement_reason(col, row, "clear") != "" or not territory.clear_cell(col, row):
		return false
	if not reserved:
		budget -= 5
	save_game()
	return true

func build_grid_road(col: int, row: int, reserved: bool = false) -> bool:
	if (empty_city_mode and not has_city_hall()) or (not reserved and budget < 12) or territory.placement_reason(col, row, "road") != "" or not territory.place_road(col, row):
		return false
	if not reserved:
		budget -= 12
	save_game()
	return true

func build_grid_house(col: int, row: int) -> bool:
	return build_grid_building(col, row, "house")

func build_grid_building(col: int, row: int, type_id: String, reserved: bool = false) -> bool:
	if not Catalog.TYPES.has(type_id) or type_id in ["empty", "ruins", "repair_van", "fire_engine", "police_car", "civilian_car", "bus_stop", "city_bus", "traffic_signal", "water_leak"]:
		return false
	if not initial_building_allowed(col, row, type_id) or not logistics_site_allowed(type_id, col, row) or maxi(city_level(), campaign_stage) < Catalog.unlock_level(type_id):
		return false
	if Catalog.is_farm(type_id) and not territory.bridge_built:
		return false
	var placement_kind := "landscaping" if Catalog.is_landscaping(type_id) else type_id
	var price: int = Catalog.cost(type_id)
	if (not reserved and budget < price) or territory.placement_reason(col, row, placement_kind) != "" or not territory.place_building(col, row, type_id):
		return false
	if not reserved:
		budget -= price
	# Building a farm type anywhere (not only on the old lot) settles the memory
	# of a demolished building of that type: the player chose a new layout.
	for planned: Dictionary in farm_blueprint.duplicate():
		if str(planned.type_id) == type_id:
			farm_blueprint.erase(planned)
			break
	if type_id == "house":
		# A newly built house starts with the active collection; houses that
		# already stand keep whatever was chosen on them.
		var default_set := active_house_art_set()
		if default_set != "":
			territory.building_at(col, row)["art_set"] = default_set
	if type_id in ["cafe", "supermarket"]:
		var shop_entry := territory.building_at(col, row)
		shop_entry.food_stock = food_stock_capacity(type_id, 1)
	save_game()
	return true

func build_grid_service(col: int, row: int, type_id: String) -> bool:
	return type_id in Catalog.SERVICE_TYPES and build_grid_building(col, row, type_id)

func can_demolish_grid_building(identifier: String) -> bool:
	var entry := territory.building_by_id(identifier)
	if entry.is_empty() or entry.has("legacy_plot") or Catalog.is_service(entry.type_id) or entry.type_id in [TerritoryGrid.CITY_HALL_TYPE, "bridge"]:
		return false
	if entry.type_id == "logistics_center" and logistics_warehouse_count() > 0:
		return false
	if job != "" and (target_instance_id == identifier or depot_instance_id == identifier):
		return false
	if fire_assignment(identifier).size() > 0:
		return false
	return true

const KEY_BUILDING_TYPES := ["hospital", "police_station", "fire_station", "pizzeria", "cafe", "park", "fitness_club", "theatre", "aquapark", "amusement_park", "heat_plant", "wind_turbine", "battery", "street_lamp"]
var key_building_lost: String = ""

# True when `entry` is the only building of a type that quests or the campaign rely on.
func is_last_key_building(entry: Dictionary) -> bool:
	var type_id := str(entry.get("type_id", ""))
	if type_id not in KEY_BUILDING_TYPES:
		return false
	var same := 0
	for other: Dictionary in territory.buildings:
		if str(other.get("type_id", "")) == type_id:
			same += 1
	if same != 1:
		return false
	return type_id in QUEST_BUILDINGS.values() or campaign_stage_needs(type_id)

func campaign_stage_needs(type_id: String) -> bool:
	var before := campaign_population_count(type_id)
	return before == 1 and not _stage_goal_without(type_id)

# Would the current stage goal still hold if this single building vanished?
func _stage_goal_without(type_id: String) -> bool:
	if not campaign_stage_goal_met():
		return true
	for entry: Dictionary in territory.buildings.duplicate():
		if str(entry.get("type_id", "")) == type_id:
			territory.buildings.erase(entry)
			var still := campaign_stage_goal_met()
			territory.buildings.append(entry)
			return still
	return true

func demolish_grid_building(identifier: String) -> bool:
	if not can_demolish_grid_building(identifier):
		return false
	var entry := territory.building_by_id(identifier)
	if is_last_key_building(entry):
		key_building_lost = str(entry.type_id)
	if entry.type_id == "house":
		renewal_credits += 1
	budget += Catalog.cost(entry.type_id) / 4
	if Catalog.is_farm(str(entry.type_id)):
		for planned: Dictionary in farm_blueprint.duplicate():
			if str(planned.get("col", -999)) == str(entry.col) and str(planned.get("row", -999)) == str(entry.row):
				farm_blueprint.erase(planned)
		farm_blueprint.append({"type_id": str(entry.type_id), "col": int(entry.col), "row": int(entry.row)})
	# A completed field must never leave a hidden work item or stale target that
	# reserves its cells after demolition.
	if not construction_job.is_empty() and str(construction_job.get("target_instance_id", "")) == identifier:
		construction_job.clear()
	for pending: Dictionary in parallel_construction_jobs.duplicate():
		if str(pending.get("target_instance_id", "")) == identifier:
			parallel_construction_jobs.erase(pending)
	for dy in range(entry.height):
		for dx in range(entry.width):
			if territory.cells[entry.row + dy][entry.col + dx] == "occupied":
				territory.cells[entry.row + dy][entry.col + dx] = "free"
	territory.buildings.erase(entry)
	territory.invalidate_routing_cache()
	# Farm parcels do not own the surrounding road ring. Keep neighbouring
	# streets and bridge approaches intact so the freed footprint can be reused
	# by another farm or any other permitted 2x2 building.
	reclaim_unused_roads(entry)
	housing_neglect.erase(identifier)
	save_game()
	return true

# Every building is built with a one-cell road ring. When the building is
# demolished, ring cells that nothing else needs are returned to free ground so
# the freed plot can take any building again instead of staying cut up by
# leftover asphalt. Roads that still serve a neighbour, a bus stop or a moving
# vehicle stay.
func reclaim_unused_roads(entry: Dictionary) -> int:
	var removed := 0
	if not territory.strict_building_frontier:
		return 0
	for row in range(int(entry.row) - 1, int(entry.row) + int(entry.height) + 1):
		for col in range(int(entry.col) - 1, int(entry.col) + int(entry.width) + 1):
			if not territory.in_bounds(col, row) or territory.state_at(col, row) != "road":
				continue
			if road_cell_serves_building(col, row):
				continue
			if not can_demolish_road(col, row):
				continue
			territory.cells[row][col] = "free"
			removed += 1
	if removed > 0:
		territory.invalidate_routing_cache()
	return removed

func road_cell_serves_building(col: int, row: int) -> bool:
	for other: Dictionary in territory.buildings:
		if other.type_id in ["lawn", "flower_bed", "street_tree", "bush", "street_lamp"]:
			continue
		if col >= int(other.col) - 1 and col <= int(other.col) + int(other.width) and row >= int(other.row) - 1 and row <= int(other.row) + int(other.height):
			return true
	return false

func can_demolish_road(col: int, row: int) -> bool:
	if not territory.can_remove_road(col, row, transit):
		return false
	var point := territory.cell_world(col, row)
	for path in [route, police_job.get("route", [])]:
		for waypoint in path:
			var world_point: Vector3 = DistrictWorld.world_position(waypoint) if waypoint is Vector3 or waypoint is Vector2 else Vector3.ZERO
			if world_point.distance_to(point) < TerritoryGrid.CELL_SIZE * 0.4:
				return false
	for waypoint: Vector3 in transit.route_points:
		if waypoint.distance_to(point) < TerritoryGrid.CELL_SIZE * 0.4:
			return false
	for assignment: Dictionary in fire_jobs.values():
		for waypoint in assignment.get("route", []):
			var world_point: Vector3 = DistrictWorld.world_position(waypoint) if waypoint is Vector3 else Vector3.ZERO
			if world_point.distance_to(point) < TerritoryGrid.CELL_SIZE * 0.4:
				return false
	return true

# "" when the road can be demolished, otherwise why not: "stop", "access",
# "route" (a crew, bus or fire engine is using it) or "not_road".
func road_demolition_block_reason(col: int, row: int) -> String:
	var blocker := territory.road_removal_blocker(col, row, transit)
	if not blocker.is_empty():
		return str(blocker.kind)
	return "" if can_demolish_road(col, row) else "route"

func demolish_road(col: int, row: int) -> bool:
	if not can_demolish_road(col, row):
		return false
	territory.cells[row][col] = "free"
	territory.invalidate_routing_cache()
	save_game()
	return true

func upgrade_grid_house(identifier: String, reserved: bool = false) -> bool:
	var entry := territory.building_by_id(identifier)
	if entry.is_empty() or entry.has("legacy_plot") or is_ruined(identifier) or not Catalog.LEVELS.has(entry.type_id) or bool(entry.get("shanty", false)) or not logistics_upgrade_allowed(entry):
		return false
	var level_value := int(entry.get("level", 1))
	if empty_city_mode and campaign_stage <= level_value and entry.type_id != "house":
		return false
	var price: int = Catalog.level_data(entry.type_id, level_value).upgrade_cost
	if level_value >= 3 or price <= 0 or (not reserved and budget < price):
		return false
	if not reserved:
		budget -= price
	entry.level = level_value + 1
	save_game()
	return true

func grid_demolition_refund(identifier: String) -> int:
	var entry := territory.building_by_id(identifier)
	if entry.is_empty():
		return 0
	var value := Catalog.cost(entry.type_id)
	for previous in range(1, int(entry.get("level", 1))):
		value += Catalog.level_data(entry.type_id, previous).upgrade_cost
	return value / 4

func demolish_grid_house(identifier: String) -> bool:
	var entry := territory.building_by_id(identifier)
	if entry.is_empty() or entry.has("legacy_plot") or (job != "" and (target_instance_id == identifier or depot_instance_id == identifier)):
		return false
	budget += grid_demolition_refund(identifier)
	for dy in range(entry.height):
		for dx in range(entry.width):
			if territory.cells[entry.row + dy][entry.col + dx] == "occupied":
				territory.cells[entry.row + dy][entry.col + dx] = "free"
	territory.buildings.erase(entry)
	territory.invalidate_routing_cache()
	housing_neglect.erase(identifier)
	save_game()
	return true

func build(index: int, kind: String, reserved: bool = false) -> bool:
	if index < 0 or index >= 24 or buildings[index] != "empty" or kind not in ["house", "cafe", "park"]:
		return false
	var cost := Catalog.cost(kind)
	if not reserved and budget < cost:
		return false
	if not reserved:
		budget -= cost
	buildings[index] = kind
	levels[index] = 1
	check_complete()
	save_game()
	return true

func depot_world() -> Vector3:
	return DistrictWorld.world_position(Vector3(3, 0, -6))

func service_route(identifier: String) -> Array:
	return service_assignment(identifier).get("route", [])

func service_assignment(identifier: String) -> Dictionary:
	var signature := _logistics_network_signature()
	if signature != _service_assignment_cache_signature:
		_service_assignment_cache_signature = signature
		_service_assignment_cache.clear()
	if _service_assignment_cache.has(identifier):
		return _service_assignment_cache[identifier].duplicate(true)
	var entry := territory.building_by_id(identifier)
	if entry.is_empty():
		_service_assignment_cache[identifier] = {}
		return {}
	var best: Dictionary = {}
	var best_distance := 2147483647
	for depot: Dictionary in territory.buildings:
		if depot.type_id != "depot":
			continue
		var start := territory.nearest_road(territory.building_center(depot))
		var finish := territory.nearest_road(territory.building_center(entry))
		var path := territory.road_path(start, finish)
		if path.is_empty() or path.size() >= best_distance:
			continue
		best_distance = path.size()
		var planned := logical_route(path)
		var depot_point := DistrictWorld.logical_position(territory.building_center(depot))
		var target_point := DistrictWorld.logical_position(territory.building_center(entry))
		if planned.is_empty() or not planned[0].is_equal_approx(depot_point):
			planned.push_front(depot_point)
		if not planned[-1].is_equal_approx(target_point):
			planned.append(target_point)
		best = {"depot_instance_id": str(depot.instance_id), "route": planned}
	_service_assignment_cache[identifier] = best.duplicate(true)
	return best

func logical_route(path: Array[Vector2i]) -> Array:
	# Сохраняем повороты и крайние точки; путь остаётся на дорожных клетках.
	var result: Array = []
	for index in range(path.size()):
		if index == 0 or index == path.size() - 1 or path[index] - path[index - 1] != path[index + 1] - path[index]:
			result.append(DistrictWorld.logical_position(territory.cell_world(path[index].x, path[index].y)))
	return result

func route_to_world(point: Vector3) -> Array:
	return route_between_world(depot_world(), point)

func route_between_world(from_point: Vector3, point: Vector3) -> Array:
	var start := territory.nearest_road(from_point)
	var goal := territory.nearest_road(point)
	var path := territory.road_path(start, goal)
	if path.is_empty() or territory.road_path(goal, start).is_empty():
		return []
	var result := logical_route(path)
	var end := DistrictWorld.logical_position(point)
	if result.is_empty() or not result[-1].is_equal_approx(end):
		result.append(end)
	return result

func fire_station_world() -> Vector3:
	for entry: Dictionary in territory.buildings:
		if entry.type_id == "fire_station":
			return territory.building_center(entry)
	# Legacy route endpoint for saves made before service buildings became placeable.
	return DistrictWorld.world_position(Vector3(9, 0, -7.5))

func fire_station_record() -> Dictionary:
	for entry: Dictionary in territory.buildings:
		if entry.type_id == "fire_station":
			var result := entry.duplicate(true)
			result.position = territory.building_center(entry)
			return result
	return {}

func legacy_problem_available(kind: String) -> bool:
	# Fixed legacy leaks/signals belong to the old 24-plot showcase, not the
	# expanding grid campaign. Grid incidents must target an actual building.
	if empty_city_mode:
		return false
	if kind == "leak":
		if leak_fixed:
			return false
		for entry: Dictionary in all_buildings():
			if entry.type_id == "house":
				return true
		return false
	if kind == "signal":
		if signal_fixed:
			return false
		for row in territory.cells:
			for state in row:
				if state == "road":
					return true
		# Backward-compatible legacy saves can have buildings before their
		# road grid is reconstructed. A genuinely empty city has neither.
		for entry: Dictionary in all_buildings():
			if entry.has("legacy_plot"):
				return true
		return false
	return false

func has_service_building(type_id: String) -> bool:
	for entry: Dictionary in territory.buildings:
		if entry.type_id == type_id:
			return true
	# На старте района дежурный патруль выезжает из дома рабочих. Игрок
	# по-прежнему может построить отдельный участок позже.
	if type_id == "police_station":
		for entry: Dictionary in territory.buildings:
			if entry.type_id == "depot":
				return true
	return false

func job_depot_world() -> Vector3:
	if depot_instance_id != "pine_district_legacy_2":
		var source := territory.building_by_id(depot_instance_id)
		if not source.is_empty():
			return territory.building_center(source)
	if job == "fire":
		return DistrictWorld.world_position(Vector3(9, 0, -7.5))
	return depot_world()

func building_world_for_id(identifier: String) -> Vector3:
	for entry: Dictionary in all_buildings():
		if entry.instance_id == identifier:
			return entry.position
	return Vector3.ZERO

func is_house_id(identifier: String) -> bool:
	for entry: Dictionary in all_buildings():
		if entry.instance_id == identifier:
			return entry.type_id == "house"
	return false

func is_residential_type(type_id: String) -> bool:
	return type_id in ["house", "elite_residence", "business_tower"]

func is_residential_id(identifier: String) -> bool:
	for entry: Dictionary in all_buildings():
		if entry.instance_id == identifier:
			return is_residential_type(str(entry.type_id))
	return false

func fire_service_duration(identifier: String) -> float:
	for entry: Dictionary in all_buildings():
		if entry.instance_id != identifier:
			continue
		match str(entry.type_id):
			"elite_residence": return 8.0
			"business_tower": return 12.0
			_: return 4.0
	return 4.0

func house_damage(identifier: String) -> int:
	return int(fire_damage.get(identifier, 0))

func is_ruined(identifier: String) -> bool:
	return bool(fire_ruins.get(identifier, false))

func fire_assignments() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if job == "fire":
		var primary_slot := maxi(0, int(job_vehicle_id.get_slice("_engine_", 1)) - 1) if "_engine_" in job_vehicle_id else 0
		result.append({"instance_id": target_instance_id, "vehicle_id": job_vehicle_id if job_vehicle_id != "" else depot_instance_id + "_engine_1", "depot_instance_id": depot_instance_id,
			"phase": job_phase, "route": route, "route_index": route_index, "vehicle": vehicle, "repair_left": repair_left,
			"primary": true, "spawn_slot": primary_slot, "jam_cleared": bool(jam_cleared.get(target_instance_id, false))})
	for identifier in fire_jobs:
		var assignment: Dictionary = fire_jobs[identifier].duplicate(false)
		assignment.instance_id = str(identifier)
		assignment.primary = false
		assignment.jam_cleared = bool(jam_cleared.get(str(identifier), false))
		result.append(assignment)
	return result

func has_active_service_dispatch(station_id: String) -> bool:
	if station_id.is_empty():
		return false
	for assignment: Dictionary in fire_assignments():
		if str(assignment.get("depot_instance_id", "")) == station_id:
			return true
	if not police_job.is_empty() and str(police_job.get("depot_instance_id", "")) == station_id:
		return true
	# Legacy repair crews still use the depot's instance ID as their origin.
	if job != "" and job != "fire" and depot_instance_id == station_id:
		return true
	return false

func fire_assignment(identifier: String) -> Dictionary:
	for assignment in fire_assignments():
		if assignment.instance_id == identifier:
			return assignment
	return {}

func start_fire(identifier: String = FIRST_FIRE_TARGET) -> bool:
	if fires.size() >= 2 or fires.has(identifier) or is_ruined(identifier) or not is_residential_id(identifier):
		return false
	fire_triggered = true
	fires[identifier] = {"phase": "warning", "warning_left": 18.0, "elapsed": 0.0, "danger": 1, "spread_checked": false, "cause": "electrical_fault"}
	save_game()
	return true

func fire_target() -> String:
	if fires.has(FIRST_FIRE_TARGET):
		return FIRST_FIRE_TARGET
	for identifier in fires:
		return str(identifier)
	return ""

func fire_severity(identifier: String) -> int:
	var fire: Dictionary = fires.get(identifier, {})
	if fire.is_empty():
		return 0
	return clampi(1 + int(float(fire.get("elapsed", 0.0)) / 18.0), 1, 3)

func fire_warning_left(identifier: String) -> float:
	return float(fires.get(identifier, {}).get("warning_left", 0.0))

func ruin_rebuild_cost(identifier: String) -> int:
	# A building burnt to the ground is rebuilt from scratch at full price.
	var entry := territory.building_by_id(identifier)
	if entry.is_empty():
		return maxi(120, Catalog.cost("house"))
	return maxi(120, Catalog.cost(str(entry.type_id)))

func repair_fire_damage(identifier: String) -> bool:
	var damage := house_damage(identifier)
	var ruined := is_ruined(identifier)
	var entry := territory.building_by_id(identifier)
	var base_price := ruin_rebuild_cost(identifier)
	var price := base_price if ruined else 40 + damage
	# Only an active fire on this building prevents repair. An unrelated fire or
	# service trip elsewhere in the city must not disable construction globally.
	if damage <= 0 or fires.has(identifier) or budget < price:
		return false
	if ruined:
		var task_kind := "restore_legacy" if identifier.begins_with("pine_district_legacy_") else "restore_grid"
		var fields := {"kind": task_kind, "type_id": "house", "identifier": identifier, "col": -1, "row": -1, "index": -1, "level": 1, "cost": price}
		if task_kind == "restore_legacy":
			fields.index = int(identifier.trim_prefix("pine_district_legacy_"))
		else:
			var ruined_entry := territory.building_by_id(identifier)
			if ruined_entry.is_empty():
				return false
			fields.type_id = ruined_entry.type_id
			fields.col = ruined_entry.col
			fields.row = ruined_entry.row
			fields.level = int(ruined_entry.get("level", 1))
		return _start_construction(fields)
	budget -= price
	fire_damage.erase(identifier)
	fire_ruins.erase(identifier)
	jam_cleared.erase(identifier)
	if ruined:
		# A destroyed building returns as a basic one-storey property. Further
		# visual upgrades are a deliberate player action after restoration.
		if identifier.begins_with("pine_district_legacy_"):
			var legacy_index := int(identifier.trim_prefix("pine_district_legacy_"))
			if legacy_index in range(24):
				levels[legacy_index] = 1
		else:
			var restored_entry := territory.building_by_id(identifier)
			if not restored_entry.is_empty():
				restored_entry.level = 1
	save_game()
	return true

func restore_grid_ruin(identifier: String, reserved: bool = false) -> bool:
	var entry := territory.building_by_id(identifier)
	if entry.is_empty() or entry.has("legacy_plot") or not is_ruined(identifier):
		return false
	if not reserved:
		var price := ruin_rebuild_cost(identifier)
		if budget < price:
			return false
		budget -= price
	fire_damage.erase(identifier)
	fire_ruins.erase(identifier)
	jam_cleared.erase(identifier)
	entry.level = 1
	save_game()
	return true

func restore_legacy_ruin(index: int, reserved: bool = false) -> bool:
	if index < 0 or index >= 24 or buildings[index] != "house" or not is_ruined("pine_district_legacy_%d" % index):
		return false
	if not reserved:
		var legacy_price := ruin_rebuild_cost("pine_district_legacy_%d" % index)
		if budget < legacy_price:
			return false
		budget -= legacy_price
	var identifier := "pine_district_legacy_%d" % index
	fire_damage.erase(identifier)
	fire_ruins.erase(identifier)
	jam_cleared.erase(identifier)
	levels[index] = 1
	save_game()
	return true

func fire_route_from_station(station_position: Vector3, target_position: Vector3) -> Array:
	var start := territory.nearest_road(station_position)
	var finish := territory.nearest_road(target_position)
	var path := territory.road_path(start, finish)
	if path.is_empty() or territory.road_path(finish, start).is_empty():
		return []
	return logical_route(path)

func fire_engine_departure_point(planned: Array, slot: int) -> Vector3:
	if planned.is_empty():
		return Vector3.ZERO
	if slot <= 0 or planned.size() < 2:
		return planned[0]
	# The mini pad queues behind the main apron on the same legal road approach.
	# It does not share the first engine's centre point and therefore cannot spawn
	# with the two bodies intersecting.
	var direction: Vector3 = (planned[1] - planned[0]).normalized()
	return planned[0] - direction * 0.9

func dispatch_fire(identifier: String = "") -> bool:
	if identifier == "":
		for key in fires:
			if fire_assignment(str(key)).is_empty():
				identifier = str(key)
				break
	var fire: Dictionary = fires.get(identifier, {})
	if identifier == "" or fire.is_empty() or fire.phase not in ["warning", "burning"] or fire_ruins.has(identifier) or not fire_assignment(identifier).is_empty():
		return false
	var used: Dictionary = {}
	for assignment in fire_assignments():
		used[assignment.vehicle_id] = true
	var selected_station: Dictionary = {}
	var engine_id := ""
	var selected_slot := 0
	# The closest station with a free engine answers the call.
	for station in stations_by_distance("fire_station", building_world_for_id(identifier)):
		for slot in range(2):
			var candidate_id := "%s_engine_%d" % [station.instance_id, slot + 1]
			if not used.has(candidate_id):
				selected_station = station.duplicate(true)
				selected_station.position = territory.building_center(station)
				engine_id = candidate_id
				selected_slot = slot
				break
		if engine_id != "":
			break
	# A pre-service-building save may still have an active legacy job, but it cannot start a new dispatch.
	if selected_station.is_empty():
		return false
	var planned := fire_route_from_station(selected_station.position, building_world_for_id(identifier))
	if planned.is_empty():
		return false
	var on_site_time := fire_service_duration(identifier)
	var departure := fire_engine_departure_point(planned, selected_slot)
	var assignment := {"vehicle_id": engine_id, "depot_instance_id": selected_station.instance_id, "phase": "travel",
		"route": planned, "route_index": 0, "vehicle": departure, "repair_left": on_site_time, "spawn_slot": selected_slot}
	jam_cleared[identifier] = false
	if job == "":
		job = "fire"
		target_instance_id = identifier
		depot_instance_id = selected_station.instance_id
		job_vehicle_id = engine_id
		job_phase = "travel"
		route = planned
		vehicle = departure
		route_index = 0
		repair_left = on_site_time
	else:
		fire_jobs[identifier] = assignment
	save_game()
	return true

func can_dispatch_fire(identifier: String) -> bool:
	if not fires.has(identifier) or not fire_assignment(identifier).is_empty():
		return false
	var used: Dictionary = {}
	for assignment in fire_assignments():
		used[assignment.vehicle_id] = true
	for station in territory.buildings:
		if station.type_id != "fire_station":
			continue
		var center: Vector3 = territory.building_center(station)
		if fire_route_from_station(center, building_world_for_id(identifier)).is_empty():
			continue
		for slot in range(2):
			if not used.has("%s_engine_%d" % [station.instance_id, slot + 1]):
				return true
	return false

func dispatch_to_building(identifier: String) -> bool:
	var entry := territory.building_by_id(identifier)
	if job != "" or entry.is_empty() or not is_residential_type(str(entry.type_id)) or entry.has("legacy_plot"):
		return false
	var matching_problem := ""
	for problem_id in incidents:
		var problem: Dictionary = incidents[problem_id]
		if str(problem.get("target_id", "")) == identifier and str(problem.get("type", "")) in ["leak", "neglect", "electricity"] and str(problem.get("state", "new")) != "resolved":
			matching_problem = str(problem_id)
			break
	var service := service_assignment(identifier)
	var planned: Array = service.get("route", [])
	if planned.size() < 2:
		return false
	job = "inspection"
	job_problem_id = matching_problem
	depot_instance_id = str(service.get("depot_instance_id", "pine_district_legacy_2"))
	job_phase = "travel"
	target_instance_id = identifier
	vehicle = planned[0]
	route = planned
	route_index = 0
	repair_left = 4.0
	save_game()
	return true

func dispatch(kind: String) -> bool:
	if job != "" or kind not in ["signal", "leak"]:
		return false
	if not legacy_problem_available(kind):
		return false
	if (kind == "signal" and signal_fixed) or (kind == "leak" and leak_fixed):
		return false
	var cost := Catalog.cost("traffic_signal" if kind == "signal" else "water_leak")
	if budget < cost:
		return false
	var destination := Vector3(-14.4, 0, 0) if kind == "signal" else DistrictWorld.world_position(Vector3(-9, 0, 6))
	var planned := route_to_world(destination)
	if planned.is_empty():
		return false
	budget -= cost
	job = kind
	target_instance_id = "signal_0" if kind == "signal" else "leak_0"
	job_phase = "travel"
	vehicle = Vector3(3, 0, -6)
	route = planned
	route_index = 0
	repair_left = 4.0
	save_game()
	return true

func fire_spread_target(source_id: String) -> String:
	var source := building_world_for_id(source_id)
	var best_id := ""
	var best_distance := 22.0
	for entry in all_buildings():
		if not is_residential_type(str(entry.type_id)) or entry.instance_id == source_id or fires.has(entry.instance_id) or is_ruined(entry.instance_id):
			continue
		var distance: float = entry.position.distance_to(source)
		if distance < best_distance:
			best_distance = distance
			best_id = entry.instance_id
	return best_id

func return_route_for_fire(route_value: Array, station_id: String) -> Array:
	var result: Array = route_value.duplicate()
	result.reverse()
	var station := territory.building_by_id(station_id)
	if station.is_empty():
		return result
	var end_point := DistrictWorld.logical_position(territory.building_center(station))
	if result.is_empty() or not result.back().is_equal_approx(end_point):
		result.append(end_point)
	return result

func begin_primary_fire_return() -> void:
	if job != "fire" or job_phase == "return":
		return
	route = return_route_for_fire(route, depot_instance_id)
	route_index = 0
	job_phase = "return"

func begin_secondary_fire_return(identifier: String) -> void:
	if not fire_jobs.has(identifier):
		return
	var assignment: Dictionary = fire_jobs[identifier]
	if assignment.phase == "return":
		return
	assignment.route = return_route_for_fire(assignment.route, assignment.depot_instance_id)
	assignment.route_index = 0
	assignment.phase = "return"
	fire_jobs[identifier] = assignment

# Service buildings of one type, closest to `point` first.
func stations_by_distance(type_id: String, point: Vector3) -> Array:
	var result: Array = []
	for entry: Dictionary in territory.buildings:
		if str(entry.get("type_id", "")) == type_id:
			result.append(entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return territory.building_center(a).distance_squared_to(point) < territory.building_center(b).distance_squared_to(point))
	return result

func nearest_station_center(types: Array, point: Vector3) -> Vector3:
	for type_id: String in types:
		var ordered := stations_by_distance(type_id, point)
		if not ordered.is_empty():
			return territory.building_center(ordered[0])
	return Vector3.INF

func heli_target_valid(incident_id: String) -> bool:
	if jam_cleared.has(incident_id) and not bool(jam_cleared[incident_id]):
		return true
	if incidents.has(incident_id):
		var kind := str(incidents[incident_id].get("type", ""))
		return kind in ["strike", "traffic_jam"] and str(incidents[incident_id].get("state", "new")) != "resolved"
	return false

# The first jam or riot the police helicopter could handle right now, or "".
func helicopter_candidate() -> String:
	for key in jam_cleared.keys():
		if not bool(jam_cleared[key]):
			return str(key)
	for key in incidents.keys():
		if heli_target_valid(str(key)):
			return str(key)
	return ""

func can_call_helicopter(incident_id: String) -> bool:
	return heli_job.is_empty() and heli_cooldown <= 0.0 and budget >= HELI_COST and has_police_base() and heli_target_valid(incident_id)

func has_police_base() -> bool:
	return has_service_building("police_station")

func call_helicopter(incident_id: String) -> bool:
	if not can_call_helicopter(incident_id):
		return false
	var target_id := incident_id
	if incidents.has(incident_id):
		target_id = str(incidents[incident_id].get("target_id", incident_id))
	var target_world := building_world_for_id(target_id)
	if target_world.is_equal_approx(Vector3.ZERO):
		return false
	var origin_world := Vector3.INF
	for type_id in ["police_station", "depot"]:
		var ordered := stations_by_distance(type_id, target_world)
		if not ordered.is_empty():
			origin_world = territory.building_center(ordered[0])
			break
	if origin_world == Vector3.INF:
		return false
	budget -= HELI_COST
	var origin := DistrictWorld.logical_position(origin_world)
	heli_job = {"incident_id": incident_id, "origin": origin, "target": DistrictWorld.logical_position(target_world), "pos": origin, "phase": "fly", "left": HELI_HOVER}
	save_game()
	return true

func advance_helicopter(delta: float) -> bool:
	if heli_cooldown > 0.0:
		heli_cooldown = maxf(0.0, heli_cooldown - delta)
	if heli_job.is_empty():
		return false
	var pos: Vector3 = heli_job.pos
	match str(heli_job.phase):
		"fly":
			pos = pos.move_toward(heli_job.target, delta * HELI_SPEED)
			heli_job.pos = pos
			if pos.distance_to(heli_job.target) < 0.05:
				heli_job.phase = "hover"
		"hover":
			heli_job.left = float(heli_job.left) - delta
			if float(heli_job.left) <= 0.0:
				var incident_id := str(heli_job.incident_id)
				if jam_cleared.has(incident_id):
					jam_cleared[incident_id] = true
				elif incidents.has(incident_id):
					resolve_problem(incident_id, "helicopter_response")
				# the helicopter also frees a police car that is stuck in traffic
				police_job = {}
				heli_job.phase = "return"
				return true
		"return":
			pos = pos.move_toward(heli_job.origin, delta * HELI_SPEED * 1.3)
			heli_job.pos = pos
			if pos.distance_to(heli_job.origin) < 0.05:
				heli_job = {}
				heli_cooldown = HELI_COOLDOWN
				return true
	return false

func dispatch_police(incident_id: String) -> bool:
	var is_riot := incidents.has(incident_id) and str(incidents[incident_id].get("type", "")) == "strike" and str(incidents[incident_id].get("state", "new")) != "resolved"
	if (not is_riot and (not jam_cleared.has(incident_id) or bool(jam_cleared[incident_id]))) or not police_job.is_empty():
		return false
	var target := building_world_for_id(str(incidents[incident_id].get("target_id", ""))) if is_riot else building_world_for_id(incident_id)
	var station: Dictionary = {}
	for type_id in ["police_station", "depot"]:
		var ordered := stations_by_distance(type_id, target)
		if not ordered.is_empty():
			station = ordered[0].duplicate(true)
			station.position = territory.building_center(station)
			break
	if station.is_empty():
		return false
	var planned := fire_route_from_station(station.position, target)
	if planned.is_empty():
		return false
	police_job = {"incident_id": incident_id, "problem_id": incident_id if is_riot else "", "depot_instance_id": station.instance_id, "phase": "travel",
		"route": planned, "route_index": 0, "vehicle": planned[0], "clear_left": 3.0}
	save_game()
	return true

func police_return_route(current_logical: Vector3, station_id: String) -> Array:
	var station := territory.building_by_id(station_id)
	if station.is_empty():
		return []
	var current_world := DistrictWorld.world_position(current_logical)
	var start := territory.nearest_road(current_world)
	var finish := territory.nearest_road(territory.building_center(station))
	if start.x < 0 or finish.x < 0:
		return []
	var path := territory.road_path(start, finish)
	if path.is_empty():
		return []
	return logical_route(path)

func begin_police_return() -> bool:
	if police_job.is_empty() or str(police_job.get("phase", "")) == "return":
		return false
	var return_route := police_return_route(police_job.vehicle, str(police_job.get("depot_instance_id", "")))
	if return_route.is_empty():
		return false
	police_job.route = return_route
	police_job.route_index = 0
	police_job.phase = "return"
	return true

func police_target_still_active() -> bool:
	if police_job.is_empty() or str(police_job.get("phase", "")) != "travel":
		return true
	var problem_id := str(police_job.get("problem_id", ""))
	if problem_id != "":
		return incidents.has(problem_id) and str(incidents[problem_id].get("state", "new")) != "resolved"
	var incident_id := str(police_job.get("incident_id", ""))
	return jam_cleared.has(incident_id) and not bool(jam_cleared.get(incident_id, false)) and not building_world_for_id(incident_id).is_equal_approx(Vector3.ZERO)

var tick_prof := {}

func _pf(name: String, start_usec: int) -> void:
	var spent: int = Time.get_ticks_usec() - start_usec
	var entry: Array = tick_prof.get(name, [0, 0, 0])
	entry[0] += spent
	entry[1] = maxi(entry[1], spent)
	entry[2] += 1
	tick_prof[name] = entry

func tick(delta: float, movement_allowed: bool = true, movement_fraction: float = 1.0, fire_motion: Dictionary = {}) -> bool:
	var changed := false
	if save_pending:
		save_flush_clock += delta
		if save_flush_clock >= 1.0:
			flush_save()
	if empty_city_mode:
		if movement_allowed:
			track_local_active_day(delta)
		if movement_allowed:
			track_calm_time(delta)
			achievement_clock += delta
			if achievement_clock >= 3.0:
				achievement_clock = 0.0
				evaluate_achievements()
		var previous_day_time := day_time
		day_time = fposmod(day_time + delta / DAY_LENGTH_SECONDS, 1.0)
		if day_time < previous_day_time:
			new_day_market()
		var _t := Time.get_ticks_usec()
		advance_power(delta)
		_pf("sim_power", _t)
		collect_transit_fares()
	if movement_allowed:
		fire_cooldown_left = maxf(0.0, fire_cooldown_left - delta)
		for cooldown_type in incident_type_cooldowns.keys():
			incident_type_cooldowns[cooldown_type] = maxf(0.0, float(incident_type_cooldowns[cooldown_type]) - delta)
	if movement_allowed and empty_city_mode:
		link_clock += delta
		if link_clock >= 1.0:
			link_clock = 0.0
			var _t2 := Time.get_ticks_usec()
			refresh_location_links()
			_pf("sim_links", _t2)
			if not campaign_complete_pending:
				evaluate_campaign_stage()
				changed = changed or campaign_complete_pending
			if post_campaign_available():
				refresh_city_prestige()
				if claim_post_campaign_goal_if_ready():
					changed = true
		var region_event := external_locations.tick_events(delta)
		if region_event != "":
			region_event_log.append(region_event)
			changed = true
		housing_neglect_clock += maxf(0.0, delta)
		if housing_neglect_clock >= 60.0:
			var neglect_cycles := floori(housing_neglect_clock / 60.0)
			housing_neglect_clock = fmod(housing_neglect_clock, 60.0)
			if advance_housing_neglect(neglect_cycles):
				changed = true
			if advance_food_stocks(neglect_cycles):
				changed = true
			var quality := district_quality()
			if quality >= 0.0 and quality < 40.0:
				public_discontent_clock += 60.0 * float(neglect_cycles)
			elif quality >= 50.0:
				public_discontent_clock = maxf(0.0, public_discontent_clock - 120.0 * float(neglect_cycles))
	if empty_city_mode and not campaign_complete_pending:
		campaign_elapsed_seconds += maxf(0.0, delta)
	if movement_allowed:
		if active_problem_count() == 0 and fires.is_empty():
			incident_clock += delta
			if incident_clock >= city_problem_interval():
				incident_clock = 0.0
				var _t3 := Time.get_ticks_usec()
				var made_incident := generate_incident()
				_pf("sim_incident", _t3)
				if made_incident:
					changed = true
		else:
			incident_clock = 0.0
		var _t4 := Time.get_ticks_usec()
		var problems_changed := tick_city_problems(delta)
		_pf("sim_problems", _t4)
		if problems_changed:
			changed = true
	if construction_job.is_empty() and not parallel_construction_jobs.is_empty():
		construction_job = parallel_construction_jobs.pop_front()
		changed = true
	var build_delta := delta * construction_speed()
	if not construction_job.is_empty():
		var main_delta := build_delta if str(construction_job.get("kind", "")) != "departing" else delta
		construction_job.remaining = maxf(0.0, float(construction_job.remaining) - main_delta)
		if float(construction_job.remaining) <= 0.0:
			_finish_construction()
			changed = true
	for pending: Dictionary in parallel_construction_jobs.duplicate():
		pending.remaining = maxf(0.0, float(pending.remaining) - build_delta)
		if float(pending.remaining) <= 0.0:
			parallel_construction_jobs.erase(pending)
			if _apply_construction(pending):
				parallel_finished.append(pending)
				evaluate_campaign_stage()
				save_game_now()
			else:
				budget += int(pending.get("cost", 0))
			save_game()
			changed = true
	for raw_id in fires.keys():
		var identifier := str(raw_id)
		var fire: Dictionary = fires[identifier]
		var old_phase: String = fire.phase
		var old_warning := ceili(float(fire.warning_left))
		var old_damage := house_damage(identifier)
		var old_severity := fire_severity(identifier)
		if fire.phase == "warning":
			fire.warning_left = maxf(0.0, float(fire.warning_left) - delta)
			if fire.warning_left <= 0.0:
				fire.phase = "burning"
		else:
			fire.elapsed = float(fire.elapsed) + delta
			fire_damage[identifier] = minf(100.0, float(fire_damage.get(identifier, 0.0)) + delta * 0.6)
			fire.danger = clampi(1 + int(float(fire.elapsed) / 18.0), 1, 3)
			if float(fire.elapsed) >= 12.0 and not bool(fire.get("spread_checked", false)):
				fire.spread_checked = true
				if fires.size() < 2:
					var neighbor := fire_spread_target(identifier)
					if neighbor != "":
						fires[neighbor] = {"phase": "warning", "warning_left": 16.0, "elapsed": 0.0, "danger": 1, "spread_checked": false, "cause": "spread_from_neighbor"}
			if house_damage(identifier) >= 100 and boost_active("fire_shield"):
				fire_damage[identifier] = 90.0
				fires.erase(identifier)
				if job == "fire" and target_instance_id == identifier:
					begin_primary_fire_return()
				if fire_jobs.has(identifier):
					begin_secondary_fire_return(identifier)
				changed = true
				continue
			if house_damage(identifier) >= 100:
				fire_ruins[identifier] = true
				fires.erase(identifier)
				if job == "fire" and target_instance_id == identifier:
					begin_primary_fire_return()
				if fire_jobs.has(identifier):
					begin_secondary_fire_return(identifier)
				changed = true
				continue
		fires[identifier] = fire
		if old_phase != fire.phase or old_warning != ceili(float(fire.warning_left)) or old_damage != house_damage(identifier) or old_severity != fire_severity(identifier):
			changed = true
	income_clock += delta
	if legacy_problem_available("leak") or legacy_problem_available("signal"):
		service_neglect_clock += delta
	if income_clock >= 12.0:
		income_clock -= 12.0
		var gross_income := income()
		var repayment := subsidy_payment_for_income(gross_income)
		if subsidy_debt > 0 and gross_income > 0:
			var accrued := subsidy_income_accumulated + gross_income
			var charged_installments := ceili(float(repayment) / float(maxi(1, subsidy_installment)))
			if repayment >= subsidy_debt:
				subsidy_debt = 0
				subsidy_threshold = 0
				subsidy_installment = 0
				subsidy_income_accumulated = 0
			else:
				subsidy_debt -= repayment
				subsidy_income_accumulated = accrued - charged_installments * subsidy_threshold
		var financial_change := gross_income - incident_penalty() - repayment
		budget = maxi(0, budget + financial_change)
		if service_neglect_clock >= 60.0:
			var neglect_cycles := floori(service_neglect_clock / 60.0)
			service_neglect_clock = fmod(service_neglect_clock, 60.0)
			if legacy_problem_available("leak"):
				var water_homes: Array = []
				for index in WATER_AFFECTED_HOMES:
					water_homes.append("pine_district_legacy_%d" % index)
				apply_service_neglect_damage(4 * neglect_cycles, water_homes)
			if legacy_problem_available("signal"):
				var city_homes: Array = []
				for entry: Dictionary in all_buildings():
					if entry.type_id == "house":
						city_homes.append(entry.instance_id)
				apply_service_neglect_damage(2 * neglect_cycles, city_homes)
		for line: RefCounted in transit_lines():
			if line.active:
				line.funded = budget >= Transit.UPKEEP
				if line.funded:
					budget -= Transit.UPKEEP
		changed = true
	if job != "":
		if route_index < route.size():
			if movement_allowed:
				var target: Vector3 = route[route_index]
				var speed := 2.6
				if not signal_fixed and absf(vehicle.z) < 1.8:
					speed = 0.55
				vehicle = vehicle.move_toward(target, delta * speed * clampf(movement_fraction, 0, 1))
				if vehicle.distance_to(target) < 0.01:
					route_index += 1
		elif job_phase == "return":
			job = ""
			target_instance_id = ""
			job_problem_id = ""
			depot_instance_id = "pine_district_legacy_2"
			job_vehicle_id = ""
			job_phase = "travel"
			changed = true
		else:
			job_phase = "repair"
			repair_left = maxf(0.0, repair_left - delta)
			if repair_left <= 0:
				if job == "signal":
					signal_fixed = true
				elif job == "leak":
					leak_fixed = true
				elif job == "inspection":
					var entry := territory.building_by_id(target_instance_id)
					if not entry.is_empty():
						entry.inspected = true
					if job_problem_id != "" and incidents.has(job_problem_id):
						if str(incidents[job_problem_id].get("type", "")) == "neglect":
							housing_neglect[target_instance_id] = maxf(0.0, float(housing_neglect.get(target_instance_id, 0.0)) - 35.0)
						bump_stat("problems_fixed")
						incidents[job_problem_id].state = "resolved"
						incidents[job_problem_id].resolved_reason = "maintenance_service"
						job_problem_id = ""
				elif job == "fire":
					fires.erase(target_instance_id)
					bump_stat("fires_out")
				job_phase = "return"
				if job == "fire":
					route = return_route_for_fire(route, depot_instance_id)
					route_index = 0
				else:
					route.reverse()
					route.append(DistrictWorld.logical_position(job_depot_world()))
					route_index = 0
				check_complete()
				changed = true
	for identifier in fire_jobs.keys():
		var assignment: Dictionary = fire_jobs[identifier]
		if assignment.phase != "return" and (is_ruined(str(identifier)) or not fires.has(identifier)):
			begin_secondary_fire_return(str(identifier))
			assignment = fire_jobs[identifier]
		if int(assignment.route_index) < assignment.route.size():
			if movement_allowed:
				var target_point: Vector3 = assignment.route[int(assignment.route_index)]
				var current_point: Vector3 = assignment.vehicle
				var fraction: float = clampf(float(fire_motion.get(str(identifier), 1.0)), 0, 1)
				assignment.vehicle = current_point.move_toward(target_point, delta * 2.6 * fraction)
				if assignment.vehicle.distance_to(target_point) < 0.01:
					assignment.route_index = int(assignment.route_index) + 1
					if int(assignment.route_index) >= assignment.route.size() and assignment.phase == "travel":
						assignment.phase = "repair"
						changed = true
		else:
			if assignment.phase == "return":
				jam_cleared.erase(str(identifier))
				fire_jobs.erase(identifier)
				changed = true
				continue
			if assignment.phase == "travel":
				assignment.phase = "repair"
				changed = true
			else:
				assignment.repair_left = maxf(0.0, float(assignment.repair_left) - delta)
				if float(assignment.repair_left) <= 0:
					fires.erase(identifier)
					bump_stat("fires_out")
					assignment.route = return_route_for_fire(assignment.route, assignment.depot_instance_id)
					assignment.route_index = 0
					assignment.phase = "return"
					changed = true
		fire_jobs[identifier] = assignment
	if advance_helicopter(delta):
		changed = true
	if not police_job.is_empty():
		if not police_target_still_active():
			if begin_police_return():
				changed = true
		if police_job.route_index < police_job.route.size():
			if movement_allowed:
				var police_target: Vector3 = police_job.route[int(police_job.route_index)]
				var police_position: Vector3 = police_job.vehicle
				var police_fraction: float = clampf(float(fire_motion.get("police", 1.0)), 0, 1)
				police_job.vehicle = police_position.move_toward(police_target, delta * 2.8 * police_fraction)
				if police_job.vehicle.distance_to(police_target) < 0.01:
					police_job.route_index += 1
					if int(police_job.route_index) >= police_job.route.size():
						if str(police_job.get("phase", "")) == "return":
							police_job = {}
						else:
							police_job.phase = "clearing"
						changed = true
		else:
			if police_job.phase == "travel":
				police_job.phase = "clearing"
				changed = true
			elif police_job.phase == "clearing":
				police_job.clear_left = float(police_job.clear_left) - delta
				if police_job.clear_left <= 0:
					var cleared_problem_id := str(police_job.get("problem_id", ""))
					if cleared_problem_id != "" and incidents.has(cleared_problem_id):
						incidents[cleared_problem_id].state = "resolved"
						incidents[cleared_problem_id].resolved_reason = "police_response"
					else:
						jam_cleared[police_job.incident_id] = true
					if begin_police_return():
						changed = true
			else:
				police_job = {}
				changed = true
	if changed:
		evaluate_campaign_stage()
		save_game()
	return changed

const NEGLECT_UNHAPPY_BELOW := 35
const NEGLECT_HAPPY_FROM := 70

# One step of the maintenance meter. Quality (water, services, environment)
# decides the direction; resident happiness speeds the recovery of content
# homes up and slows it down or even starts decay in unhappy ones.
func neglect_after(current: float, quality: int, mood: int, minutes: int, has_problem: bool) -> float:
	var span := float(minutes)
	if quality < 55:
		if has_problem:
			# The incident timer owns post-warning deterioration.
			return current
		var rate := 4.0 * (1.5 if mood < NEGLECT_UNHAPPY_BELOW else 1.0)
		if current < 20.0:
			return minf(20.0, current + rate * span)
		return 20.0 if current > 20.0 else current
	if quality >= 70:
		var relief := 3.0
		if mood >= NEGLECT_HAPPY_FROM:
			relief = 4.5
		elif mood < NEGLECT_UNHAPPY_BELOW:
			relief = 1.5
		return maxf(0.0, current - relief * span)
	# Middle quality: content residents repair things, unhappy ones let it rot.
	if mood < NEGLECT_UNHAPPY_BELOW:
		if has_problem:
			return current
		return minf(maxf(current, 0.0) + span, maxf(current, 20.0) if current > 20.0 else 20.0)
	return maxf(0.0, current - (2.0 if mood >= NEGLECT_HAPPY_FROM else 1.0) * span)

func advance_housing_neglect(minutes: int = 1) -> bool:
	var changed := false
	var active_ids: Dictionary = {}
	for entry: Dictionary in territory.buildings:
		if entry.type_id != "house":
			continue
		var identifier := str(entry.instance_id)
		active_ids[identifier] = true
		if bool(entry.get("shanty", false)):
			continue
		var quality_entry: Dictionary = entry.duplicate(true)
		quality_entry.position = territory.building_center(entry)
		var quality: int = record_quality(quality_entry).score
		var current := float(housing_neglect.get(identifier, 0.0))
		var maintenance_problem := active_problem_for(identifier, "neglect")
		var mood: int = int(house_happiness(quality_entry).score)
		current = neglect_after(current, quality, mood, minutes, not maintenance_problem.is_empty())
		var previous := float(housing_neglect.get(identifier, 0.0))
		if not is_equal_approx(previous, current):
			changed = true
		if current <= 0.0:
			housing_neglect.erase(identifier)
		else:
			housing_neglect[identifier] = current
		if current >= 100.0:
			# Keep the original lot anchor and road network. Only the house collapses
			# to one cell; its other three cells become available for redevelopment.
			for dy in range(int(entry.height)):
				for dx in range(int(entry.width)):
					if dx != 0 or dy != 0:
						territory.cells[int(entry.row) + dy][int(entry.col) + dx] = "free"
			entry.width = 1
			entry.height = 1
			entry.shanty = true
			territory.invalidate_routing_cache()
			housing_neglect.erase(identifier)
			changed = true
	for identifier in housing_neglect.keys():
		if not active_ids.has(str(identifier)):
			housing_neglect.erase(identifier)
	if changed:
		save_game()
	return changed

func housing_neglect_percent(identifier: String) -> int:
	return clampi(roundi(float(housing_neglect.get(identifier, 0.0))), 0, 100)

func housing_neglect_rate(identifier: String) -> int:
	for incident: Dictionary in incidents.values():
		if str(incident.get("target_id", "")) != identifier or str(incident.get("state", "new")) != "overdue":
			continue
		match str(incident.get("type", "")):
			"supply": return 5
			"neglect", "disease", "electricity": return 4
	return 0


func incident_is_valid(incident: Dictionary) -> bool:
	var kind := str(incident.get("type", ""))
	if kind not in PROBLEM_TYPES:
		return false
	var target_id := str(incident.get("target_id", ""))
	if str(incident.get("id", "")) == "" or incident.get("state", "new") not in ["new", "accepted", "overdue", "resolved"]:
		return false
	var reaction_value: Variant = incident.get("reaction_left", incident.get("warning_left", 75.0))
	var progress_value: Variant = incident.get("progress", 0.0)
	if not (reaction_value is int or reaction_value is float) or not is_finite(float(reaction_value)) or float(reaction_value) < 0.0 or float(reaction_value) > 75.0:
		return false
	if not (progress_value is int or progress_value is float) or not is_finite(float(progress_value)) or float(progress_value) < 0.0 or float(progress_value) > 1.0:
		return false
	for entry: Dictionary in all_buildings():
		if entry.instance_id == target_id and is_residential_type(str(entry.type_id)) and not entry.has("legacy_plot") and not is_ruined(target_id):
			return true
	return false

func active_problem_count() -> int:
	var count := 0
	for incident: Dictionary in incidents.values():
		if str(incident.get("type", "")) in PROBLEM_TYPES and str(incident.get("state", "new")) != "resolved":
			count += 1
	return count

func active_problem_for(identifier: String, kind: String = "") -> Dictionary:
	for incident: Dictionary in incidents.values():
		if str(incident.get("target_id", "")) != identifier or str(incident.get("state", "new")) == "resolved":
			continue
		if kind != "" and str(incident.get("type", "")) != kind:
			continue
		return incident
	return {}

func food_shortage_target() -> Dictionary:
	for entry: Dictionary in all_buildings():
		if not is_residential_type(str(entry.type_id)) or entry.has("legacy_plot") or is_ruined(str(entry.instance_id)):
			continue
		if not food_access_for(entry):
			return entry
	return {}

func problem_candidates() -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	if not empty_city_mode or campaign_stage < 2:
		return candidates
	var homes: Array[Dictionary] = []
	for entry: Dictionary in all_buildings():
		if is_residential_type(str(entry.type_id)) and not is_ruined(str(entry.instance_id)):
			homes.append(entry)
	if homes.is_empty():
		return candidates
	for entry: Dictionary in homes:
		# A leak is a consequence of a neglected line on the connected residential
		# network. A maintenance depot improves response, but cannot prevent the
		# underlying failure from occurring.
		if not entry.has("legacy_plot") and housing_neglect_percent(str(entry.instance_id)) >= 20 and connected_to_residential_network(entry):
			candidates.append({"type": "leak", "target": entry, "weight": 18.0 if not has_service_building("depot") else 12.0})
			break
	var shortage := food_shortage_target()
	if not shortage.is_empty():
		candidates.append({"type": "supply", "target": shortage, "weight": 22.0})
	if campaign_stage >= 3:
		var electricity_target: Dictionary = homes[incident_rng.randi_range(0, homes.size() - 1)]
		candidates.append({"type": "electricity", "target": electricity_target, "weight": 14.0 if not has_service_building("depot") else 8.0})
		var disease_targets := homes.filter(func(home: Dictionary) -> bool: return record_quality(home).score < 70 or housing_neglect_percent(str(home.instance_id)) >= 10)
		if not disease_targets.is_empty():
			candidates.append({"type": "disease", "target": disease_targets[incident_rng.randi_range(0, disease_targets.size() - 1)], "weight": 13.0 if not has_service_building("hospital") else 7.0})
	# Visible traffic jams are detected from stopped vehicles by the traffic
	# scene. A population estimate alone must not create a marker on a random
	# building when the road is visibly clear.
	for entry: Dictionary in homes:
		if entry.has("legacy_plot"):
			continue
		var score: float = record_quality(entry).score
		if score < 55 and housing_neglect_percent(str(entry.instance_id)) >= 20:
			candidates.append({"type": "neglect", "target": entry, "weight": 10.0})
			break
	if public_discontent_clock >= DISORDER_MINIMUM_SECONDS and district_quality() >= 0 and district_quality() < 40:
		for entry: Dictionary in homes:
			if record_quality(entry).score < 40:
				candidates.append({"type": "strike", "target": entry, "weight": 5.0})
				break
	var has_residences := not homes.is_empty()
	if has_residences and fires.size() < 2 and fire_cooldown_left <= 0.0:
		var fire_targets: Array = homes.filter(func(entry: Dictionary): return not entry.has("legacy_plot"))
		if not fire_targets.is_empty():
			candidates.append({"type": "fire", "target": fire_targets[incident_rng.randi_range(0, fire_targets.size() - 1)], "weight": 2.0})
	# A type never repeats immediately. Per-type cooldowns add variety without
	# changing the global quiet interval or allowing an incident avalanche.
	return candidates.filter(func(candidate: Dictionary) -> bool:
		var kind := str(candidate.get("type", ""))
		return kind != last_incident_type and float(incident_type_cooldowns.get(kind, 0.0)) <= 0.0)

func create_traffic_jam_at(world_position: Vector3) -> bool:
	# Logistics trucks can create a real incident when they remain blocked on the road.
	# Tie it to the nearest residential plot so the marker, consequences and police
	# dispatch all use the same incident system as other city problems.
	if not empty_city_mode or active_problem_count() >= 1:
		return false
	var nearest_id := ""
	var nearest_distance := INF
	for entry: Dictionary in all_buildings():
		var identifier := str(entry.get("instance_id", ""))
		if identifier.is_empty() or entry.has("legacy_plot") or not is_residential_type(str(entry.get("type_id", ""))) or is_ruined(identifier):
			continue
		var active_for_home := false
		for incident_value in incidents.values():
			var incident: Dictionary = incident_value
			if str(incident.get("state", "new")) != "resolved" and str(incident.get("target_id", "")) == identifier:
				active_for_home = true
				break
		if active_for_home:
			continue
		var distance := building_world_for_id(identifier).distance_to(world_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = identifier
	if nearest_id.is_empty():
		return false
	return create_problem("traffic_jam", nearest_id)

func create_problem(kind: String, target_id: String, forced: bool = false) -> bool:
	if kind not in PROBLEM_TYPES or active_problem_count() >= 1:
		return false
	var target: Dictionary = {}
	for entry: Dictionary in all_buildings():
		if str(entry.instance_id) == target_id:
			target = entry
			break
	if target.is_empty() or target.has("legacy_plot") or not is_residential_type(str(target.type_id)) or is_ruined(target_id):
		return false
	if kind == "leak" and (housing_neglect_percent(target_id) < 20 or not connected_to_residential_network(target)) and not forced:
		return false
	if kind == "neglect" and (housing_neglect_percent(target_id) < 20 or record_quality(target).score >= 55) and not forced:
		return false
	if kind == "strike" and (public_discontent_clock < DISORDER_MINIMUM_SECONDS or district_quality() < 0.0 or district_quality() >= 40.0) and not forced:
		return false
	if kind == "supply" and food_access_for(target) and not forced:
		return false
	if kind == "disease" and record_quality(target).score >= 70 and housing_neglect_percent(target_id) < 10 and not forced:
		return false
	incident_notification_serial += 1
	var id := "problem_%d_%d" % [incident_rng.randi(), incident_notification_serial]
	incidents[id] = {"id": id, "type": kind, "district_id": TerritoryGrid.DISTRICT_ID, "target_id": target_id,
		"seed": incident_rng.randi(), "state": "new", "difficulty": clampi(campaign_stage, 1, 11),
		"reward": 100 + campaign_stage * 50, "reaction_left": 75.0, "warning_left": 75.0,
		"progress": 0.0, "consequence_clock": 0.0, "cause": problem_cause(kind), "created_at": campaign_elapsed_seconds}
	last_incident_type = kind
	incident_type_cooldowns[kind] = 180.0
	save_game()
	return true

func problem_cause(kind: String) -> String:
	match kind:
		"leak": return "overdue_maintenance_damaged_water_line"
		"supply": return "no_reachable_food_shop_or_delivery"
		"electricity": return "local_grid_overload_or_overdue_maintenance"
		"disease": return "poor_conditions_and_delayed_medical_support"
		"traffic_jam": return "road_demand_exceeded_local_capacity"
		"neglect": return "low_housing_quality_and_overdue_maintenance"
		"strike": return "unresolved_low_quality_and_public_complaints"
	return "unknown"

func debug_force_problem(kind: String, target_id: String) -> bool:
	# Test harness only: explicitly enabled against a namespaced isolated save.
	if not OS.is_debug_build() or not problem_test_hooks_enabled or not save_path.begins_with("user://city_problems_") or save_path == SAVE_PATH or kind not in PROBLEM_TYPES + ["fire"]:
		return false
	if kind == "fire":
		return start_fire(target_id)
	return create_problem(kind, target_id, true)

func enable_isolated_problem_test_hooks() -> bool:
	problem_test_hooks_enabled = OS.is_debug_build() and save_path.begins_with("user://city_problems_") and save_path != SAVE_PATH
	return problem_test_hooks_enabled

func resolve_problem(identifier: String, reason: String) -> bool:
	if not incidents.has(identifier) or str(incidents[identifier].get("state", "new")) == "resolved":
		return false
	incidents[identifier].state = "resolved"
	incidents[identifier].resolved_reason = reason
	incidents[identifier].progress = 1.0
	bump_stat("problems_fixed")
	save_game()
	return true

func resolve_problem_with_service(identifier: String, service_type: String) -> bool:
	if not incidents.has(identifier):
		return false
	var required: String = str({"electricity": "depot", "disease": "hospital", "traffic_jam": "police_station"}.get(str(incidents[identifier].get("type", "")), ""))
	if required == "" or required != service_type or not has_service_building(service_type):
		return false
	return resolve_problem(identifier, service_type + "_response")

func accept_problem(identifier: String) -> bool:
	if not incidents.has(identifier) or str(incidents[identifier].get("state", "new")) != "new":
		return false
	incidents[identifier].state = "accepted"
	save_game()
	return true

func tick_city_problems(delta: float) -> bool:
	var changed := false
	for key in incidents.keys():
		var event: Dictionary = incidents[key]
		var kind := str(event.get("type", ""))
		if kind not in PROBLEM_TYPES or str(event.get("state", "new")) == "resolved":
			continue
		var target_id := str(event.get("target_id", ""))
		if territory.building_by_id(target_id).is_empty():
			resolve_problem(str(key), "target_removed")
			changed = true
			continue
		if kind == "supply":
			var target := territory.building_by_id(target_id)
			if not target.is_empty() and food_access_for(target):
				resolve_problem(str(key), "food_access_restored")
				changed = true
				continue
		var remaining := maxf(0.0, float(event.get("reaction_left", event.get("warning_left", 75.0))) - delta)
		event.reaction_left = remaining
		if remaining <= 0.0:
			if str(event.get("state", "new")) != "overdue":
				event.state = "overdue"
				changed = true
			event.consequence_clock = float(event.get("consequence_clock", 0.0)) + delta
			while float(event.consequence_clock) >= 60.0:
				event.consequence_clock = float(event.consequence_clock) - 60.0
				event.progress = minf(1.0, float(event.get("progress", 0.0)) + 0.1)
				if kind == "leak":
					fire_damage[target_id] = mini(99, int(fire_damage.get(target_id, 0)) + 1)
				elif kind == "supply":
					# Food shortage becomes a visible city-wide crisis when ignored:
					# housing quality falls faster and happiness receives an escalating penalty.
					housing_neglect[target_id] = minf(100.0, float(housing_neglect.get(target_id, 0.0)) + 5.0)
				elif kind in ["neglect", "disease", "electricity"]:
					housing_neglect[target_id] = minf(100.0, float(housing_neglect.get(target_id, 0.0)) + 4.0)
				changed = true
		incidents[key] = event
	return changed

func recent_problem_targets(limit: int = 3) -> Array[String]:
	# Keep incidents visually distributed: prefer homes not used by the last few resolved incidents.
	var recent: Array[String] = []
	var recent_times: Array[float] = []
	for incident_value in incidents.values():
		var incident: Dictionary = incident_value
		if str(incident.get("state", "new")) != "resolved":
			continue
		var target_id := str(incident.get("target_id", ""))
		if target_id.is_empty() or target_id in recent:
			continue
		var created_at := float(incident.get("created_at", 0.0))
		var insert_at := recent_times.size()
		for index in range(recent_times.size()):
			if created_at > recent_times[index]:
				insert_at = index
				break
		recent_times.insert(insert_at, created_at)
		recent.insert(insert_at, target_id)
		if recent.size() > limit:
			recent.pop_back()
			recent_times.pop_back()
	return recent

func generate_incident() -> bool:
	if not empty_city_mode or campaign_stage < 2 or active_problem_count() >= 1 or not fires.is_empty():
		return false
	var candidates := problem_candidates()
	if candidates.is_empty():
		return false
	# Avoid repeatedly punishing the same house when other homes can receive an incident.
	var recent_targets := recent_problem_targets()
	if not recent_targets.is_empty():
		var fresh_candidates: Array[Dictionary] = []
		for candidate: Dictionary in candidates:
			var target: Dictionary = candidate.get("target", {})
			if str(target.get("instance_id", "")) not in recent_targets:
				fresh_candidates.append(candidate)
		if not fresh_candidates.is_empty():
			candidates = fresh_candidates
	var total_weight := 0.0
	for candidate: Dictionary in candidates:
		total_weight += maxf(0.0, float(candidate.get("weight", 1.0)))
	var roll := incident_rng.randf() * total_weight
	var selected_problem: Dictionary = candidates.back()
	for candidate: Dictionary in candidates:
		roll -= maxf(0.0, float(candidate.get("weight", 1.0)))
		if roll <= 0.0:
			selected_problem = candidate
			break
	if str(selected_problem.type) == "fire":
		var started := start_fire(str(selected_problem.target.instance_id))
		if started:
			last_incident_type = "fire"
			fire_cooldown_left = FIRE_COOLDOWN_SECONDS
		return started
	return create_problem(str(selected_problem.type), str(selected_problem.target.instance_id))

func city_problem_interval() -> float:
	# Early districts get longer quiet periods; later stages tighten the rhythm,
	# while the single-incident cap and 75-second warning still prevent a pileup.
	return maxf(90.0, 180.0 - float(clampi(campaign_stage, 1, 11)) * 9.0)

func check_complete() -> void:
	completed = completed or (leak_fixed and signal_fixed and (buildings.has("cafe") or buildings.has("park")))

# Writing the whole city to disk takes tens of milliseconds, and many game
# actions ask for a save. At runtime the main scene turns on `defer_saves`, so
# requests are merged and written at most every few seconds (and on pause/exit).
var defer_saves := false
var save_pending := false
var save_flush_clock := 0.0

func save_game() -> void:
	if defer_saves:
		save_pending = true
		return
	save_game_now()

func flush_save() -> void:
	if save_pending:
		save_pending = false
		save_flush_clock = 0.0
		save_game_now()

func save_game_now() -> void:
	var _save_start := Time.get_ticks_usec()
	_save_game_inner()
	_pf("sim_save", _save_start)

func _save_game_inner() -> void:
	if construction_batch:
		return
	# Fixed-plot compatibility sync is forbidden for clean-grid cities: the
	# 24 empty legacy slots would otherwise recreate their old free pads.
	if not empty_city_mode:
		territory.sync_legacy(buildings)
	var points: Array = []
	for point: Vector3 in route:
		points.append([point.x, point.y, point.z])
	var active_fires: Array = []
	for identifier in fires:
		var fire: Dictionary = fires[identifier]
		active_fires.append({"id": str(identifier), "phase": fire.phase, "warning_left": fire.warning_left, "elapsed": fire.elapsed, "danger": fire.danger, "spread_checked": bool(fire.get("spread_checked", false)), "cause": str(fire.get("cause", "electrical_fault"))})
	var encoded_fire_jobs: Dictionary = {}
	for identifier in fire_jobs:
		var assignment: Dictionary = fire_jobs[identifier].duplicate(true)
		var fire_points: Array = []
		for point: Vector3 in assignment.route:
			fire_points.append([point.x, point.y, point.z])
		assignment.route = fire_points
		var assigned_vehicle: Vector3 = assignment.vehicle
		assignment.vehicle = [assigned_vehicle.x, assigned_vehicle.y, assigned_vehicle.z]
		encoded_fire_jobs[str(identifier)] = assignment
	var encoded_heli_job := heli_job.duplicate(true)
	for key in ["origin", "target", "pos"]:
		if encoded_heli_job.has(key):
			var point: Vector3 = encoded_heli_job[key]
			encoded_heli_job[key] = [point.x, point.y, point.z]
	var encoded_police_job := police_job.duplicate(true)
	if not encoded_police_job.is_empty():
		var police_points: Array = []
		for point: Vector3 in encoded_police_job.route:
			police_points.append([point.x, point.y, point.z])
		encoded_police_job.route = police_points
		var police_position: Vector3 = encoded_police_job.vehicle
		encoded_police_job.vehicle = [police_position.x, police_position.y, police_position.z]
	var data := {"version": 12, "levels": levels, "completed": completed, "empty_city_mode": empty_city_mode, "city_layout_version": city_layout_version,
		"campaign_stage": campaign_stage, "campaign_elapsed_seconds": campaign_elapsed_seconds, "campaign_complete_pending": campaign_complete_pending,
		"campaign_completed_stage": campaign_completed_stage, "campaign_star_rating": campaign_star_rating, "campaign_reward_granted_stage": campaign_reward_granted_stage, "campaign_finished": campaign_finished, "campaign_intro_acknowledged_stage": campaign_intro_acknowledged_stage, "post_campaign_mode": post_campaign_mode, "post_campaign_cycle": post_campaign_cycle, "city_prestige": city_prestige, "post_campaign_goal_target": post_campaign_goal_target, "post_campaign_goal_reward": post_campaign_goal_reward, "post_campaign_goal_claimed": post_campaign_goal_claimed, "active_play_seconds": active_play_seconds, "active_day_keys": active_day_keys, "renewal_credits": renewal_credits,
		"subsidy_debt": subsidy_debt, "subsidy_threshold": subsidy_threshold, "subsidy_installment": subsidy_installment, "subsidy_income_accumulated": subsidy_income_accumulated,
		"city_id": "fix_my_town", "districts": {"pine_district": territory.data()}, "vehicle_type_id": "fire_engine" if job == "fire" else "repair_van", "target_type_id": target_type_id(), "budget": budget, "language": language, "leak_fixed": leak_fixed,
		"signal_fixed": signal_fixed, "buildings": buildings, "job": job, "job_phase": job_phase, "route": points, "target_instance_id": target_instance_id, "depot_instance_id": depot_instance_id,
		"route_index": route_index, "vehicle": [vehicle.x, vehicle.y, vehicle.z],
		"repair_left": repair_left, "job_problem_id": job_problem_id, "income_clock": income_clock, "service_neglect_clock": service_neglect_clock, "housing_neglect_clock": housing_neglect_clock, "housing_neglect": housing_neglect, "public_discontent_clock": public_discontent_clock, "transit": transit.data(), "transit_extra": extra_lines.map(func(line): return line.data()), "fire_triggered": fire_triggered, "fires": active_fires, "fire_damage": fire_damage, "power_faults": power_faults,
		"fire_ruins": fire_ruins, "fire_jobs": encoded_fire_jobs, "job_vehicle_id": job_vehicle_id, "jam_cleared": jam_cleared, "police_job": encoded_police_job, "heli_job": encoded_heli_job, "construction_job": construction_job, "parallel_construction_jobs": parallel_construction_jobs, "boosts": boosts, "crystal_art_unlocks": crystal_art_unlocks, "crystal_art_active": crystal_art_active, "achievements": encode_achievements(), "quest_ready": quest_ready, "quest_serial": quest_serial, "crystals": crystals, "quest_ambulance_only": true,
		"incident_seed": incident_seed, "incident_rng_state": str(incident_rng.state), "incident_clock": incident_clock, "incidents": incidents,
		"last_incident_type": last_incident_type, "incident_type_cooldowns": incident_type_cooldowns, "fire_cooldown_left": fire_cooldown_left, "farm_stock": farm_stock, "day_time": day_time, "battery_charge": battery_charge, "farm_grain": farm_grain, "farm_flour": farm_flour, "farm_blueprint": farm_blueprint, "season_days": season_days, "market_order_amount": market_order_amount, "market_order_reward": market_order_reward, "market_order_days_left": market_order_days_left, "market_order_fresh": market_order_fresh, "market_order_id": market_order_id, "market_order_serial": market_order_serial, "market_order_history": market_order_history, "notification_history": notification_history,
		"district_house_limit": district_house_limit, "district_tasks": district_tasks, "external_locations": external_locations.data()}
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(save_path + ".tmp", save_path)

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not (data.get("version") is int or data.get("version") is float) or int(data.get("version")) not in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]:
		return false
	for key in ["campaign_stage", "campaign_completed_stage", "campaign_star_rating", "renewal_credits", "campaign_reward_granted_stage", "campaign_intro_acknowledged_stage"]:
		if data.has(key) and (not (data[key] is int or data[key] is float) or not is_finite(float(data[key])) or int(data[key]) != float(data[key]) or int(data[key]) < 0 or int(data[key]) > 1000000):
			return false
	if data.has("campaign_elapsed_seconds") and (not (data.campaign_elapsed_seconds is int or data.campaign_elapsed_seconds is float) or not is_finite(float(data.campaign_elapsed_seconds)) or float(data.campaign_elapsed_seconds) < 0 or float(data.campaign_elapsed_seconds) > 1000000000):
		return false
	for key in ["public_discontent_clock"]:
		if data.has(key) and (not (data[key] is int or data[key] is float) or not is_finite(float(data[key])) or float(data[key]) < 0.0 or float(data[key]) > 1000000000.0):
			return false
	if data.has("last_incident_type") and (not data.last_incident_type is String or str(data.last_incident_type) not in PROBLEM_TYPES + ["fire", ""]):
		return false
	if data.has("fire_cooldown_left") and (not (data.fire_cooldown_left is int or data.fire_cooldown_left is float) or not is_finite(float(data.fire_cooldown_left)) or float(data.fire_cooldown_left) < 0.0 or float(data.fire_cooldown_left) > 3600.0):
		return false
	if data.has("incident_type_cooldowns") and not data.incident_type_cooldowns is Dictionary:
		return false
	if data.get("incident_type_cooldowns", {}) is Dictionary:
		for cooldown_type in data.get("incident_type_cooldowns", {}):
			var cooldown_value: Variant = data.incident_type_cooldowns[cooldown_type]
			if str(cooldown_type) not in PROBLEM_TYPES or not (cooldown_value is int or cooldown_value is float) or not is_finite(float(cooldown_value)) or float(cooldown_value) < 0.0 or float(cooldown_value) > 3600.0:
				return false
	if data.has("campaign_complete_pending") and typeof(data.campaign_complete_pending) != TYPE_BOOL:
		return false
	if data.has("campaign_finished") and typeof(data.campaign_finished) != TYPE_BOOL:
		return false
	if int(data.get("campaign_stage", 1)) not in range(1, MAX_CAMPAIGN_STAGE + 1) or int(data.get("campaign_star_rating", 0)) not in range(4):
		return false
	for key in ["subsidy_debt", "subsidy_threshold", "subsidy_installment", "subsidy_income_accumulated"]:
		if data.has(key) and (not (data[key] is int or data[key] is float) or not is_finite(float(data[key])) or int(data[key]) != float(data[key]) or int(data[key]) < 0 or int(data[key]) > 1000000):
			return false
	if data.has("empty_city_mode") and typeof(data.empty_city_mode) != TYPE_BOOL:
		return false
	if data.has("city_layout_version") and (not (data.city_layout_version is int or data.city_layout_version is float) or not is_finite(float(data.city_layout_version)) or int(data.city_layout_version) != float(data.city_layout_version) or int(data.city_layout_version) < 0 or int(data.city_layout_version) > 4):
		return false
	var loaded_subsidy_debt := int(data.get("subsidy_debt", 0))
	var loaded_subsidy_threshold := int(data.get("subsidy_threshold", 0))
	var loaded_subsidy_installment := int(data.get("subsidy_installment", 0))
	var loaded_subsidy_accumulated := int(data.get("subsidy_income_accumulated", 0))
	if loaded_subsidy_debt == 0:
		if loaded_subsidy_threshold != 0 or loaded_subsidy_installment != 0 or loaded_subsidy_accumulated != 0:
			return false
	elif not ((loaded_subsidy_threshold == 1000 and loaded_subsidy_installment == 100) or (loaded_subsidy_threshold == 2000 and loaded_subsidy_installment == 200)) or loaded_subsidy_accumulated >= loaded_subsidy_threshold:
		return false
	var stored = data.get("buildings", [])
	if not stored is Array or stored.size() != 24:
		return false
	for kind in stored:
		if kind not in ["house", "empty", "depot", "cafe", "park"]:
			return false
	var stored_levels: Variant = data.get("levels", [])
	if data.version == 1 and not data.has("levels"):
		stored_levels = []
		stored_levels.resize(24)
		stored_levels.fill(1)
	if not stored_levels is Array or stored_levels.size() != 24:
		return false
	var loaded_levels: Array = []
	for i in range(24):
		var value: Variant = stored_levels[i]
		if not (value is float or value is int) or not is_finite(float(value)) or value != int(value) or value < 1 or value > 3:
			return false
		if not Catalog.LEVELS.has(stored[i]) and value != 1:
			return false
		loaded_levels.append(int(value))
	if data.has("completed") and typeof(data.completed) != TYPE_BOOL:
		return false
	var stored_job = data.get("job", "")
	if stored_job not in ["", "signal", "leak", "inspection", "fire"]:
		return false
	var stored_phase = data.get("job_phase", "travel")
	if stored_phase not in ["travel", "repair", "return"]:
		return false
	var expected_target := "traffic_signal" if stored_job == "signal" else ("water_leak" if stored_job == "leak" else ("house" if stored_job in ["inspection", "fire"] else ""))
	var expected_vehicle := "fire_engine" if stored_job == "fire" else "repair_van"
	if data.get("vehicle_type_id", "repair_van") != expected_vehicle or data.get("target_type_id", expected_target) != expected_target:
		return false
	if data.has("job_problem_id") and (not data.job_problem_id is String or data.job_problem_id.length() > 96):
		return false
	var stored_route = data.get("route", [])
	if not stored_route is Array or stored_route.size() > TerritoryGrid.WIDTH * TerritoryGrid.HEIGHT + 2:
		return false
	if stored_job != "" and stored_route.is_empty():
		return false
	var loaded_route: Array = []
	for point in stored_route:
		if not valid_point(point):
			return false
		loaded_route.append(Vector3(point[0], point[1], point[2]))
	var stored_vehicle = data.get("vehicle", [])
	if not valid_point(stored_vehicle):
		return false
	for key in ["budget", "route_index", "repair_left", "income_clock"]:
		if not (data.get(key) is float or data.get(key) is int) or not is_finite(float(data[key])):
			return false
	var saved_budget: Variant = data.budget
	if float(saved_budget) < 0.0 or float(saved_budget) > float(MAX_SAVED_BUDGET) or floor(float(saved_budget)) != float(saved_budget):
		return false
	if float(data.repair_left) < 0.0 or float(data.repair_left) > 12.0:
		return false
	if typeof(data.get("leak_fixed")) != TYPE_BOOL or typeof(data.get("signal_fixed")) != TYPE_BOOL:
		return false
	var loaded_transit := Transit.new()
	if not loaded_transit.restore(data.get("transit", {})):
		return false
	var loaded_extra: Array = []
	var raw_extra: Variant = data.get("transit_extra", [])
	if raw_extra is Array:
		for raw_line in raw_extra:
			if loaded_extra.size() >= MAX_LINES - 1:
				break
			var restored_line := Transit.new()
			if restored_line.restore(raw_line):
				loaded_extra.append(restored_line)
	var loaded_territory := TerritoryGrid.new()
	var district_data: Variant = data.get("districts", {}).get("pine_district") if data.get("districts", {}) is Dictionary else null
	if district_data != null:
		if not loaded_territory.restore(district_data):
			return false
		if not bool(data.get("empty_city_mode", false)):
			loaded_territory.sync_legacy(stored)
	else:
		# The only production migration point: saves written before the territory
		# grid existed. New Game never calls either legacy conversion method.
		loaded_territory.initialize_legacy_road_network()
		loaded_territory.migrate_legacy(stored)
	for stop in loaded_transit.stops:
		if stop is Dictionary:
			var cell := Vector2i(int(stop.col), int(stop.row))
			if loaded_territory.state_at(cell.x, cell.y) != "road" or loaded_territory.path_to_city(cell.x, cell.y).is_empty():
				return false
			if str(stop.get("orientation", "")) not in ["", "horizontal", "vertical"]:
				return false
			var orientation := str(stop.get("orientation", "")) if stop.has("orientation") else loaded_territory.road_orientation(cell.x, cell.y)
			if orientation == "":
				return false
	var stored_target: String = str(data.get("target_instance_id", ""))
	if stored_job == "inspection" and loaded_territory.building_by_id(stored_target).is_empty():
		return false
	if stored_job == "fire" and not is_house_id_in(stored_target, stored, loaded_territory):
		return false
	var stored_depot_id: String = str(data.get("depot_instance_id", "pine_district_legacy_2"))
	if stored_job == "fire":
		var stored_station := loaded_territory.building_by_id(stored_depot_id)
		# Accept the old fixed station identifier only for legacy in-flight jobs.
		if not ((not stored_station.is_empty() and stored_station.type_id == "fire_station") or (stored_depot_id == FIRE_STATION_ID and stored_station.is_empty())):
			return false
	elif stored_job == "inspection":
		var stored_depot := loaded_territory.building_by_id(stored_depot_id)
		if stored_depot_id != "pine_district_legacy_2" and (stored_depot.is_empty() or stored_depot.type_id != "depot"):
			return false
	elif stored_depot_id != "pine_district_legacy_2":
		return false
	var loaded_fires: Dictionary = {}
	var raw_fires: Variant = data.get("fires", [])
	if not raw_fires is Array or raw_fires.size() > 2:
		return false
	for row in raw_fires:
		if not row is Dictionary or typeof(row.get("id")) != TYPE_STRING or not is_house_id_in(row.id, stored, loaded_territory):
			return false
		if row.get("phase") not in ["warning", "burning"]:
			return false
		for key in ["warning_left", "elapsed", "danger"]:
			if not (row.get(key) is int or row.get(key) is float) or not is_finite(float(row[key])) or float(row[key]) < 0:
				return false
		if row.has("spread_checked") and typeof(row.spread_checked) != TYPE_BOOL:
			return false
		var fire_cause := str(row.get("cause", "electrical_fault"))
		if fire_cause not in ["electrical_fault", "spread_from_neighbor"]:
			return false
		loaded_fires[row.id] = {"phase": row.phase, "warning_left": clampf(float(row.warning_left), 0, 18), "elapsed": clampf(float(row.elapsed), 0, 100000), "danger": clampi(int(row.danger), 1, 3), "spread_checked": bool(row.get("spread_checked", false)), "cause": fire_cause}
	var loaded_damage: Dictionary = {}
	var raw_damage: Variant = data.get("fire_damage", {})
	if not raw_damage is Dictionary or raw_damage.size() > 24 + TerritoryGrid.WIDTH * TerritoryGrid.HEIGHT:
		return false
	for identifier in raw_damage:
		var value: Variant = raw_damage[identifier]
		if not is_house_id_in(str(identifier), stored, loaded_territory) or not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0 or float(value) > 100:
			return false
		loaded_damage[str(identifier)] = float(value)
	var loaded_ruins: Dictionary = {}
	var raw_ruins: Variant = data.get("fire_ruins", {})
	if not raw_ruins is Dictionary or raw_ruins.size() > 24 + TerritoryGrid.WIDTH * TerritoryGrid.HEIGHT:
		return false
	for identifier in raw_ruins:
		if typeof(raw_ruins[identifier]) != TYPE_BOOL or not raw_ruins[identifier] or not is_house_id_in(str(identifier), stored, loaded_territory) or float(loaded_damage.get(str(identifier), 0.0)) < 100.0:
			return false
		loaded_ruins[str(identifier)] = true
	if int(data.version) < 5:
		for identifier in loaded_damage:
			if float(loaded_damage[identifier]) >= 100.0:
				loaded_ruins[str(identifier)] = true
	var loaded_housing_neglect: Dictionary = {}
	var raw_housing_neglect: Variant = data.get("housing_neglect", {})
	if not raw_housing_neglect is Dictionary or raw_housing_neglect.size() > TerritoryGrid.WIDTH * TerritoryGrid.HEIGHT:
		return false
	for identifier in raw_housing_neglect:
		var value: Variant = raw_housing_neglect[identifier]
		if not is_house_id_in(str(identifier), stored, loaded_territory) or not (value is int or value is float) or not is_finite(float(value)) or float(value) <= 0.0 or float(value) >= 100.0:
			return false
		loaded_housing_neglect[str(identifier)] = float(value)
	var loaded_fire_jobs: Dictionary = {}
	var raw_fire_jobs: Variant = data.get("fire_jobs", {})
	if not raw_fire_jobs is Dictionary or raw_fire_jobs.size() > 2:
		return false
	for identifier in raw_fire_jobs:
		var assignment: Variant = raw_fire_jobs[identifier]
		if not assignment is Dictionary or not is_house_id_in(str(identifier), stored, loaded_territory):
			return false
		var assignment_phase := str(assignment.get("phase", ""))
		# A building may reach 100% while its assigned engine is still travelling.
		# The engine then returns to the station; that saved return trip remains
		# valid even though the target is now a ruin.
		if loaded_ruins.has(str(identifier)) and assignment_phase != "return":
			return false
		if str(identifier) == stored_target and stored_job == "fire" or not loaded_fires.has(str(identifier)) and assignment.get("phase") != "return":
			return false
		var station_id: String = str(assignment.get("depot_instance_id", ""))
		var station := loaded_territory.building_by_id(station_id)
		var vehicle_id: String = str(assignment.get("vehicle_id", ""))
		if station.is_empty() or station.type_id != "fire_station" or not vehicle_id.begins_with(station_id + "_engine_") or assignment.get("phase") not in ["travel", "repair", "return"]:
			return false
		var raw_assignment_route: Variant = assignment.get("route", [])
		var raw_assignment_vehicle: Variant = assignment.get("vehicle", [])
		if not raw_assignment_route is Array or raw_assignment_route.is_empty() or raw_assignment_route.size() > TerritoryGrid.WIDTH * TerritoryGrid.HEIGHT + 2 or not valid_point(raw_assignment_vehicle):
			return false
		var assignment_route: Array = []
		for point in raw_assignment_route:
			if not valid_point(point):
				return false
			assignment_route.append(Vector3(point[0], point[1], point[2]))
		for key in ["route_index", "repair_left"]:
			var value: Variant = assignment.get(key, null)
			if not (value is int or value is float) or not is_finite(float(value)):
				return false
		if int(assignment.route_index) < 0 or int(assignment.route_index) > assignment_route.size() or float(assignment.repair_left) < 0:
			return false
		var normalized_assignment: Dictionary = assignment.duplicate(true)
		normalized_assignment.route = assignment_route
		normalized_assignment.vehicle = Vector3(raw_assignment_vehicle[0], raw_assignment_vehicle[1], raw_assignment_vehicle[2])
		loaded_fire_jobs[str(identifier)] = normalized_assignment
	var loaded_jam_cleared: Dictionary = {}
	var raw_jam_cleared: Variant = data.get("jam_cleared", {})
	if not raw_jam_cleared is Dictionary:
		return false
	for identifier in raw_jam_cleared:
		if typeof(raw_jam_cleared[identifier]) != TYPE_BOOL or not is_house_id_in(str(identifier), stored, loaded_territory):
			return false
		loaded_jam_cleared[str(identifier)] = raw_jam_cleared[identifier]
	var loaded_job_vehicle_id: String = str(data.get("job_vehicle_id", stored_depot_id + "_engine_1" if stored_job == "fire" else ""))
	if stored_job == "fire" and not loaded_job_vehicle_id.begins_with(stored_depot_id + "_engine_"):
		return false
	var assigned_vehicle_ids: Dictionary = {}
	if stored_job == "fire":
		assigned_vehicle_ids[loaded_job_vehicle_id] = true
	for identifier in loaded_fire_jobs:
		var vehicle_id: String = str(loaded_fire_jobs[identifier].vehicle_id)
		if assigned_vehicle_ids.has(vehicle_id):
			return false
		assigned_vehicle_ids[vehicle_id] = true
	var loaded_police_job: Dictionary = {}
	var raw_police_job: Variant = data.get("police_job", {})
	if not raw_police_job is Dictionary:
		return false
	if not raw_police_job.is_empty():
		var police_station := loaded_territory.building_by_id(str(raw_police_job.get("depot_instance_id", "")))
		var incident_id := str(raw_police_job.get("incident_id", ""))
		var problem_id := str(raw_police_job.get("problem_id", ""))
		var phase_value: Variant = raw_police_job.get("phase", "")
		var police_route: Variant = raw_police_job.get("route", [])
		var police_position: Variant = raw_police_job.get("vehicle", [])
		var saved_problem_data: Variant = data.get("incidents", {})
		var riot_data: Variant = saved_problem_data.get(problem_id, {}) if problem_id != "" and saved_problem_data is Dictionary else {}
		var saved_riot := riot_data is Dictionary and str(riot_data.get("type", "")) == "strike" and str(riot_data.get("id", "")) == problem_id and str(riot_data.get("target_id", "")) != ""
		var valid_police_assignment: bool = false
		if saved_riot and incident_id == problem_id:
			valid_police_assignment = true
		elif loaded_jam_cleared.has(incident_id) and (not loaded_jam_cleared[incident_id] or phase_value == "return"):
			valid_police_assignment = true
		if police_station.is_empty() or police_station.type_id != "police_station" or not valid_police_assignment or phase_value not in ["travel", "clearing", "return"] or not police_route is Array or police_route.is_empty() or not valid_point(police_position):
			return false
		var normalized_police: Dictionary = raw_police_job.duplicate(true)
		var restored_police_route: Array = []
		for point in police_route:
			if not valid_point(point):
				return false
			restored_police_route.append(Vector3(point[0], point[1], point[2]))
		if not (normalized_police.get("route_index") is int or normalized_police.get("route_index") is float) or int(normalized_police.route_index) < 0 or int(normalized_police.route_index) > restored_police_route.size() or not (normalized_police.get("clear_left") is int or normalized_police.get("clear_left") is float):
			return false
		normalized_police.route = restored_police_route
		normalized_police.vehicle = Vector3(police_position[0], police_position[1], police_position[2])
		loaded_police_job = normalized_police
	var loaded_construction: Dictionary = {}
	var raw_construction: Variant = data.get("construction_job", {})
	if not raw_construction is Dictionary:
		return false
	if not raw_construction.is_empty():
		var construction_kind := str(raw_construction.get("kind", ""))
		if construction_kind not in ["build_legacy", "build_grid", "upgrade_legacy", "upgrade_grid", "restore_legacy", "restore_grid", "clear", "road", "demolish_grid", "demolish_legacy", "demolish_road", "departing"]:
			return false
		for key in ["remaining", "total"]:
			var number: Variant = raw_construction.get(key, null)
			if not (number is int or number is float) or not is_finite(float(number)) or float(number) <= 0 or float(number) > CONSTRUCTION_DURATION:
				return false
		if float(raw_construction.remaining) > float(raw_construction.total):
			return false
		var arrival_duration: Variant = raw_construction.get("arrival_duration", 0.0)
		if not (arrival_duration is int or arrival_duration is float) or not is_finite(float(arrival_duration)) or float(arrival_duration) < 0.0 or float(arrival_duration) > 2.0:
			return false
		var cc := int(raw_construction.get("col", -1))
		var cr := int(raw_construction.get("row", -1))
		var ct := str(raw_construction.get("type_id", ""))
		if construction_kind == "build_legacy" and (int(raw_construction.get("index", -1)) not in range(24) or stored[int(raw_construction.index)] != "empty" or ct not in ["house", "cafe", "park"]):
			return false
		if construction_kind == "upgrade_legacy" and (int(raw_construction.get("index", -1)) not in range(24) or stored[int(raw_construction.index)] != ct or levels[int(raw_construction.index)] != int(raw_construction.get("level", -1)) or int(raw_construction.get("level", 0)) >= 3):
			return false
		if construction_kind == "build_grid" and (not Catalog.TYPES.has(ct) or loaded_territory.placement_reason(cc, cr, "landscaping" if Catalog.is_landscaping(ct) else ("service" if Catalog.is_service(ct) else "house")) != ""):
			return false
		if construction_kind == "clear" and loaded_territory.placement_reason(cc, cr, "clear") != "":
			return false
		if construction_kind == "road" and loaded_territory.placement_reason(cc, cr, "road") != "":
			return false
		if construction_kind == "demolish_grid" and loaded_territory.building_by_id(str(raw_construction.get("identifier", ""))).is_empty():
			return false
		if construction_kind == "upgrade_grid":
			var upgrade_entry: Dictionary = loaded_territory.building_by_id(str(raw_construction.get("identifier", "")))
			if upgrade_entry.is_empty() or not Catalog.LEVELS.has(ct) or upgrade_entry.type_id != ct or loaded_ruins.has(str(raw_construction.get("identifier", ""))) or int(upgrade_entry.get("level", 1)) != int(raw_construction.get("level", -1)) or int(raw_construction.get("level", 0)) >= 3:
				return false
		if construction_kind == "restore_grid":
			var restore_entry: Dictionary = loaded_territory.building_by_id(str(raw_construction.get("identifier", "")))
			if restore_entry.is_empty() or restore_entry.has("legacy_plot") or not loaded_ruins.has(str(raw_construction.get("identifier", ""))) or restore_entry.type_id != ct:
				return false
		if construction_kind == "restore_legacy":
			var restore_index := int(raw_construction.get("index", -1))
			var restore_id := "pine_district_legacy_%d" % restore_index
			if restore_index not in range(24) or stored[restore_index] != "house" or not loaded_ruins.has(restore_id):
				return false
		if construction_kind == "demolish_road" and loaded_territory.state_at(cc, cr) != "road":
			return false
		if construction_kind == "demolish_legacy" and (int(raw_construction.get("index", -1)) not in range(24) or not Catalog.LEVELS.has(stored[int(raw_construction.index)])):
			return false
		var construction_position: Variant = raw_construction.get("position", [])
		if not valid_point(construction_position) or not valid_point(raw_construction.get("excavator_position", [])) or not valid_point(raw_construction.get("truck_position", [])):
			return false
		for position_key in ["excavator_start_position", "excavator_target_position", "truck_start_position", "truck_target_position"]:
			if raw_construction.has(position_key) and not valid_point(raw_construction[position_key]):
				return false
		loaded_construction = raw_construction.duplicate(true)
		if str(loaded_construction.get("kind", "")) != "departing":
			var has_saved_routes: bool = loaded_construction.get("truck_route", []) is Array and loaded_construction.get("truck_route", []).size() >= 2 and loaded_construction.get("excavator_route", []) is Array and loaded_construction.get("excavator_route", []).size() >= 2
			if not has_saved_routes:
				normalize_construction_vehicle_paths(loaded_construction, loaded_territory)
	if stored_job == "fire" and stored_phase != "return" and (not loaded_fires.has(stored_target) or loaded_fires.is_empty()):
		return false
	var triggered: Variant = data.get("fire_triggered", not loaded_fires.is_empty())
	if typeof(triggered) != TYPE_BOOL or (not triggered and not loaded_fires.is_empty()):
		return false
	transit = loaded_transit
	extra_lines = []
	for restored_line: Variant in loaded_extra:
		var valid := true
		for stop in restored_line.stops:
			if not stop is Dictionary or loaded_territory.state_at(int(stop.col), int(stop.row)) != "road":
				valid = false
		if valid:
			extra_lines.append(restored_line)
	transit_dest_cache.clear()
	territory = loaded_territory
	budget = int(saved_budget)
	empty_city_mode = bool(data.get("empty_city_mode", false))
	territory.strict_building_frontier = empty_city_mode
	city_layout_version = int(data.get("city_layout_version", 0))
	campaign_stage = clampi(int(data.get("campaign_stage", 1)), 1, MAX_CAMPAIGN_STAGE)
	campaign_elapsed_seconds = maxf(0.0, float(data.get("campaign_elapsed_seconds", 0.0)))
	campaign_complete_pending = bool(data.get("campaign_complete_pending", false))
	campaign_completed_stage = clampi(int(data.get("campaign_completed_stage", 0)), 0, MAX_CAMPAIGN_STAGE)
	campaign_star_rating = clampi(int(data.get("campaign_star_rating", 0)), 0, 3)
	campaign_reward_granted_stage = clampi(int(data.get("campaign_reward_granted_stage", 0)), 0, MAX_CAMPAIGN_STAGE)
	campaign_finished = bool(data.get("campaign_finished", false))
	post_campaign_mode = bool(data.get("post_campaign_mode", campaign_finished))
	post_campaign_cycle = clampi(int(data.get("post_campaign_cycle", 0)), 0, 1000000)
	city_prestige = clampi(int(data.get("city_prestige", 0)), 0, 10000)
	post_campaign_goal_target = clampi(int(data.get("post_campaign_goal_target", 0)), 0, 1000000)
	post_campaign_goal_reward = clampi(int(data.get("post_campaign_goal_reward", 2)), 2, 10)
	post_campaign_goal_claimed = bool(data.get("post_campaign_goal_claimed", false))
	active_play_seconds = maxf(0.0, float(data.get("active_play_seconds", 0.0)))
	active_day_keys = []
	for day_key in data.get("active_day_keys", []):
		if day_key is String and not str(day_key).is_empty() and str(day_key) not in active_day_keys:
			active_day_keys.append(str(day_key))
	active_day_keys.sort()
	active_day_key = Time.get_date_string_from_system()
	active_day_session_seconds = 0.0
	campaign_intro_acknowledged_stage = clampi(int(data.get("campaign_intro_acknowledged_stage", maxi(0, campaign_stage - 1))), 0, MAX_CAMPAIGN_STAGE)
	# Saves created when stage 10 was the finale reopen that completion and can
	# continue to the river chapter without changing the existing city.
	if campaign_finished and campaign_stage == 10:
		campaign_finished = false
		campaign_complete_pending = true
		campaign_completed_stage = 10
	# Builds where stage 11 was the finale continue into the farming chapters.
	elif campaign_finished and campaign_stage == 11 and territory.bridge_built:
		campaign_finished = false
		campaign_complete_pending = true
		campaign_completed_stage = 11
	# Any earlier build that treated a middle chapter as the finale: reopen the
	# campaign so the chapter completes (or continues) normally.
	elif campaign_finished and campaign_stage < MAX_CAMPAIGN_STAGE:
		campaign_finished = false
	renewal_credits = clampi(int(data.get("renewal_credits", 0)), 0, 1000000)
	subsidy_debt = loaded_subsidy_debt
	subsidy_threshold = loaded_subsidy_threshold
	subsidy_installment = loaded_subsidy_installment
	subsidy_income_accumulated = loaded_subsidy_accumulated
	language = "en" if data.get("language") == "en" else "ru"
	leak_fixed = data.leak_fixed
	signal_fixed = data.signal_fixed
	buildings = stored
	levels = loaded_levels
	completed = data.get("completed", false)
	job = stored_job
	target_instance_id = stored_target
	depot_instance_id = str(data.get("depot_instance_id", "pine_district_legacy_2"))
	job_vehicle_id = loaded_job_vehicle_id
	job_phase = stored_phase
	fire_triggered = triggered
	fires = loaded_fires
	fire_damage = loaded_damage
	power_faults.clear()
	var raw_faults: Variant = data.get("power_faults", {})
	if raw_faults is Dictionary:
		for identifier in raw_faults:
			if typeof(raw_faults[identifier]) in [TYPE_FLOAT, TYPE_INT]:
				power_faults[str(identifier)] = clampf(float(raw_faults[identifier]), 0.0, 100000.0)
	fire_ruins = loaded_ruins
	housing_neglect = loaded_housing_neglect
	housing_neglect_clock = clampf(float(data.get("housing_neglect_clock", 0.0)), 0.0, 60.0)
	public_discontent_clock = clampf(float(data.get("public_discontent_clock", 0.0)), 0.0, 1000000000.0)
	fire_jobs = loaded_fire_jobs
	jam_cleared = loaded_jam_cleared
	police_job = loaded_police_job
	heli_job = {}
	heli_cooldown = 0.0
	var raw_heli: Variant = data.get("heli_job", {})
	if raw_heli is Dictionary and not raw_heli.is_empty():
		var valid_heli := true
		var restored := {"incident_id": str(raw_heli.get("incident_id", "")), "phase": str(raw_heli.get("phase", "fly")), "left": float(raw_heli.get("left", HELI_HOVER))}
		for key in ["origin", "target", "pos"]:
			var raw_point: Variant = raw_heli.get(key, [])
			if raw_point is Array and raw_point.size() == 3:
				restored[key] = Vector3(float(raw_point[0]), float(raw_point[1]), float(raw_point[2]))
			else:
				valid_heli = false
		if valid_heli and str(restored.phase) in ["fly", "hover", "return"]:
			heli_job = restored
	# Older saves stored a return trip by reversing the outbound points and then
	# appending the station centre. Rebuild it from the nearest road cells so a
	# loaded patrol never cuts diagonally through the station or nearby lots.
	if not police_job.is_empty() and str(police_job.get("phase", "")) == "return":
		var normalized_police_return := police_return_route(police_job.vehicle, str(police_job.get("depot_instance_id", "")))
		if not normalized_police_return.is_empty():
			police_job.route = normalized_police_return
			police_job.route_index = 0
	construction_job = loaded_construction
	parallel_construction_jobs.clear()
	for raw_parallel: Variant in data.get("parallel_construction_jobs", []):
		if raw_parallel is Dictionary and float(raw_parallel.get("remaining", 0.0)) > 0.0 and str(raw_parallel.get("kind", "")) != "departing":
			parallel_construction_jobs.append(raw_parallel)
	quest_ready = {}
	var saved_ready: Dictionary = data.get("quest_ready", {})
	for ready_kind in saved_ready:
		quest_ready[str(ready_kind)] = int(saved_ready[ready_kind])
	decode_achievements(data.get("achievements", {}))
	crystals = int(data.get("crystals", 0))
	quest_serial = int(data.get("quest_serial", 0))
	boosts.clear()
	crystal_art_unlocks.clear()
	crystal_art_active.clear()
	var raw_art_active: Variant = data.get("crystal_art_active", {})
	if raw_art_active is Dictionary:
		for art_kind in raw_art_active:
			if str(art_kind) in CRYSTAL_ART_IDS and bool(raw_art_active[art_kind]):
				crystal_art_active[str(art_kind)] = true
	var raw_art_unlocks: Variant = data.get("crystal_art_unlocks", {})
	if raw_art_unlocks is Dictionary:
		for art_key in raw_art_unlocks:
			if str(art_key) in CRYSTAL_ART_IDS and bool(raw_art_unlocks[art_key]):
				crystal_art_unlocks[str(art_key)] = true
	var raw_boosts: Variant = data.get("boosts", {})
	if raw_boosts is Dictionary:
		for boost_key in raw_boosts:
			if str(boost_key) in BOOST_IDS:
				boosts[str(boost_key)] = int(raw_boosts[boost_key])
	incident_seed = int(data.get("incident_seed", 48291))
	incident_clock = maxf(0.0, float(data.get("incident_clock", 0.0)))
	last_incident_type = str(data.get("last_incident_type", ""))
	if last_incident_type not in PROBLEM_TYPES + ["fire"]:
		last_incident_type = ""
	incident_type_cooldowns = {}
	var raw_cooldowns: Variant = data.get("incident_type_cooldowns", {})
	if raw_cooldowns is Dictionary:
		for cooldown_type in raw_cooldowns:
			if str(cooldown_type) in PROBLEM_TYPES and (raw_cooldowns[cooldown_type] is int or raw_cooldowns[cooldown_type] is float) and is_finite(float(raw_cooldowns[cooldown_type])):
				incident_type_cooldowns[str(cooldown_type)] = clampf(float(raw_cooldowns[cooldown_type]), 0.0, 3600.0)
	fire_cooldown_left = clampf(float(data.get("fire_cooldown_left", 0.0)), 0.0, 3600.0)
	farm_stock = clampf(float(data.get("farm_stock", 0.0)), 0.0, 100000.0) if (data.get("farm_stock", 0.0) is int or data.get("farm_stock", 0.0) is float) and is_finite(float(data.get("farm_stock", 0.0))) else 0.0
	farm_grain = clampf(float(data.get("farm_grain", 0.0)), 0.0, 100000.0) if (data.get("farm_grain", 0.0) is int or data.get("farm_grain", 0.0) is float) and is_finite(float(data.get("farm_grain", 0.0))) else 0.0
	farm_flour = clampf(float(data.get("farm_flour", 0.0)), 0.0, 100000.0) if (data.get("farm_flour", 0.0) is int or data.get("farm_flour", 0.0) is float) and is_finite(float(data.get("farm_flour", 0.0))) else 0.0
	season_days = clampi(int(data.get("season_days", 0)), 0, 1000000)
	market_order_amount = clampi(int(data.get("market_order_amount", 0)), 0, 100000)
	market_order_reward = clampi(int(data.get("market_order_reward", 0)), 0, 1000000)
	market_order_days_left = clampi(int(data.get("market_order_days_left", 0)), 0, 10)
	market_order_fresh = bool(data.get("market_order_fresh", false))
	market_order_id = str(data.get("market_order_id", ""))
	market_order_serial = maxi(0, int(data.get("market_order_serial", 0)))
	market_order_history.clear()
	var raw_order_history: Variant = data.get("market_order_history", [])
	if raw_order_history is Array:
		for item in raw_order_history:
			if item is Dictionary and str(item.get("id", "")) != "":
				market_order_history.append(item.duplicate(true))
	_trim_history(market_order_history)
	notification_history.clear()
	var raw_notification_history: Variant = data.get("notification_history", [])
	if raw_notification_history is Array:
		for item in raw_notification_history:
			if item is Dictionary and str(item.get("id", "")) != "":
				notification_history.append(item.duplicate(true))
	_trim_history(notification_history)
	external_locations.load_data(data.get("external_locations", {}))
	if market_order_amount == 0:
		market_order_reward = 0
		market_order_days_left = 0
	day_time = fposmod(float(data.get("day_time", 0.35)), 1.0) if (data.get("day_time", 0.35) is int or data.get("day_time", 0.35) is float) and is_finite(float(data.get("day_time", 0.35))) else 0.35
	battery_charge = clampf(float(data.get("battery_charge", 0.0)), 0.0, 100000.0) if (data.get("battery_charge", 0.0) is int or data.get("battery_charge", 0.0) is float) and is_finite(float(data.get("battery_charge", 0.0))) else 0.0
	power_ratio = 1.0
	farm_blueprint = []
	if data.get("farm_blueprint", []) is Array:
		for item in data.get("farm_blueprint", []):
			if item is Dictionary and Catalog.is_farm(str(item.get("type_id", ""))) and (item.get("col", null) is int or item.get("col", null) is float) and (item.get("row", null) is int or item.get("row", null) is float) and farm_blueprint.size() < 40:
				farm_blueprint.append({"type_id": str(item.type_id), "col": int(item.col), "row": int(item.row)})
	incidents = {}
	var raw_incidents: Variant = data.get("incidents", {})
	if raw_incidents is Dictionary:
		for incident_id in raw_incidents:
			var candidate: Variant = raw_incidents[incident_id]
			if candidate is Dictionary and str(candidate.get("id", "")) == str(incident_id) and incident_is_valid(candidate):
				incidents[str(incident_id)] = candidate.duplicate(true)
	incident_rng.seed = incident_seed
	var stored_rng_state: Variant = data.get("incident_rng_state", "")
	if stored_rng_state is String and stored_rng_state.is_valid_int() and int(stored_rng_state) > 0:
		incident_rng.state = int(stored_rng_state)
	elif (stored_rng_state is int or stored_rng_state is float) and is_finite(float(stored_rng_state)) and int(stored_rng_state) > 0:
		# Accept v9 debug saves; new saves encode this 64-bit value as text to avoid JSON float rounding.
		incident_rng.state = int(stored_rng_state)
	initialize_food_stocks()
	job_problem_id = str(data.get("job_problem_id", ""))
	if job_problem_id != "" and (not incidents.has(job_problem_id) or str(incidents[job_problem_id].get("target_id", "")) != stored_target):
		return false
	district_house_limit = clampi(int(data.get("district_house_limit", 8)), 1, 100)
	if data.get("district_tasks", []) is Array and not data.get("district_tasks", []).is_empty():
		district_tasks = data.get("district_tasks")
	route = loaded_route
	route_index = clampi(int(data.route_index), 0, route.size())
	vehicle = Vector3(stored_vehicle[0], stored_vehicle[1], stored_vehicle[2])
	repair_left = clampf(float(data.repair_left), 0.0, 12.0)
	income_clock = clampf(float(data.income_clock), 0.0, 12.0)
	service_neglect_clock = clampf(float(data.get("service_neglect_clock", 0.0)), 0.0, 60.0)
	var foundation_migrated: bool = empty_city_mode and city_layout_version < 4
	if foundation_migrated:
		if not has_city_hall() and territory.buildings.is_empty():
			territory.install_starting_city_hall()
		territory.strict_building_frontier = true
		city_layout_version = 4
		district_tasks = [
			{"id": "first_home", "title": "Построить первый дом", "done": false},
			{"id": "first_service", "title": "Построить первую службу", "done": false}
		]
	territory.set_expansion_level(campaign_stage)
	check_complete()
	if campaign_complete_pending and grant_campaign_stage_reward(campaign_completed_stage) > 0:
		save_game()
	if foundation_migrated:
		save_game()
	return true

func valid_point(point: Variant) -> bool:
	if not point is Array or point.size() != 3:
		return false
	for component in point:
		if not (component is float or component is int) or not is_finite(float(component)) or absf(float(component)) > 100:
			return false
	return true

func is_house_id_in(identifier: String, legacy: Array, grid: RefCounted) -> bool:
	if identifier.begins_with("pine_district_legacy_"):
		var index_text := identifier.trim_prefix("pine_district_legacy_")
		if not index_text.is_valid_int():
			return false
		var index := int(index_text)
		return index >= 0 and index < legacy.size() and legacy[index] == "house"
	var entry: Dictionary = grid.building_by_id(identifier)
	return not entry.is_empty() and is_residential_type(str(entry.type_id))


func target_type_id() -> String:
	return "traffic_signal" if job == "signal" else ("water_leak" if job == "leak" else ("house" if job in ["inspection", "fire"] else ""))

func building_level(index: int) -> int:
	return int(levels[index])

func building_income(index: int) -> int:
	return record_income(legacy_record(index))

func upgrade_cost(index: int) -> int:
	if index < 0 or index >= 24 or not Catalog.LEVELS.has(buildings[index]) or building_level(index) >= 3:
		return 0
	return Catalog.level_data(buildings[index], building_level(index)).upgrade_cost

func upgrade(index: int, reserved: bool = false) -> bool:
	var price := upgrade_cost(index)
	if price <= 0 or (not reserved and budget < price):
		return false
	if not reserved:
		budget -= price
	levels[index] += 1
	save_game()
	return true

func demolition_refund(index: int) -> int:
	if index < 0 or index >= 24 or not Catalog.LEVELS.has(buildings[index]):
		return 0
	var value := Catalog.cost(buildings[index])
	for previous in range(1, building_level(index)):
		value += Catalog.level_data(buildings[index], previous).upgrade_cost
	return value / 4

func demolish(index: int) -> bool:
	if index < 0 or index >= 24 or not Catalog.LEVELS.has(buildings[index]):
		return false
	budget += demolition_refund(index)
	buildings[index] = "empty"
	levels[index] = 1
	save_game()
	return true

func metrics() -> Dictionary:
	var transport := transit_metrics()
	return {"population": population(), "income": income(), "rating": happiness(), "quality": district_quality(), "covered": transport.covered, "served": transport.served, "demand": transport.demand}

func project_change(index: int, demolition: bool = false) -> Dictionary:
	# Только расчёт: ни записи файла, ни расходования средств.
	var projected = get_script().new()
	projected.buildings = buildings.duplicate()
	projected.levels = levels.duplicate()
	projected.territory.restore(territory.data())
	projected.leak_fixed = leak_fixed
	projected.signal_fixed = signal_fixed
	projected.transit.restore(transit.data())
	if demolition:
		projected.buildings[index] = "empty"
		projected.levels[index] = 1
	else:
		projected.levels[index] = mini(3, building_level(index) + 1)
	return projected.metrics()

func proposed_vehicle(delta: float) -> Vector3:
	if job == "" or route_index >= route.size():
		return vehicle
	var speed := 0.55 if not signal_fixed and absf(vehicle.z) < 1.8 else 2.6
	return vehicle.move_toward(route[route_index], delta * speed)
