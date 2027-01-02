extends Node3D

const GameObjectScene = preload("res://scenes/objects/game_object.tscn")
const Art = preload("res://scripts/art.gd")
const Achievements = preload("res://scripts/achievements.gd")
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
var tip_cooldown := 8.0
var regional_campuses: Dictionary = {}
var external_location_elapsed: float = 0.0
var clean_start_visual: bool = false
var fog_visuals: ColorRect
var car: Node3D
var fire_car: Node3D
var fire_engine_nodes: Dictionary = {}
var selected_fire_id: String = ""
var fire_markers: Dictionary = {}
var problem_markers: Dictionary = {}
var notified_problem_ids: Dictionary = {}
var traffic_problem_absent_since: Dictionary = {}
var selected_problem_id: String = ""
var city_problem_timer_label: Label
var notified_fire_ids: Dictionary = {}
var fire_notice: PanelContainer
var notice_portrait: TextureRect
var fire_notice_label: Label
var fire_notice_left: float = 0.0
var harvest_all_button: Button
var harvest_ready_count: int = 0
var world_environment: WorldEnvironment
var day_clock_label: Label
var day_panel: HBoxContainer
var energy_panel: PanelContainer
var budget_card: PanelContainer
var rating_card: PanelContainer
var top_status_embedded: bool = false
var energy_icon: TextureRect
var energy_label: Label
var day_visual_clock: float = 0.0
var harvest_check_clock: float = 0.0
var subsidy_dialog: Control
var rewarded_dialog: Control
var campaign_dialog: Control
var campaign_intro_dialog: Control
var jam_notice_cooldown: float = 0.0
var logistics_jam_reported: Dictionary = {}
var signal_object: Node3D
var leak_effect: Node3D
var sunlight: DirectionalLight3D
var viewport_container: SubViewportContainer
var screen: Control
var hud: PanelContainer
var hud_toggle_button: Button
var hud_collapsed: bool = false
var region_overview_button: Button
var region_overview_active: bool = false
var region_selected_id: String = ""
var region_banner: PanelContainer
var region_banner_title: Label
var region_banner_detail: Label
var region_banner_tween: Tween
var region_goal_label: Button
var regional_forest: Node3D
var region_chip_row: GridContainer
var region_overview_previous_size: float = 76.0
var region_overview_previous_focus := Vector3.ZERO
var navbar: PanelContainer
var sheet: PanelContainer
var sheet_scroll: ScrollContainer
var sheet_column: VBoxContainer
var mission: PanelContainer
var completion_left: float = 0
var completion_observed: bool = false
var mission_icon: TextureRect
var objective: Label
var stats: Label
var details: Label
var status: Label
var action_box: VBoxContainer
var budget_label: Label
var rating_label: Label
var district_label: Label
var language_button: Button
var audio_button: Button
var orders_button: Button
var boosts_button: Button
var heli_button: Button
var hall_coin_marker: Label3D
var power_fault_fx: Dictionary = {}
var power_fault_known: Dictionary = {}
var fog_texture: GradientTexture2D
var quest_button: Button
var mission_handle: Button
var event_handle: Button
var goal_handle: Button
const HUD_HANDLE_W := 40.0
const HUD_HANDLE_GAP := 8.0
const SIDE_NOTICE_H := 64.0
# Collapsible side notices: id -> {open, slide, key, unread}
var side_state := {"event": {"open": false, "slide": 1.0, "key": "", "unread": false}, "goal": {"open": false, "slide": 1.0, "key": "", "unread": false}}
var mission_open := true
var mission_slide := 0.0
var mission_tween: Tween
var event_notice: Button
var quest_game: Control
var quest_check_clock := 0.0
var reset_button: Button
var signal_button: Button
var leak_button: Button
var progress_bar: ProgressBar
var ui_theme: Theme
var nav_buttons: Dictionary = {}
var selected: int = -1
var selection_kind: String = ""
var preview_kind: String = "cafe"
var active_tab: String = "district"
var preview: Node3D
var highlights: Node3D
var quality: String = "high"
var settings_path: String = SETTINGS_PATH
var focus_point := Vector3(-15, 0, 27)
var save_clock: float = 0
var elapsed: float = 0
var last_repair_phase: String = ""
var drag_start := Vector2.ZERO
var drag_previous := Vector2.ZERO
var dragging: bool = false
var drag_moved: bool = false
var touch_points: Dictionary = {}
var pinch_distance: float = 0.0
var pinching: bool = false
var safe_override := Vector4.ZERO
var safe_top: float = 16
var safe_bottom: float = 12
var action_height: float = 390
var updating_layout: bool = false
var mode_switcher: HBoxContainer
var render_scale: float = 1.0
var diagnostic_clock: float = 0.0
var quality_mode: bool = false
var quality_legend: PanelContainer
var state_button: Button
var transit_visuals: Node3D
var logistics_visuals: Node3D
var logistics_vehicles: Array[Dictionary] = []
var backoff_sheet_state := "?"
# Every police station keeps one patrol. `road_police` is the unit being processed
# right now (a scratch alias of one entry of road_police_units).
var road_police: Dictionary = {}
var road_police_units: Array = []
var current_police_id: String = ""
var ambulance_jobs: Array = []
var road_police_queue: Array = []
var road_police_vanished: Array = []
var backoff_refresh_timer := 0.0
var logistics_visual_signature: String = ""
var stop_candidate_visuals: Node3D
var transit_signature: String = ""
var transit_stats: Label
var citizen_pool: Node3D
var stop_preview_cell := Vector2i(-1, -1)
var stop_marker_cells: Array[Vector2i] = []
var transit_stats_clock: float = 0.0
var placing_stop: bool = false
var transit_line: int = 0
var extra_bus_root: Node3D
var extra_bus_nodes: Dictionary = {}
var moving_stop_index: int = -1
var selected_stop_index: int = -1
var safe_left: float = 16.0
var safe_right: float = 16.0
var territory_tool: String = "clear"
var service_type: String = "fire_station"
var catalog_category: String = "residential"
var catalog_screen_mode: String = "categories"
var selected_catalog_type: String = ""
var catalog_target_plot: int = -1
var catalog_grid_target := Vector2i(-1, -1)
var road_selected_cell := Vector2i(-1, -1)
var road_piece_type := "auto"
var construction_root: Node3D
var parallel_root: Node3D
var parallel_signature := ""
var world_status_indicators: Node3D
var construction_objects: Dictionary = {}
var construction_bar_fill: MeshInstance3D
var catalog_target_road := Vector2i(-1, -1)
var catalog_scroll: ScrollContainer
var catalog_service_preview_cache: Dictionary = {}
var catalog_service_preview_queue: Array[Dictionary] = []
var catalog_service_preview_worker_running: bool = false
var service_catalog_refresh_pending: bool = false
var service_catalog_baseline_profile_pending: bool = true
var service_refresh_profile_active: bool = false
var service_refresh_profile: Dictionary = {}
var service_refresh_profile_start_usec: int = 0
var catalog_scroll_dragging: bool = false
var catalog_drag_start := Vector2.ZERO
var catalog_drag_last := Vector2.ZERO
var catalog_drag_moved: bool = false
var selected_vehicle_type: String = ""
var selected_vehicle_id: String = ""
var selected_citizen: int = -1
var territory_cell := Vector2i(-1, -1)
var territory_signature: String = ""
var territory_building_state_signature: String = ""
var territory_full_redraw_count: int = 0
var territory_state_update_count: int = 0
var grid_selected_id: String = ""
var last_quality: float = -1
var quality_trend: String = "→"
const QUALITY_COLORS = [Color("df6356"), Color("e9994f"), Color("d8bd57"), Color("9fc76e"), Color("59a675")]
const QUALITY_NAMES = [["Критическое", "Неблагополучное", "Удовлетворительное", "Благополучное", "Отличное"], ["Critical", "Struggling", "Satisfactory", "Good", "Excellent"]]
const CATALOG_CATEGORIES := ["crystal_shop", "residential", "commercial", "infrastructure", "services", "leisure", "energy", "landscaping"]
const STAGE_ACHIEVEMENTS := [
	{"id": "stage_1_foundation", "stage": 1, "ru": "Первый фундамент", "en": "First foundation", "ru_d": "Начните развитие города с мэрии и первого жилого дома.", "en_d": "Begin the city with City Hall and the first home.", "tier": "Bronze"},
	{"id": "stage_3_services", "stage": 3, "ru": "Город под защитой", "en": "City under protection", "ru_d": "Откройте первые городские службы и третий этап.", "en_d": "Unlock the first city services and stage three.", "tier": "Silver"},
	{"id": "stage_5_horizon", "stage": 5, "ru": "Новый горизонт", "en": "New horizon", "ru_d": "Постройте первую деловую башню.", "en_d": "Build the first business tower.", "tier": "Gold"},
	{"id": "stage_11_bridge", "stage": 11, "ru": "За рекой", "en": "Across the river", "ru_d": "Откройте реку и соедините берега мостом.", "en_d": "Open the river and connect both banks with a bridge.", "tier": "Epic"},
	{"id": "stage_15_farm", "stage": 15, "ru": "Фермерская логистика", "en": "Farm logistics", "ru_d": "Разверните фермерскую цепочку и склад.", "en_d": "Build the farm chain and logistics warehouse.", "tier": "Epic"},
	{"id": "stage_20_future", "stage": 20, "ru": "Город будущего", "en": "City of the future", "ru_d": "Завершите основную кампанию и откройте режим развития.", "en_d": "Complete the main campaign and unlock development mode.", "tier": "Legendary"},
]

const CATALOG_ITEMS := {
	"residential": ["house", "elite_residence"],
	"commercial": ["cafe", "supermarket", "park", "business_tower", "hotel"],
	"crystal_shop": [],
	"infrastructure": ["clear", "bridge", "logistics_center", "warehouse"],
	"services": ["fire_station", "police_station", "hospital", "depot", "bus_depot"],
	"agriculture": ["field", "barn", "mill", "bakery", "pasture", "livestock_yard", "farm_warehouse"],
	"leisure": ["fitness_club", "pizzeria", "theatre", "aquapark", "amusement_park"],
	"energy": ["street_lamp", "wind_turbine", "solar_panel", "power_plant", "battery", "heat_plant"],
	"landscaping": ["lawn", "flower_bed", "street_tree", "bush"]
}
const TEXT = {
	"title": ["FIX MY TOWN · Мэрия", "FIX MY TOWN · City Hall"],
	"goal": ["1. Почините светофор и протечку\n2. Постройте кафе или парк", "1. Repair the signal and water leak\n2. Build a café or park"],
	"done": ["Квартал ожил! Сценарий завершён.\nПродолжайте обустраивать район.", "The neighborhood is thriving! Scenario complete.\nKeep improving your district."],
	"stats": ["Бюджет  %s   •   Жители  %d\nНастроение  %d%%   •   Доход  +%s / 12 сек.", "Budget  %s   •   Residents  %d\nHappiness  %d%%   •   Income  +%s / 12 sec"],
	"signal": ["Светофор", "Traffic signal"], "leak": ["Протечка", "Water leak"],
	"inspection": ["Проверка обслуживания", "Service inspection"],
	"fire": ["Пожар", "Fire"],
	"signal_info": ["Сломанный перекрёсток\nЗадерживает машину. Ремонт: %d монет.", "Broken intersection\nSlows the service van. Repair: %d coins."],
	"leak_info": ["Протечка у жилого дома\nСнижает заселение и доход. Ремонт: %d монет.", "Leak near a residential building\nReduces occupancy and income. Repair: %d coins."],
	"repair": ["Отправить бригаду", "Dispatch crew"], "fixed": ["Обслуживание восстановлено", "Service restored"],
	"busy": ["Бригада: %s • %s", "Crew: %s • %s"], "travel": ["в пути", "on the way"], "repairing": ["ремонт %d сек.", "repair %d sec"], "return": ["возвращается", "returning"], "idle": ["Бригада свободна • выбор участка на карте", "Crew ready • select a plot on the map"],
	"empty": ["Участок %d • доступ к дороге\nБонус зависит от соседних домов и объектов.", "Plot %d • road access\nBonus depends on nearby homes and amenities."],
	"cafe": ["Кафе", "Café"], "supermarket": ["Магазин", "Grocery store"], "park": ["Парк", "Park"], "house": ["Жилой дом", "Residential home"], "depot": ["Дом рабочих", "Workers depot"], "bus_depot": ["Автобусное депо", "Bus depot"],
	"city_hall": ["Городской центр", "City Hall"],
	"logistics_center": ["Логистический центр", "Logistics center"],
	"warehouse": ["Склад", "Warehouse"],
	"bridge": ["Городской мост", "City bridge"],
	"field": ["Поле", "Field"], "barn": ["Амбар", "Barn"], "mill": ["Мельница", "Mill"], "bakery": ["Пекарня", "Bakery"],
	"pasture": ["Пастбище", "Pasture"], "livestock_yard": ["Животноводческий двор", "Livestock yard"],
	"farm_warehouse": ["Фермерский склад", "Farm warehouse"],
	"street_lamp": ["Фонарь", "Street lamp"], "wind_turbine": ["Ветряк", "Wind turbine"], "solar_panel": ["Солнечные панели", "Solar panels"], "power_plant": ["Электростанция", "Power plant"], "battery": ["Накопитель энергии", "Battery storage"], "heat_plant": ["Теплостанция", "Heat plant"],
	"fitness_club": ["Фитнес-клуб", "Fitness club"], "pizzeria": ["Пиццерия", "Pizzeria"], "theatre": ["Театр", "Theatre"], "aquapark": ["Аквапарк", "Water park"], "amusement_park": ["Парк развлечений", "Amusement park"],
	"elite_residence": ["Элитная резиденция", "Elite residence"], "business_tower": ["Деловая башня", "Business tower"], "hotel": ["Гостиница", "Hotel"],
	"repair_van": ["Ремонтная машина", "Repair van"], "fire_engine": ["Пожарная машина", "Fire engine"],
	"build": ["%s · %d\nНастроение +%d", "%s · %d\nHappiness +%d"],
	"occupied": ["%s • участок %d", "%s • plot %d"],
	"reset": ["Новый город", "New city"], "confirm": ["Начать новый город?", "Start a new city?"],
	"reset_info": ["Текущий прогресс будет удалён. Вы начнёте с начального проблемного квартала.", "Current progress will be deleted. You will start with the initial problem district."],
	"ok": ["Начать", "Start"], "cancel": ["Отмена", "Cancel"],
	"zoom": ["Масштаб", "Zoom"], "saving": ["Автосохранение", "Autosave"],
	"audio_done": ["Готово", "Done"], "audio": ["Звук", "Sound"], "Ambience": ["Окружение", "Ambience"],
	"Effects": ["Эффекты", "Effects"], "Interface": ["Интерфейс", "Interface"], "Music": ["Музыка", "Music"],
	"music_note": ["Музыка пока не добавлена. Можно играть без звука.", "Music is not added yet. All cues are also visual."]
,
 "district": ["Район", "District"], "district_name": ["Сосновый район", "Pine District"],
 "build_tab": ["Строить", "Build"], "services": ["Службы", "Services"], "rating": ["Рейтинг %d", "Rating %d"],
 "leak_title": ["Прорыв трубы", "Burst water pipe"], "signal_title": ["Сломан светофор", "Broken traffic signal"],
 "leak_subtitle": ["Без воды: 3 дома", "3 homes without water"], "signal_subtitle": ["Перекрёсток задерживает службы", "Intersection delays service vehicles"],
 "permanent_repair": ["Восстановить обслуживание", "Restore the service"], "cost": ["Стоимость", "Cost"],
 "comfort": ["Комфорт", "Comfort"], "preview_title": ["Построить %s", "Build a %s"],
 "dispatch": ["Отправить бригаду", "Dispatch crew"], "crew_available": ["Свободно бригад: 1", "Crews available: 1"],
 "crew_unavailable": ["Бригада выполняет поручение", "Crew is on an assignment"],
 "mission_water": ["Верните воду в 3 дома", "Restore water to 3 homes"],
 "mission_signal": ["Восстановите перекрёсток", "Restore the intersection"],
 "mission_build": ["Постройте кафе или парк", "Build a café or a park"],
 "mission_done": ["Квартал снова живёт!", "The district is thriving!"],
 "next_goal_clear": ["Следующая цель: расчистить лес и подготовить место для новой дороги.", "Next goal: clear the forest and prepare a place for a new road."],
 "next_goal_road": ["Следующая цель: проложить соединённую дорогу с поворотом.", "Next goal: build a connected road with a turn."],
 "next_goal_house": ["Следующая цель: построить дом у новой дороги.", "Next goal: build a home beside the new road."],
 "next_goal_expand": ["Следующая цель: развивайте город и выбирайте следующий участок.", "Next goal: keep expanding the city and choose the next plot."],
 "build_confirm": ["Построить", "Build"], "nearby_bonus": ["Влияние на соседние дома", "Nearby homes benefit"],
 "residents": ["Жители: %d   •   Доход: +%d", "Residents: %d   •   Income: +%d"],
 "construction_mode": ["Строительство", "Construction"],
 "route_title": ["Маршрут службы", "Service route"],
 "route_delayed": ["Сломанный светофор задерживает машину", "The broken signal delays the vehicle"],
 "route_clear": ["Перекрёсток исправен: путь свободен", "Signal repaired: the route is clear"],
	 "repair_duration": ["Работы на месте: 4 сек.", "On-site work: 4 sec"],
		"fire_title": ["Пожар в здании", "Building fire"],
	 "fire_call": ["Вызвать пожарных", "Call firefighters"],
	 "fire_engine_available": ["Пожарная машина доступна", "Fire engine available"],
	 "fire_engine_unavailable": ["Нет свободной машины или дорожного пути", "No available engine or connected road route"],
	 "fire_warning": ["Предупреждение · возгорание через %d сек.", "Warning · fire starts in %d sec"],
	 "fire_burning": ["Опасность %d/3 · огонь повреждает дом", "Danger %d/3 · fire is damaging the home"],
	 "fire_neighbor": ["Соседний дом под угрозой · %d сек.", "Nearby home at risk · %d sec"],
	 "fire_spread": ["Огонь перекинулся на соседний дом", "The fire has spread to the neighboring home"],
	 "fire_damaged": ["Повреждения здания: %d%%", "Building damage: %d%%"],
	 "fire_extinguished": ["Пожар потушен · восстановить дом за %d", "Fire extinguished · restore home for %d"],
	 "fire_station": ["Пожарная часть", "Fire station"],
	 "police_station": ["Полицейский участок", "Police station"],
	 "hospital": ["Больница", "Hospital"],
	"service_depot": ["Дом рабочих", "Workers depot"],
	"clear": ["Расчистка леса", "Clear forest"],
	"road": ["Дорога", "Road"],
	"lawn": ["Газон", "Lawn"],
	"flower_bed": ["Клумба", "Flower bed"],
	"street_tree": ["Дерево", "Tree"],
	"bush": ["Кустарники", "Bushes"],
	"catalog_title": ["Строительство", "Construction catalog"],
	"close": ["Скрыть", "Hide"],
	"construction_build": ["Идут строительные работы", "Construction in progress"],
	"construction_demolish": ["Идёт снос", "Demolition in progress"],
	"construction_upgrade": ["Идёт модернизация здания", "Building upgrade in progress"],
	"construction_duration": ["Рабочая техника выполняет короткую задачу. Прогресс сохраняется; вне игры время остановлено.", "The work crew completes a short task. Progress is saved and pauses while the game is closed."],
	"construction_status": ["Идут работы", "Work in progress"],
	"service": ["Службы", "Services"],
	"forest": ["Лес", "Forest"],
	"free": ["Свободно", "Free"],
	"road_state": ["Дорога", "Road"],
	"occupied_state": ["Занято", "Occupied"],
	"work_signs": ["Дорожные работы", "Road works"],
	"catalog_level": ["Уровень города: %d", "City level: %d"],
	"catalog_locked": ["Откроется на уровне %d", "Unlocks at level %d"],
	"catalog_size": ["Участок: %s", "Lot: %s"],
	"catalog_requires": ["Требования: %s", "Requirements: %s"],
	"catalog_price": ["Цена: %d", "Cost: %d"],
	"catalog_requirement_house": ["Расчищенные клетки 2×2 и связь с дорогой города", "Cleared 2×2 cells connected to a city road"],
	"catalog_requirement_logistics_center": ["Участок 2×2 у соединённой дороги · один центр на город; к нему подключаются склады", "2×2 lot beside a connected road · one center per city; warehouses connect to it"],
	"catalog_requirement_warehouse": ["Сначала постройте логистический центр; число и уровень складов зависят от его уровня", "Build a logistics center first; warehouse count and level depend on its level"],
	"catalog_requirement_city_hall": ["Отмеченный центральный участок 2×2; сначала расчистите его", "Highlighted central 2×2 site; clear it first"],
	"catalog_requirement_landscape": ["Одна свободная расчищенная клетка", "One cleared free cell"],
	"catalog_requirement_clear": ["Выберите лесную клетку", "Select a forest cell"],
	"catalog_requirement_road": ["Свободная клетка рядом с соединённой дорогой", "Free cell beside a connected road"],
	"catalog_requirement_legacy": ["Свободный участок старого квартала", "A vacant lot in the existing district"],
	"catalog_footprint_small": ["1 клетка", "1 cell"],
	"catalog_footprint_large": ["2×2 клетки", "2×2 cells"],
	"catalog_footprint_legacy": ["1 участок · 9×9 м", "1 lot · 9×9 m"],
	"category_residential": ["Жилые", "Residential"],
	"category_commercial": ["Коммерция", "Commercial"],
	"category_infrastructure": ["Инфраструктура", "Infrastructure"],
	"category_services": ["Службы", "Services"],
	"category_agriculture": ["Фермерство", "Farming"],
	"category_landscaping": ["Благоустройство", "Landscaping"],
	"category_leisure": ["Досуг", "Leisure"],
	"category_energy": ["Энергия и свет", "Power and light"],
	"place_catalog_item": ["Разместить: %s", "Place: %s"],
	"selected_cell": ["Выбрана клетка: %s", "Selected cell: %s"],
	"cell_unselected": ["Нажмите на карту и выберите допустимое место", "Tap the map and choose a valid location"],
	"road_demolition_safe": ["После сноса все здания и остановки сохранят связь с городом.", "All buildings and stops remain connected after demolition."],
	"road_demolition_blocked": ["Снос отсоединит здания, остановку или активный маршрут.", "Demolition would disconnect buildings, a stop, or an active route."],
	"demolish_road": ["Снести дорогу", "Demolish road"],
	"demolish_building": ["Снести", "Demolish"],
	"demolish_confirm_title": ["Подтвердить снос", "Confirm demolition"],
	"demolish_confirm_body": ["Здание будет удалено, жители и доход пересчитаются. Освободившийся участок можно благоустроить.", "The building will be removed; population and income will update. You can landscape the free lot."],
	"road_confirm_body": ["Дорога будет удалена. Подключение города будет проверено ещё раз перед действием.", "The road will be removed. City connectivity is checked again before demolition."],
		"fire_dispatching": ["Пожарная машина выехала", "Fire engine dispatched"]
}

func t(key: String) -> String:
	if not TEXT.has(key):
		# Never show an internal identifier to the player.
		return key.replace("_", " ").capitalize()
	return TEXT[key][0 if game.language == "ru" else 1]

func flat_button(parent: Control, caption: String, action: Callable, prominent: bool = false) -> Button:
	var item := button(parent, caption, action, prominent)
	item.add_theme_stylebox_override("normal", style(Color("e8eee8") if not prominent else Color("3e8b70"), 5, Color("b8c5bb")))
	item.add_theme_stylebox_override("hover", style(Color("d9e7dd") if not prominent else Color("34785f"), 5, Color("8aa997")))
	item.add_theme_stylebox_override("pressed", style(Color("cbdccf") if not prominent else Color("28644f"), 5, Color("6b8c78")))
	return item

func _ready() -> void:
	# Read only the layout version before restoring. Previous showcase saves are
	# intentionally discarded at ordinary startup, so do not construct their
	# legacy road grid even transiently. load_game() still performs the explicit
	# legacy migration when a caller actually requests loading that save.
	var restored := false
	game.defer_saves = DisplayServer.get_name() != "headless"
	if FileAccess.file_exists(game.save_path):
		var save_file := FileAccess.open(game.save_path, FileAccess.READ)
		if save_file != null:
			var save_header: Variant = JSON.parse_string(save_file.get_as_text())
			if save_header is Dictionary and int(save_header.get("city_layout_version", 0)) >= 3:
				restored = game.load_game()
	# Version 3 removes both the former showcase layout and the tiled plot-like
	# terrain presentation. It is a one-time migration; later launches preserve
	# the player's new city.
	var clean_start_required: bool = not restored or game.city_layout_version < 3
	if clean_start_required:
		game.start_empty_city()
		game.save_game()
	elif game.empty_city_mode and game.all_buildings().is_empty() and (game.leak_fixed or game.signal_fixed):
		# Normalize early test builds that marked nonexistent legacy services as repaired.
		game.leak_fixed = false
		game.signal_fixed = false
		game.save_game()
	if game.empty_city_mode:
		var starting_hall: Dictionary = game.territory.building_by_id("pine_district_city_hall_12_19")
		if not starting_hall.is_empty():
			focus_point = game.territory.building_center(starting_hall)
	for identifier in game.fires:
		notified_fire_ids[str(identifier)] = true
	if OS.is_debug_build() and OS.has_feature("android"):
		print("FMT_RESTORE ", JSON.stringify({"budget": game.budget, "job": game.job, "phase": game.job_phase, "target": game.target_instance_id, "vehicle": str(game.vehicle), "route_index": game.route_index, "expansion": game.territory.buildings.filter(func(entry): return not entry.has("legacy_plot"))}))
	completion_observed = game.completed
	load_graphics()
	build_ui()
	build_world()
	audio = AudioManager.new()
	add_child(audio)
	audio.setup(world)
	apply_quality()
	refresh()
	get_tree().auto_accept_quit = false

func style(color: Color, radius: int = 14, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var value := StyleBoxFlat.new()
	value.bg_color = color
	value.set_corner_radius_all(radius)
	value.set_border_width_all(1 if border.a > 0 else 0)
	value.border_color = border
	value.content_margin_left = 16
	value.content_margin_right = 16
	value.content_margin_top = 12
	value.content_margin_bottom = 12
	return value

func label(size_value: int, parent: Node, text_value: String = "", bold: bool = false) -> Label:
	var item := Label.new()
	if parent == sheet_column and sheet_column != null:
		item.size.x = maxf(100, screen.size.x - safe_left - safe_right - 64)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.text = text_value
	item.add_theme_font_size_override("font_size", size_value)
	item.add_theme_color_override("font_color", INK)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.5
		item.add_theme_font_override("font", font)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func relief(selected_state: bool) -> StyleBoxFlat:
	var skin := style(BLUE if selected_state else Color("f8fcff"), 18, Color("095faf") if selected_state else Color("9bc8e9"))
	skin.border_width_bottom = 4
	skin.shadow_color = Color(0.03, 0.18, 0.4, 0.14)
	skin.shadow_size = 3
	skin.shadow_offset = Vector2(0, 2)
	return skin

func button(parent: Node, text_value: String, callback: Callable, primary: bool = false) -> Button:
	var item := Button.new()
	item.text = text_value
	item.custom_minimum_size.y = 72
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.add_theme_font_size_override("font_size", 26)
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.35
	item.add_theme_font_override("font", font)
	item.add_theme_stylebox_override("normal", relief(primary))
	item.add_theme_stylebox_override("hover", style(Color("3c9cda") if primary else Color("e3eff7")))
	item.add_theme_stylebox_override("pressed", style(Color("187bb9") if primary else Color("d5e8f5")))
	item.add_theme_stylebox_override("disabled", style(Color("dbddd9")))
	for property_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(property_name, Color.WHITE if primary else INK)
	item.add_theme_color_override("font_disabled_color", Color("89949b"))
	item.pressed.connect(func():
		if audio != null:
			audio.play_ui())
	# Обновление панели удаляет нажатую кнопку. Выполняем действие после
	# завершения GUI-dispatch, чтобы Godot не опрашивал уже снятый с дерева узел.
	item.pressed.connect(callback, CONNECT_DEFERRED)
	parent.add_child(item)
	return item

func icon(parent: Node, key: String, size_value: int = 32) -> TextureRect:
	var item := TextureRect.new()
	item.texture = TownArt.art(key)
	if item.texture == null:
		item.texture = load("res://assets/icons/ui_" + key + ".svg")

	item.custom_minimum_size = Vector2(size_value, size_value)
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item



func hbox(parent: Node, separation: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row

func card(parent: Node, color: Color = PAPER) -> PanelContainer:
	var item := PanelContainer.new()
	item.add_theme_stylebox_override("panel", style(color))
	parent.add_child(item)
	return item

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)
	ui_theme = Theme.new()
	ui_theme.default_font_size = 22
	for dialog_type in ["AcceptDialog", "ConfirmationDialog"]:
		ui_theme.set_constant("buttons_min_height", dialog_type, 72)
		ui_theme.set_constant("buttons_min_width", dialog_type, 140)
	ui_theme.set_color("font_color", "Label", INK)
	ui_theme.set_color("font_color", "Button", INK)
	ui_theme.set_stylebox("panel", "AcceptDialog", style(PAPER))
	ui_theme.set_stylebox("panel", "ConfirmationDialog", style(PAPER))
	screen.theme = ui_theme
	viewport_container = SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.position = Vector2.ZERO
	screen.add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(540, 1200)
	viewport.audio_listener_enable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	viewport_container.gui_input.connect(handle_map_gesture)
	mode_switcher = HBoxContainer.new()
	mode_switcher.add_theme_constant_override("separation", 8)
	screen.add_child(mode_switcher)
	hud = PanelContainer.new()
	hud.name = "CompactHud"
	hud.add_theme_stylebox_override("panel", style(Color(0.97, 0.96, 0.92, 0.92), 14, Color(0.82, 0.84, 0.82, 0.8)))
	screen.add_child(hud)
	var hud_column := VBoxContainer.new()
	hud_column.add_theme_constant_override("separation", 4)
	hud.add_child(hud_column)
	var top_row := hbox(hud_column, 4)
	top_row.custom_minimum_size.y = 62
	var name_card := card(top_row)
	name_card.visible = false
	name_card.custom_minimum_size.x = 0
	name_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_card.add_theme_stylebox_override("panel", style(PAPER, 12))
	district_label = label(20, name_card, "", true)
	district_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	district_label.clip_text = false
	district_label.visible = false
	budget_card = card(top_row)
	budget_card.name = "BudgetCard"
	budget_card.custom_minimum_size.x = 120
	budget_card.custom_minimum_size.y = 62
	budget_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	budget_card.add_theme_stylebox_override("panel", style(PAPER, 12))
	var budget_row := hbox(budget_card, 5)
	icon(budget_row, "coin", 25)
	budget_label = label(19, budget_row, "", true)
	budget_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	budget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	budget_label.clip_text = true
	budget_card.mouse_filter = Control.MOUSE_FILTER_STOP
	budget_card.gui_input.connect(_on_budget_card_input)
	rating_card = card(top_row)
	rating_card.name = "RatingCard"
	rating_card.custom_minimum_size.x = 132
	rating_card.custom_minimum_size.y = 62
	rating_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rating_card.add_theme_stylebox_override("panel", style(PAPER, 12))
	var rating_row := hbox(rating_card, 5)
	rating_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon(rating_row, "star", 26)
	rating_label = label(18, rating_row, "", true)
	rating_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rating_card.mouse_filter = Control.MOUSE_FILTER_STOP
	rating_card.gui_input.connect(_on_rating_card_input)
	var tools := VBoxContainer.new()
	tools.name = "MapTools"
	tools.add_theme_constant_override("separation", 4)
	screen.add_child(tools)
	var controls_row := HBoxContainer.new()
	controls_row.name = "MapControlsRow"
	controls_row.add_theme_constant_override("separation", 4)
	tools.add_child(controls_row)
	language_button = button(screen, "EN", switch_language)
	language_button.hide()
	audio_button = button(controls_row, "", open_settings)
	audio_button.icon = TownArt.art("settings")
	audio_button.expand_icon = true
	audio_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_button.add_theme_constant_override("icon_max_width", 40)
	state_button = button(controls_row, "", open_district_status)
	orders_button = button(controls_row, "", open_crystal_info)
	orders_button.name = "CrystalShopButton"
	orders_button.icon = TownArt.art("crystal")
	orders_button.expand_icon = true
	orders_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orders_button.add_theme_constant_override("icon_max_width", 40)
	orders_button.tooltip_text = tr_text("Кристаллы: баланс и назначение", "Crystals: balance and use")
	boosts_button = button(controls_row, "", open_boosts_sheet)
	boosts_button.icon = TownArt.art("crown")
	boosts_button.expand_icon = true
	boosts_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boosts_button.add_theme_constant_override("icon_max_width", 40)
	boosts_button.name = "BoostsButton"
	boosts_button.tooltip_text = tr_text("Бусты", "Boosts")
	state_button.add_theme_font_size_override("font_size", 18)
	mode_switcher.hide()
	quality_legend = card(screen)
	var legend_column := VBoxContainer.new()
	quality_legend.add_child(legend_column)
	for i in range(5):
		var item := label(18, legend_column)
		item.name = "Band%d" % i
		item.add_theme_color_override("font_color", QUALITY_COLORS[i])
	quality_legend.hide()
	button(tools, "+", change_zoom.bind(-7.0)).hide()
	button(tools, "−", change_zoom.bind(7.0)).hide()
	button(tools, "⌖", focus_problem).hide()
	for map_button in [audio_button, state_button, orders_button, boosts_button]:
		map_button.custom_minimum_size = Vector2(68, 62)
		map_button.add_theme_font_size_override("font_size", 17)
		for state_name in ["normal", "hover", "pressed", "focus"]:
			map_button.add_theme_stylebox_override(state_name, style(PAPER, 14, Color("d5dfe5")))
	state_button.add_theme_font_size_override("font_size", 15)
	mission = card(screen)
	var mission_row := hbox(mission, 14)
	var tile := card(mission_row, Color("dceefa"))
	mission_icon = icon(tile, "drop", 38)
	var mission_column := VBoxContainer.new()
	mission_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_row.add_child(mission_column)
	var goal_row := hbox(mission_column)
	objective = label(23, goal_row, "", true)
	objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var counter := label(21, goal_row, "", true)
	counter.name = "MissionCounter"
	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size.y = 12
	progress_bar.show_percentage = false
	progress_bar.max_value = 3
	progress_bar.add_theme_stylebox_override("background", style(Color("dbddd9"), 6))
	progress_bar.add_theme_stylebox_override("fill", style(Color("3c9ed8"), 6))
	mission_column.add_child(progress_bar)
	mission_handle = button(screen, "›", toggle_mission, true)
	mission_handle.name = "MissionHandle"
	mission_handle.add_theme_font_size_override("font_size", 22)
	mission_handle.custom_minimum_size = Vector2(HUD_HANDLE_W, 0)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var thin_mission: StyleBox = mission_handle.get_theme_stylebox(style_name).duplicate()
		thin_mission.content_margin_left = 0
		thin_mission.content_margin_right = 0
		mission_handle.add_theme_stylebox_override(style_name, thin_mission)
	event_notice = button(screen, "", open_event_notice, true)
	event_notice.name = "EventNotice"
	event_notice.add_theme_font_size_override("font_size", 19)
	event_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_notice.add_theme_stylebox_override("normal", style(Color("ffe9e4"), 18, Color("d9534f")))
	event_notice.add_theme_stylebox_override("hover", style(Color("ffddd5"), 18, Color("d9534f")))
	event_notice.add_theme_stylebox_override("pressed", style(Color("ffcfc5"), 18, Color("b83e3a")))
	event_notice.add_theme_color_override("font_color", Color("a1352c"))
	event_notice.visible = false
	event_notice.alignment = HORIZONTAL_ALIGNMENT_LEFT
	event_handle = thin_handle(screen, "‹", toggle_side_notice.bind("event"), HUD_HANDLE_W)
	event_handle.name = "EventHandle"
	fire_notice = card(screen, Color("fff5ec"))
	fire_notice.name = "FireDispatchNotice"
	fire_notice.add_theme_stylebox_override("panel", style(Color("fff5ec"), 14, Color("db7651")))
	var notice_row := hbox(fire_notice, 10)
	notice_portrait = TownArt.picture(notice_row, TownArt.art("fire"), 62)
	fire_notice_label = label(17, notice_row, "", true)
	fire_notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fire_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fire_notice.hide()
	harvest_all_button = button(screen, "", collect_all_farm, true)
	harvest_all_button.name = "HarvestAllButton"
	harvest_all_button.custom_minimum_size.y = 64
	harvest_all_button.add_theme_font_size_override("font_size", 22)
	harvest_all_button.hide()
	day_panel = HBoxContainer.new()
	day_panel.name = "DayPanel"
	day_panel.add_theme_constant_override("separation", 4)
	day_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	day_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(day_panel)
	var time_card := PanelContainer.new()
	time_card.name = "TimeCard"
	time_card.add_theme_stylebox_override("panel", style(PAPER, 12))
	time_card.custom_minimum_size = Vector2(205, 62)
	time_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	day_panel.add_child(time_card)
	var time_column := VBoxContainer.new()
	time_column.alignment = BoxContainer.ALIGNMENT_CENTER
	time_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_card.add_child(time_column)
	day_clock_label = label(18, time_column, "")
	day_clock_label.name = "DayClock"
	day_clock_label.add_theme_color_override("font_color", INK)
	day_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_clock_label.clip_text = true
	day_clock_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	day_clock_label.custom_minimum_size.x = 0
	energy_panel = PanelContainer.new()
	energy_panel.name = "EnergyCard"
	energy_panel.add_theme_stylebox_override("panel", style(PAPER, 12))
	energy_panel.custom_minimum_size = Vector2(244, 62)
	var energy_bottom_row := HBoxContainer.new()
	energy_bottom_row.add_theme_constant_override("separation", 4)
	hud_column.add_child(energy_bottom_row)
	energy_bottom_row.add_child(energy_panel)
	var energy_row := HBoxContainer.new()
	energy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	energy_row.add_theme_constant_override("separation", 6)
	energy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_panel.add_child(energy_row)
	energy_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	energy_panel.gui_input.connect(_on_energy_card_input)
	energy_icon = TextureRect.new()
	energy_icon.name = "EnergyIcon"
	energy_icon.texture = TownArt.art("energy")
	energy_icon.custom_minimum_size = Vector2(24, 24)
	energy_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	energy_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	energy_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_row.add_child(energy_icon)
	energy_label = label(16, energy_row, "")
	energy_label.name = "EnergyLabel"
	energy_label.custom_minimum_size.x = 0
	energy_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	energy_label.clip_text = true
	energy_label.add_theme_font_size_override("font_size", 18)
	energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status_column := VBoxContainer.new()
	status_column.name = "StatusColumn"
	status_column.add_theme_constant_override("separation", 4)
	status_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_row.add_child(status_column)
	day_panel.reparent(status_column)
	energy_bottom_row.reparent(status_column)
	top_row.move_child(status_column, 0)
	top_status_embedded = true
	# Final compact HUD grid: time, budget, rating, menu / energy, state,
	# orders. Keep the old containers hidden so their layout cannot add gaps.
	var hud_grid := GridContainer.new()
	hud_grid.name = "HudGrid"
	hud_grid.columns = 4
	hud_grid.add_theme_constant_override("h_separation", 4)
	hud_grid.add_theme_constant_override("v_separation", 4)
	# Both HUD rows use the same fixed cell height; otherwise the energy card
	# expands the second row and makes its buttons visibly different.
	for cell in [day_panel, budget_card, rating_card, audio_button, energy_panel, state_button, orders_button, boosts_button]:
		if cell != null:
			cell.custom_minimum_size.y = 62
			cell.size.y = 62
	hud_column.add_child(hud_grid)
	day_panel.reparent(hud_grid)
	budget_card.reparent(hud_grid)
	rating_card.reparent(hud_grid)
	audio_button.reparent(hud_grid)
	audio_button.custom_minimum_size = Vector2(68, 62)
	audio_button.size = Vector2(68, 62)
	energy_panel.reparent(hud_grid)
	state_button.reparent(hud_grid)
	orders_button.reparent(hud_grid)
	boosts_button.reparent(hud_grid)
	boosts_button.custom_minimum_size = Vector2(68, 62)
	boosts_button.size = Vector2(68, 62)
	boosts_button.add_theme_font_size_override("font_size", 28)
	top_row.hide()
	energy_bottom_row.hide()
	status_column.hide()
	controls_row.hide()
	top_status_embedded = true
	quest_button = button(screen, "", start_quest, true)
	quest_button.expand_icon = true
	quest_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_button.add_theme_constant_override("icon_max_width", 68)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var quest_skin := style(Color("f8fcff") if state != "pressed" else Color("ddeefe"), 20, Color("98bdd7"))
		quest_skin.set_content_margin_all(4)
		quest_button.add_theme_stylebox_override(state, quest_skin)
	quest_button.name = "QuestButton"
	quest_button.custom_minimum_size = Vector2(84, 84)
	quest_button.size = Vector2(84, 84)
	quest_button.add_theme_font_size_override("font_size", 40)
	quest_button.visible = false
	heli_button = button(screen, "", call_candidate_helicopter, true)
	heli_button.name = "HelicopterButton"
	heli_button.icon = TownArt.art("helicopter")
	heli_button.expand_icon = true
	heli_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heli_button.add_theme_constant_override("icon_max_width", 56)
	heli_button.custom_minimum_size = Vector2(84, 84)
	heli_button.size = Vector2(84, 84)
	heli_button.visible = false
	hud_toggle_button = button(screen, "›", toggle_hud, true)
	hud_toggle_button.name = "HudToggleButton"
	hud_toggle_button.custom_minimum_size = Vector2(HUD_HANDLE_W, 0)
	hud_toggle_button.add_theme_font_size_override("font_size", 22)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var thin: StyleBox = hud_toggle_button.get_theme_stylebox(style_name).duplicate()
		thin.content_margin_left = 0
		thin.content_margin_right = 0
		hud_toggle_button.add_theme_stylebox_override(style_name, thin)
	region_overview_button = button(screen, tr_text("Регион", "Map"), toggle_region_overview, true)
	region_overview_button.name = "RegionOverviewButton"
	region_overview_button.custom_minimum_size = Vector2(76, 62)
	region_overview_button.size = Vector2(76, 62)
	region_overview_button.add_theme_font_size_override("font_size", 15)
	region_overview_button.tooltip_text = tr_text("Показать город и внешние локации", "Show the city and regional landmarks")
	region_chip_row = GridContainer.new()
	region_chip_row.name = "RegionChips"
	region_chip_row.columns = 2
	region_chip_row.add_theme_constant_override("h_separation", 6)
	region_chip_row.add_theme_constant_override("v_separation", 6)
	region_chip_row.visible = false
	screen.add_child(region_chip_row)
	region_goal_label = button(screen, "", open_region_goal, true)
	region_goal_label.name = "RegionGoal"
	region_goal_label.visible = false
	region_goal_label.add_theme_font_size_override("font_size", 17)
	region_goal_label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	region_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_handle = thin_handle(screen, "‹", toggle_side_notice.bind("goal"), HUD_HANDLE_W)
	goal_handle.name = "GoalHandle"
	goal_handle.visible = false
	sheet = card(screen)
	sheet.resized.connect(func():
		if not updating_layout:
			call_deferred("update_layout"))
	sheet.minimum_size_changed.connect(func():
		if not updating_layout:
			call_deferred("update_layout"))
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.name = "BuildingCardScroll"
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sheet_scroll.scroll_deadzone = 10
	sheet_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_column = VBoxContainer.new()
	sheet_column.add_theme_constant_override("separation", 10)
	sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_child(sheet_column)
	# Bottom safe-area anchor; actions live in the district sheet.
	navbar = PanelContainer.new()
	navbar.hide()
	screen.add_child(navbar)
	var details := Button.new()
	details.name = "MissionDetails"
	details.flat = true
	details.focus_mode = Control.FOCUS_NONE
	details.pressed.connect(select_tab.bind("district"), CONNECT_DEFERRED)
	mission.add_child(details)
	mission.minimum_size_changed.connect(update_layout, CONNECT_DEFERRED)
	stats = label(20, screen)
	stats.hide()
	screen.resized.connect(update_layout)
	update_layout()

func update_layout() -> void:
	if updating_layout or navbar == null:
		return
	updating_layout = true
	var size_value := screen.size
	var physical_width: float = get_viewport().get_texture().get_width()
	render_scale = clampf(physical_width / maxf(1, size_value.x), 1.0, 2.0) if quality == "high" else 1.0
	viewport_container.scale = Vector2.ONE / render_scale
	viewport_container.size = size_value * render_scale
	safe_top = maxf(16, safe_override.y)
	safe_bottom = maxf(12, safe_override.w)
	safe_left = maxf(16, safe_override.x)
	safe_right = maxf(16, safe_override.z)
	if OS.has_feature("android") or OS.has_feature("ios"):
		var safe := DisplayServer.get_display_safe_area()
		var physical := DisplayServer.window_get_size()
		if safe.size.x > 0 and physical.x > 0:
			var ratio := size_value.x / physical.x
			safe_top = maxf(safe_top, safe.position.y * ratio + 8)
			safe_bottom = maxf(safe_bottom, (physical.y - safe.end.y) * ratio + 8)
			safe_left = maxf(safe_left, safe.position.x * ratio + 8)
			safe_right = maxf(safe_right, (physical.x - safe.end.x) * ratio + 8)
	hud.position = Vector2(safe_left, safe_top + 10)
	hud.size = Vector2(minf(size_value.x - safe_left - safe_right - HUD_HANDLE_W - HUD_HANDLE_GAP, 500.0), 132)
	# Compact cards stay close to their content while the time/energy pair gets
	# the remaining width on wider portrait screens.
	var compact_width := hud.size.x
	# The HUD panel may be taller than the size set above if its content needs
	# more room; everything placed below it follows the real height.
	var hud_h: float = maxf(hud.size.y, hud.get_combined_minimum_size().y)
	var time_width := clampf(compact_width * 0.35, 168.0, 184.0)
	var budget_width := clampf(compact_width * 0.21, 96.0, 104.0)
	var rating_width := clampf(compact_width * 0.19, 88.0, 96.0)
	# The collapse button sits directly below the menu cell while remaining
	# outside the panel so it survives a collapsed HUD. Its final position is
	# aligned from the laid-out menu rectangle below.
	hud_toggle_button.text = "‹" if hud_collapsed else "›"
	call_deferred("normalize_hud_button_sizes")
	call_deferred("align_hud_toggle")
	# Right-hand column of round tools: region map. Boosts replaced the collapse
	# button in the HUD grid; the collapse handle is a thin strip on the edge.
	var edge_x := size_value.x - safe_right - HUD_HANDLE_W
	var tool_y := safe_top + 78.0 if hud_collapsed else hud.position.y + hud_h + 8.0
	var tool_w := float(HUD_HANDLE_W) if region_overview_active else 92.0
	region_overview_button.add_theme_font_size_override("font_size", 23 if region_overview_active else 15)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var skin := hud_toggle_button.get_theme_stylebox(state).duplicate() as StyleBox
		skin.set_content_margin_all(0)
		region_overview_button.add_theme_stylebox_override(state, skin)
	region_overview_button.custom_minimum_size = Vector2(tool_w, 62)
	region_overview_button.size = Vector2(tool_w, 62)
	region_overview_button.position = Vector2(size_value.x - tool_w, tool_y)
	boosts_button.size = Vector2(68, 62)
	var available := edge_x - safe_left - 8.0
	region_chip_row.columns = clampi(int(available / 80.0), 1, ExternalLocations.DEFINITIONS.size())
	region_chip_row.position = Vector2(safe_left, tool_y)
	region_chip_row.size = Vector2(available, 50)
	var budget_cell := hud.find_child("BudgetCard", true, false)
	var rating_cell := hud.find_child("RatingCard", true, false)
	if budget_cell != null:
		budget_cell.custom_minimum_size.x = budget_width
	if rating_cell != null:
		rating_cell.custom_minimum_size.x = rating_width
	day_panel.custom_minimum_size.x = time_width
	day_panel.get_node("TimeCard").custom_minimum_size.x = time_width
	energy_panel.custom_minimum_size.x = time_width
	var status_column := hud.find_child("StatusColumn", true, false)
	if status_column != null:
		status_column.custom_minimum_size.x = time_width
		status_column.size.x = time_width
	# HBoxContainer may retain a previous expanded width after a resize; pin
	# the paired cards to the calculated compact width for this layout pass.
	day_panel.size.x = time_width
	day_panel.get_node("TimeCard").size.x = time_width
	energy_panel.size.x = time_width
	var tools := screen.get_node("MapTools") as Control
	var tools_width := 220.0
	tools.position = Vector2(safe_left, hud.position.y + hud.size.y + 8)
	tools.custom_minimum_size.x = tools_width
	tools.size.x = tools_width
	quality_legend.position = Vector2(safe_left, tools.position.y + 76)
	quality_legend.size = Vector2(size_value.x - safe_left - safe_right - tools_width - 16, 150)
	navbar.position = Vector2(0, size_value.y - safe_bottom)
	var width := size_value.x - safe_left - safe_right - HUD_HANDLE_W - 4.0
	mission.size = Vector2(width, 96)
	mission.size.y = maxf(96, mission.get_combined_minimum_size().y)
	mission.position = Vector2(safe_left, navbar.position.y - mission.size.y - 10)
	mission_handle.size = Vector2(HUD_HANDLE_W, mission.size.y)
	mission_handle.position = Vector2(size_value.x - safe_right - HUD_HANDLE_W, mission.position.y)
	apply_mission_slide()
	layout_side_notices()
	if not top_status_embedded:
		day_panel.position = Vector2(safe_left + 8, safe_top + 60)
		day_panel.size = Vector2(10, 10)
	harvest_all_button.position = Vector2(safe_left + 12, mission.position.y - 76)
	harvest_all_button.size = Vector2(minf(360.0, size_value.x * 0.7), 64)
	# A fire card must not lock the player out of normal navigation. The player
	# may inspect or build elsewhere while firefighters handle the call.
	var service_mode: bool = selection_kind in ["signal", "leak"]
	var fullscreen_menu: bool = selection_kind in ["catalog", "catalog_detail", "catalog_legacy_placement", "land_cell", "grid_house", "grid_upgrade", "grid_road", "district_status", "achievement_gallery", "crystal_info", "art_collection", "crystal_shop", "boosts"]
	region_overview_button.visible = not fullscreen_menu
	boosts_button.visible = not fullscreen_menu and selection_kind != "boosts"
	navbar.hide()
	harvest_all_button.set_meta("menu_hidden", fullscreen_menu or service_mode)
	update_harvest_button()
	hud.visible = not fullscreen_menu and not hud_collapsed
	hud_toggle_button.visible = not fullscreen_menu
	# Menu/state/orders now live inside the HUD grid; the old floating tools
	# container remains only as an internal anchor for legacy overlays.
	tools.visible = false
	fit_sheet_width(size_value.x - safe_left - safe_right - 40.0)
	sheet.clip_contents = true
	if fullscreen_menu:
		# Clear any minimum width retained from the previous sheet before sizing
		# the full-screen panel. Otherwise the panel itself can stay wider than
		# the viewport even when its child scroll container is constrained.
		sheet.custom_minimum_size = Vector2.ZERO
		sheet.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sheet.position = Vector2.ZERO
		sheet.size = size_value
		var full_style := style(Color("f7f7f2"), 0)
		full_style.content_margin_left = safe_left + 18
		full_style.content_margin_right = safe_right + 18
		full_style.content_margin_top = safe_top + 18
		full_style.content_margin_bottom = safe_bottom + 18
		sheet.add_theme_stylebox_override("panel", full_style)
		sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sheet_scroll.clip_contents = true
		sheet_column.clip_contents = true
		# Pin scroll content to the available viewport width. Without this,
		# a long collection card can make the PanelContainer grow horizontally.
		# The PanelContainer provides the available content width. Do not set
		# a positive minimum here: it can make the whole sheet wider than the
		# phone viewport on scaled Android displays.
		sheet_scroll.custom_minimum_size.x = 0
		sheet_column.custom_minimum_size.x = 0
		sheet_column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if sheet_column.get_parent() == sheet_scroll else Control.SIZE_EXPAND_FILL
		navbar.hide()
		fire_notice.hide()
	elif service_mode:
		sheet.position = Vector2(0, size_value.y - safe_bottom - action_height)
		sheet.size = Vector2(size_value.x, action_height + safe_bottom)
		var service_style := style(PAPER, 22)
		service_style.content_margin_left = safe_left
		service_style.content_margin_right = safe_right
		service_style.content_margin_bottom = safe_bottom
		sheet.add_theme_stylebox_override("panel", service_style)
		var required := maxf(action_height + safe_bottom, sheet.get_combined_minimum_size().y)
		sheet.size.y = required
		sheet.position.y = size_value.y - required
	else:
		sheet.position = Vector2(safe_left, navbar.position.y - action_height - 12)
		var max_sheet_h: float = maxf(200.0, navbar.position.y - 12.0 - (safe_top + 8.0))
		sheet.size = Vector2(size_value.x - safe_left - safe_right, minf(maxf(action_height, sheet.get_combined_minimum_size().y), max_sheet_h))
		sheet.position.y = navbar.position.y - sheet.size.y - 12
	if size_value.x < 620 or mode_switcher.get_child_count() >= 4:
		mode_switcher.position = Vector2(safe_left, tools.position.y + tools.size.y + 8)
		mode_switcher.size = Vector2(size_value.x - safe_left - safe_right, 72)
		mode_switcher.add_theme_constant_override("separation", 5)
		var mode_buttons := mode_switcher.get_children()
		var mode_button_width := maxf(72, (mode_switcher.size.x - 5.0 * maxf(0, mode_buttons.size() - 1)) / maxf(1, mode_buttons.size()))
		for choice in mode_switcher.get_children():
			if choice is Button:
				choice.custom_minimum_size.x = mode_button_width
				choice.add_theme_font_size_override("font_size", 13)
	else:
		mode_switcher.position = Vector2(safe_left, safe_top + 92)
		mode_switcher.size = Vector2(minf(360, size_value.x - safe_left - safe_right - tools_width - 16), 72)
	updating_layout = false
	layout_subsidy_offer()
	layout_rewarded_placeholder()

func map_position(point: Vector3) -> Vector3:
	return DistrictWorld.world_position(point)

func build_world() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 210.0 if region_overview_active else (52 if game.empty_city_mode else 76)
	camera.far = 2400
	world.add_child(camera)
	camera.current = true
	camera.make_current()
	set_camera_focus(focus_point)
	sunlight = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-48, -33, 0)
	sunlight.light_color = Color("fff9ec")
	sunlight.light_energy = 0.65
	sunlight.shadow_enabled = true
	sunlight.shadow_opacity = 0.65
	sunlight.directional_shadow_max_distance = 190
	world.add_child(sunlight)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.80, 0.86, 0.84)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("d9e4e2")
	environment.environment.ambient_light_energy = 0.8
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(environment)
	world_environment = environment
	var empty_city: bool = game.empty_city_mode or (game.buildings.all(func(kind: String) -> bool: return kind == "empty") and game.territory.buildings.is_empty())
	clean_start_visual = empty_city
	if empty_city:
		# A clean city gets an empty traffic controller only. Do not instantiate
		# the legacy roads, intersection signals, traffic, lamps, or showcase trees.
		scenery = DistrictWorld.new()
		world.add_child(scenery)
		scenery.initialize_empty()
	else:
		scenery = DistrictWorld.new()
		world.add_child(scenery)
		scenery.build()
	var backdrop := Node3D.new()
	backdrop.name = "NeighborhoodBackdrop"
	world.add_child(backdrop)
	# Decorative background houses are only shown for an occupied legacy city.
	# A fresh test city must really be empty, including the distant backdrop.
	var has_legacy_buildings: bool = game.buildings.any(func(kind: String) -> bool: return kind != "empty")
	if has_legacy_buildings:
		for x in [-50.4, -36]:
			for z in [-36, -21.6, -7.2, 7.2, 21.6, 36]:
				var kind := "park" if x == -36 and z == -7.2 else "house"
				var object := create_object(backdrop, kind, "backdrop_%s_%s" % [x, z], Vector3(x, 0, z))
				object.interaction_area.collision_layer = 0
				object.set_serviced(true)
				Art.box(object, Vector3(0, 0.02, 0), Vector3(9, 0.12, 9), Color("91a66f"))
	plots = Node3D.new()
	world.add_child(plots)
	territory_visuals = Node3D.new()
	territory_visuals.name = "ExpansionTerritory"
	world.add_child(territory_visuals)
	external_location_visuals = Node3D.new()
	external_location_visuals.name = "RegionalLandmarks"
	world.add_child(external_location_visuals)
	build_fog_overlay()
	build_regional_horizon_fog()
	# All campuses share the campaign unlock policy with the map fog.
	build_external_location_placeholders()
	# Prime the fog texture before the first frame; otherwise an exported APK can
	# briefly show the uninitialized opaque fog layer as a white screen.
	update_fog_overlay()
	if game.empty_city_mode and not game.has_city_hall():
		create_city_hall_site_guide()
	construction_root = Node3D.new()
	construction_root.name = "ConstructionWorksite"
	world.add_child(construction_root)
	parallel_root = Node3D.new()
	parallel_root.name = "ParallelWorksites"
	world.add_child(parallel_root)
	world_status_indicators = WorldStatusIndicators.new()
	world_status_indicators.name = "BuildingStatusIndicators"
	world.add_child(world_status_indicators)
	if game.legacy_problem_available("signal"):
		signal_object = scenery.traffic_controller.get_problem_signal()
		make_marker("SignalMarker", Vector3(-14.4, 5, 0))
	if game.legacy_problem_available("leak"):
		leak_effect = create_object(world, "water_leak", "leak_0", map_position(Vector3(-9, 0.24, 6)))
		make_marker("LeakMarker", map_position(Vector3(-9, 5, 6)))
	if game.job != "" and game.job != "fire":
		car = create_object(world, "repair_van", "crew_0", map_position(game.vehicle))
	if game.job == "fire" or not game.fire_assignments().is_empty():
		fire_car = create_object(world, "fire_engine", "fire_engine_0", map_position(game.vehicle))
		fire_car.set_language(game.language)
	transit_visuals = Node3D.new()
	world.add_child(transit_visuals)
	logistics_visuals = Node3D.new()
	logistics_visuals.name = "LogisticsVehicles"
	world.add_child(logistics_visuals)
	stop_candidate_visuals = Node3D.new()
	stop_candidate_visuals.name = "StopCandidates"
	world.add_child(stop_candidate_visuals)
	highlights = Node3D.new()
	world.add_child(highlights)
	citizen_pool = CitizenPool.new()
	citizen_pool.name = "CitizenPool"
	world.add_child(citizen_pool)
	citizen_pool.setup(game, quality, Callable(self, "map_position"), scenery.traffic_controller)

func build_external_location_placeholders() -> void:
	# Regional campuses: stage-gated base, then access road and
	# four parts that appear as the player builds them.
	if external_location_visuals == null:
		return
	for child in external_location_visuals.get_children():
		child.queue_free()
	regional_campuses.clear()
	for location_id: String in ExternalLocations.DEFINITIONS:
		var definition: Dictionary = ExternalLocations.DEFINITIONS[location_id]
		var campus := RegionalCampus.new()
		external_location_visuals.add_child(campus)
		campus.position = definition.position
		campus.setup(location_id)
		campus.finalize()
		regional_campuses[location_id] = campus
	refresh_regional_campuses()
	rebuild_regional_forest()
	update_region_button_badge()

var fog_forest_limits := PackedFloat32Array()
var outer_river: Node3D
var outer_river_x := -9999.0

var river_preview_col := 26
var fog_stage := -1

func river_world_x() -> float:
	# Fixed world river; never derive it from the visible/buildable edge.
	var cols: Vector2i = game.territory.river_cols
	return TerritoryGrid.ORIGIN.x + (float(cols.x) + float(cols.y)) * 0.5 * TerritoryGrid.CELL_SIZE

func forest_blocked(point: Vector2) -> bool:
	if not fog_forest_limits.is_empty():
		var angle := fposmod(atan2(point.y, point.x), TAU)
		var index := int(angle / TAU * float(fog_forest_limits.size())) % fog_forest_limits.size()
		if point.length() > fog_forest_limits[index]:
			return true
	if is_instance_valid(outer_river) and outer_river.visible and absf(point.x - outer_river_x) < 9.0 and point.y < 140.0:
		return true
	# Harbour water: the widened river mouth and the sea never get trees.
	if point.y > 128.0 and absf(point.x - river_world_x()) < 14.0:
		return true
	if point.y > 205.0:
		return true
	for location_id: String in regional_campuses:
		var campus: RegionalCampus = regional_campuses[location_id]
		var local := campus.to_local(Vector3(point.x, 0, point.y))
		var half: Vector2 = campus.size * 0.5
		if absf(local.x) < half.x + 14.0 and absf(local.z) < half.y + 14.0:
			return true
		var road_length: float = RegionalCampus.ROAD_LENGTH.get(location_id, 40.0)
		if absf(local.x) < 12.0 and local.z > 0.0 and local.z < half.y + road_length + 6.0:
			return true
		if location_id == "rail_depot" and local.x > RegionalCampus.LINE_FAR - 40.0 and local.x < RegionalCampus.LINE_PORTAL + 24.0 and local.z > -40.0 and local.z < 6.0:
			return true
	return false

func rebuild_regional_forest() -> void:
	if regional_campuses.is_empty() or world == null:
		return
	if regional_forest != null and is_instance_valid(regional_forest):
		regional_forest.queue_free()
	var points: Array = []
	var massif := FastNoiseLite.new()
	massif.seed = 4242
	massif.frequency = 0.012
	for row in range(-62, 84):
		for col in range(-62, 84):
			var centre: Vector3 = TerritoryGrid.ORIGIN + Vector3(col * TerritoryGrid.CELL_SIZE, 0, row * TerritoryGrid.CELL_SIZE)
			if Vector2(centre.x, centre.z).length() > 330.0:
				continue
			if centre.z > 205.0 or (centre.z > 128.0 and absf(centre.x - river_world_x()) < 14.0):
				continue
			if game.territory.in_bounds(col, row) and (game.territory.is_revealed(col, row) or game.territory.is_river_cell(col, row)):
				continue
			var seed_value := absi(row * 53 + col * 17 + row * col)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var density := massif.get_noise_2d(centre.x, centre.z)
			# Dense massifs where the noise is high, open meadows where it is low.
			var count := 1
			if density > 0.22:
				count = 3
			elif density > -0.05:
				count = 2
			elif density < -0.3:
				count = 0
			for n in range(count):
				var pos := centre + Vector3(rng.randf_range(-2.3, 2.3), 0.05, rng.randf_range(-2.3, 2.3))
				if forest_blocked(Vector2(pos.x, pos.z)):
					continue
				var roll := rng.randf()
				var kind := "spruce"
				if density > 0.15 and roll < 0.55:
					kind = "spruce"
				elif roll < 0.30:
					kind = "spruce"
				elif roll < 0.48:
					kind = "pine"
				elif roll < 0.64:
					kind = "birch"
				elif roll < 0.80:
					kind = "broadleaf"
				else:
					kind = "bush"
				var tone := 0.82 + rng.randf() * 0.3
				points.append({"kind": kind, "variant": rng.randi() % 3, "pos": pos, "scale": rng.randf_range(0.75, 1.15), "tint": Color(tone, tone, tone)})
	regional_forest = RegionalFog.build_forest(world, points)

func update_region_button_badge() -> void:
	if region_overview_button == null or region_overview_active:
		return
	region_overview_button.text = tr_text("Регион", "Map") + (" ●" if region_has_action() else "")

var last_region_event: String = ""

func region_event_summary(location_id: String) -> Dictionary:
	return ExternalLocations.EVENT_INFO.get(location_id, {})

func sync_region_events() -> void:
	for location_id: String in regional_campuses:
		(regional_campuses[location_id] as RegionalCampus).set_event(game.external_locations.event_kind(location_id))
	for entry in game.region_event_log:
		var text_value := str(entry)
		if text_value.begins_with("ended:"):
			var ended_info := region_event_summary(text_value.substr(6))
			show_short_notice(tr_text("Всё наладилось: %s закончилось.", "All clear: %s is over.") % tr_text(str(ended_info.get("title_ru", "")).to_lower(), str(ended_info.get("title_en", "")).to_lower()), 4.0)
		else:
			var info := region_event_summary(text_value)
			var event_state: Dictionary = side_state["event"]
			event_state.unread = true
			event_state.open = false
			event_state.slide = 1.0
			audio.play("warning", "Effects")
			update_event_notice()
			if region_overview_active:
				rebuild_region_chips()
	game.region_event_log.clear()

func sync_outer_river() -> void:
	# The river does not stop at the revealed edge of the city: it runs north
	# into the fog and south through the harbour to the sea.
	var active: bool = true
	var x := river_world_x()
	if not is_instance_valid(outer_river):
		outer_river_x = -9999.0
		outer_river = Node3D.new()
		outer_river.name = "OuterRiver"
		world.add_child(outer_river)
	var changed := active and absf(x - outer_river_x) > 0.01
	if changed:
		for child in outer_river.get_children():
			child.queue_free()
		var strip := Art.box(outer_river, Vector3(x, 0.0, -140.0), Vector3(TerritoryGrid.CELL_SIZE * 2.0, 0.1, 560.0), Color("3f8fc2"))
		strip.name = "RiverStrip"
		outer_river_x = x
		var port: RegionalCampus = regional_campuses.get("port")
		if port != null:
			port.set_channel_world_x(x)
	outer_river.visible = active
	if changed:
		rebuild_regional_forest()

func region_unlocked(location_id: String) -> bool:
	var locations: ExternalLocations = game.external_locations
	return game.campaign_stage >= locations.road_stage(location_id) or locations.road_built(location_id) or locations.built_count(location_id) > 0

func refresh_regional_campuses() -> void:
	sync_outer_river()
	for location_id: String in regional_campuses:
		var campus: RegionalCampus = regional_campuses[location_id]
		campus.apply_state(game.campaign_stage, game.external_locations, game.territory)
		campus.visible = region_unlocked(location_id) and not perf_hidden.get("perf_campuses", false)
	if fog_stage != game.campaign_stage:
		update_fog_overlay()
		if region_overview_active:
			rebuild_region_chips()

func build_regional_horizon_fog() -> void:
	# One mist ring around every campus footprint; see regional_fog.gd.
	var rects: Array = []
	for location_id: String in ExternalLocations.DEFINITIONS:
		var definition: Dictionary = ExternalLocations.DEFINITIONS[location_id]
		var size: Vector2 = RegionalCampus.rotated_footprint(location_id)
		var centre := Vector2(definition.position.x, definition.position.z)
		rects.append(Rect2(centre - size * 0.5, size))
	regional_fog = RegionalFog.build(world, rects)
	fog_forest_limits = RegionalFog.forest_limits(rects)

func create_object(parent: Node3D, type_id: String, persistent_id: String, point: Vector3) -> Node3D:
	var object := GameObjectScene.instantiate()
	object.name = persistent_id
	parent.add_child(object)
	object.setup(type_id, persistent_id)
	object.position = point
	return object

func create_city_hall_site_guide() -> void:
	var guide := Node3D.new()
	guide.name = "CityHallSiteGuide"
	world.add_child(guide)
	var point: Vector3 = game.territory.cell_world(TerritoryGrid.CITY_HALL_SITE.x, TerritoryGrid.CITY_HALL_SITE.y) + Vector3(TerritoryGrid.CELL_SIZE * 0.5, 0.12, TerritoryGrid.CELL_SIZE * 0.5)
	var ghost_hall := create_object(guide, "city_hall", "CityHallSitePreview", point)
	make_ghost(ghost_hall, Color("78c8ed"))
	ghost_hall.interaction_area.collision_layer = 0
	var label_3d := Label3D.new()
	label_3d.name = "CityHallSiteLabel"
	label_3d.text = tr_text("МЭРИЯ · ОЧИСТИТЕ 2×2", "CITY HALL · CLEAR 2×2")
	label_3d.font_size = 56
	label_3d.pixel_size = 0.009
	label_3d.position = point + Vector3(0, 8.4, 0)
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.no_depth_test = true
	world.add_child(label_3d)

func sync_upgrade_visuals(task: Dictionary) -> void:
	# Keep identity, interaction and saved level intact; only replace the model
	# with worksite materials until the upgrade has actually finished.
	for object in territory_visuals.get_children() + plots.get_children():
		if not object.has_method("set_level"):
			continue
		var upgrading := false
		if task.get("kind", "") == "upgrade_grid":
			upgrading = str(object.get_meta("grid_instance_id", "")) == str(task.get("identifier", ""))
		elif task.get("kind", "") == "upgrade_legacy":
			upgrading = str(object.name) == "plot_%d" % int(task.get("index", -1))
		if upgrading:
			object.visual_root.hide()
			object.set_meta("hidden_for_upgrade_work", true)
		elif object.get_meta("hidden_for_upgrade_work", false):
			object.visual_root.show()
			object.remove_meta("hidden_for_upgrade_work")

func sync_parallel_sites() -> void:
	if parallel_root == null:
		return
	var parts: Array = []
	for task: Dictionary in game.parallel_construction_jobs:
		parts.append([task.get("work_id", ""), task.get("position", []), task.get("type_id", ""), task.get("kind", "")])
	var signature := str(parts)
	if signature == parallel_signature:
		return
	parallel_signature = signature
	clear_children(parallel_root)
	for task: Dictionary in game.parallel_construction_jobs:
		var raw_position: Array = task.get("position", [])
		if raw_position.size() != 3:
			continue
		var size_value := 4.6
		if str(task.get("kind", "")).ends_with("legacy"):
			size_value = 9.0
		elif str(task.get("type_id", "")) in Catalog.TYPES:
			var footprint := Catalog.footprint_cells(str(task.type_id))
			size_value = float(maxi(footprint.x, footprint.y)) * TerritoryGrid.CELL_SIZE - 0.2
		var site := create_object(parallel_root, "construction_site", "MaterialWorksite", Vector3(float(raw_position[0]), float(raw_position[1]), float(raw_position[2])))
		site.interaction_area.collision_layer = 0
		site.scale = Vector3(size_value / 9.6, 1.0, size_value / 9.6)

func sync_construction_site() -> void:
	sync_parallel_sites()
	if construction_root == null:
		return
	var task: Dictionary = game.construction_job
	sync_upgrade_visuals(task)
	if task.is_empty() or str(task.get("kind", "")) == "departing":
		clear_children(construction_root)
		construction_objects.clear()
		construction_bar_fill = null
		return
	var raw_position: Array = task.get("position", [])
	if raw_position.size() != 3:
		return
	var size_value := 4.6
	var kind := str(task.get("kind", ""))
	if kind.ends_with("legacy"):
		size_value = 9.0
		var index := int(task.get("index", -1))
		if index in range(24):
			var point: Vector3 = game.building_world(index)
			raw_position = [point.x, point.y, point.z]
	elif str(task.get("type_id", "")) in Catalog.TYPES:
		var footprint := Catalog.footprint_cells(str(task.type_id))
		size_value = float(maxi(footprint.x, footprint.y)) * TerritoryGrid.CELL_SIZE - 0.2
	var signature := str([kind, task.get("type_id", ""), raw_position, size_value])
	if construction_objects.get("signature", "") != signature:
		clear_children(construction_root)
		var site := create_object(construction_root, "construction_site", "MaterialWorksite", Vector3(float(raw_position[0]), float(raw_position[1]), float(raw_position[2])))
		site.interaction_area.collision_layer = 0
		site.scale = Vector3(size_value / 9.6, 1.0, size_value / 9.6)
		construction_objects = {"site": site, "signature": signature}
func make_marker(marker_name: String, point: Vector3) -> void:
	var existing := world.get_node_or_null(marker_name)
	if existing != null:
		return
	var marker := Sprite3D.new()
	marker.name = marker_name
	marker.texture = load("res://assets/icons/problem_marker.svg")
	marker.pixel_size = 0.0245
	marker.position = point
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	world.add_child(marker)

func incident_building_exists(building_id: String) -> bool:
	if building_id == "":
		return false
	for entry: Dictionary in game.all_buildings():
		if str(entry.get("instance_id", "")) == building_id:
			return true
	return false

func city_problem_marker_texture(kind: String) -> Texture2D:
	var png_name: String = str({
		"fire": "problem_fire.png",
		"leak": "problem_leak.png",
		"supply": "problem_supply.png",
		"electricity": "problem_electricity.png",
		"disease": "problem_disease.png",
		"traffic_jam": "problem_traffic.png",
		"neglect": "problem_repair.png",
		"strike": "problem_strike.png",
	}.get(kind, "problem_repair.png"))
	var premium := load("res://assets/town_art/problems/" + png_name) as Texture2D
	if premium != null:
		return premium
	var fallback_name: String = str({
		"leak": "problem_leak.svg", "supply": "problem_supply.svg",
		"electricity": "problem_electricity.svg", "disease": "problem_disease.svg",
		"traffic_jam": "problem_traffic.svg", "neglect": "problem_repair.svg",
		"strike": "problem_strike.svg",
	}.get(kind, "problem_marker.svg"))
	return load("res://assets/icons/" + fallback_name) as Texture2D

func update_fire_visuals() -> void:
	for identifier in fire_markers.keys():
		if not game.fires.has(identifier) or not incident_building_exists(str(identifier)):
			var old_marker: Node = fire_markers[identifier]
			if is_instance_valid(old_marker):
				old_marker.queue_free()
			fire_markers.erase(identifier)
	for raw_id in game.fires.keys():
		var identifier := str(raw_id)
		var marker: Node3D = fire_markers.get(identifier)
		if marker == null or not is_instance_valid(marker):
			marker = Node3D.new()
			marker.name = "Incident_" + identifier
			var flame := AnimatedSprite3D.new()
			flame.name = "FlameAnimation"
			var flame_frames := SpriteFrames.new()
			flame_frames.add_animation("fire")
			flame_frames.set_animation_speed("fire", 8.0)
			flame_frames.set_animation_loop("fire", true)
			for frame_index in range(1, 4):
				flame_frames.add_frame("fire", load("res://assets/icons/flame_%d.svg" % frame_index))
			flame.sprite_frames = flame_frames
			flame.animation = "fire"
			flame.position = Vector3(0, 5.4, 0.05)
			flame.pixel_size = 0.0266
			flame.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			flame.no_depth_test = true
			flame.render_priority = 80
			marker.add_child(flame)
			flame.play("fire")
			var badge := Sprite3D.new()
			badge.name = "PremiumFireBadge"
			badge.texture = load("res://assets/town_art/problems/problem_fire.png")
			badge.pixel_size = 0.0252
			badge.position = Vector3(0, 7.0, 0.08)
			badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			badge.no_depth_test = true
			badge.render_priority = 80
			marker.add_child(badge)
			var footprint := Vector2(9.0, 9.0)
			var entry: Dictionary = game.territory.building_by_id(identifier)
			if not entry.is_empty():
				footprint = Vector2(float(entry.get("width", 1)) * TerritoryGrid.CELL_SIZE, float(entry.get("height", 1)) * TerritoryGrid.CELL_SIZE)
			var perimeter := Node3D.new()
			perimeter.name = "ProblemPerimeter"
			marker.add_child(perimeter)
			var red := Color("ff3e35")
			for side in [-1.0, 1.0]:
				Art.box(perimeter, Vector3(0, 0.32, side * footprint.y * 0.5), Vector3(footprint.x, 0.12, 0.18), red)
				Art.box(perimeter, Vector3(side * footprint.x * 0.5, 0.32, 0), Vector3(0.18, 0.12, footprint.y), red)
			world.add_child(marker)
		fire_markers[identifier] = marker
		marker.set_meta("incident_id", identifier)
		marker.set_meta("building_id", identifier)
		marker.set_meta("incident_type", "fire")
		if not notified_fire_ids.has(identifier):
			notified_fire_ids[identifier] = true
			fire_notice_left = 4.0
			notice_portrait.texture = TownArt.art("fire")
			fire_notice_label.text = tr_text("911 · Пожар. Нажмите на дом, чтобы вызвать пожарных.", "911 · Fire. Tap the house to call firefighters.")
			fire_notice.show()
			if audio != null:
				audio.play("radio_call", "Effects", game.building_world_for_id(identifier))
		marker.position = game.building_world_for_id(identifier)
		var flame_effect := marker.get_node("FlameAnimation") as AnimatedSprite3D
		flame_effect.position.y = 5.4 + sin(elapsed * 8.0 + float(game.fire_severity(identifier))) * 0.12
		flame_effect.scale = Vector3.ONE * (0.9 + float(game.fire_severity(identifier)) * 0.10)
		var perimeter := marker.get_node("ProblemPerimeter") as Node3D
		perimeter.visible = int(elapsed * 3.0) % 2 == 0

func redraw_plots() -> void:
	var empty_city: bool = game.empty_city_mode or (game.buildings.all(func(kind: String) -> bool: return kind == "empty") and game.territory.buildings.is_empty())
	plots.visible = not empty_city
	if empty_city:
		clear_children(plots)
		redraw_territory()
		return
	for i in range(24):
		var kind: String = game.buildings[i]
		var object = plots.get_node_or_null("plot_" + str(i))
		if object != null and object.type_id != kind:
			plots.remove_child(object)
			object.queue_free()
			object = null
		if object == null:
			object = create_object(plots, kind, "plot_" + str(i), map_position(game.plot_position(i)))
			var base := Art.box(object, Vector3(0, 0.02, 0), Vector3(9, 0.12, 9), Color("91a66f") if kind != "empty" else Color("9cab7a"))
			base.name = "PlotBase"
		object.set_level(game.building_level(i))
		object.set_ruined(game.is_ruined("pine_district_legacy_%d" % i))
		object.visual_root.visible = true
		object.set_serviced(game.has_water(i) if kind == "house" else true)
		var base := object.get_node("PlotBase") as MeshInstance3D
		base.material_override = Art.material(quality_color(game.house_quality(i).score) if quality_mode and kind == "house" else (Color("91a66f") if kind != "empty" else Color("9cab7a")))
		object.set_language(game.language)
	redraw_territory()

func is_in_compact_road_square(col: int, row: int) -> bool:
	# A 2x2 cleared road block is an open paved square, not four
	# independent intersections. Suppress junction markings inside it.
	for origin_x in [col - 1, col]:
		for origin_z in [row - 1, row]:
			var all_roads := true
			for dx in [0, 1]:
				for dz in [0, 1]:
					if game.territory.state_at(origin_x + dx, origin_z + dz) != "road":
						all_roads = false
			if all_roads:
				# Do not treat a 2x2 part of a larger 3x2/2x3 block as an
				# isolated square: its outer roads still need their markings.
				var perimeter_open := true
				for dx in [-1, 0, 1, 2]:
					if game.territory.state_at(origin_x + dx, origin_z - 1) == "road" or game.territory.state_at(origin_x + dx, origin_z + 2) == "road":
						perimeter_open = false
				for dz in [0, 1]:
					if game.territory.state_at(origin_x - 1, origin_z + dz) == "road" or game.territory.state_at(origin_x + 2, origin_z + dz) == "road":
						perimeter_open = false
				if perimeter_open:
					return true
	return false

var fog_key := []
var fog_view := []
var fog_mask: ImageTexture
const MASK_OFFSET := Vector2i(64, 64)
const MASK_SIZE := 192

func build_fog_overlay() -> void:
	fog_visuals = ColorRect.new()
	fog_visuals.name = "FogOfWar"
	fog_visuals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(fog_visuals)
	screen.move_child(fog_visuals, viewport_container.get_index() + 1)
	fog_visuals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_visuals.add_to_group("perf_fog")
	fog_visuals.visible = not perf_hidden.get("perf_fog", false)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D opened : filter_linear, repeat_disable;
uniform vec2 first;
uniform vec2 across;
uniform vec2 down;
void fragment() {
	vec2 p = first + across * UV.x + down * UV.y;
	float reveal = texture(opened, p).r;
	COLOR = vec4(vec3(0.985, 0.993, 1.0), 1.0 - smoothstep(0.03, 0.98, reveal));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	fog_visuals.material = mat
	fog_view.clear()
	fog_key.clear()
	sync_fog_view()

func fog_uv(pixel: Vector2) -> Vector2:
	var ray := camera.project_ray_normal(pixel)
	var start := camera.project_ray_origin(pixel)
	var delta := start - ray * (start.y / ray.y) - TerritoryGrid.ORIGIN
	return (Vector2(delta.x, delta.z) / TerritoryGrid.CELL_SIZE + Vector2(MASK_OFFSET) + Vector2.ONE * 0.5) / MASK_SIZE

func sync_fog_view() -> void:
	if not is_instance_valid(fog_visuals) or not fog_visuals.visible:
		return
	var extent := camera.get_viewport().get_visible_rect().size
	var key := [camera.global_transform, camera.size, extent]
	if fog_view == key or extent.x <= 0 or extent.y <= 0:
		return
	fog_view = key
	var first := fog_uv(Vector2.ZERO)
	var mat := fog_visuals.material as ShaderMaterial
	mat.set_shader_parameter("first", first)
	mat.set_shader_parameter("across", fog_uv(Vector2(extent.x, 0)) - first)
	mat.set_shader_parameter("down", fog_uv(Vector2(0, extent.y)) - first)

func update_fog_overlay() -> void:
	if not is_instance_valid(fog_visuals):
		return
	fog_stage = game.campaign_stage
	var grid: TerritoryGrid = game.territory
	var opened := []
	for id: String in regional_campuses:
		if region_unlocked(id):
			opened.append(id)
	var key := [hash(grid.cells), opened, grid.bridge_site, grid.river_frontier_enabled, game.empty_city_mode]
	if key == fog_key:
		return
	fog_key = key
	# Black is sealed, including the texture border sampled outside the world.
	var mask := Image.create(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_R8)
	mask.fill(Color.BLACK)
	var hall := TerritoryGrid.CITY_HALL_SITE
	mask.fill_rect(Rect2i(hall + MASK_OFFSET - Vector2i(4,4), Vector2i(10,10)), Color.WHITE)
	if not game.empty_city_mode:
		mask.fill_rect(Rect2i(MASK_OFFSET, Vector2i(24,22)), Color.WHITE)
	for row in range(TerritoryGrid.HEIGHT):
		for col in range(TerritoryGrid.WIDTH):
			if grid.state_at(col, row) in ["road", "occupied"]:
				mask.fill_rect(Rect2i(Vector2i(col, row) + MASK_OFFSET - Vector2i(4,4), Vector2i(9,9)), Color.WHITE)
	if grid.river_frontier_enabled:
		mask.fill_rect(Rect2i(grid.bridge_site + MASK_OFFSET - Vector2i(3,5), Vector2i(8,11)), Color.WHITE)
	for id: String in opened:
		var campus: RegionalCampus = regional_campuses[id]
		var half := campus.size * 0.5
		var reach: float = half.y + RegionalCampus.ROAD_LENGTH.get(id, 40.0)
		var inverse := campus.transform.affine_inverse()
		var mid := Vector2i(roundi((campus.position.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE), roundi((campus.position.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE))
		var radius := ceili((reach + 20.0) / TerritoryGrid.CELL_SIZE)
		for y in range(mid.y - radius, mid.y + radius + 1):
			for x in range(mid.x - radius, mid.x + radius + 1):
				var local := inverse * grid.cell_world(x, y)
				var d := (Vector2(local.x, local.z).abs() - half).max(Vector2.ZERO)
				if d.length() <= 14.4 or (absf(local.x) <= 9.6 and local.z > 0 and local.z <= reach + 4.8):
					var pixel := Vector2i(x,y) + MASK_OFFSET
					if Rect2i(1,1,MASK_SIZE-2,MASK_SIZE-2).has_point(pixel):
						mask.set_pixelv(pixel, Color.WHITE)
	fog_mask = ImageTexture.create_from_image(mask)
	(fog_visuals.material as ShaderMaterial).set_shader_parameter("opened", fog_mask)

func territory_visual_buildings_data() -> Array:
	var result: Array = []
	for entry: Dictionary in game.territory.buildings:
		result.append({
			"instance_id": str(entry.get("instance_id", "")),
			"type_id": str(entry.get("type_id", "")),
			"col": int(entry.get("col", -1)), "row": int(entry.get("row", -1)),
			"width": int(entry.get("width", 1)), "height": int(entry.get("height", 1)),
			"level": int(entry.get("level", 1)), "shanty": bool(entry.get("shanty", false)),
			"arch_axis": str(entry.get("arch_axis", "")), "arch_offset": int(entry.get("arch_offset", 0))})
	return result

func territory_structure_signature_value() -> String:
	var territory_data: Dictionary = game.territory.data()
	var payload := {
		"cells": territory_data.get("cells", []),
		"buildings": territory_visual_buildings_data(),
		"revealed": territory_data.get("revealed", []),
		"expansion_cols": territory_data.get("expansion_cols", []),
		"expansion_rows": territory_data.get("expansion_rows", []),
		"river_frontier_enabled": territory_data.get("river_frontier_enabled", false),
		"river_cols": territory_data.get("river_cols", []),
		"bridge_built": territory_data.get("bridge_built", false),
		"quality_mode": quality_mode,
		"language": game.language,
		"signal_fixed": game.signal_fixed,
	}
	# In the quality overlay, damage changes the visible lot colour. Ordinary
	# play updates fire effects separately and must not rebuild the whole map.
	if quality_mode:
		payload["fire_damage"] = game.fire_damage
	return JSON.stringify(payload)

func territory_building_state_signature_value() -> String:
	var neglect_stages: Dictionary = {}
	for identifier in game.housing_neglect:
		neglect_stages[str(identifier)] = int(float(game.housing_neglect[identifier]) / 25.0)
	return JSON.stringify({"fire_ruins": game.fire_ruins, "neglect_stages": neglect_stages})

func update_territory_building_states() -> void:
	territory_state_update_count += 1
	for entry: Dictionary in game.territory.buildings:
		var object := territory_visuals.get_node_or_null(NodePath(str(entry.get("instance_id", ""))))
		if object == null:
			continue
		var identifier := str(entry.get("instance_id", ""))
		if not game.is_ruined(identifier):
			object.set_shanty(bool(entry.get("shanty", false)))
		object.set_ruined(game.is_ruined(identifier))
		object.set_neglect_percent(game.housing_neglect_percent(identifier))

func road_cell_touches_river(col: int, row: int) -> bool:
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if game.territory.is_river_cell(col + offset.x, row + offset.y):
			return true
	return false

func draw_northern_boundary(parent: Node3D) -> void:
	# Low-poly hills close the northern horizon without becoming buildable land.
	# They live outside row zero and never enter territory placement or routing.
	# A continuous dark foothill closes the gaps between the individual peaks.
	var ridge_center: Vector3 = game.territory.cell_world(int(TerritoryGrid.WIDTH / 2), 0) + Vector3(0, 1.6, -7.2)
	Art.box(parent, ridge_center, Vector3(TerritoryGrid.WIDTH * TerritoryGrid.CELL_SIZE, 3.2, 1.8), Color("536450"))
	for col in range(0, TerritoryGrid.WIDTH, 4):
		var seed: int = col * 37 + 11
		var base: Vector3 = game.territory.cell_world(col, 0) + Vector3(0, 0, -6.5 - float(seed % 3))
		var height: float = 9.0 + float(seed % 5)
		Art.cylinder(parent, base + Vector3(0, height * 0.5 - 0.2, 0), 6.2 + float(seed % 4), height, Color("66785c"), 0.0, 7)
		Art.cylinder(parent, base + Vector3(5.0, height * 0.38 - 0.3, -2.2), 4.8, height * 0.76, Color("778765"), 0.0, 7)
	# Pale haze behind the ridge makes the world boundary read as fog rather
	# than a hard edge when the regional overview is active.
	Art.box(parent, ridge_center + Vector3(0, 5.0, -1.1), Vector3(TerritoryGrid.WIDTH * TerritoryGrid.CELL_SIZE, 6.0, 0.35), Color("aebbb4"))

func draw_riverfront_cell(parent: Node3D, center: Vector3, col: int, row: int) -> void:
	# Water is generated for every river-column cell, including below the bridge.
	# Road, pavement and furniture are generated separately on dry/bridge cells.
	Art.box(parent, center + Vector3(0, 0.035, 0), Vector3(TerritoryGrid.CELL_SIZE + 0.08, 0.07, TerritoryGrid.CELL_SIZE + 0.08), Color("4d91b8"))

func near_bridge_zone(col: int, row: int) -> bool:
	# Lamps and signals at a bridge mouth stack into a pile of poles: keep the
	# crossing and its two approach cells clean.
	var t: TerritoryGrid = game.territory
	if not t.bridge_built or col < t.river_cols.x - 2 or col > t.river_cols.y + 2:
		return false
	for bridge_row: int in [t.bridge_site.y] + t.extra_bridge_rows:
		if absi(row - bridge_row) <= 1:
			return true
	return false

func draw_riverbank_edge(parent: Node3D, center: Vector3, col: int, row: int) -> void:
	# The promenade is visible as soon as the river opens. Only the bridge
	# crossing itself stays clear so future bridge construction has a clean gate.
	if row == game.territory.bridge_site.y or row in game.territory.extra_bridge_rows:
		return
	var river_side := 0.0
	if col == game.territory.river_cols.x - 1:
		river_side = 1.0
	elif col == game.territory.river_cols.y + 1:
		river_side = -1.0
	else:
		return
	# The promenade belongs to the dry shore cell. Its rail is omitted at the
	# bridge row, leaving one clean road opening with no crossing geometry.
	Art.box(parent, center + Vector3(river_side * 2.0, 0.14, 0), Vector3(0.78, 0.22, TerritoryGrid.CELL_SIZE), Color("c9c2ad"))
	Art.box(parent, center + Vector3(river_side * 2.36, 0.22, 0), Vector3(0.16, 0.30, TerritoryGrid.CELL_SIZE), Color("d9cfb3"))
	var rail_x: float = river_side * 2.30
	for z_offset in [-2.1, 0.0, 2.1]:
		Art.box(parent, center + Vector3(rail_x, 0.72, z_offset), Vector3(0.12, 1.15, 0.12), Color("6d7776"))
	for rail_height in [0.52, 0.94]:
		Art.box(parent, center + Vector3(rail_x, rail_height, 0), Vector3(0.11, 0.10, TerritoryGrid.CELL_SIZE), Color("74807f"))
	if posmod(row, 4) == 0 and not near_bridge_zone(col, row):
		Art.lamp(parent, center + Vector3(river_side * 1.72, 0.24, 0), 5.6, 0.0 if river_side < 0 else PI)

func draw_road_cell(tile_visuals: Node3D, col: int, row: int, center: Vector3) -> void:
	var links: Array[Vector2i] = []
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if game.territory.state_at(col + offset.x, row + offset.y) == "road":
			links.append(offset)
	var topology := road_topology(links)
	var asphalt := Color("777d80")
	var concrete := Color("b6b2a3")
	var markings := Color("e4e1d0")
	var half_road := 1.4
	# Each tile uses a topology-specific road surface. Turns and junctions
	# are assembled from the connected arms instead of covering the tile.
	if topology in ["corner", "tee", "cross"]:
		Art.box(tile_visuals, center + Vector3(0, 0.14, 0), Vector3(2.8, 0.08, 2.8), asphalt)
		for offset: Vector2i in links:
			var arm_center := center + Vector3(offset.x * 1.35, 0.14, offset.y * 1.35)
			var arm_size := Vector3(TerritoryGrid.CELL_SIZE * 0.5 + 0.7, 0.08, 2.8) if offset.x != 0 else Vector3(2.8, 0.08, TerritoryGrid.CELL_SIZE * 0.5 + 0.7)
			Art.box(tile_visuals, arm_center, arm_size, asphalt)
			# Sidewalks begin outside the central asphalt square. They never
			# cut diagonally through the intersection.
			if offset.x != 0:
				for side in [-1.0, 1.0]:
					Art.box(tile_visuals, center + Vector3(offset.x * 1.9, 0.16, side * 1.9), Vector3(1.0, 0.1, 1.0), concrete)
			else:
				for side in [-1.0, 1.0]:
					Art.box(tile_visuals, center + Vector3(side * 1.9, 0.16, offset.y * 1.9), Vector3(1.0, 0.1, 1.0), concrete)
			if topology in ["tee", "cross"] and not is_in_compact_road_square(col, row):
				# Only the junction cell owns its crossings. Neighbouring road
				# cells must not add a second STOP line at the same approach.
				# Crosswalks sit at the outer edge, leaving the centre clear.
				GroundRoadVisuals.junction_markings(tile_visuals, center, offset)
		# Four small corner pads connect the split sidewalk segments.
		for side_x in [-1.0, 1.0]:
			for side_z in [-1.0, 1.0]:
				Art.box(tile_visuals, center + Vector3(side_x * 1.9, 0.16, side_z * 1.9), Vector3(1.0, 0.1, 1.0), concrete)
		if topology in ["tee", "corner"]:
			for missing: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if missing in links:
					continue
				# Same 1.0 m walk as the straight roads, so the outer side of a bend or
				# tee is one continuous sidewalk instead of thin slivers and gaps.
				var cap_center := center + Vector3(missing.x * 1.9, 0.16, missing.y * 1.9)
				var cap_size := Vector3(1.0, 0.1, TerritoryGrid.CELL_SIZE) if missing.x != 0 else Vector3(TerritoryGrid.CELL_SIZE, 0.1, 1.0)
				Art.box(tile_visuals, cap_center, cap_size, concrete)
	elif topology == "dead_end":
		var direction: Vector2i = links[0] if not links.is_empty() else Vector2i.UP
		var segment_center := center + Vector3(direction.x * 0.5, 0.14, direction.y * 0.5)
		var segment_size := Vector3(3.8, 0.08, 2.8) if direction.x != 0 else Vector3(2.8, 0.08, 3.8)
		Art.box(tile_visuals, segment_center, segment_size, asphalt)
		for side in [-1.0, 1.0]:
			var walk_offset := Vector3(0, 0, side * 1.9) if direction.x != 0 else Vector3(side * 1.9, 0, 0)
			var walk_size := Vector3(3.8, 0.1, 1.0) if direction.x != 0 else Vector3(1.0, 0.1, 3.8)
			Art.box(tile_visuals, segment_center + walk_offset + Vector3(0, 0.02, 0), walk_size, concrete)
		var closed := -direction
		var end_cap_center := center + Vector3(closed.x * 1.9, 0.16, closed.y * 1.9)
		var end_cap_size := Vector3(1.0, 0.1, TerritoryGrid.CELL_SIZE) if closed.x != 0 else Vector3(TerritoryGrid.CELL_SIZE, 0.1, 1.0)
		Art.box(tile_visuals, end_cap_center, end_cap_size, concrete)
	elif Vector2i.LEFT in links or Vector2i.RIGHT in links:
		Art.box(tile_visuals, center + Vector3(0, 0.14, 0), Vector3(TerritoryGrid.CELL_SIZE - 0.04, 0.08, 2.8), asphalt)
		for side in [-1.0, 1.0]:
			Art.box(tile_visuals, center + Vector3(0, 0.16, side * 1.9), Vector3(TerritoryGrid.CELL_SIZE, 0.1, 1.0), concrete)
	else:
		Art.box(tile_visuals, center + Vector3(0, 0.14, 0), Vector3(2.8, 0.08, TerritoryGrid.CELL_SIZE - 0.04), asphalt)
		for side in [-1.0, 1.0]:
			Art.box(tile_visuals, center + Vector3(side * 1.9, 0.16, 0), Vector3(1.0, 0.1, TerritoryGrid.CELL_SIZE), concrete)
	if game.territory.is_bridge_road_cell(col, row):
		# Bridge rails use the same road cell and never add a second asphalt deck.
		# They sit outside the continuous sidewalks and stop at the dry approaches.
		for side in [-1.0, 1.0]:
			for post_x in [-2.1, 0.0, 2.1]:
				Art.box(tile_visuals, center + Vector3(post_x, 0.74, side * 2.34), Vector3(0.11, 1.12, 0.11), Color("6d7776"))
			for rail_height in [0.56, 0.96]:
				Art.box(tile_visuals, center + Vector3(0, rail_height, side * 2.34), Vector3(TerritoryGrid.CELL_SIZE, 0.10, 0.11), Color("74807f"))
	# Fresh expansion streets use broken centre markings; the dashes
	# continue into each arm of a bend and stop before crosswalks.
	for offset: Vector2i in links:
		# Junction arms already have their own crosswalk and STOP line.
		# Do not draw the old centre-marking fan there: in isometric view
		# it becomes a confusing white grid over the intersection.
		if topology not in ["tee", "cross"]:
			for dash in range(2):
				var distance := 0.65 + dash * 1.05
				var dash_center := center + Vector3(offset.x * distance, 0.205, offset.y * distance)
				var dash_size := Vector3(0.62, 0.018, 0.055) if offset.x != 0 else Vector3(0.055, 0.018, 0.62)
				Art.box(tile_visuals, dash_center, dash_size, markings)
	var bridge_zone: bool = near_bridge_zone(col, row)
	if topology in ["straight", "dead_end"] and posmod(col + row, 3) == 0 and not game.territory.is_river_column_cell(col, row) and not bridge_zone:
		# A lamp tucked behind a building lights nothing the player can see:
		# keep the pole but skip the costly ground light pool.
		if Vector2i.LEFT in links or Vector2i.RIGHT in links:
			var shadowed: bool = not game.territory.building_at(col, row + 1).is_empty() or not game.territory.building_at(col, row + 2).is_empty()
			Art.lamp(tile_visuals, center + Vector3(0, 0.2, 3.05), 6.2, 0.0, "night_glow", not shadowed)
		else:
			var shadowed_side: bool = not game.territory.building_at(col + 1, row).is_empty() or not game.territory.building_at(col + 2, row).is_empty()
			Art.lamp(tile_visuals, center + Vector3(3.05, 0.2, 0), 6.2, PI / 2, "night_glow", not shadowed_side)
	if junction_has_signal(topology) and not game.territory.is_river_column_cell(col, row) and not bridge_zone:
		var road_light := create_object(territory_visuals, "traffic_signal", "expansion_signal_%d_%d" % [col, row], center)
		var signal_model: Node = road_light.visual_root.get_child(0) if road_light.visual_root.get_child_count() > 0 else null
		if signal_model != null and signal_model.has_method("configure_signal_links"):
			signal_model.configure_signal_links(links)
		road_light.set_meta("expansion_intersection", true)
		road_light.set_meta("signal_offset", float((col + row) % 3) * 2.0)
		road_light.interaction_area.collision_layer = 0

# Wooden fence around the whole buildable map, like in the mini-games.
func make_boundary_fence() -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "BoundaryFence"
	var cell := TerritoryGrid.CELL_SIZE
	var low := TerritoryGrid.ORIGIN - Vector3(cell * 0.5, 0, cell * 0.5)
	var width := TerritoryGrid.WIDTH * cell
	var depth := TerritoryGrid.HEIGHT * cell
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("7a5636")
	wood.roughness = 1.0
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.3, 1.5, 0.3)
	post_mesh.material = wood
	var spacing := cell
	var post_positions: Array[Vector3] = []
	var sides := [
		[low, Vector3(1, 0, 0), width], [low + Vector3(0, 0, depth), Vector3(1, 0, 0), width],
		[low, Vector3(0, 0, 1), depth], [low + Vector3(width, 0, 0), Vector3(0, 0, 1), depth]]
	for side in sides:
		var origin: Vector3 = side[0]
		var direction: Vector3 = side[1]
		var length: float = side[2]
		var count := int(length / spacing)
		for i in range(count + 1):
			post_positions.append(origin + direction * minf(length, i * spacing) + Vector3(0, 0.75, 0))
		for rail_y in [0.55, 1.1]:
			var rail := MeshInstance3D.new()
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(length, 0.12, 0.12) if direction.x > 0.5 else Vector3(0.12, 0.12, length)
			rail.mesh = rail_mesh
			rail.material_override = wood
			rail.position = origin + direction * length * 0.5 + Vector3(0, rail_y, 0)
			root_node.add_child(rail)
	var posts := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = post_mesh
	multi.instance_count = post_positions.size()
	for i in range(post_positions.size()):
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, post_positions[i]))
	posts.multimesh = multi
	root_node.add_child(posts)
	return root_node

func redraw_territory() -> void:
	var signature_started_usec := Time.get_ticks_usec()
	var signature := territory_structure_signature_value()
	var building_state_signature := territory_building_state_signature_value()
	_add_profile_service_refresh_stage("territory_data_and_signature_ms", signature_started_usec)
	if signature == territory_signature:
		if building_state_signature != territory_building_state_signature:
			update_territory_building_states()
			territory_building_state_signature = building_state_signature
		return
	var rebuild_started_usec := Time.get_ticks_usec()
	territory_signature = signature
	territory_building_state_signature = building_state_signature
	territory_full_redraw_count += 1
	# Preview only in unexplored land. The actual bridge owns the channel from stage 11.
	if not game.territory.river_frontier_enabled:
		river_preview_col = TerritoryGrid.CITY_HALL_SITE.x + 3
		for row in game.territory.cells:
			river_preview_col = maxi(river_preview_col, maxi(row.rfind("road"), row.rfind("occupied")) + 1)
	sync_outer_river()
	clear_children(territory_visuals)
	if game.has_city_hall():
		for guide_name in ["CityHallSiteGuide", "CityHallSiteLabel"]:
			var guide := world.get_node_or_null(guide_name)
			if guide != null:
				guide.queue_free()
	var tile_visuals := Node3D.new()
	tile_visuals.name = "GridCells"
	territory_visuals.add_child(tile_visuals)
	if game.empty_city_mode:
		# Natural ground is one continuous surface. Cell borders are logical only;
		# drawing a box for every forest cell made the fresh map look like old lots.
		var ground := MeshInstance3D.new()
		var ground_mesh := PlaneMesh.new()
		ground_mesh.size = Vector2(TerritoryGrid.WIDTH * TerritoryGrid.CELL_SIZE, TerritoryGrid.HEIGHT * TerritoryGrid.CELL_SIZE)
		var ground_material := StandardMaterial3D.new()
		ground_material.albedo_color = Color("607e4c")
		ground_material.roughness = 1.0
		ground.mesh = ground_mesh
		ground.material_override = ground_material
		ground.position = TerritoryGrid.ORIGIN + Vector3((TerritoryGrid.WIDTH - 1) * TerritoryGrid.CELL_SIZE * 0.5, -0.015, (TerritoryGrid.HEIGHT - 1) * TerritoryGrid.CELL_SIZE * 0.5)
		tile_visuals.add_child(ground)
		tile_visuals.add_child(make_boundary_fence())
	# Старый квартал нарисован DistrictWorld исторически. Закрываем газоном удалённые сегменты, чтобы карта совпадала с сеткой.
	var row_range := range(TerritoryGrid.HEIGHT) if game.empty_city_mode else range(TerritoryGrid.EXPANSION_ROWS.x, TerritoryGrid.EXPANSION_ROWS.y + 1)
	var col_range := range(TerritoryGrid.WIDTH) if game.empty_city_mode else range(TerritoryGrid.EXPANSION_COLS.x, TerritoryGrid.EXPANSION_COLS.y + 1)
	if not game.empty_city_mode:
		for row in range(0, TerritoryGrid.EXPANSION_ROWS.x):
			for col in range(0, TerritoryGrid.EXPANSION_COLS.y + 1):
				var expected_road := (row % 3 == 0) or (col % 3 == 0 and row <= 18)
				if expected_road and game.territory.state_at(col, row) != "road":
					var legacy_center: Vector3 = game.territory.cell_world(col, row)
					Art.box(tile_visuals, legacy_center + Vector3(0, 0.28, 0), Vector3(TerritoryGrid.CELL_SIZE - 0.1, 0.18, TerritoryGrid.CELL_SIZE - 0.1), Color("91a66f"))
	var forest_points: Array = []
	for row in row_range:
		for col in col_range:
			if game.empty_city_mode and not game.territory.is_revealed(col, row):
				continue
			var state: String = game.territory.state_at(col, row)
			var center: Vector3 = game.territory.cell_world(col, row)
			if game.territory.is_river_column_cell(col, row):
				draw_riverfront_cell(tile_visuals, center, col, row)
			if game.territory.is_river_cell(col, row):
				continue
			if state == "forest":
				if forest_blocked(Vector2(center.x, center.z)):
					continue
				var hall_site: bool = col in range(TerritoryGrid.CITY_HALL_SITE.x, TerritoryGrid.CITY_HALL_SITE.x + 2) and row in range(TerritoryGrid.CITY_HALL_SITE.y, TerritoryGrid.CITY_HALL_SITE.y + 2)
				if game.empty_city_mode and not game.has_city_hall() and hall_site:
					continue
				# Forest cells deliberately use several deterministic variants so
				# the expansion reads as a natural edge rather than a repeated wall
				# of identical firs.  The coordinate seed keeps the look stable after
				# saving and loading.
				var forest_seed := absi(row * 53 + col * 17 + row * col)
				var forest_variant := forest_seed % 10
				var forest_rng := RandomNumberGenerator.new()
				forest_rng.seed = forest_seed
				var forest_center := center + Vector3(forest_rng.randf_range(-1.25, 1.25), 0.1, forest_rng.randf_range(-1.25, 1.25))
				var city_tone := 0.85 + float(forest_seed % 5) * 0.06
				var city_tint := Color(city_tone, city_tone, city_tone)
				if forest_variant < 4:
					forest_points.append({"kind": "spruce", "variant": forest_seed % 3, "pos": forest_center, "scale": 0.9 + float(forest_seed % 3) * 0.08, "tint": city_tint})
				elif forest_variant < 7:
					var kinds := ["broadleaf", "birch", "pine"]
					forest_points.append({"kind": kinds[forest_seed % 3], "variant": forest_seed % 3, "pos": forest_center, "scale": 0.85 + float(forest_seed % 4) * 0.08, "tint": city_tint})
				elif forest_variant < 9:
					forest_points.append({"kind": "bush", "variant": forest_seed % 3, "pos": forest_center + Vector3(-0.75, 0, 0.45), "scale": 0.9, "tint": city_tint})
					forest_points.append({"kind": "bush", "variant": (forest_seed + 1) % 3, "pos": forest_center + Vector3(0.65, 0, -0.5), "scale": 0.7, "tint": city_tint})
				# The remaining variant is an open clearing: grass remains visible
				# and the player can immediately read it as a future work site.
			elif state == "free":
				GroundRoadVisuals.cleared_tile(tile_visuals, center, col, row)
			elif state == "road":
				draw_road_cell(tile_visuals, col, row, center)
			draw_riverbank_edge(tile_visuals, center, col, row)
	for entry: Dictionary in game.territory.buildings:
		if not game.empty_city_mode and (entry.row < TerritoryGrid.EXPANSION_ROWS.x or entry.row > TerritoryGrid.EXPANSION_ROWS.y):
			continue
		if str(entry.get("type_id", "")) == "bridge":
			# The bridge is rendered by the same road-cell generator as every
			# connected street; a separate building scene would duplicate the deck.
			continue
		var position: Vector3 = game.territory.building_center(entry)
		var object := create_object(territory_visuals, entry.type_id, entry.instance_id, position)
		if Catalog.is_farm(str(entry.get("type_id", ""))):
			object.rotation.y = farm_building_road_rotation(entry)
		object.set_meta("grid_instance_id", entry.instance_id)
		# Apply the persisted collection before setting the visual level. setup()
		# already creates the default model, so assigning the field directly here
		# would leave the old art on screen after reload.
		object.set_meta("art_set", str(entry.get("art_set", "")))
		object.set_art_set(str(entry.get("art_set", "")))
		object.set_level(int(entry.get("level", 1)))
		object.set_ruined(game.is_ruined(entry.instance_id))
		object.set_neglect_percent(game.housing_neglect_percent(entry.instance_id))
		if bool(entry.get("shanty", false)) and not game.is_ruined(entry.instance_id):
			object.set_shanty(true)
		if entry.type_id == "elite_residence" and object.has_method("set_elite_arch_axis"):
			object.set_elite_arch_axis(str(entry.get("arch_axis", "")), int(entry.get("arch_offset", 0)))
		object.set_language(game.language)
		var record: Dictionary = entry.duplicate(true)
		record.position = position
		record.level = int(entry.get("level", 1))
		var base_color := quality_color(game.record_quality(record).score) if quality_mode else Color("91a66f")
		var footprint_w := int(entry.width)
		var footprint_h := int(entry.height)
		var footprint_has_road := false
		for dy in range(footprint_h):
			for dx in range(footprint_w):
				if game.territory.state_at(entry.col + dx, entry.row + dy) == "road":
					footprint_has_road = true
		# One continuous base prevents 2x2 buildings from showing a cross-shaped seam.
		if footprint_w * footprint_h > 1 and not footprint_has_road:
			Art.box(object, Vector3(0, 0.14, 0), Vector3(footprint_w * TerritoryGrid.CELL_SIZE - 0.2, 0.12, footprint_h * TerritoryGrid.CELL_SIZE - 0.2), base_color)
		else:
			for dy in range(footprint_h):
				for dx in range(footprint_w):
					if game.territory.state_at(entry.col + dx, entry.row + dy) == "road":
						continue
					var offset: Vector3 = game.territory.cell_world(entry.col + dx, entry.row + dy) - position
					Art.box(object, offset + Vector3(0, 0.14, 0), Vector3(TerritoryGrid.CELL_SIZE - 0.2, 0.12, TerritoryGrid.CELL_SIZE - 0.2), base_color)
		if quality_mode:
			add_neon_outline(tile_visuals, entry, position, base_color)
	RegionalFog.build_forest(tile_visuals, forest_points)
	Art.batch(tile_visuals)
	update_fog_overlay()
	rebuild_regional_forest()
	_add_profile_service_refresh_stage("territory_visual_rebuild_ms", rebuild_started_usec)

func add_neon_outline(object: Node3D, entry: Dictionary, position: Vector3, color: Color) -> void:
	# Glowing frame around the lot so each building's condition is readable at night.
	var first: Vector3 = game.territory.cell_world(entry.col, entry.row) - position
	var last: Vector3 = game.territory.cell_world(entry.col + int(entry.width) - 1, entry.row + int(entry.height) - 1) - position
	var half := TerritoryGrid.CELL_SIZE * 0.5 - 0.05
	var x0: float = minf(first.x, last.x) - half
	var x1: float = maxf(first.x, last.x) + half
	var z0: float = minf(first.z, last.z) - half
	var z1: float = maxf(first.z, last.z) + half
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color.lerp(Color.WHITE, 0.2)
	var thick := 0.32
	for spec in [[Vector3((x0 + x1) * 0.5, 0.7, z0), Vector3(x1 - x0, 0.3, thick)], [Vector3((x0 + x1) * 0.5, 0.7, z1), Vector3(x1 - x0, 0.3, thick)], [Vector3(x0, 0.7, (z0 + z1) * 0.5), Vector3(thick, 0.3, z1 - z0)], [Vector3(x1, 0.7, (z0 + z1) * 0.5), Vector3(thick, 0.3, z1 - z0)]]:
		var bar := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = spec[1]
		bar.mesh = mesh
		bar.material_override = material
		bar.position = position + spec[0]
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.set_meta("dynamic", true)
		object.add_child(bar)

func junction_has_signal(topology: String) -> bool:
	return topology in ["tee", "cross"]

func road_topology(links: Array[Vector2i]) -> String:
	var horizontal := Vector2i.LEFT in links or Vector2i.RIGHT in links
	var vertical := Vector2i.UP in links or Vector2i.DOWN in links
	if links.size() >= 4:
		return "cross"
	if links.size() == 3:
		return "tee"
	if links.size() == 2 and horizontal and vertical:
		return "corner"
	if links.size() == 1:
		return "dead_end"
	return "straight"

func territory_building_visual_size(entry: Dictionary) -> Vector2:
	return Vector2(float(entry.get("width", 1)) * TerritoryGrid.CELL_SIZE - 0.2,
		float(entry.get("height", 1)) * TerritoryGrid.CELL_SIZE - 0.2)

func farm_building_road_rotation(entry: Dictionary) -> float:
	var col := int(entry.get("col", 0))
	var row := int(entry.get("row", 0))
	var width := int(entry.get("width", 2))
	var height := int(entry.get("height", 2))
	# Farm façades are authored toward local +Z. Turn that façade toward the
	# shared access street instead of leaving doors facing another farm lot.
	for edge_row in range(row, row + height):
		if game.territory.state_at(col - 1, edge_row) == "road":
			return -PI / 2.0
		if game.territory.state_at(col + width, edge_row) == "road":
			return PI / 2.0
	for edge_col in range(col, col + width):
		if game.territory.state_at(edge_col, row + height) == "road":
			return 0.0
		if game.territory.state_at(edge_col, row - 1) == "road":
			return PI
	return 0.0

func set_camera_focus(point: Vector3) -> void:
	# Regional campuses live outside the 96x96 city grid; the camera must be
	# allowed to reach their reserved zones instead of snapping them back over
	# the city.
	focus_point = Vector3(clampf(point.x, -145, 175), 0, clampf(point.z, -145, 215))
	# Orthographic: distance does not change the picture, but a wide overview
	# needs the camera far enough back that the near ground is not clipped.
	camera.position = focus_point + Vector3(70, 88, 70) * maxf(1.0, camera.size / 90.0)
	camera.look_at(focus_point)

func focus_problem() -> void:
	close_sheet()
	var point := map_position(Vector3(-9, 0, 6)) if game.legacy_problem_available("leak") else Vector3(-14.4, 0, 0)
	set_camera_focus(point + Vector3(5, 0, 5))

func change_zoom(amount: float) -> void:
	camera.size = clampf(camera.size + amount, 45, 260)
	if placing_stop:
		update_preview()

func toggle_region_overview() -> void:
	if camera == null:
		return
	if not region_overview_active:
		region_overview_previous_size = camera.size
		region_overview_previous_focus = focus_point
		region_overview_active = true

		camera.size = 430.0
		set_camera_focus(Vector3(0, 0, 0))
		region_overview_button.text = "✕"
		rebuild_region_chips()
		update_layout()
	else:
		region_overview_active = false

		camera.size = clampf(region_overview_previous_size, 45.0, 260.0)
		set_camera_focus(region_overview_previous_focus)
		update_region_button_badge()
		region_chip_row.visible = false
		update_layout()
		if selection_kind == "region":
			close_sheet()

func open_region_goal() -> void:
	var action := region_next_action()
	if str(action.id) != "":
		open_region_sheet(str(action.id))

func rebuild_region_chips() -> void:
	for child in region_chip_row.get_children():
		child.queue_free()
	region_chip_row.visible = region_overview_active
	if not region_overview_active:
		update_side_notices()
		return
	var goal_action := region_next_action()
	region_goal_label.text = "➜ " + str(goal_action.text)
	region_goal_label.disabled = str(goal_action.id) == ""
	update_side_notices()
	for location_id: String in ExternalLocations.DEFINITIONS:
		if not region_unlocked(location_id):
			continue
		var total: int = game.external_locations.module_count(location_id)
		var done: int = game.external_locations.built_count(location_id)
		var warn := "⚠ " if game.external_locations.event_active(location_id) else ""
		var chip := button(region_chip_row, warn + "%s %d/%d" % [region_short_name(location_id), done, total], open_region_sheet.bind(location_id))
		chip.name = "RegionChip_%s" % location_id
		chip.custom_minimum_size = Vector2(0, 46)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_font_size_override("font_size", 12)
		chip.text = warn + "%s\n%d/%d" % [region_short_name(location_id), done, total]
		for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			var compact: StyleBox = chip.get_theme_stylebox(style_name).duplicate()
			compact.content_margin_left = 3
			compact.content_margin_right = 3
			chip.add_theme_stylebox_override(style_name, compact)

func region_next_action() -> Dictionary:
	var locations: ExternalLocations = game.external_locations
	var event_location := locations.active_event_location()
	if event_location != "":
		var info := region_event_summary(event_location)
		return {"id": event_location, "text": tr_text("%s — нажмите, чтобы решить (%d)", "%s — tap to fix (%d)") % [tr_text(str(info.title_ru), str(info.title_en)), ExternalLocations.EVENT_FIX_COST]}
	var next_stage := 999
	for location_id: String in ExternalLocations.DEFINITIONS:
		var short_name := region_short_name(location_id)
		if not locations.road_built(location_id):
			if game.campaign_stage >= locations.road_stage(location_id):
				return {"id": location_id, "text": tr_text("%s: нажмите — проложить дорогу за %d", "%s: tap to build the road for %d") % [short_name, ExternalLocations.ROAD_COST]}
			next_stage = mini(next_stage, locations.road_stage(location_id))
			continue
		for index in range(locations.module_count(location_id)):
			var state := locations.module_state(location_id, index, game.campaign_stage)
			var module: Dictionary = locations.module_def(location_id, index)
			if state == "available":
				return {"id": location_id, "text": tr_text("%s: нажмите — построить «%s» за %d (%s)", "%s: tap to build “%s” for %d (%s)") % [short_name, tr_text(str(module.title_ru), str(module.title_en)), game.region_module_cost(location_id, index), tr_text(str(module.gives_ru), str(module.gives_en))]}
			if state == "locked":
				next_stage = mini(next_stage, int(module.stage))
	return {"id": "", "text": tr_text("Следующие части откроются по мере роста города (этап %d)", "More parts open as the city grows (stage %d)") % next_stage}

func region_has_action() -> bool:
	return str(region_next_action().id) != ""

func show_region_celebration(location_id: String, title: String, detail: String, good := true) -> void:
	if region_banner == null:
		region_banner = PanelContainer.new()
		region_banner.name = "RegionBanner"
		region_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		region_banner.add_theme_stylebox_override("panel", style(Color("fff6df"), 22, Color("e0a93a")))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		region_banner.add_child(column)
		region_banner_title = label(28, column, "", true)
		region_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		region_banner_title.add_theme_color_override("font_color", Color("8a5a12"))
		region_banner_detail = label(18, column, "")
		region_banner_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		screen.add_child(region_banner)
	region_banner_title.text = ("★ " if good else "⚠ ") + title
	region_banner_detail.text = detail
	region_banner.add_theme_stylebox_override("panel", style(Color("fff6df") if good else Color("ffe9e4"), 22, Color("e0a93a") if good else Color("d9534f")))
	region_banner_title.add_theme_color_override("font_color", Color("8a5a12") if good else Color("a1352c"))
	var width := maxf(260.0, screen.size.x - safe_left - safe_right - 48.0)
	region_banner.custom_minimum_size = Vector2(width, 0)
	region_banner.size = Vector2(width, 0)
	region_banner.position = Vector2(safe_left + 24.0, screen.size.y * 0.16)
	region_banner.pivot_offset = Vector2(width * 0.5, 40)
	region_banner.show()
	region_banner.modulate.a = 0.0
	region_banner.scale = Vector2(0.8, 0.8)
	if region_banner_tween != null:
		region_banner_tween.kill()
	region_banner_tween = create_tween()
	region_banner_tween.set_parallel(true)
	region_banner_tween.tween_property(region_banner, "modulate:a", 1.0, 0.35)
	region_banner_tween.tween_property(region_banner, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	region_banner_tween.chain().tween_interval(4.5)
	region_banner_tween.chain().tween_property(region_banner, "modulate:a", 0.0, 0.8)
	region_banner_tween.chain().tween_callback(region_banner.hide)
	if good:
		audio.play("level_up", "Effects")
	if good and regional_campuses.has(location_id):
		spawn_celebration_burst((regional_campuses[location_id] as Node3D).position + Vector3(0, 6, 0))

func spawn_celebration_burst(position_value: Vector3) -> void:
	var burst := CPUParticles3D.new()
	burst.position = position_value
	burst.amount = 90
	burst.lifetime = 2.6
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.direction = Vector3.UP
	burst.spread = 70.0
	burst.initial_velocity_min = 12.0
	burst.initial_velocity_max = 24.0
	burst.gravity = Vector3(0, -12.0, 0)
	burst.scale_amount_min = 0.7
	burst.scale_amount_max = 1.6
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("ffd24a"), Color("ff6b5a"), Color("5ac8ff"), Color("8be36b")])
	gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.67, 1.0])
	burst.color_initial_ramp = gradient
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	burst.mesh = quad
	world.add_child(burst)
	burst.emitting = true
	get_tree().create_timer(4.0).timeout.connect(burst.queue_free)

func region_short_name(location_id: String) -> String:
	match location_id:
		"airport": return tr_text("Аэропорт", "Airport")
		"rail_depot": return tr_text("Депо", "Depot")
		"energy_complex": return tr_text("Энергия", "Energy")
		"farm_campus": return tr_text("Ферма", "Farm")
		"port": return tr_text("Порт", "Port")
	return location_id

func open_region_sheet(location_id: String) -> void:
	if not region_unlocked(location_id):
		return
	region_selected_id = location_id
	active_tab = "district"
	selection_kind = "region"
	selected = -1
	if camera != null and region_overview_active:
		camera.size = 150.0
		var position_value: Vector3 = ExternalLocations.DEFINITIONS[location_id].position
		set_camera_focus(position_value)
	refresh()

func region_error_text(result: String) -> String:
	match result:
		"money": return tr_text("Не хватает денег", "Not enough money")
		"locked": return tr_text("Ещё рано — продолжайте развивать город", "Not yet — keep growing the city")
		"needs_road": return tr_text("Сначала проложите дорогу", "Build the access road first")
		"needs_previous": return tr_text("Сначала постройте предыдущую часть", "Build the previous part first")
	return result

func build_region_sheet() -> void:
	action_height = 640
	var location_id := region_selected_id
	if not ExternalLocations.DEFINITIONS.has(location_id):
		close_sheet()
		return
	var definition: Dictionary = ExternalLocations.DEFINITIONS[location_id]
	header(tr_text(str(definition.title_ru), str(definition.title_en)), location_id)
	var locations: ExternalLocations = game.external_locations
	var intro := label(17, sheet_column, tr_text("Строится по частям: сначала дорога, затем четыре очереди. Каждая приносит городу пользу.", "Built in parts: first a road, then four phases. Each one benefits the city."))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if locations.event_active(location_id):
		var info := region_event_summary(location_id)
		var alert := label(19, sheet_column, "⚠ " + tr_text(str(info.title_ru), str(info.title_en)), true)
		alert.add_theme_color_override("font_color", Color("a1352c"))
		var effect := label(16, sheet_column, tr_text(str(info.effect_ru), str(info.effect_en)))
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var fix_button := button(sheet_column, tr_text(str(info.fix_ru), str(info.fix_en)) + " · %d" % ExternalLocations.EVENT_FIX_COST, func():
			var result: String = game.region_resolve_event(location_id)
			if result == "ok":
				show_short_notice(tr_text("Проблема решена, служба вернула %d монет за оперативность.", "Fixed! The crew refunded %d coins for the quick work.") % ExternalLocations.EVENT_FIX_REWARD, 4.0)
			else:
				show_short_notice(region_error_text(result), 3.0)
			sync_region_events()
			refresh_regional_campuses()
			rebuild_region_chips()
			refresh()
		, true)
		fix_button.name = "RegionEventFix"
		fix_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var road_stage_needed := locations.road_stage(location_id)
	if locations.road_built(location_id):
		label(19, sheet_column, tr_text("✔ Подъездная дорога построена", "✔ Access road built"), true)
		if locations.is_linked(location_id):
			var linked_line := label(17, sheet_column, tr_text("✔ Соединена с городом: доход и бонусы полные.", "✔ Linked to the city: full income and bonuses."))
			linked_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			var unlinked := label(17, sheet_column, tr_text("⚠ Нет связи с городом: доход и бонусы вдвое меньше. Проложите городские дороги до мигающего шлагбаума у конца дороги.", "⚠ Not linked to the city: income and bonuses are halved. Build city streets to the flashing barrier at the end of the road."))
			unlinked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			unlinked.add_theme_color_override("font_color", Color("a1642c"))
	else:
		var road_ready: bool = game.campaign_stage >= road_stage_needed
		var road_text := tr_text("Проложить дорогу · %d", "Build road · %d") % ExternalLocations.ROAD_COST
		if not road_ready:
			road_text = tr_text("Дорога откроется позже", "Road opens later")
		var road_button := button(sheet_column, road_text, func():
			var result: String = game.region_build_road(location_id)
			if result == "ok":
				show_region_celebration(location_id, tr_text("Дорога к локации готова!", "The road is ready!"), tr_text("Теперь можно строить части локации.", "You can now build the parts of this location."))
			else:
				show_short_notice(region_error_text(result), 3.0)
			refresh_regional_campuses()
			rebuild_region_chips()
			refresh()
		, road_ready)
		road_button.name = "RegionRoadButton"
		road_button.disabled = not road_ready
		road_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for index in range(locations.module_count(location_id)):
		var module: Dictionary = locations.module_def(location_id, index)
		var state := locations.module_state(location_id, index, game.campaign_stage)
		var title := tr_text(str(module.title_ru), str(module.title_en))
		var gives := tr_text(str(module.gives_ru), str(module.gives_en))
		var title_label := label(20, sheet_column, "%d. %s" % [index + 1, title], true)
		title_label.add_theme_color_override("font_color", Color("337b52") if state == "built" else INK)
		var gives_label := label(16, sheet_column, gives)
		gives_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if state == "built":
			label(16, sheet_column, tr_text("✔ Построено", "✔ Built"))
		elif state == "locked":
			label(16, sheet_column, tr_text("🔒 Откроется позже", "🔒 Opens later"))
		elif state == "needs_road":
			label(16, sheet_column, tr_text("Нужна дорога", "Needs a road"))
		elif state == "needs_previous":
			label(16, sheet_column, tr_text("Сначала предыдущая часть", "Previous part first"))
		else:
			var module_index := index
			var build_button := button(sheet_column, tr_text("Построить · %d", "Build · %d") % game.region_module_cost(location_id, index), func():
				var result: String = game.region_build_module(location_id, module_index)
				if result == "ok":
					show_region_celebration(location_id, tr_text("Открыто: %s", "Opened: %s") % title, gives)
				else:
					show_short_notice(region_error_text(result), 3.0)
				refresh_regional_campuses()
				rebuild_region_chips()
				refresh()
			, true)
			build_button.name = "RegionModule_%d" % index
			build_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if OS.is_debug_build():
		# Test builds only: finish the road and every part for free to inspect the location.
		var finish_button := button(sheet_column, tr_text("ТЕСТ: достроить всё бесплатно", "TEST: finish everything free"), func():
			locations.build_road(location_id)
			for part in range(locations.module_count(location_id)):
				locations.build_module(location_id, part)
			refresh_regional_campuses()
			rebuild_region_chips()
			refresh()
			open_region_sheet(location_id)
		)
		finish_button.name = "RegionDebugFinish"
	button(sheet_column, t("cancel"), close_sheet)

func handle_map_gesture(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() >= 2:
				pinching = true
				dragging = false
				drag_moved = true
				pinch_distance = _touch_distance()
				return
			if event.index == 0:
				dragging = true
				drag_moved = false
				drag_start = event.position
				drag_previous = event.position
		else:
			touch_points.erase(event.index)
			if pinching:
				if touch_points.size() < 2:
					pinching = false
					dragging = false
					drag_moved = true
					pinch_distance = 0.0
					if placing_stop:
						update_preview()
				return
			if event.index == 0 and dragging and not drag_moved:
				map_input(event)
			elif event.index == 0 and dragging and placing_stop:
				update_preview()
			if event.index == 0:
				dragging = false
		return
	if event is InputEventScreenDrag:
		if pinching:
			touch_points[event.index] = event.position
			var current_distance := _touch_distance()
			if pinch_distance > 0.0 and current_distance > 1.0:
				camera.size = clampf(camera.size * pinch_distance / current_distance, 45.0, 190.0)
			pinch_distance = current_distance
			return
		var motion := InputEventMouseMotion.new()
		motion.position = event.position
		_handle_mouse_gesture(motion)
		return
	# Android присылает исходное касание и эмулированную мышь. Карта обрабатывает один поток.
	if OS.has_feature("android"):
		return
	_handle_mouse_gesture(event)

func _touch_distance() -> float:
	if touch_points.size() < 2:
		return 0.0
	var points: Array = touch_points.values()
	return (points[0] as Vector2).distance_to(points[1])

func _handle_mouse_gesture(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			change_zoom(-5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 5)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				drag_moved = false
				drag_start = event.position
				drag_previous = event.position
			else:
				if dragging and not drag_moved:
					map_input(event)
				elif dragging and drag_moved and placing_stop:
					update_preview()
				dragging = false
	elif event is InputEventMouseMotion and dragging:
		if event.position.distance_to(drag_start) > 9 * render_scale:
			drag_moved = true
		if drag_moved:
			var plane := Plane(Vector3.UP, 0)
			var previous = plane.intersects_ray(camera.project_ray_origin(drag_previous / viewport_container.stretch_shrink), camera.project_ray_normal(drag_previous / viewport_container.stretch_shrink))
			var current = plane.intersects_ray(camera.project_ray_origin(event.position / viewport_container.stretch_shrink), camera.project_ray_normal(event.position / viewport_container.stretch_shrink))
			if previous != null and current != null:
				set_camera_focus(focus_point + previous - current)
		drag_previous = event.position
	elif event is InputEventMagnifyGesture:
		camera.size = clampf(camera.size / event.factor, 45, 190)
		if placing_stop:
			update_preview()

func forest_cell_near_tap(point: Vector2, around: Vector2i) -> Vector2i:
	var closest_cell := Vector2i(-1, -1)
	var closest_score := 1.0
	for row in range(around.y - 2, around.y + 3):
		for col in range(around.x - 2, around.x + 3):
			if game.territory.state_at(col, row) != "forest" or not game.territory.is_revealed(col, row):
				continue
			var forest_seed: int = absi(row * 53 + col * 17 + row * col)
			var forest_variant: int = forest_seed % 10
			var trees: Array[Dictionary] = []
			var forest_rng := RandomNumberGenerator.new()
			forest_rng.seed = forest_seed
			var forest_center: Vector3 = game.territory.cell_world(col, row) + Vector3(forest_rng.randf_range(-1.25, 1.25), 0.1, forest_rng.randf_range(-1.25, 1.25))
			if forest_variant < 4:
				trees.append({"offset": Vector3.ZERO, "size": 0.9 + float(forest_seed % 3) * 0.08, "pine": true})
			elif forest_variant < 7:
				trees.append({"offset": Vector3.ZERO, "size": 0.75 + float(forest_seed % 4) * 0.08, "pine": false})
			elif forest_variant < 9:
				trees.append({"offset": Vector3(-0.75, 0, 0.45), "size": 0.38, "pine": false})
				trees.append({"offset": Vector3(0.65, 0, -0.5), "size": 0.3, "pine": false})
			for tree: Dictionary in trees:
				var tree_size: float = float(tree.size)
				var tree_position: Vector3 = forest_center + tree.offset
				var base: Vector2 = camera.unproject_position(tree_position + Vector3(0, 0.6 * tree_size, 0))
				var top_height: float = 4.0 if bool(tree.pine) else 2.7
				var top: Vector2 = camera.unproject_position(tree_position + Vector3(0, top_height * tree_size, 0))
				var trunk: Vector2 = top - base
				var trunk_length_sq: float = maxf(trunk.length_squared(), 0.001)
				var along: float = clampf((point - base).dot(trunk) / trunk_length_sq, 0.0, 1.0)
				var nearest_on_trunk: Vector2 = base + trunk * along
				var canopy_radius: float = 1.15 if bool(tree.pine) else 0.8
				var radius_x: Vector2 = camera.unproject_position(tree_position + Vector3(canopy_radius * tree_size, 0.6 * tree_size, 0))
				var radius_z: Vector2 = camera.unproject_position(tree_position + Vector3(0, 0.6 * tree_size, canopy_radius * tree_size))
				var screen_radius: float = maxf(base.distance_to(radius_x), base.distance_to(radius_z)) + 10.0
				var score: float = point.distance_to(nearest_on_trunk) / maxf(screen_radius, 1.0)
				if score < closest_score:
					closest_score = score
					closest_cell = Vector2i(col, row)
	return closest_cell

func map_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton and not event is InputEventScreenTouch:
		return
	var point: Vector2 = event.position / viewport_container.stretch_shrink
	if placing_stop:
		var candidate_row := tapped_stop_candidate(point)
		if candidate_row >= 0:
			stop_preview_cell = stop_marker_cells[candidate_row]
			refresh()
		return
	for identifier in game.fires:
		# Fire markers are Node3D containers with an AnimatedSprite3D child.
		# Typing the container as Sprite3D aborted touch handling on a burning
		# building before its fire card could open.
		var marker: Node3D = fire_markers.get(identifier)
		if marker != null and marker.visible and camera.unproject_position(marker.position).distance_to(point) < 42.0 * render_scale / viewport_container.stretch_shrink:
			var fire_incident_id := str(marker.get_meta("incident_id", ""))
			var fire_building_id := str(marker.get_meta("building_id", ""))
			if not game.fires.has(fire_incident_id) or fire_incident_id != fire_building_id or not incident_building_exists(fire_building_id):
				continue
			selected_fire_id = fire_building_id
			select_problem("fire")
			return
	for problem_id in problem_markers:
		var problem_marker := problem_markers[problem_id] as Sprite3D
		if problem_marker != null and problem_marker.visible and camera.unproject_position(problem_marker.position).distance_to(point) < 40.0 * render_scale / viewport_container.stretch_shrink:
			var incident_id := str(problem_marker.get_meta("incident_id", ""))
			var building_id := str(problem_marker.get_meta("building_id", ""))
			var incident_type := str(problem_marker.get_meta("incident_type", ""))
			if not game.incidents.has(incident_id):
				continue
			var incident: Dictionary = game.incidents[incident_id]
			if str(incident.get("state", "new")) == "resolved" or str(incident.get("target_id", "")) != building_id or str(incident.get("type", "")) != incident_type or not incident_building_exists(building_id):
				continue
			selected_problem_id = incident_id
			game.accept_problem(selected_problem_id)
			selection_kind = "city_problem"
			selected = -1
			refresh()
			return
	if world_status_indicators != null:
		for harvest_key in world_status_indicators.indicators:
			if not str(harvest_key).begins_with("harvest:"):
				continue
			var harvest_sprite := world_status_indicators.indicators[harvest_key] as Sprite3D
			if harvest_sprite != null and is_instance_valid(harvest_sprite) and harvest_sprite.visible and camera.unproject_position(harvest_sprite.global_position).distance_to(point) < 46.0 * render_scale / viewport_container.stretch_shrink:
				collect_farm_building(str(harvest_key).trim_prefix("harvest:"))
				return
	for kind in ["leak", "signal"]:
		var fixed: bool = game.leak_fixed if kind == "leak" else game.signal_fixed
		var marker := world.get_node_or_null("LeakMarker" if kind == "leak" else "SignalMarker") as Node3D
		if marker != null and game.legacy_problem_available(kind) and not fixed and camera.unproject_position(marker.position).distance_to(point) < 36.0 * render_scale / viewport_container.stretch_shrink:
			select_problem(kind)
			return
	if selection_kind != "territory" and select_citizen_at(point):
		return
	if selection_kind != "territory" and select_vehicle_at(point):
		return
	if selection_kind not in ["territory", "stop_place"]:
		# A stopped bus or car can overlap the stop marker. Prefer its smaller
		# projected body; tapping beside it still opens the stop card.
		var tapped_stop := tapped_existing_stop(point)
		if tapped_stop >= 0:
			open_stop_card(tapped_stop)
			return
	if selection_kind != "territory" and select_projected_building(point):
		return
	var hit = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))
	if hit == null:
		if selection_kind not in ["", "territory", "stop_place"]:
			close_sheet()
		return
	var hit_col := roundi((hit.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE)
	var hit_row := roundi((hit.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE)
	if game.territory.in_bounds(hit_col, hit_row) and not game.territory.is_revealed(hit_col, hit_row):
		return
	if selection_kind == "territory":
		# The visible tile is centered on `cell_world`.  Ray intersections can
		# land a few floating point units either side of that center, so use the
		# nearest cell rather than the lower-left cell.
		var col := roundi((hit.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE)
		var row := roundi((hit.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE)
		if game.territory.in_bounds(col, row):
			var selected_cell := Vector2i(col, row)
			if territory_tool == "clear" and game.territory.state_at(selected_cell.x, selected_cell.y) == "forest":
				var visible_tree_cell := forest_cell_near_tap(point, selected_cell)
				if visible_tree_cell.x >= 0:
					selected_cell = visible_tree_cell
			var cell_state: String = game.territory.state_at(selected_cell.x, selected_cell.y)
			var hall_footprint := selected_cell.x in range(TerritoryGrid.CITY_HALL_SITE.x, TerritoryGrid.CITY_HALL_SITE.x + 2) and selected_cell.y in range(TerritoryGrid.CITY_HALL_SITE.y, TerritoryGrid.CITY_HALL_SITE.y + 2)
			if territory_tool == TerritoryGrid.CITY_HALL_TYPE and not game.has_city_hall() and hall_footprint and cell_state == "forest":
				open_land_cell(selected_cell)
				return
			var selectable: bool = cell_state == "forest" if territory_tool == "clear" else cell_state == "free"
			# В режиме размещения здание можно навести на лес, чтобы показать
			# контур участка и объяснить, что его сначала нужно расчистить.
			if territory_tool not in ["clear", "road"]:
				selectable = cell_state in ["forest", "free", "road"]
			if selectable:
				select_territory_cell(selected_cell)
		return
	var picked_col := roundi((hit.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE)
	var picked_row := roundi((hit.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE)
	if game.territory.in_bounds(picked_col, picked_row):
		var tapped_cell := Vector2i(picked_col, picked_row)
		var tapped_state: String = game.territory.state_at(picked_col, picked_row)
		if tapped_state in ["forest", "free"]:
			var visible_tree_cell := forest_cell_near_tap(point, tapped_cell)
			if visible_tree_cell.x >= 0:
				open_land_cell(visible_tree_cell)
				return
		if tapped_state == "road":
			return
		if tapped_state in ["forest", "free"]:
			open_land_cell(tapped_cell)
			return
	for kind in ["leak", "signal"]:
		var location := map_position(Vector3(-9, 0, 6)) if kind == "leak" else Vector3(-14.4, 0, 0)
		if game.legacy_problem_available(kind) and location.distance_to(hit) < 2.2:
			select_problem(kind)
			return
	# Pick the dedicated object volume so a tap on a roof still selects its plot.
	var ray_from: Vector3 = camera.project_ray_origin(point)
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_from + camera.project_ray_normal(point) * 240.0, 1)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var collider: Object = world.get_world_3d().direct_space_state.intersect_ray(query).get("collider")
	if collider is Area3D and collider.name == "InteractionArea":
		var object: Node = collider.get_parent()
		if object != null and object.name.begins_with("plot_"):
			select_plot(int(object.name.trim_prefix("plot_")))
			return
		if object != null and object.has_meta("grid_instance_id"):
			select_grid_house(str(object.get_meta("grid_instance_id")))
			return
	for i in range(24):
		var location := map_position(game.plot_position(i))
		if absf(location.x - hit.x) <= 4.6 and absf(location.z - hit.z) <= 4.6:
			select_plot(i)
			return
	var cell := Vector2i(roundi((hit.x - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE), roundi((hit.z - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE))
	var entry: Dictionary = game.territory.building_at(cell.x, cell.y)
	if not entry.is_empty() and not entry.has("legacy_plot"):
		select_grid_house(entry.instance_id)
		return
	if selection_kind not in ["", "territory", "stop_place"]:
		close_sheet()

func select_projected_building(point: Vector2) -> bool:
	var best_score := INF
	var legacy_hit := -1
	for index in range(game.buildings.size()):
		if game.buildings[index] == "empty":
			continue
		var center: Vector3 = map_position(game.plot_position(index))
		var corners := PackedVector2Array()
		# Keep the hit area slightly larger than the model.  This is especially
		# important for the foreshortened top and left edge plots on portrait
		# screens, where only part of a building may be visible.
		for offset in [Vector2(-8.0, -8.0), Vector2(8.0, -8.0), Vector2(8.0, 8.0), Vector2(-8.0, 8.0)]:
			corners.append(camera.unproject_position(center + Vector3(offset.x, 0.2, offset.y)))
		if Geometry2D.is_point_in_polygon(point, corners):
			var score: float = camera.unproject_position(center + Vector3(0, 0.2, 0)).distance_squared_to(point)
			if score < best_score:
				best_score = score
				legacy_hit = index
	if legacy_hit >= 0:
		select_plot(legacy_hit)
		return true
	var grid_hit: String = ""
	for entry: Dictionary in game.territory.buildings:
		if entry.has("legacy_plot"):
			continue
		var center: Vector3 = game.territory.building_center(entry)
		var half_x: float = float(entry.width) * TerritoryGrid.CELL_SIZE / 2 + 0.85
		var half_z: float = float(entry.height) * TerritoryGrid.CELL_SIZE / 2 + 0.85
		var corners := PackedVector2Array()
		for offset in [Vector2(-half_x, -half_z), Vector2(half_x, -half_z), Vector2(half_x, half_z), Vector2(-half_x, half_z)]:
			corners.append(camera.unproject_position(center + Vector3(offset.x, 0.2, offset.y)))
		if Geometry2D.is_point_in_polygon(point, corners):
			var score: float = camera.unproject_position(center + Vector3(0, 0.2, 0)).distance_squared_to(point)
			if score < best_score:
				best_score = score
				grid_hit = entry.instance_id
	if grid_hit != "":
		select_grid_house(grid_hit)
		return true
	return false

func select_citizen_at(point: Vector2) -> bool:
	if citizen_pool == null:
		return false
	var index: int = citizen_pool.pick(point, camera, 40.0 * render_scale / viewport_container.stretch_shrink)
	if index < 0:
		return false
	selected_citizen = index
	selection_kind = "citizen"
	selected = -1
	active_tab = "services"
	refresh()
	return true

func mood_colour(value: float) -> Color:
	# Red at 0, yellow in the middle, green at 100.
	var t := clampf(value / 100.0, 0.0, 1.0)
	if t < 0.5:
		return Color("d9372b").lerp(Color("f2c230"), t * 2.0)
	return Color("f2c230").lerp(Color("3ea35b"), (t - 0.5) * 2.0)

func build_citizen_sheet() -> void:
	action_height = 520
	if selected_citizen < 0 or selected_citizen >= citizen_pool.walkers.size():
		header(tr_text("Горожанин", "Citizen"))
		return
	var walker: Dictionary = citizen_pool.walkers[selected_citizen]
	var person := int(walker.get("person", selected_citizen % 20))
	header((CitizenPool.NAMES_RU if game.language == "ru" else CitizenPool.NAMES_EN)[person])
	var mood := clampi(roundi(float(walker.mood)), 0, 100)
	var emotion := 0 if mood >= 80 else (1 if mood >= 70 else (2 if mood >= 45 else 3))
	var home_id := str(walker.residence.get("instance_id", ""))
	if not game.active_problem_for(home_id, "disease").is_empty():
		emotion = 4
	elif not game.active_problem_for(home_id, "strike").is_empty():
		emotion = 3
	var feelings := [tr_text("В восторге", "Delighted"), tr_text("Всё хорошо", "Doing fine"), tr_text("Есть повод для тревоги", "Worried"), tr_text("Возмущение", "Angry"), tr_text("Нужен врач", "Feeling sick")]
	var portrait_row := hbox(sheet_column, 14)
	var portrait := TownArt.picture(portrait_row, TownArt.resident(person, emotion), clampf(screen.size.x * 0.39, 110, 195))
	portrait.name = "ResidentPortrait"
	var identity := VBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 9)
	portrait_row.add_child(identity)
	var role := label(17, identity, tr_text("Житель района", "District resident"), true)
	role.add_theme_color_override("font_color", Color("2168a1"))
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var mood_title := label(22, identity, feelings[emotion], true)
	mood_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var score := label(19, identity, tr_text("Настроение: %d%%", "Mood: %d%%") % mood, true)
	score.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := ProgressBar.new()
	bar.name = "CitizenMoodBar"
	bar.max_value = 100
	bar.value = mood
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = mood_colour(float(mood))
	fill.set_corner_radius_all(9)
	bar.add_theme_stylebox_override("fill", fill)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("c5e1f7")
	track.set_corner_radius_all(9)
	bar.add_theme_stylebox_override("background", track)
	identity.add_child(bar)
	var wishes: Array = walker.wishes
	if wishes.is_empty():
		if emotion < 2:
			label(18, sheet_column, tr_text("Мне здесь нравится!", "I love living here!"))
	else:
		label(18, sheet_column, tr_text("Чего хочет:", "Wants:"))
		for key in wishes:
			var line: String = game.happiness_label(str(key))
			if str(key) == "transit":
				match game.transit_issue(walker.residence):
					"no_stop": line = tr_text("Остановка рядом с домом", "A bus stop near home")
					"no_destination": line = tr_text("Автобус до кафе, магазина или работы", "A bus to cafes, shops or work")
					"late": line = tr_text("Чтобы автобус не опаздывал", "Buses that run on time")
			label(18, sheet_column, "• " + line)
	button(sheet_column, tr_text("Закрыть", "Close"), close_sheet).name = "CitizenClose"

func select_vehicle_at(point: Vector2) -> bool:
	var candidates: Array[Node3D] = [car, fire_car]
	for engine in fire_engine_nodes.values():
		if is_instance_valid(engine):
			candidates.append(engine)
	var police_node := world.get_node_or_null("PoliceVehicle") as Node3D
	if police_node != null:
		candidates.append(police_node)
	for vehicle: Dictionary in scenery.traffic_controller.vehicles:
		var node: Node3D = vehicle.node
		if node.visible:
			candidates.append(node)
	for delivery: Dictionary in logistics_vehicles:
		var delivery_node := delivery.get("object") as Node3D
		if delivery_node != null and is_instance_valid(delivery_node) and delivery_node.visible:
			candidates.append(delivery_node)
	for extra_node in extra_bus_nodes.values():
		if is_instance_valid(extra_node) and extra_node.visible:
			candidates.append(extra_node)
	var best: Node3D
	var best_distance := 44.0 * render_scale / viewport_container.stretch_shrink
	for node in candidates:
		if node == null or not is_instance_valid(node) or not node.visible:
			continue
		var distance := camera.unproject_position(node.global_position + Vector3(0, 0.9, 0)).distance_to(point)
		if distance < best_distance:
			best = node
			best_distance = distance
	if best == null:
		return false
	for extra_key in extra_bus_nodes.keys():
		if extra_bus_nodes[extra_key] == best:
			audio.play_vehicle_select("city_bus")
			transit_line = int(extra_key)
			transit_signature = ""
			open_transit()
			return true
	selected_vehicle_type = best.type_id
	selected_vehicle_id = str(best.instance_id)
	# Manual traffic control uses stable traffic IDs, not the scene node's
	# runtime instance ID. The mismatch made the card appear without an action.
	for traffic_vehicle: Dictionary in scenery.traffic_controller.vehicles:
		if traffic_vehicle.node == best:
			selected_vehicle_id = str(traffic_vehicle.get("id", best.instance_id))
			break
	for delivery: Dictionary in logistics_vehicles:
		if delivery.get("object") == best:
			selected_vehicle_id = str(delivery.get("id", best.instance_id))
			break
	audio.play_vehicle_select(str(best.type_id))
	if best.type_id == "fire_engine":
		for assignment: Dictionary in game.fire_assignments():
			if assignment.vehicle_id == best.instance_id and assignment.phase == "repair" and not bool(assignment.get("jam_cleared", false)):
				selected_fire_id = str(assignment.instance_id)
				selection_kind = "traffic_jam"
				selected = -1
				active_tab = "services"
				refresh()
				return true
	if best.type_id == "police_car":
		selection_kind = "police_vehicle"
		selected = -1
		active_tab = "services"
		refresh()
		return true
	selection_kind = "bus" if best.type_id == "city_bus" else "vehicle"
	selected = -1
	active_tab = "services"
	refresh()
	return true

func select_grid_house(identifier: String) -> void:
	if game.fires.has(identifier):
		selected_fire_id = identifier
		audio.play_building_select("house", game.is_ruined(identifier))
		select_problem("fire")
		return
	grid_selected_id = identifier
	selection_kind = "grid_house"
	selected = -1
	active_tab = "district"
	audio.play_building_select(str(game.territory.building_by_id(identifier).get("type_id", "")), game.is_ruined(identifier))
	refresh()

func select_plot(index: int) -> void:
	if index < 0 or index >= game.buildings.size():
		return
	if game.buildings[index] == "empty":
		open_catalog(index)
		return
	if game.fires.has("pine_district_legacy_%d" % index):
		selected_fire_id = "pine_district_legacy_%d" % index
		select_problem("fire")
		return
	selected = index
	selection_kind = "plot"
	active_tab = "build_tab" if game.buildings[index] == "empty" else "district"
	audio.play_building_select(game.buildings[index], game.is_ruined("pine_district_legacy_%d" % index))
	refresh()

func select_problem(kind: String) -> void:
	if kind in ["leak", "signal"] and not game.legacy_problem_available(kind):
		selection_kind = "district_status"
		selected = -1
		refresh()
		return
	selection_kind = kind
	selected = -1
	if kind == "fire" and not game.fires.has(selected_fire_id):
		selected_fire_id = game.fire_target()
	active_tab = "services"
	if audio != null and kind != "fire":
		audio.play_ui("tesla")
	refresh()

func open_food_access_catalog() -> void:
	active_tab = "build_tab"
	catalog_category = "commercial"
	catalog_screen_mode = "categories"
	selected_catalog_type = ""
	catalog_grid_target = Vector2i(-1, -1)
	selection_kind = "catalog"
	refresh()

func update_city_problem_visuals() -> void:
	var active_ids: Dictionary = {}
	for problem_id in game.incidents:
		var incident: Dictionary = game.incidents[problem_id]
		var kind := str(incident.get("type", ""))
		if kind not in ["leak", "supply", "electricity", "disease", "traffic_jam", "neglect", "strike"] or str(incident.get("state", "new")) == "resolved":
			traffic_problem_absent_since.erase(str(problem_id))
			continue
		var target_id := str(incident.get("target_id", ""))
		if not incident_building_exists(target_id):
			continue
		if kind == "traffic_jam":
			var jam_center := game.building_world_for_id(target_id)
			if not road_jam_here(jam_center):
				# Procedural demand used to create a building marker without a
				# visible stopped queue. Hide it immediately, then retire the stale
				# saved incident after the traffic scene has had time to initialize.
				if not traffic_problem_absent_since.has(str(problem_id)):
					traffic_problem_absent_since[str(problem_id)] = elapsed
				elif elapsed - float(traffic_problem_absent_since[str(problem_id)]) >= 3.0:
					game.resolve_problem(str(problem_id), "traffic_cleared")
				continue
			traffic_problem_absent_since.erase(str(problem_id))
		var marker := problem_markers.get(str(problem_id)) as Sprite3D
		if marker == null or not is_instance_valid(marker):
			marker = Sprite3D.new()
			marker.name = "CityProblem_" + str(problem_id)
			marker.pixel_size = 0.0252
			marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marker.no_depth_test = true
			marker.render_priority = 80
			world.add_child(marker)
			problem_markers[str(problem_id)] = marker
		if str(marker.get_meta("incident_type", "")) != kind:
			marker.texture = city_problem_marker_texture(kind)
		marker.set_meta("incident_id", str(problem_id))
		marker.set_meta("building_id", target_id)
		marker.set_meta("incident_type", kind)
		# Keep the badge clearly above even the tallest level-3 roof.
		marker.position = game.building_world_for_id(target_id) + Vector3(0, 7.0 + sin(elapsed * 2.4) * 0.14, 0)
		marker.modulate = Color.WHITE
		active_ids[str(problem_id)] = true
		if not notified_problem_ids.has(str(problem_id)):
			notified_problem_ids[str(problem_id)] = true
			fire_notice_left = 5.0
			notice_portrait.texture = TownArt.art(TownArt.ROLES.get(kind, kind))
			fire_notice_label.text = city_problem_notice(kind)
			fire_notice.show()
			if audio != null:
				audio.play("radio_call", "Effects", marker.position)
	for problem_id in problem_markers.keys():
		if not active_ids.has(str(problem_id)):
			var old_marker: Node = problem_markers[problem_id]
			if is_instance_valid(old_marker):
				old_marker.queue_free()
			problem_markers.erase(problem_id)

func city_problem_notice(kind: String) -> String:
	match kind:
		"leak": return tr_text("Диспетчер · Утечка у дома. Ремонтная бригада готова к вызову.", "Dispatch · Water leak at a home. A repair crew can be sent.")
		"supply": return tr_text("Диспетчер · Жителям не хватает продовольствия. Реагируйте сейчас: иначе упадут настроение и доход, затем начнутся болезни.", "Dispatch · Residents lack food. Act now: happiness and income will fall, followed by illness.")
		"electricity": return tr_text("Диспетчер · Перегрузка электросети у жилого дома. Нужна коммунальная бригада.", "Dispatch · A residential power fault needs a maintenance crew.")
		"disease": return tr_text("Диспетчер · В доме растёт заболеваемость. Нужна больница.", "Dispatch · Illness is rising in a home. A hospital is needed.")
		"traffic_jam": return tr_text("Диспетчер · Перегружена улица у жилого квартала. Полиция может помочь потоку.", "Dispatch · A street near housing is congested. Police can assist traffic.")
		"neglect": return tr_text("Диспетчер · Дом ветшает из-за низкого качества и отсутствия обслуживания.", "Dispatch · A home is deteriorating from poor conditions and overdue maintenance.")
		"strike": return tr_text("Диспетчер · Беспорядки у жилого дома. Полиция может восстановить порядок.", "Dispatch · Disorder near a home. Police can restore public order.")
	return ""

func select_tab(key: String) -> void:
	active_tab = key
	if key == "services":
		if not game.fires.is_empty():
			select_problem("fire")
		elif game.legacy_problem_available("leak"):
			select_problem("leak")
		elif game.legacy_problem_available("signal"):
			select_problem("signal")
		else:
			selection_kind = "district_status"
			selected = -1
			refresh()
		return
	if key == "build_tab":
		open_catalog(selected if selected >= 0 and game.buildings[selected] == "empty" else -1)
		return
	else:
		selection_kind = "district_status"
		selected = -1
	refresh()

func update_orders_badge() -> void:
	if orders_button == null:
		return
	orders_button.text = ""
	orders_button.tooltip_text = tr_text("Магазин за кристаллы", "Crystal shop")

# Crystal shop: collectible visual sets, not gameplay boosts.
const CRYSTAL_SHOP_CATALOG := [
	{"id": "house_set_01", "icon": "🏠", "ru": "Дома · набор «Семейный»", "en": "Homes · Family set", "ru_d": "Три визуальных варианта дома, по три уровня развития.", "en_d": "Three visual home variants, each with three upgrade levels.", "crystal_price": 60, "art_kind": "house"},
	{"id": "hotel_set_01", "icon": "🏨", "ru": "Гостиницы · набор «Премиум»", "en": "Hotels · Premium set", "ru_d": "Уникальный арт гостиницы с тремя уровнями развития.", "en_d": "Unique hotel art with three upgrade levels.", "crystal_price": 80, "art_kind": "hotel"},
	{"id": "business_set_01", "icon": "🏢", "ru": "Деловые центры · набор «Сити»", "en": "Business centers · City set", "ru_d": "Три визуальных варианта делового центра.", "en_d": "Three visual business-center variants.", "crystal_price": 90, "art_kind": "business"},
	{"id": "landscape_set_01", "icon": "🌳", "ru": "Озеленение · набор «Парк»", "en": "Landscaping · Park set", "ru_d": "Редкие деревья, клумбы и декоративные объекты.", "en_d": "Rare trees, flower beds and decorative objects.", "crystal_price": 35, "art_kind": "landscaping"},
]

# Crown-only offers are paid-money products. They never spend crystals.
const BOOST_CATALOG := [
	{"id": "income_day", "icon": "💰", "ru": "Доход ×2 · 24 ч", "en": "Income ×2 · 24 h", "ru_d": "Здания приносят вдвое больше денег сутки.", "en_d": "Buildings earn twice as much for a day.", "price": "$1.99", "crystal_price": 0, "seconds": 86400},
	{"id": "queue_day", "icon": "🏗️", "ru": "Вторая очередь · 24 ч", "en": "Second queue · 24 h", "ru_d": "Две стройки одновременно на сутки.", "en_d": "Two builds at once for a day.", "price": "$1.99", "crystal_price": 0, "seconds": 86400},
	{"id": "queue_forever", "icon": "🏗️", "ru": "Вторая очередь · навсегда", "en": "Second queue · forever", "ru_d": "Вторая бригада строителей — навсегда.", "en_d": "A second crew, permanently.", "price": "$4.99", "crystal_price": 0, "seconds": 0},
	{"id": "speed_day", "icon": "⏩", "ru": "Ускорение ×2 · 24 ч", "en": "Speed ×2 · 24 h", "ru_d": "Стройка идёт вдвое быстрее сутки.", "en_d": "Construction twice as fast for a day.", "price": "$1.99", "crystal_price": 0, "seconds": 86400},
	{"id": "fire_shield", "icon": "🔥", "ru": "Огнестойкость · 24 ч", "en": "Fireproofing · 24 h", "ru_d": "Пожар не сожжёт здание дотла, пока буст активен.", "en_d": "Fires cannot burn a building to the ground while active.", "price": "$1.99", "crystal_price": 0, "seconds": 86400},
]

func open_boosts_sheet() -> void:
	active_tab = "district"
	selection_kind = "boosts"
	selected = -1
	refresh()

func open_crystal_info() -> void:
	active_tab = "district"
	selection_kind = "crystal_info"
	selected = -1
	refresh()

func open_art_collection() -> void:
	active_tab = "district"
	selection_kind = "art_collection"
	selected = -1
	refresh()

func open_crystal_shop() -> void:
	active_tab = "build_tab"
	selection_kind = "crystal_shop"
	selected = -1
	refresh()

func boost_left_text(id: String) -> String:
	var left: int = game.boost_seconds_left(id)
	if left < 0:
		return tr_text("навсегда", "forever")
	var hours := left / 3600
	var minutes := (left % 3600) / 60
	return tr_text("осталось %d ч %d мин", "%d h %d min left") % [hours, minutes]

func buy_boost(id: String, seconds: int, crystal_price: int = 0) -> void:
	if crystal_price > 0:
		if game.crystals < crystal_price:
			show_short_notice(tr_text("Нужно %d кристаллов.", "Need %d crystals.") % crystal_price, 3.0)
			return
		game.crystals -= crystal_price
		game.grant_boost(id, seconds)
	else:
		if OS.is_debug_build():
			game.grant_boost(id, seconds)
		else:
			show_short_notice(tr_text("Покупки за реальные деньги подключаются отдельно.", "Real-money purchases will be connected separately."), 4.0)
			return
	if audio != null:
		audio.play_ui("success")
	refresh()

# Makes a bought set the default for new houses of its kind.
func activate_crystal_art(id: String) -> void:
	if game.activate_crystal_art(id):
		# The collection choice is the default for existing buildings that have
		# no explicit style yet. Explicit per-building choices stay untouched.
		var art_kind := ""
		for catalog_entry: Dictionary in CRYSTAL_SHOP_CATALOG:
			if str(catalog_entry.get("id", "")) == id:
				art_kind = str(catalog_entry.get("art_kind", ""))
				break
		if art_kind != "":
			for entry: Dictionary in game.territory.buildings:
				if str(entry.get("art_set", "")) != "":
					continue
				if art_kind == "house" and str(entry.get("type_id", "")) == "house":
					var building_id := str(entry.get("instance_id", ""))
					if game.set_building_art_set(building_id, id):
						var object := territory_visuals.get_node_or_null(NodePath(building_id))
						if object != null and object.has_method("set_art_set"):
							object.set_art_set(id)
			game.save_game_now()
		if audio != null:
			audio.play_ui("success")
		refresh()

func buy_crystal_art(id: String, price: int) -> void:
	if game.crystal_art_owned(id):
		return
	if game.crystals < price:
		show_short_notice(tr_text("Нужно %d кристаллов.", "Need %d crystals.") % price, 3.0)
		return
	if not game.unlock_crystal_art(id, price):
		return
	if audio != null:
		audio.play_ui("success")
	refresh()

func build_art_collection_sheet() -> void:
	action_height = 640
	header(tr_text("Коллекция оформления", "Art collection"), "crown")
	var intro := label(18, sheet_column, tr_text("Здесь хранятся купленные арт-сеты. Выбранный набор будет использоваться как оформление соответствующего типа здания.", "Purchased art sets are stored here. The selected set becomes the style for its building type."), true)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var any_owned := false
	for entry: Dictionary in CRYSTAL_SHOP_CATALOG:
		var id := str(entry.id)
		if not game.crystal_art_owned(id):
			continue
		any_owned = true
		var row := hbox(card(sheet_column, Color("f3effa")), 8)
		TownArt.picture(row, TownArt.art({"house_set_01":"house", "hotel_set_01":"business_tower", "business_set_01":"business_tower", "landscape_set_01":"park"}[id]), 46)
		var title := label(18, row, tr_text(str(entry.ru), str(entry.en)), true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var active := game.crystal_art_is_active(id)
		var choose := button(row, tr_text("Используется", "Active") if active else tr_text("Выбрать", "Use"), activate_crystal_art.bind(id), true)
		choose.disabled = active
	if not any_owned:
		label(18, sheet_column, tr_text("Коллекция пока пуста. Откройте первый арт-сет в магазине за кристаллы.", "Your collection is empty. Unlock an art set in the crystal shop."), true)
	button(sheet_column, tr_text("Магазин за кристаллы", "Crystal shop"), open_crystal_shop, true)
	button(sheet_column, tr_text("Закрыть", "Close"), close_sheet).name = "CloseArtCollection"

func build_crystal_info_sheet() -> void:
	action_height = 520
	header(tr_text("Кристаллы", "Crystals"), "crystal")
	var balance := label(28, sheet_column, tr_text("Баланс: %d ◆", "Balance: %d ◆") % game.crystals, true)
	balance.add_theme_color_override("font_color", Color("6b48a8"))
	var intro := label(18, sheet_column, tr_text("Кристаллы — редкая валюта города. Не тратьте их бездумно: они нужны для особых бустов, уникальных зданий и редких артов.", "Crystals are the city’s rare currency. Spend them carefully: they are used for special boosts, unique buildings and rare art."))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var uses := card(sheet_column, Color("f3effa"))
	var uses_column := VBoxContainer.new()
	uses.add_child(uses_column)
	label(20, uses_column, tr_text("На что их можно потратить", "What you can spend them on"), true)
	label(17, uses_column, tr_text("• арт-сеты зданий и гостиниц\\n• особые визуальные бусты и декор\\n• коллекционные наборы артов\\n• редкое озеленение и декоративные объекты", "• building and hotel art sets\\n• special visual collections and decor\\n• collectible art sets\\n• rare landscaping and decorations"))
	var shop := button(sheet_column, tr_text("Открыть магазин за кристаллы", "Open crystal shop"), open_crystal_shop, true)
	shop.name = "OpenCrystalShopFromInfo"
	if OS.is_debug_build():
		button(sheet_column, "Тест: добавить 200 ◆", func():
			game.add_crystals(200)
			game.save_game_now()
			refresh()
		).name = "DebugAddCrystalsFromCrystalInfo"
	button(sheet_column, tr_text("Моя коллекция оформления", "My art collection"), open_art_collection, true).name = "OpenArtCollectionFromInfo"
	button(sheet_column, tr_text("Закрыть", "Close"), close_sheet).name = "CloseCrystalInfo"

func build_crystal_shop_sheet() -> void:
	action_height = 640
	header(tr_text("Магазин за кристаллы", "Crystal shop"), "crystal")
	var balance := label(19, sheet_column, tr_text("Баланс: %d ◆", "Balance: %d ◆") % game.crystals, true)
	balance.add_theme_color_override("font_color", Color("6b48a8"))
	var intro := label(17, sheet_column, tr_text("Коллекционные арт-сеты для зданий и благоустройства. Они не ускоряют игру и не заменяют денежные бусты.", "Collectible art sets for buildings and landscaping. They do not speed up the game and never replace paid boosts."))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for entry: Dictionary in CRYSTAL_SHOP_CATALOG:
		var id := str(entry.id)
		var owned: bool = game.crystal_art_owned(id)
		var text := tr_text(str(entry.ru), str(entry.en))
		var detail := tr_text(str(entry.ru_d), str(entry.en_d))
		if owned:
			detail += " · " + tr_text("Открыто", "Owned")
		var card_box := card(sheet_column)
		var column := VBoxContainer.new()
		card_box.add_child(column)
		var heading := hbox(column, 8)
		TownArt.picture(heading, TownArt.art({"house_set_01":"house", "hotel_set_01":"business_tower", "business_set_01":"business_tower", "landscape_set_01":"park"}[id]), 52)
		var title := label(20, heading, text, true)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var description := label(16, column, detail)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var price := int(entry.get("crystal_price", 0))
		var active := game.crystal_art_is_active(id)
		var buy_text := tr_text("Используется", "Active") if active else (tr_text("Использовать", "Use") if owned else tr_text("Открыть · %d ◆", "Unlock · %d ◆") % price)
		var buy_action := activate_crystal_art.bind(id) if owned else buy_crystal_art.bind(id, price)
		var buy := button(column, buy_text, buy_action, true)
		buy.disabled = active or (not owned and game.crystals < price)
	button(sheet_column, tr_text("Закрыть магазин", "Close shop"), close_sheet).name = "CloseCrystalShop"

func build_boosts_sheet() -> void:
	action_height = 640
	header(tr_text("Бусты", "Boosts"), "crown")
	var intro := label(17, sheet_column, tr_text("Бусты в этой панели покупаются за реальные деньги. Кристаллы и арт-сеты находятся отдельно.", "Boosts here are purchased with real money. Crystals and art sets are separate."))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for entry: Dictionary in BOOST_CATALOG:
		var id := str(entry.id)
		var active: bool = game.boost_active(id)
		var forever: bool = int(entry.seconds) == 0
		var text := tr_text(str(entry.ru), str(entry.en))
		var detail := tr_text(str(entry.ru_d), str(entry.en_d))
		if active:
			detail += " · " + boost_left_text(id)
		var card_box := card(sheet_column)
		var column := VBoxContainer.new()
		card_box.add_child(column)
		var heading := hbox(column, 8)
		TownArt.picture(heading, TownArt.art({"queue_day":"build", "queue_forever":"architect", "speed_day":"energy", "fire_shield":"fire", "income_day":"coin"}[id]), 44)
		var boost_title := label(20, heading, text, true)
		boost_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boost_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var description := label(16, column, detail)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var crystal_price := int(entry.get("crystal_price", 0))
		var test_mode := OS.is_debug_build()
		var action_text := tr_text("Активен", "Active") if (active and forever) else (tr_text("Активировать · тест", "Activate · test") if test_mode else tr_text("Скоро · ", "Soon · ") + str(entry.price))
		var buy := button(column, action_text, buy_boost.bind(id, int(entry.seconds), crystal_price), not active)
		buy.disabled = (active and forever) or (not test_mode and crystal_price == 0)
	button(sheet_column, tr_text("Закрыть", "Close"), close_sheet).name = "CloseBoosts"

func open_orders_sheet() -> void:
	active_tab = "district"
	selection_kind = "orders"
	selected = -1
	refresh()

func open_catalog(target_plot: int = -1) -> void:
	active_tab = "build_tab"
	catalog_target_plot = target_plot if target_plot >= 0 and target_plot < game.buildings.size() and game.buildings[target_plot] == "empty" else -1
	catalog_category = "infrastructure" if game.empty_city_mode and not game.has_city_hall() else "residential"
	catalog_screen_mode = "categories"
	selected_catalog_type = ""
	catalog_grid_target = Vector2i(-1, -1)
	selection_kind = "catalog"
	selected = catalog_target_plot
	territory_cell = Vector2i(-1, -1)
	if catalog_target_plot >= 0:
		set_camera_focus(map_position(game.plot_position(catalog_target_plot)) + Vector3(6, 0, 6))
	else:
		set_camera_focus(game.territory.cell_world(12, 21) + Vector3(7, 0, 7))
	refresh()

func set_catalog_category(category: String) -> void:
	if category in CATALOG_CATEGORIES:
		catalog_category = category
		catalog_screen_mode = "items"
		refresh()

func return_to_catalog_categories() -> void:
	catalog_screen_mode = "categories"
	selected_catalog_type = ""
	selection_kind = "catalog"
	refresh()

func return_to_catalog_items() -> void:
	catalog_screen_mode = "items"
	selected_catalog_type = ""
	selection_kind = "catalog"
	refresh()

func close_sheet() -> void:
	placing_stop = false
	selection_kind = ""
	selected = -1
	catalog_grid_target = Vector2i(-1, -1)
	active_tab = "district"
	refresh()
	restore_hud_after_sheet()

# A full-screen building card hides the HUD. Re-apply the canonical top HUD
# state when it closes so buttons never inherit stale visibility or geometry
# from the card's layout pass (notably after opening City Hall).
func restore_hud_after_sheet() -> void:
	if screen == null or hud == null or hud_toggle_button == null:
		return
	hud_was_shown = false
	boosts_settle_frames = 0
	boosts_button.modulate.a = 1.0
	if not hud_collapsed:
		hud.visible = true
	hud_toggle_button.visible = true
	boosts_button.visible = not hud_collapsed
	region_overview_button.visible = true
	call_deferred("update_layout")
	call_deferred("normalize_hud_button_sizes")
	call_deferred("align_hud_toggle")

func open_land_cell(cell: Vector2i) -> void:
	territory_cell = cell
	selection_kind = "land_cell"
	selected = -1
	active_tab = "district"
	refresh()

func open_land_catalog(cell: Vector2i) -> void:
	active_tab = "build_tab"
	catalog_target_plot = -1
	catalog_grid_target = cell
	catalog_category = "landscaping"
	catalog_screen_mode = "items"
	territory_cell = cell
	selection_kind = "catalog"
	selected = -1
	refresh()

func clear_selected_land_cell() -> void:
	if territory_cell.x < 0 or game.territory.state_at(territory_cell.x, territory_cell.y) != "forest":
		return
	territory_tool = "clear"
	selection_kind = "territory"
	refresh()

func open_territory() -> void:
	selection_kind = "territory"
	selected = -1
	territory_tool = "clear"
	territory_cell = Vector2i(-1, -1)
	set_camera_focus(game.territory.cell_world(12, 21) + Vector3(7, 0, 7))
	refresh()
	log_territory_probe()

func log_territory_probe() -> void:
	if not OS.is_debug_build() or not OS.has_feature("android"):
		return
	var points: Dictionary = {}
	var physical := Vector2(DisplayServer.window_get_size()) / screen.size
	for cell in [Vector2i(12, 19), Vector2i(12, 20), Vector2i(12, 21), Vector2i(13, 21), Vector2i(14, 21), Vector2i(14, 22), Vector2i(15, 21), Vector2i(16, 21), Vector2i(15, 22), Vector2i(16, 22)]:
		var point: Vector2 = camera.unproject_position(game.territory.cell_world(cell.x, cell.y)) * viewport_container.stretch_shrink / render_scale * physical
		points["%d,%d" % [cell.x, cell.y]] = [roundi(point.x), roundi(point.y)]
	print("FMT_TERRITORY ", JSON.stringify({"points": points, "selected": str(territory_cell), "tool": territory_tool}))

func select_territory_cell(cell: Vector2i) -> void:
	var placement_type := service_type if territory_tool == "service" else territory_tool
	if placement_type not in ["clear", "road", ""] and not Catalog.is_landscaping(placement_type):
		cell = snap_placement_anchor(cell, placement_type)
	territory_cell = cell
	refresh()
	log_territory_probe()
	reveal_cell_above_sheet(cell, placement_type)

# The placement card covers the lower part of the screen. If the chosen lot ends
# up underneath it, slide the camera until the whole lot is visible above it.
func reveal_cell_above_sheet(cell: Vector2i, type_id: String) -> void:
	await get_tree().process_frame
	if selection_kind != "territory" or sheet == null or not sheet.visible or territory_cell != cell:
		return
	var footprint := Vector2i.ONE if type_id in ["clear", "road", ""] else Catalog.footprint_cells(type_id)
	var limit: float = sheet.position.y - 70.0
	for step in range(14):
		var corner: Vector3 = game.territory.cell_world(cell.x + footprint.x, cell.y + footprint.y)
		var ui_point: Vector2 = camera.unproject_position(corner) * viewport_container.stretch_shrink / render_scale
		if ui_point.y <= limit:
			return
		set_camera_focus(focus_point + Vector3(1, 0, 1).normalized() * 3.0)

func snap_placement_anchor(cell: Vector2i, type_id: String) -> Vector2i:
	var footprint := Catalog.footprint_cells(type_id)
	var first_aligned := Vector2i(-1, -1)
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var candidate := cell - Vector2i(dx, dy)
			if game.territory.lot_alignment_reason(candidate.x, candidate.y, footprint, type_id) != "":
				continue
			if first_aligned.x < 0:
				first_aligned = candidate
			if game.territory.placement_reason(candidate.x, candidate.y, type_id) == "":
				return candidate
	return first_aligned if first_aligned.x >= 0 else cell

func catalog_items_for(category: String) -> Array:
	var items: Array = CATALOG_ITEMS.get(category, [])
	if category not in ["agriculture", "leisure", "energy"] or not game.empty_city_mode:
		return items
	# Future farming buildings stay out of the catalogue until their chapter;
	# the stage briefing announces them immediately before they appear.
	return items.filter(func(type_id: String) -> bool: return game.campaign_stage >= Catalog.unlock_level(type_id))

func catalog_cost(type_id: String) -> int:
	if type_id == "clear":
		return 5
	if type_id == "road":
		return 12
	return Catalog.cost(type_id)

func catalog_icon(type_id: String) -> String:
	if type_id == "clear":
		return "res://assets/icons/catalog_clear.svg"
	if type_id == "road":
		return "res://assets/icons/catalog_road.svg"
	return Catalog.icon_path(type_id)

func catalog_size(type_id: String) -> String:
	if type_id in ["clear", "road"] or Catalog.is_landscaping(type_id):
		return t("catalog_footprint_small")
	if catalog_target_plot >= 0 and type_id in ["house", "cafe", "park"]:
		return t("catalog_footprint_legacy")
	return t("catalog_footprint_large")

func catalog_requirement(type_id: String) -> String:
	if type_id == "city_hall":
		return t("catalog_requirement_city_hall")
	if catalog_target_plot >= 0 and type_id in ["house", "cafe", "park"]:
		return t("catalog_requirement_legacy")
	if type_id == "clear":
		return t("catalog_requirement_clear")
	if type_id == "logistics_center":
		return t("catalog_requirement_logistics_center")
	if type_id == "warehouse":
		return t("catalog_requirement_warehouse")
	if type_id == "bridge":
		return tr_text("Первый мост — на отмеченном участке, дополнительные — на любом берегу с дорогой (через 3 клетки)", "First bridge on the marked site; extra bridges anywhere a road meets the bank (3+ cells apart)")
	if Catalog.is_farm(type_id):
		return tr_text("Участок 2×2 в открытой фермерской зоне за рекой", "A 2×2 lot in the unlocked farming zone across the river")
	if type_id == "road":
		return t("catalog_requirement_road")
	if Catalog.is_landscaping(type_id):
		return t("catalog_requirement_landscape")
	if type_id == "business_tower":
		return tr_text("Участок 2×2; требуется открытие по этапу и подключённая дорога.", "2×2 lot; requires its city stage to be unlocked and connected road access.")
	return t("catalog_requirement_house")

func catalog_item_unlocked(type_id: String) -> bool:
	if type_id == TerritoryGrid.CITY_HALL_TYPE:
		return game.empty_city_mode and not game.has_city_hall()
	if game.empty_city_mode and not game.has_city_hall() and type_id not in ["city_hall", "clear"]:
		return false
	if type_id in ["logistics_center", "warehouse"] and not game.logistics_building_allowed(type_id):
		return false
	if Catalog.is_farm(type_id) and not game.territory.bridge_built:
		return false
	return maxi(game.city_level(), game.campaign_stage) >= Catalog.unlock_level(type_id)

func catalog_entry_button(parent: Control, type_id: String) -> Button:
	var item := Button.new()
	item.name = "CatalogItem_" + type_id
	item.custom_minimum_size.y = 144 if type_id == "warehouse" else (128 if type_id == "logistics_center" else 96)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.disabled = not catalog_item_unlocked(type_id)
	item.add_theme_stylebox_override("normal", style(Color("ffffff"), 18, Color("99cff5")))
	item.add_theme_stylebox_override("hover", style(Color("d8ece3"), 5, Color("8eb7a1")))
	item.add_theme_stylebox_override("pressed", style(Color("c3e0d1"), 5, Color("6e9d83")))
	item.add_theme_stylebox_override("disabled", style(Color("e9e8e3"), 5, Color("d4d3cd")))
	item.add_theme_color_override("font_color", INK)
	item.add_theme_color_override("font_hover_color", INK)
	item.add_theme_color_override("font_pressed_color", INK)
	if not catalog_item_unlocked(type_id) and type_id == "warehouse" and game.logistics_center_entry().is_empty():
		item.tooltip_text = tr_text("Сначала постройте логистический центр", "Build a logistics center first")
	else:
		item.tooltip_text = tr_text("Сначала постройте городской центр", "Build City Hall first") if not catalog_item_unlocked(type_id) and game.empty_city_mode and not game.has_city_hall() else t(type_id)
	item.pressed.connect(func():
		if audio != null:
			audio.play_ui("select"))
	item.pressed.connect(select_catalog_item.bind(type_id), CONNECT_DEFERRED)
	var row := hbox(item, 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_top = 4
	row.offset_right = -10
	row.offset_bottom = -4
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image: Control
	if Catalog.TYPES.has(type_id):
		image = catalog_model_preview(type_id)
	else:
		var icon_image := TextureRect.new()
		icon_image.texture = TownArt.art("build") if type_id == "clear" else load(catalog_icon(type_id))
		icon_image.custom_minimum_size = Vector2(64, 64)
		icon_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image = icon_image
	image.custom_minimum_size = Vector2(84, 84)
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(image)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var name_label := label(18, info, t(type_id), true)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var requirement := label(13, info, t("catalog_requires") % catalog_requirement(type_id))
	requirement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	requirement.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	requirement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	requirement.custom_minimum_size.x = 10
	requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cost_label := label(17, row, t("catalog_price") % catalog_cost(type_id), true)
	cost_label.custom_minimum_size.x = 88
	cost_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not catalog_item_unlocked(type_id):
		var lock_text := t("catalog_locked") % Catalog.unlock_level(type_id)
		if type_id == "warehouse" and game.logistics_center_entry().is_empty():
			lock_text = tr_text("Нужен логистический центр", "Logistics center required")
		elif type_id == "warehouse" and game.logistics_warehouse_count() >= game.logistics_warehouse_limit():
			lock_text = tr_text("Лимит складов", "Warehouse limit")
		elif type_id == "logistics_center" and not game.logistics_center_entry().is_empty():
			lock_text = tr_text("Уже построен (один на город)", "Already built (one per city)")
		var lock_label := label(14, item, lock_text, true)
		lock_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		lock_label.add_theme_color_override("font_color", Color("986f48"))
		lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func catalog_model_preview(type_id: String) -> Control:
	var artwork := TownArt.art(type_id)
	if artwork != null:
		var picture := TextureRect.new()
		picture.name = "ModelPreview_" + type_id
		picture.texture = artwork
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return picture
	if catalog_category == "services" and selection_kind == "catalog" and DisplayServer.get_name().to_lower() == "headless":
		return catalog_service_icon_preview(type_id)
	if catalog_category == "services" and selection_kind == "catalog" and str(service_refresh_profile.get("mode", "")) != "baseline_full":
		return catalog_service_model_preview(type_id)
	return _create_catalog_model_preview(type_id)

func catalog_service_icon_preview(type_id: String) -> Control:
	var holder := Control.new()
	holder.name = "ModelPreview_" + type_id
	holder.custom_minimum_size = Vector2(68, 68)
	var image := TextureRect.new()
	image.name = "PreviewImage"
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.texture = load(Catalog.icon_path(type_id))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(image)
	return holder

func catalog_service_model_preview(type_id: String) -> Control:
	var holder := Control.new()
	holder.name = "ModelPreview_" + type_id
	holder.custom_minimum_size = Vector2(68, 68)
	var image := TextureRect.new()
	image.name = "PreviewImage"
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if catalog_service_preview_cache.has(type_id):
		image.texture = catalog_service_preview_cache[type_id]
	else:
		image.texture = load(Catalog.icon_path(type_id))
		catalog_service_preview_queue.append({"type_id": type_id, "holder": holder})
		if not catalog_service_preview_worker_running:
			call_deferred("_run_catalog_service_preview_queue")
	holder.add_child(image)
	return holder

func _run_catalog_service_preview_queue() -> void:
	if catalog_service_preview_worker_running:
		return
	catalog_service_preview_worker_running = true
	# Let the catalogue draw immediately with its 2D service icons before creating
	# any 3D subviewports. Build and snapshot one real model at a time afterwards.
	await get_tree().process_frame
	while not catalog_service_preview_queue.is_empty():
		var request: Dictionary = catalog_service_preview_queue.pop_front()
		var holder: Control = request.holder
		var type_id: String = str(request.type_id)
		if not is_instance_valid(holder) or not holder.is_inside_tree():
			continue
		var cached_preview := catalog_service_preview_cache.get(type_id) as Texture2D
		if cached_preview != null:
			var cached_image := holder.get_node_or_null("PreviewImage") as TextureRect
			if cached_image != null:
				cached_image.texture = cached_preview
			continue
		var viewport_container := _create_catalog_model_preview(type_id) as SubViewportContainer
		viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(viewport_container)
		await RenderingServer.frame_post_draw
		if is_instance_valid(holder) and is_instance_valid(viewport_container):
			var preview_viewport := viewport_container.get_child(0) as SubViewport
			if preview_viewport != null and preview_viewport.get_texture() != null:
				var snapshot := preview_viewport.get_texture().get_image()
				if snapshot != null and not snapshot.is_empty():
					var texture := ImageTexture.create_from_image(snapshot)
					catalog_service_preview_cache[type_id] = texture
					var preview_image := holder.get_node_or_null("PreviewImage") as TextureRect
					if preview_image != null:
						preview_image.texture = texture
					holder.remove_child(viewport_container)
					viewport_container.queue_free()
		await get_tree().process_frame
	catalog_service_preview_worker_running = false

func _create_catalog_model_preview(type_id: String) -> Control:
	var started_usec := Time.get_ticks_usec()
	var preview_box := SubViewportContainer.new()
	preview_box.name = "ModelPreview_" + type_id
	preview_box.stretch = true
	var preview_viewport := SubViewport.new()
	preview_viewport.size = Vector2i(128, 112)
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	preview_box.add_child(preview_viewport)
	var preview_world := Node3D.new()
	preview_world.name = "PreviewWorld"
	preview_viewport.add_child(preview_world)
	var preview_object := GameObjectScene.instantiate()
	preview_world.add_child(preview_object)
	preview_object.setup(type_id, "catalog_preview_" + type_id)
	preview_object.interaction_area.collision_layer = 0
	preview_object.rotation.y = -0.45
	var key_light := DirectionalLight3D.new()
	key_light.rotation = Vector3(deg_to_rad(-38), deg_to_rad(35), 0)
	key_light.light_energy = 1.25
	preview_world.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation = Vector3(deg_to_rad(-18), deg_to_rad(-145), 0)
	fill_light.light_energy = 0.4
	preview_world.add_child(fill_light)
	var camera_preview := Camera3D.new()
	camera_preview.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_preview.size = 20.0 if type_id in ["elite_residence", "business_tower"] else 13.2
	camera_preview.position = Vector3(12, 11, 14)
	camera_preview.look_at_from_position(camera_preview.position, Vector3(0, 2.0, 0), Vector3.UP)
	camera_preview.current = true
	preview_world.add_child(camera_preview)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0, 0, 0, 0)
	preview_world.add_child(environment)
	_add_profile_service_refresh_stage("catalog_preview_construction_ms", started_usec)
	return preview_box

func build_catalog_sheet() -> void:
	action_height = 0
	header(t("catalog_title"), "architect")
	label(18, sheet_column, tr_text("Этап %d · %s", "Stage %d · %s") % [game.campaign_stage, game.campaign_stage_title()])
	if catalog_screen_mode == "categories":
		label(17, sheet_column, tr_text("Выберите направление строительства", "Choose a construction category"))
		for category: String in CATALOG_CATEGORIES:
			var count := catalog_items_for(category).size()
			if category == "crystal_shop":
				count = BOOST_CATALOG.size()
			if count == 0:
				continue
			var category_action = open_crystal_shop if category == "crystal_shop" else set_catalog_category.bind(category)
			var category_button := flat_button(sheet_column, (tr_text("Магазин за кристаллы", "Crystal shop") if category == "crystal_shop" else t("category_" + category)) + "   ·   %d" % count, category_action, true)
			category_button.name = "CatalogCategory_" + category
			category_button.custom_minimum_size.y = 70
			category_button.icon = TownArt.art({"residential":"house","commercial":"cafe","crystal_shop":"crystal","infrastructure":"bridge","services":"police","leisure":"amusement_park","energy":"wind_turbine","landscaping":"park"}[category])
			category_button.expand_icon = true
			category_button.add_theme_constant_override("icon_max_width", 54)
			category_button.add_theme_font_size_override("font_size", 21)
			category_button.add_theme_stylebox_override("normal", style(Color("087fc9"), 18, Color("54c4ff")))
		button(sheet_column, t("cancel"), close_sheet)
		return
	var category_row := hbox(sheet_column)
	button(category_row, tr_text("← Категории", "← Categories"), return_to_catalog_categories)
	var category_heading := label(21, category_row, t("category_" + catalog_category), true)
	category_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if catalog_grid_target.x >= 0:
		label(15, sheet_column, tr_text("Место выберете на карте после подготовки объекта.", "Choose a map location after confirming the object."))
	var scroll := ScrollContainer.new()
	scroll.name = "CatalogItemsScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.scroll_deadzone = 10
	catalog_scroll = scroll
	scroll.gui_input.connect(_on_catalog_scroll_input)
	sheet_column.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "CatalogItems"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for type_id in catalog_items_for(catalog_category):
		catalog_entry_button(list, type_id)
	button(sheet_column, t("cancel"), close_sheet).name = "CancelCatalog"

func build_catalog_detail_sheet() -> void:
	action_height = 0
	var type_id := selected_catalog_type
	if type_id == "" or (not Catalog.TYPES.has(type_id) and type_id != "clear"):
		return_to_catalog_items()
		return
	var title_row := hbox(sheet_column)
	button(title_row, tr_text("← Назад", "← Back"), return_to_catalog_items)
	if TownArt.ROLES.has(type_id):
		TownArt.picture(title_row, TownArt.art(TownArt.ROLES[type_id]), 68)
	var title := label(24, title_row, t(type_id), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var preview_row := VBoxContainer.new()
	card(sheet_column, Color("e9f0ed")).add_child(preview_row)
	var model: Control
	if Catalog.TYPES.has(type_id):
		model = catalog_model_preview(type_id)
	else:
		var icon_preview := TextureRect.new()
		icon_preview.texture = TownArt.art("build") if type_id == "clear" else load(catalog_icon(type_id))
		icon_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		model = icon_preview
	var preview_size := minf(300, maxf(96, screen.size.x - safe_left - safe_right - 104))
	model.custom_minimum_size = Vector2(preview_size, preview_size)
	model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	model.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_row.add_child(model)
	var details_column := VBoxContainer.new()
	details_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_row.add_child(details_column)
	label(19, details_column, tr_text("Размер: %s", "Footprint: %s") % catalog_size(type_id), true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Catalog.TYPES.has(type_id):
		label(17, details_column, tr_text("Доход за цикл: %d", "Income per cycle: %d") % int(Catalog.TYPES[type_id].get("income", 0)))
	if type_id == "business_tower":
		label(17, details_column, tr_text("В доме — парковка, мини-сад и частная инфраструктура. Работы по авариям в крупных зданиях идут дольше.", "Includes parking, a mini-garden and private amenities. Incidents at larger buildings take longer to resolve.")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if type_id in ["logistics_center", "warehouse"]:
		label(17, details_column, building_effect(type_id, 1)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(16, sheet_column, t("catalog_requires") % catalog_requirement(type_id)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if catalog_grid_target.x >= 0:
		var placement_reason := catalog_target_reason(type_id)
		var status_label := label(18, sheet_column, tr_text("Выбранный участок подходит для строительства.", "The selected site is suitable for construction.") if placement_reason == "" else tr_text("Этот участок не подходит: %s", "This site is not suitable: %s") % placement_hint(placement_reason), true)
		status_label.name = "CatalogPlacementStatus"
		status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_label.add_theme_color_override("font_color", Color("337b52") if placement_reason == "" else Color("a34e3c"))
	label(22, sheet_column, t("catalog_price") % catalog_cost(type_id), true)
	var build_button := button(sheet_column, tr_text("Выбрать место строительства", "Choose construction location"), begin_catalog_placement.bind(type_id), true)
	build_button.custom_minimum_size.y = 72
	build_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_button.clip_text = true
	build_button.name = "PrepareCatalogPlacement"
	build_button.disabled = not catalog_item_unlocked(type_id) or game.budget < catalog_cost(type_id)
	button(sheet_column, t("cancel"), return_to_catalog_items)

func logistics_block_text() -> String:
	if game.logistics_center_entry().is_empty():
		return tr_text("Сначала постройте логистический центр.", "Build the logistics center first.")
	if game.logistics_warehouse_count() >= game.logistics_warehouse_limit():
		return tr_text("Лимит складов: %d. Улучшите логистический центр, чтобы построить ещё.", "Warehouse limit: %d. Upgrade the logistics center to build more.") % game.logistics_warehouse_limit()
	return tr_text("Склад слишком далеко от логистического центра. Стройте его у дороги, которая ведёт к центру, не дальше %d клеток по дороге.", "The warehouse is too far from the logistics center. Build it beside a road leading to the center, within %d road cells.") % game.logistics_center_range()

func catalog_target_reason(type_id: String) -> String:
	var cell := catalog_grid_target if type_id in ["clear", "road"] or Catalog.is_landscaping(type_id) else snap_placement_anchor(catalog_grid_target, type_id)
	if game.empty_city_mode and not game.has_city_hall() and type_id not in ["city_hall", "clear"]:
		return "city_hall_first"
	var reason: String = game.territory.placement_reason(cell.x, cell.y, type_id)
	if reason != "":
		return reason
	if type_id in ["logistics_center", "warehouse"] and not game.logistics_site_allowed(type_id, cell.x, cell.y):
		return "logistics_requirement"
	return "" if game.budget >= catalog_cost(type_id) else "budget"

func _input(event: InputEvent) -> void:
	# Карточки каталога являются кнопками и забирают GUI-события себе. Здесь
	# перехватываем только жест внутри списка, чтобы свайп по карточке тоже
	# прокручивал каталог, а короткое касание по-прежнему нажимало карточку.
	if selection_kind != "catalog" or catalog_scroll == null or not is_instance_valid(catalog_scroll) or not catalog_scroll.visible:
		return
	var point := Vector2.ZERO
	var pressed := false
	var released := false
	var moved := false
	if event is InputEventScreenTouch:
		point = event.position / viewport_container.stretch_shrink
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		point = event.position / viewport_container.stretch_shrink
		moved = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position / viewport_container.stretch_shrink
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		point = event.position / viewport_container.stretch_shrink
		moved = true
	else:
		return
	if not catalog_scroll.get_global_rect().has_point(point):
		return
	if pressed:
		catalog_scroll_dragging = true
		catalog_drag_start = point
		catalog_drag_last = point
		catalog_drag_moved = false
		return
	if moved and catalog_scroll_dragging:
		var dy := point.y - catalog_drag_last.y
		if absf(point.y - catalog_drag_start.y) > 8.0 * render_scale:
			catalog_drag_moved = true
		catalog_scroll.scroll_vertical = clampi(catalog_scroll.scroll_vertical - roundi(dy), 0, int(catalog_scroll.get_v_scroll_bar().max_value))
		get_viewport().set_input_as_handled()
		catalog_drag_last = point
		return
	if released:
		if catalog_drag_moved:
			get_viewport().set_input_as_handled()
		catalog_scroll_dragging = false
		catalog_drag_moved = false

func _on_catalog_scroll_input(event: InputEvent) -> void:
	if catalog_scroll == null:
		return
	if event is InputEventScreenTouch:
		catalog_scroll_dragging = event.pressed
		if event.pressed:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and catalog_scroll_dragging:
		catalog_scroll.scroll_vertical = clampi(catalog_scroll.scroll_vertical - roundi(event.relative.y), 0, int(catalog_scroll.get_v_scroll_bar().max_value))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		catalog_scroll_dragging = event.pressed
		return
	if event is InputEventMouseMotion and catalog_scroll_dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		catalog_scroll.scroll_vertical = clampi(catalog_scroll.scroll_vertical - roundi(event.relative.y), 0, int(catalog_scroll.get_v_scroll_bar().max_value))
		get_viewport().set_input_as_handled()

func build_land_cell_sheet() -> void:
	action_height = 235
	var state: String = game.territory.state_at(territory_cell.x, territory_cell.y)
	header(tr_text("Земля района", "District land"))
	label(20, sheet_column, tr_text("Участок · %s", "Plot · %s") % t(state))
	if state == "forest":
		label(18, sheet_column, tr_text("Расчищайте подсвеченные клетки рядом с подключённой дорогой. Далёкая расчистка не откроет место для строительства.", "Clear highlighted cells beside a connected road. Clearing distant forest will not create a buildable lot.")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var clear_button := button(sheet_column, tr_text("Расчистить участок · 5", "Clear tile · 5"), clear_selected_land_cell, true)
		clear_button.name = "ClearLandCell"
		clear_button.disabled = game.budget < 5 or game.construction_busy()
	else:
		label(18, sheet_column, tr_text("Выберите, как использовать свободное место.", "Choose how to use this free space."))
		button(sheet_column, tr_text("Открыть каталог строительства", "Open building catalog"), func():
			catalog_grid_target = territory_cell
			catalog_target_plot = -1
			catalog_screen_mode = "items"
			active_tab = "build_tab"
			catalog_category = "infrastructure" if game.empty_city_mode and not game.has_city_hall() else "residential"
			selection_kind = "catalog"
			refresh(), true).name = "BuildOnLandCell"
		button(sheet_column, tr_text("Благоустроить", "Landscaping"), open_land_catalog.bind(territory_cell), true).name = "LandscapeLandCell"
		button(sheet_column, tr_text("Построить службу", "Build a service"), func():
			open_service_catalog("fire_station", territory_cell)
			refresh(), true).name = "BuildServiceOnLandCell"
	button(sheet_column, t("cancel"), close_sheet).name = "CancelLandCell"

func build_road_piece_catalog() -> void:
	action_height = 250
	header(tr_text("Элемент дороги", "Road piece"))
	label(17, sheet_column, tr_text("Выберите тип узла. Направление подберётся по соединённым сторонам; зеркальное размещение запрещено.", "Choose a road piece. Orientation follows connected sides; mirrored placement is blocked." )).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for piece in [
		{"id": "straight", "ru": "Прямая", "en": "Straight"},
		{"id": "corner", "ru": "Поворот 90°", "en": "90° turn"},
		{"id": "tee", "ru": "Т‑перекрёсток", "en": "T-junction"},
		{"id": "cross", "ru": "Крестовой перекрёсток", "en": "Four-way junction"}
	]:
		var title := tr_text(str(piece.ru), str(piece.en))
		var item_button := button(sheet_column, title + (" ✓" if road_piece_type == piece.id else ""), choose_road_piece.bind(str(piece.id)), true)
		item_button.custom_minimum_size.y = 52
	button(sheet_column, t("cancel"), close_sheet).name = "CancelRoadPieceCatalog"

func select_catalog_item(type_id: String) -> void:
	if not catalog_items_for(catalog_category).has(type_id) or not catalog_item_unlocked(type_id):
		return
	selected_catalog_type = type_id
	selection_kind = "catalog_detail"
	refresh()

func begin_catalog_placement(type_id: String) -> void:
	if not catalog_item_unlocked(type_id):
		return
	territory_tool = type_id
	preview_kind = type_id
	selected = catalog_target_plot
	if catalog_target_plot >= 0 and type_id in ["house", "cafe", "park"]:
		selection_kind = "catalog_legacy_placement"
	else:
		catalog_target_plot = -1
		selected = -1
		territory_cell = TerritoryGrid.CITY_HALL_SITE if type_id == TerritoryGrid.CITY_HALL_TYPE else (catalog_grid_target if catalog_grid_target.x >= 0 else Vector2i(-1, -1))
		if territory_cell.x >= 0 and type_id != TerritoryGrid.CITY_HALL_TYPE and not Catalog.is_landscaping(type_id):
			territory_cell = snap_placement_anchor(territory_cell, type_id)
		selection_kind = "territory"
		if territory_cell.x < 0 and type_id not in ["fire_station", "police_station", "hospital", "depot", "bus_depot"]:
			set_camera_focus(game.territory.cell_world(12, 21) + Vector3(7, 0, 7))
	refresh()

func cancel_catalog_placement() -> void:
	selection_kind = "catalog"
	selected = catalog_target_plot
	territory_cell = catalog_grid_target if catalog_grid_target.x >= 0 else Vector2i(-1, -1)
	refresh()

func choose_road_piece(piece_type: String) -> void:
	road_piece_type = piece_type
	territory_tool = "road"
	selection_kind = "territory"
	refresh()

func build_legacy_catalog_placement_sheet() -> void:
	if selected < 0 or game.buildings[selected] != "empty":
		selection_kind = "catalog"
		build_catalog_sheet()
		return
	action_height = 330
	header(t("place_catalog_item") % t(preview_kind))
	var info_row := hbox(card(sheet_column, Color("eeefec")))
	var image := TextureRect.new()
	image.texture = TownArt.art(preview_kind)
	if image.texture == null:
		image.texture = load(catalog_icon(preview_kind))
	image.custom_minimum_size = Vector2(64, 64)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	info_row.add_child(image)
	var info := VBoxContainer.new()
	info_row.add_child(info)
	label(18, info, t("catalog_size") % catalog_size(preview_kind))
	label(16, info, t("catalog_requires") % catalog_requirement(preview_kind)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(22, sheet_column, t("catalog_price") % Catalog.cost(preview_kind), true)
	var confirm := button(sheet_column, t("build_confirm"), construct.bind(preview_kind), true)
	confirm.name = "ConfirmCatalogPlacement"
	confirm.disabled = game.budget < Catalog.cost(preview_kind)
	button(sheet_column, t("cancel"), cancel_catalog_placement).name = "CancelCatalogPlacement"

func build_territory_sheet() -> void:
	action_height = 300
	var selected_type := service_type if territory_tool == "service" else territory_tool
	header(t("place_catalog_item") % t(selected_type))
	var info_row := hbox(card(sheet_column, Color("eeefec")))
	var image := TextureRect.new()
	image.texture = TownArt.art(selected_type)
	if image.texture == null:
		image.texture = load(catalog_icon(selected_type))
	image.custom_minimum_size = Vector2(54, 54)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	info_row.add_child(image)
	var info := VBoxContainer.new()
	info_row.add_child(info)
	label(16, info, t("catalog_size") % catalog_size(selected_type))
	label(14, info, t("catalog_requires") % catalog_requirement(selected_type)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var reason := territory_reason()
	var status_text := t("cell_unselected")
	if territory_cell.x >= 0:
		var cell_state: String = game.territory.state_at(territory_cell.x, territory_cell.y)
		status_text = tr_text("Участок · %s", "Plot · %s") % (t("occupied_state") if cell_state == "occupied" else t(cell_state))
	var cell_status := label(15, sheet_column, status_text)
	cell_status.name = "TerrainCellStatus"
	var hint := label(16, sheet_column, placement_hint(reason))
	hint.name = "TerrainPlacementHint"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var confirm := button(sheet_column, t("catalog_price") % catalog_cost(selected_type), apply_territory_tool, true)
	confirm.name = "ConfirmTerritory"
	confirm.disabled = reason != ""
	button(sheet_column, t("cancel"), cancel_catalog_placement).name = "CancelTerritory"

func open_grid_road_card(cell: Vector2i) -> void:
	road_selected_cell = cell
	selection_kind = "grid_road"
	selected = -1
	active_tab = "district"
	refresh()

func build_road_sheet() -> void:
	action_height = 300
	header(t("road"))
	var reason: String = game.road_demolition_block_reason(road_selected_cell.x, road_selected_cell.y)
	if reason == "":
		var info := label(19, sheet_column, tr_text("Эту дорогу можно снести: все здания сохранят подъезд к ратуше. На её месте можно сделать газон, клумбу или дерево.", "This road can be demolished: every building keeps its access to the city hall. You can plant a lawn, flower bed or tree there."))
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button(sheet_column, t("demolish_road"), request_road_demolition, true).name = "DemolishRoadButton"
		return
	var message := tr_text("Дорогу нельзя снести сейчас.", "This road cannot be demolished right now.")
	if reason == "stop":
		message = tr_text("Здесь стоит автобусная остановка. Сначала уберите остановку.", "A bus stop stands here. Remove the stop first.")
	elif reason == "access":
		message = tr_text("Без этой дороги одно из зданий потеряет подъезд к ратуше. Сначала проложите объезд или снесите здание.", "Without this road one building would lose its access to the city hall. Build a bypass or demolish that building first.")
	elif reason == "route":
		message = tr_text("По дороге сейчас едет бригада, автобус или пожарная машина. Попробуйте позже.", "A crew, bus or fire engine is using this road. Try again later.")
	var blocked := label(19, sheet_column, message)
	blocked.name = "RoadDemolitionBlocked"
	blocked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func request_road_demolition() -> void:
	if not game.can_demolish_road(road_selected_cell.x, road_selected_cell.y):
		refresh()
		return
	var dialog := ConfirmationDialog.new()
	dialog.name = "RoadDemolitionConfirmation"
	dialog.theme = ui_theme
	dialog.title = t("demolish_confirm_title")
	# Короткое предупреждение оставляет место двум крупным кнопкам даже на
	# портретном экране. Детали шестисекундной работы уже показаны в карточке.
	dialog.dialog_text = t("road_confirm_body")
	dialog.ok_button_text = t("demolish_road")
	dialog.cancel_button_text = t("cancel")
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog.get_label().custom_minimum_size = Vector2(0, 72)
	dialog.get_ok_button().custom_minimum_size = Vector2(0, 64)
	dialog.get_cancel_button().custom_minimum_size = Vector2(0, 64)
	dialog.get_ok_button().add_theme_font_size_override("font_size", 19)
	dialog.get_cancel_button().add_theme_font_size_override("font_size", 19)
	dialog.confirmed.connect(func():
		if game.start_road_demolition(road_selected_cell.x, road_selected_cell.y):
			selection_kind = "construction_job"
			refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	var dialog_width := clampi(int(screen.size.x - safe_left - safe_right - 24), 300, 420)
	var dialog_height := clampi(int(screen.size.y * 0.25), 240, 300)
	popup_safe_dialog(dialog, Vector2i(dialog_width, dialog_height))

func handle_construction_finish(task: Dictionary) -> void:
	if selection_kind == "construction_job":
		close_sheet()
		return
	var kind := str(task.get("completed_kind", task.get("kind", "")))
	if kind in ["build_legacy", "upgrade_legacy"]:
		select_plot(int(task.get("index", -1)))
	elif kind == "build_grid":
		var entry: Dictionary = game.territory.building_at(int(task.get("col", -1)), int(task.get("row", -1)))
		if not entry.is_empty():
			select_grid_house(str(entry.instance_id))
		else:
			close_sheet()
	elif kind == "upgrade_grid":
		select_grid_house(str(task.get("identifier", "")))
	elif kind == "restore_grid":
		select_grid_house(str(task.get("identifier", "")))
	elif kind == "restore_legacy":
		select_plot(int(task.get("index", -1)))
	elif kind == "demolish_grid":
		open_catalog()
		catalog_category = "landscaping"
		refresh()
	elif kind == "demolish_legacy":
		open_catalog()
	elif kind == "road" or kind == "clear" or kind == "demolish_road" or kind == "departing":
		if kind == "clear":
			open_land_cell(Vector2i(int(task.get("col", -1)), int(task.get("row", -1))))
		else:
			open_catalog()
			catalog_category = "infrastructure"
			refresh()

func territory_reason() -> String:
	if territory_cell.x < 0:
		return "select"
	var selected_type := service_type if territory_tool == "service" else territory_tool
	if game.empty_city_mode and territory_tool not in ["clear", "road"] and not game.has_city_hall():
		if selected_type != TerritoryGrid.CITY_HALL_TYPE:
			return "city_hall_first"
		if territory_cell != TerritoryGrid.CITY_HALL_SITE:
			return "city_hall_site"
	if game.empty_city_mode and territory_tool == "road" and not game.has_city_hall():
		return "city_hall_first"
	if selected_type in ["logistics_center", "warehouse"] and not game.logistics_site_allowed(selected_type, territory_cell.x, territory_cell.y):
		return "logistics_requirement"
	var placement_kind := "landscaping" if Catalog.is_landscaping(selected_type) else selected_type
	var reason: String = game.territory.placement_reason(territory_cell.x, territory_cell.y, territory_tool if territory_tool in ["clear", "road"] else placement_kind)
	if reason != "":
		return reason
	if territory_tool == "road" and road_piece_type != "auto":
		var links: Array[Vector2i] = []
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if game.territory.state_at(territory_cell.x + offset.x, territory_cell.y + offset.y) == "road":
				links.append(offset)
		if links.size() >= 2 and road_topology(links) != road_piece_type:
			return tr_text("Выбранный элемент не совпадает с подключёнными сторонами дороги.", "This road piece does not match the connected sides.")
	if territory_tool not in ["clear", "road"] and maxi(game.city_level(), game.campaign_stage) < Catalog.unlock_level(selected_type):
		return "locked"
	var cost := catalog_cost(selected_type)
	return "" if game.budget >= cost else "budget"

func placement_hint(reason: String) -> String:
	match reason:
		"select": return tr_text("Начните у края существующей дороги.", "Start at an existing road edge.")
		"outside": return tr_text("Весь участок должен быть в области освоения.", "The whole footprint must fit the expansion area.")
		"misaligned": return tr_text("Участки выровнены по квартальной сетке от мэрии. Выберите подсвеченный лот целиком.", "Lots follow the City Hall block grid. Select a highlighted lot.")
		"city_hall_first": return tr_text("Сначала постройте городской центр на отмеченном месте.", "Build City Hall on the marked site first.")
		"city_hall_site": return tr_text("Городской центр строится только на отмеченном центральном участке.", "City Hall can only be built on the highlighted central site.")
		"not_forest": return tr_text("Здесь уже нет леса. Выберите зелёную клетку.", "No forest here. Select a green cell.")
		"farm_lot": return tr_text("Ферма строится на светящихся местах участка за рекой.", "Farm buildings go on the glowing plots of the farm across the river.")
		"clear_first": return tr_text("Сначала расчистите весь отмеченный участок.", "Clear the entire highlighted footprint first.")
		"bridge_site": return tr_text("Мост строится только на отмеченном участке через реку.", "The bridge can only be built on the highlighted river crossing.")
		"river": return tr_text("На воде можно разместить только мост.", "Only a bridge can be placed on water.")
		"across_river": return tr_text("Фермерские здания размещаются только в открытой зоне за рекой.", "Farm buildings can only be placed in the unlocked zone across the river.")
		"no_road": return tr_text("Нужна соседняя дорога, соединённая с городом.", "An adjacent road connected to the city is required.")
		"budget": return tr_text("Недостаточно средств.", "Not enough funds.")
		"locked": return tr_text("Это здание ещё не открыто.", "This building is still locked.")
		"logistics_requirement": return logistics_block_text()
	if territory_tool == "clear":
		return tr_text("Расчистка стоит 5. Для дома очистите все клетки его контура 2×2.", "Clear for 5. Clear all four cells in the 2×2 home footprint.")
	if territory_tool == "road":
		return tr_text("Дорога стоит 12 за клетку. Начните у существующей дороги; поворот можно сделать следующей клеткой.", "Road costs 12 per tile. Start beside an existing road; add a turn with the next tile.")
	var selected_type := service_type if territory_tool == "service" else territory_tool
	if Catalog.is_landscaping(selected_type):
		return t("catalog_requirement_landscape")
	return tr_text("Здание занимает участок %s и стоит %d. Разместите его рядом с соединённой дорогой.", "The building uses a %s lot and costs %d. Place it beside a connected road.") % [catalog_size(selected_type), catalog_cost(selected_type)]

func set_territory_tool(tool: String) -> void:
	territory_tool = tool
	refresh()

func set_service_type(type_id: String) -> void:
	service_type = type_id
	refresh()

func apply_territory_tool() -> void:
	if territory_cell.x < 0:
		return
	var selected_type := service_type if territory_tool == "service" else territory_tool
	var success := game.start_grid_clear(territory_cell.x, territory_cell.y) if territory_tool == "clear" else game.start_grid_road(territory_cell.x, territory_cell.y) if territory_tool == "road" else game.start_grid_construction(territory_cell.x, territory_cell.y, selected_type)
	if success:
		selection_kind = "construction_job"
		audio.play_construction(DistrictWorld.logical_position(game.territory.cell_world(territory_cell.x, territory_cell.y)), selected_type)
		refresh()
	else:
		audio.play_ui("deny")
		refresh()

func switch_language() -> void:
	game.language = "en" if game.language == "ru" else "ru"
	game.save_game()
	refresh()

func clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func refresh() -> void:
	if world == null or camera == null:
		return
	var service_catalog_request := service_catalog_refresh_pending and selection_kind == "catalog" and catalog_category == "services"
	service_catalog_refresh_pending = false
	var service_catalog_baseline_profile := service_catalog_request and service_catalog_baseline_profile_pending and OS.is_debug_build()
	if service_catalog_request and OS.is_debug_build():
		service_refresh_profile_active = true
		service_refresh_profile = {"mode": "baseline_full" if service_catalog_baseline_profile else "ui_only"}
		service_refresh_profile_start_usec = Time.get_ticks_usec()
	var refresh_stage_usec := Time.get_ticks_usec()
	ensure_legacy_visuals()
	var current_quality: float = game.district_quality()
	if last_quality >= 0 and not is_equal_approx(current_quality, last_quality):
		quality_trend = "↑" if current_quality > last_quality else "↓"
	last_quality = current_quality
	state_button.text = tr_text("Район", "District")
	state_button.add_theme_stylebox_override("normal", style(Color("d6eafa") if quality_mode else PAPER))
	update_orders_badge()
	quality_legend.visible = quality_mode
	for i in range(5):
		quality_legend.find_child("Band%d" % i, true, false).text = "● " + QUALITY_NAMES[0 if game.language == "ru" else 1][i]
	redraw_transit()
	stats.text = t("stats") % [format_budget_display(game.budget), game.population(), game.happiness(), format_budget_display(game.net_income())]
	stats.visible = false
	district_label.text = t("district_name")
	budget_label.text = format_budget_display(game.budget)
	var font := budget_label.get_theme_font("font")
	var font_size := 19
	var room := maxf(49.0, budget_label.size.x)
	while font_size > 9 and font.get_string_size(budget_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	budget_label.add_theme_font_size_override("font_size", font_size)
	# Keep the compact top card readable on S21+; the full rating label remains
	# available in the District sheet.
	# Same number as the tap-report: the residents' average, not the legacy score.
	var mood_now := game.campaign_mood()
	rating_label.text = "%d" % mood_now
	rating_label.add_theme_color_override("font_color", Color("2e9b3a") if mood_now >= 60 else (Color("c98a12") if mood_now >= 35 else Color("c6382c")))
	rating_label.tooltip_text = tr_text("Радость жителей", "Resident happiness")
	language_button.text = "EN" if game.language == "ru" else "RU"
	# Completion feedback is independent of the district sheet.
	if game.completed and not completion_observed:
		completion_left = 3.5
	completion_observed = game.completed
	if not game.completed:
		completion_left = 0
	var leak_active := game.legacy_problem_available("leak")
	var signal_active := game.legacy_problem_available("signal")
	var mission_symbol := "star" if game.completed else ("drop" if leak_active else ("hammer" if signal_active else "pin"))
	mission_icon.texture = load("res://assets/icons/ui_" + mission_symbol + ".svg")
	if game.empty_city_mode:
		var goal := campaign_goal_text(game.campaign_stage)
		var need := game.campaign_crystal_need()
		if need > 0 and game.crystals < need and game.campaign_stage_goal_met():
			goal = tr_text("Нужно ещё %d ◆ из мини-игр", "Earn %d more ◆ in mini games") % (need - game.crystals)
		objective.text = tr_text("Этап %d", "Stage %d") % game.campaign_stage
		if need > 0:
			objective.text += tr_text("  ·  Кристаллы %d/%d", "  ·  Crystals %d/%d") % [game.crystals, need]
		objective.text += "\n" + goal
		objective.add_theme_font_size_override("font_size", 16)
		objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		objective.size_flags_vertical = Control.SIZE_EXPAND_FILL
		objective.get_parent().get_node("MissionCounter").text = format_duration(game.campaign_elapsed_seconds)
		progress_bar.max_value = 1.0
		progress_bar.value = game.campaign_total_progress()
		mission_icon.texture = TownArt.art("star")
	else:
		var completed_steps := int(not leak_active) + int(not signal_active) + int(game.buildings.has("cafe") or game.buildings.has("park"))
		objective.text = (tr_text("Режим развития · улучшайте город и внешние зоны", "Development mode · improve the city and regional zones") if game.post_campaign_available() else t("mission_done")) if game.completed else (t("mission_water") if leak_active else (t("mission_signal") if signal_active else t("mission_build")))
		objective.get_parent().get_node("MissionCounter").text = "%d / 3" % completed_steps
		progress_bar.max_value = 3
		progress_bar.value = completed_steps
	if service_catalog_request:
		_profile_service_refresh_stage("common_ui", refresh_stage_usec)
		if not service_catalog_baseline_profile:
			var ui_only_started := Time.get_ticks_usec()
			redraw_transit()
			_profile_service_refresh_stage("transit_overlay", ui_only_started)
			var sheet_started := Time.get_ticks_usec()
			build_sheet()
			_profile_service_refresh_stage("service_sheet", sheet_started)
			var preview_started := Time.get_ticks_usec()
			update_preview()
			_profile_service_refresh_stage("preview_and_highlights", preview_started)
			var layout_started := Time.get_ticks_usec()
			update_layout()
			update_campaign_completion()
			update_campaign_intro()
			_profile_service_refresh_stage("layout_and_completion", layout_started)
			_finish_service_refresh_profile()
			return
	refresh_stage_usec = Time.get_ticks_usec()
	var transit_started := refresh_stage_usec
	redraw_plots()
	_profile_service_refresh_stage("plots_and_territory", transit_started)
	var traffic_started := Time.get_ticks_usec()
	sync_city_traffic()
	_profile_service_refresh_stage("configure_city_traffic", traffic_started)
	var logistics_started := Time.get_ticks_usec()
	redraw_logistics_vehicles()
	_profile_service_refresh_stage("logistics_visuals", logistics_started)
	var world_state_started := Time.get_ticks_usec()
	update_fire_visuals()
	scenery.traffic_controller.signal_fixed = game.signal_fixed
	scenery.traffic_controller.update_lights()
	if leak_effect != null and is_instance_valid(leak_effect):
		leak_effect.visible = game.legacy_problem_available("leak")
	var leak_marker := world.get_node_or_null("LeakMarker") as Node3D
	if leak_marker != null:
		leak_marker.visible = game.legacy_problem_available("leak")
	var signal_marker := world.get_node_or_null("SignalMarker") as Node3D
	if signal_marker != null:
		signal_marker.visible = game.legacy_problem_available("signal")
	_profile_service_refresh_stage("world_state_and_effects", world_state_started)
	var sheet_started := Time.get_ticks_usec()
	build_sheet()
	_profile_service_refresh_stage("build_sheet", sheet_started)
	var preview_started := Time.get_ticks_usec()
	update_preview()
	_profile_service_refresh_stage("preview_and_highlights", preview_started)
	var layout_started := Time.get_ticks_usec()
	sync_construction_site()
	update_layout()
	update_campaign_completion()
	update_campaign_intro()
	_profile_service_refresh_stage("construction_layout_and_completion", layout_started)
	if service_catalog_baseline_profile:
		service_catalog_baseline_profile_pending = false
	if service_catalog_request:
		_finish_service_refresh_profile()

func _profile_service_refresh_stage(stage_name: String, started_usec: int) -> void:
	if not service_refresh_profile_active:
		return
	service_refresh_profile[stage_name] = float(Time.get_ticks_usec() - started_usec) / 1000.0

func _add_profile_service_refresh_stage(stage_name: String, started_usec: int) -> void:
	if not service_refresh_profile_active:
		return
	var elapsed_ms := float(Time.get_ticks_usec() - started_usec) / 1000.0
	service_refresh_profile[stage_name] = float(service_refresh_profile.get(stage_name, 0.0)) + elapsed_ms

func _finish_service_refresh_profile() -> void:
	if not service_refresh_profile_active:
		return
	service_refresh_profile["refresh_cpu_ms"] = float(Time.get_ticks_usec() - service_refresh_profile_start_usec) / 1000.0
	var payload := service_refresh_profile.duplicate(true)
	service_refresh_profile_active = false
	if DisplayServer.get_name().to_lower() == "headless":
		print("FMT_SERVICE_REFRESH_BREAKDOWN " + JSON.stringify(payload))
	else:
		RenderingServer.frame_post_draw.connect(_emit_service_refresh_after_frame.bind(payload, service_refresh_profile_start_usec), CONNECT_ONE_SHOT)

func _emit_service_refresh_after_frame(payload: Dictionary, started_usec: int) -> void:
	payload["first_frame_ms"] = float(Time.get_ticks_usec() - started_usec) / 1000.0
	print("FMT_SERVICE_REFRESH_BREAKDOWN " + JSON.stringify(payload))

func goal_with_progress(towers: int, mood: int) -> String:
	var have_towers: int = game.campaign_population_count("business_tower")
	var have_mood: int = game.campaign_mood()
	return tr_text("Башни %d/%d · радость %d/%d", "Towers %d/%d · happiness %d/%d") % [have_towers, towers, have_mood, mood]

func campaign_goal_text(stage: int) -> String:
	match stage:
		1:
			var missing_ru: Array[String] = []
			var missing_en: Array[String] = []
			if not game.has_city_hall():
				missing_ru.append("мэрию")
				missing_en.append("City Hall")
			if game.district_house_count() < 1:
				missing_ru.append("дом")
				missing_en.append("a home")
			if game.campaign_population_count("fire_station") + game.campaign_population_count("depot") < 1:
				missing_ru.append("пожарную службу или дом рабочих")
				missing_en.append("a fire service or workers depot")
			if missing_ru.is_empty():
				return tr_text("всё построено — завершите этап", "everything is built — finish the stage")
			return tr_text("постройте " + ", ".join(missing_ru), "build " + ", ".join(missing_en))
		2: return tr_text("3 дома, кафе или парк и улучшите один дом", "3 homes, a café or park, and upgrade one home")
		3: return tr_text("5 домов, 2 службы и дом 3-го уровня", "5 homes, 2 services and a level-3 home")
		4: return tr_text("постройте элитный дом на участке 2×2", "build an elite residence on a 2×2 lot")
		5: return tr_text("постройте первую деловую башню", "build the first business tower")
		6: return tr_text("постройте 2 башни, 2 резиденции, логистический центр и склад", "build 2 towers, 2 residences, a logistics center and a warehouse")
		7: return goal_with_progress(3, 65)
		8: return goal_with_progress(4, 72)
		9: return goal_with_progress(6, 78)
		10: return goal_with_progress(8, 85)
		11:
			if not game.territory.river_frontier_ready():
				return ""
			return tr_text("постройте мост и откройте землю за рекой", "build the bridge and unlock land across the river")
		12: return tr_text("в локации «Ферма» постройте дорогу и большие поля", "in the Farm location build the road and the large fields")
		13: return tr_text("в локации «Ферма» постройте переработку", "in the Farm location build processing")
		14: return tr_text("в локации «Ферма» постройте животноводческий комплекс", "in the Farm location build the livestock complex")
		15: return tr_text("в локации «Ферма» постройте элеватор", "in the Farm location build the grain elevator")
		16: return tr_text("3 фонаря и ветряк: город получает свет", "3 street lamps and a wind turbine: the city gets light")
		17: return tr_text("фитнес-клуб и пиццерия (ей нужен хлеб с фермы)", "a fitness club and a pizzeria (it needs farm bread)")
		18: return tr_text("театр и накопитель энергии", "a theatre and a battery storage")
		19: return tr_text("аквапарк и парк развлечений", "a water park and an amusement park")
		20: return tr_text("теплостанция и времена года", "a heat plant and the seasons")
		_: return ""

func campaign_stage_unlock_text(stage: int) -> String:
	match stage:
		11: return tr_text("Мост и набережная", "Bridge and riverfront")
		12: return tr_text("Большие поля фермы", "Large farm fields")
		13: return tr_text("Переработка на ферме", "Farm processing")
		14: return tr_text("Животноводческий комплекс", "Livestock complex")
		15: return tr_text("Элеватор и логистика фермы", "Grain elevator and farm logistics")
		16: return tr_text("День и ночь, фонари, ветряки и солнечные панели", "Day and night, lamps, wind and solar power")
		17: return tr_text("Фитнес, пиццерия и электростанция", "Fitness, pizzeria and a power plant")
		18: return tr_text("Театр и накопитель энергии", "Theatre and battery storage")
		19: return tr_text("Аквапарк и парк развлечений", "Water park and amusement park")
		20: return tr_text("Теплостанция и времена года: зимой нужно отопление", "Heat plant and seasons: winter needs heating")
		_: return tr_text("Новые участки и развитие города", "New lots and city development")

func campaign_stage_upgrade_text(stage: int) -> String:
	if stage >= 12:
		return tr_text("Расширяется территория за рекой; доступны улучшения уже построенных городских зданий.", "The land across the river expands; upgrades remain available for existing city buildings.")
	if stage >= 2:
		return tr_text("Открываются следующие уровни улучшения существующих зданий.", "The next upgrade levels for existing buildings become available.")
	return tr_text("Базовое развитие жилых и городских объектов.", "Basic residential and civic development.")

func stage_new_buildings(stage: int) -> Array:
	var result: Array = []
	if stage < 2:
		return result
	for type_id in Catalog.UNLOCK_LEVELS.keys():
		if int(Catalog.UNLOCK_LEVELS[type_id]) == stage and type_id not in ["lawn", "flower_bed", "street_tree", "bush"]:
			result.append(str(type_id))
	return result

# One card per newly unlocked building: picture, what it does and what it costs.
func add_new_building_cards(content: VBoxContainer, types: Array) -> void:
	var banner := PanelContainer.new()
	banner.name = "NewBuildingsBanner"
	banner.add_theme_stylebox_override("panel", style(Color("f2b84b"), 12))
	content.add_child(banner)
	var banner_label := label(22, banner, tr_text("★ НОВОЕ В ГОРОДЕ! ★", "★ NEW IN TOWN! ★"), true)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_color_override("font_color", Color("4a2f05"))
	for type_id in types:
		var tile := card(content, Color("eef6ee"))
		tile.name = "NewBuilding_" + str(type_id)
		tile.add_theme_stylebox_override("panel", style(Color("eef6ee"), 12, Color("9cc7a5")))
		var row := hbox(tile)
		var picture := TextureRect.new()
		picture.texture = TownArt.art(str(type_id))
		if picture.texture == null:
			picture.texture = load(catalog_icon(str(type_id)))
		picture.custom_minimum_size = Vector2(64, 64)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(picture)
		var text_column := VBoxContainer.new()
		text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text_column)
		label(21, text_column, "%s · %d" % [t(str(type_id)), catalog_cost(str(type_id))], true)
		var explain: Dictionary = BUILDING_EXPLAIN.get(str(type_id), {})
		var does: Array = explain.get("does", [])
		if does.size() == 2:
			var line := label(16, text_column, tr_text(str(does[0]), str(does[1])))
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func close_campaign_intro() -> void:
	game.acknowledge_campaign_intro()
	if campaign_intro_dialog != null and is_instance_valid(campaign_intro_dialog):
		campaign_intro_dialog.queue_free()
	campaign_intro_dialog = null
	update_mission_visibility()

func update_campaign_intro() -> void:
	var stage_land_ready: bool = true
	var should_show: bool = quest_game == null and game.empty_city_mode and stage_land_ready and not game.campaign_complete_pending and not game.campaign_finished and game.campaign_intro_acknowledged_stage < game.campaign_stage
	if not should_show:
		if campaign_intro_dialog != null and is_instance_valid(campaign_intro_dialog):
			campaign_intro_dialog.queue_free()
		campaign_intro_dialog = null
		return
	if campaign_intro_dialog != null and is_instance_valid(campaign_intro_dialog):
		return
	var overlay := ColorRect.new()
	overlay.name = "CampaignStageIntro"
	overlay.color = Color(0.04, 0.09, 0.12, 0.58)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(overlay)
	campaign_intro_dialog = overlay
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = safe_left + 16
	center.offset_right = -(safe_right + 16)
	center.offset_top = safe_top + 20
	center.offset_bottom = -(safe_bottom + 20)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = minf(500, screen.size.x - safe_left - safe_right - 32)
	panel.add_theme_stylebox_override("panel", style(Color("fbf9f4"), 18, Color("9cc7a5")))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	var heading := label(27, content, tr_text("Этап %d · %s", "Stage %d · %s") % [game.campaign_stage, game.campaign_stage_title()], true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fresh := stage_new_buildings(game.campaign_stage)
	if fresh.is_empty():
		var unlocks := label(19, content, tr_text("Откроется: %s", "Unlocks: %s") % campaign_stage_unlock_text(game.campaign_stage), true)
		unlocks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		add_new_building_cards(content, fresh)
	var upgrades := label(17, content, campaign_stage_upgrade_text(game.campaign_stage))
	upgrades.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var goal := label(20, content, tr_text("Главная цель: %s", "Main goal: %s") % campaign_goal_text(game.campaign_stage), true)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if game.campaign_crystal_need() > 0:
		var gems_line := label(19, content, tr_text("◆ Кристаллы: %d — собирайте в мини-играх", "◆ Crystals: %d — earn them in mini games") % game.campaign_crystal_need(), true)
		gems_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var start := flat_button(content, tr_text("Начать развитие", "Start development"), close_campaign_intro, true)
	start.name = "StartCampaignStage"
	start.custom_minimum_size.y = 68
	# Pop-in: the announcement should feel like an event, not a dialog.
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.86, 0.86)
	panel.resized.connect(func(): panel.pivot_offset = panel.size * 0.5)
	var pop := create_tween().set_parallel(true)
	pop.tween_property(panel, "modulate:a", 1.0, 0.25)
	pop.tween_property(panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if audio != null:
		audio.play_ui("success")

func format_duration(seconds: float) -> String:
	var whole := maxi(0, floori(seconds))
	return "%02d:%02d" % [int(whole / 60), whole % 60]

func update_campaign_completion() -> void:
	if not game.empty_city_mode or not game.campaign_complete_pending:
		if campaign_dialog != null and is_instance_valid(campaign_dialog):
			campaign_dialog.queue_free()
		campaign_dialog = null
		return
	if campaign_dialog != null and is_instance_valid(campaign_dialog):
		return
	var overlay := Control.new()
	overlay.name = "CampaignCompletionOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(overlay)
	campaign_dialog = overlay
	var background := TextureRect.new()
	background.name = "CampaignArtwork"
	background.texture = load("res://assets/backgrounds/city_level_celebration.jpg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.11, 0.14, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = safe_left + 18
	center.offset_right = -(safe_right + 18)
	center.offset_top = safe_top + 20
	center.offset_bottom = -(safe_bottom + 20)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(500, screen.size.x - safe_left - safe_right - 36), 0)
	panel.add_theme_stylebox_override("panel", style(Color("fbf9f4"), 16, Color("e5c879")))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	var stage: int = int(game.campaign_completed_stage)
	var heading := label(28, content, tr_text("Район развивается!", "District upgraded!"), true)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subheading := label(20, content, tr_text("Этап %d · %s", "Stage %d · %s") % [stage, game.campaign_stage_title(stage)], true)
	subheading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var stars := label(38, content, "★".repeat(game.campaign_star_rating) + "☆".repeat(3 - game.campaign_star_rating), true)
	stars.name = "CampaignStars"
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.add_theme_color_override("font_color", Color("d49b29"))
	var time := label(20, content, tr_text("Время прохождения: %s", "Completion time: %s") % format_duration(game.campaign_elapsed_seconds))
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var reward := label(22, content, tr_text("Награда за этап: +%d монет", "Stage reward: +%d coins") % game.campaign_stage_reward(stage), true)
	reward.name = "CampaignReward"
	reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward.add_theme_color_override("font_color", Color("337b52"))
	var unlocked := label(17, content, tr_text("Новые здания и более высокий этап застройки открыты.", "New buildings and a higher development stage are unlocked."))
	unlocked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlocked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var next_caption := tr_text("Продолжить развитие", "Continue developing") if stage < Simulation.MAX_CAMPAIGN_STAGE else tr_text("Продолжить свободную игру", "Continue sandbox")
	var next := flat_button(content, next_caption, func():
		game.continue_campaign()
		if game.campaign_stage == 11:
			set_camera_focus(game.territory.cell_world(game.territory.bridge_site.x, game.territory.bridge_site.y) + Vector3(4.8, 0, 4.8))
		campaign_dialog.queue_free()
		campaign_dialog = null
		refresh(), true)
	next.name = "ContinueCampaign"
	next.custom_minimum_size.y = 64
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

func header(title_value: String, icon_key: String = "") -> void:
	var row := hbox(sheet_column)
	var artwork := TownArt.art(str(TownArt.ROLES.get(icon_key, icon_key)))
	if artwork != null:
		TownArt.picture(row, artwork, 80)
	elif icon_key != "":
		var tile := card(row, Color("e68a3c"))
		icon(tile, icon_key, 42)
	var title := label(22 if screen.size.x < 420 else 27, row, title_value, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size = Vector2(0, 40)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var close := button(row, "×", close_sheet, true)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size = Vector2(72, 72)
	close.add_theme_stylebox_override("normal", style(BLUE, 32, Color("69ceff")))
	close.add_theme_color_override("font_color", Color.WHITE)

func build_sheet() -> void:
	clear_children(sheet_column)
	clear_children(mode_switcher)
	city_problem_timer_label = null
	configure_building_card_scroll(selection_kind in ["grid_house", "grid_upgrade", "catalog_detail", "region", "district_status", "achievement_gallery", "art_collection", "boosts", "crystal_info", "crystal_shop"])
	mode_switcher.hide()
	sheet.add_theme_stylebox_override("panel", style(PAPER, 22))
	sheet.visible = selection_kind != "" and selection_kind != "construction_job"
	update_mission_visibility()
	status = null
	transit_stats = null
	if not sheet.visible:
		return
	if selection_kind == "upgrade":
		build_upgrade_sheet()
	elif selection_kind == "district_status":
		build_district_sheet()
	elif selection_kind == "achievement_gallery":
		build_achievement_gallery_sheet()
	elif selection_kind == "orders":
		build_orders_sheet()
	elif selection_kind == "boosts":
		build_boosts_sheet()
	elif selection_kind == "crystal_info":
		build_crystal_info_sheet()
	elif selection_kind == "art_collection":
		build_art_collection_sheet()
	elif selection_kind == "crystal_shop":
		build_crystal_shop_sheet()
	elif selection_kind == "region":
		build_region_sheet()
	elif selection_kind == "catalog":
		build_catalog_sheet()
	elif selection_kind == "catalog_detail":
		build_catalog_detail_sheet()
	elif selection_kind == "road_piece_catalog":
		build_road_piece_catalog()
	elif selection_kind == "catalog_legacy_placement":
		build_legacy_catalog_placement_sheet()
	elif selection_kind == "territory":
		build_territory_sheet()
	elif selection_kind == "land_cell":
		build_land_cell_sheet()
	elif selection_kind == "grid_road":
		build_road_sheet()
	elif selection_kind == "grid_house":
		build_grid_house_sheet()
		button(sheet_column, tr_text("Маршрут автобуса", "Bus route"), open_transit).name = "BuildingTransitButton"
	elif selection_kind == "grid_upgrade":
		build_grid_upgrade_sheet()
	elif selection_kind == "transit":
		build_transit_sheet()
	elif selection_kind == "bus":
		build_bus_sheet()
	elif selection_kind == "stop":
		build_stop_sheet()
	elif selection_kind == "stop_place":
		build_stop_placement_sheet()
	elif selection_kind == "citizen":
		build_citizen_sheet()
	elif selection_kind == "vehicle":
		action_height = 305
		if selected_vehicle_type == "civilian_car":
			header(tr_text("Городской поток", "City traffic"), "pin")
			label(20, sheet_column, tr_text("Легковые автомобили едут по дорожной сети автоматически. Поручения им не назначаются.", "Civilian cars follow the road network automatically; they do not receive assignments."))
		elif selected_vehicle_type == "delivery_truck":
			header(tr_text("Городская доставка", "City deliveries"), "pin")
			label(20, sheet_column, tr_text("Грузовики выполняют доставки логистического центра и складов.", "Trucks deliver goods for the logistics center and warehouses."))
		else:
			header(t(selected_vehicle_type) if TEXT.has(selected_vehicle_type) else tr_text("Транспорт", "Vehicle"))
			var busy_text := tr_text("В пути по поручению", "On assignment") if game.job != "" and selected_vehicle_type in ["repair_van", "fire_engine"] else tr_text("Ожидает поручения", "Waiting for an assignment")
			label(20, sheet_column, busy_text)
		add_manual_traffic_control_action()
	elif selection_kind == "traffic_jam":
		action_height = 400
		header(tr_text("Затор у пожарной машины", "Fire engine roadblock"), "police")
		label(20, sheet_column, tr_text("Дорога перекрыта. Полиция поможет освободить проезд.", "The lane is blocked. Police can clear traffic."))
		var police_available: bool = game.has_service_building("police_station")
		var call_police := button(sheet_column, tr_text("Вызвать полицию", "Call police") if police_available else tr_text("Построить участок", "Build police station"), call_police_for_jam if police_available else open_police_station_build, true)
		call_police.name = "CallPolice"
		call_police.disabled = police_available and (not game.police_job.is_empty() or bool(game.jam_cleared.get(selected_fire_id, false)))
		if police_available:
			add_helicopter_button(selected_fire_id)
	elif selection_kind == "police_vehicle":
		action_height = 360
		header(tr_text("Патруль", "Police patrol"), "police")
		label(20, sheet_column, tr_text("Едет освобождать дорогу", "Clearing the road"))
		add_helicopter_button(str(game.police_job.get("incident_id", "")))
	elif selection_kind == "city_problem":
		build_city_problem_sheet()
	elif selection_kind in ["signal", "leak"]:
		action_height = 500
		header(t("leak_title") if selection_kind == "leak" else t("signal_title"), "pipe_white")
		var sub := hbox(sheet_column)
		details = label(23, sub, t("leak_subtitle") if selection_kind == "leak" else t("signal_subtitle"))
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chips := mode_switcher
		leak_button = button(chips, t("leak"), select_problem.bind("leak"))
		signal_button = button(chips, t("signal"), select_problem.bind("signal"))
		for chip in [leak_button, signal_button]:
			chip.custom_minimum_size.y = 72
			chip.add_theme_font_size_override("font_size", 22)
		var fixed: bool = game.leak_fixed if selection_kind == "leak" else game.signal_fixed
		var repair_card := card(sheet_column, Color("ebf3fa"))
		var row := hbox(repair_card)
		icon(row, "hammer", 30)
		var content := VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(content)
		label(23, content, t("fixed") if fixed else t("permanent_repair"), true)
		label(21, content, t("cost") + ": " + str(Catalog.cost("water_leak" if selection_kind == "leak" else "traffic_signal")))
		var route_card := card(sheet_column, Color("f0f0ed"))
		var route_row := hbox(route_card)
		icon(route_row, "pin", 32)
		var route_column := VBoxContainer.new()
		route_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		route_row.add_child(route_column)
		label(23, route_column, t("route_title"), true)
		var route_description := label(20, route_column, t("route_clear") if game.signal_fixed else t("route_delayed"))
		route_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label(19, route_column, t("repair_duration"))
		action_box = VBoxContainer.new()
		sheet_column.add_child(action_box)
		var dispatch_button := button(action_box, t("fixed") if fixed else t("dispatch"), dispatch, true)
		dispatch_button.disabled = fixed or game.job != "" or game.budget < Catalog.cost("water_leak" if selection_kind == "leak" else "traffic_signal")
		status = label(19, sheet_column)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		update_crew_status()
	elif selection_kind == "fire":
		action_height = 390
		var identifier := selected_fire_id if game.fires.has(selected_fire_id) else game.fire_target()
		selected_fire_id = identifier
		var fire: Dictionary = game.fires.get(identifier, {})
		if fire.is_empty():
			selection_kind = ""
			sheet.visible = false
			return
		header(t("fire_title"), "fire")
		var danger := label(22, sheet_column, t("fire_warning") % ceili(float(fire.warning_left)) if fire.phase == "warning" else t("fire_burning") % game.fire_severity(identifier), true)
		danger.add_theme_color_override("font_color", Color("dc633c"))
		label(17, sheet_column, tr_text("Причина: повреждение электропроводки", "Cause: faulty electrical wiring") if str(fire.get("cause", "electrical_fault")) == "electrical_fault" else tr_text("Причина: огонь перекинулся с соседнего здания", "Cause: fire spread from a neighboring building"))
		for other_id in game.fires:
			if other_id == identifier:
				continue
			var threat: Dictionary = game.fires[other_id]
			var warning_text := t("fire_neighbor") % ceili(float(threat.warning_left)) if threat.phase == "warning" else t("fire_spread")
			label(20, sheet_column, warning_text).add_theme_color_override("font_color", Color("cf7543"))
		var damage := game.house_damage(identifier)
		label(20, sheet_column, t("fire_damaged") % damage)
		var has_station: bool = game.has_service_building("fire_station")
		var fire_action := button(sheet_column, t("fire_call") if has_station else tr_text("Построить пожарное депо", "Build fire station"), dispatch_fire if has_station else open_fire_station_build, true)
		fire_action.name = "DispatchFirefighters"
		fire_action.disabled = has_station and (not game.can_dispatch_fire(identifier) or not game.fire_assignment(identifier).is_empty())
		status = label(19, sheet_column)
		status.visible = has_station
		if has_station:
			status.text = t("fire_engine_available") if game.can_dispatch_fire(identifier) else t("fire_engine_unavailable")
	elif selected >= 0 and game.buildings[selected] == "empty":
		action_height = 410
		header(t("preview_title") % t(preview_kind).to_lower())
		var choices := mode_switcher
		for kind in ["house", "cafe", "park"]:
			var choose := button(choices, tr_text("Дом", "House") if kind == "house" else t(kind), choose_preview.bind(kind))
			choose.custom_minimum_size.y = 72
			choose.add_theme_font_size_override("font_size", 22)
			if kind == preview_kind:
				choose.add_theme_stylebox_override("normal", style(Color("d6eafa"), 12, Color("aad2ee")))
		var cost_row := hbox(card(sheet_column, Color("eeefec")))
		icon(cost_row, "coin", 26)
		var cost_name := label(23, cost_row, t("cost"), true)
		cost_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label(24, cost_row, str(Catalog.cost(preview_kind)), true)
		var effect_row := hbox(card(sheet_column, Color("eeefec")))
		icon(effect_row, "people", 26)
		var effect_name := label(23, effect_row, tr_text("Вместимость", "Capacity") if preview_kind == "house" else t("comfort"), true)
		effect_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bonus: int = 8 if preview_kind == "house" else mini(Catalog.level_data(preview_kind).mood + game.placement_bonus(selected, preview_kind), 100 - game.happiness())
		var benefit := label(24, effect_row, "+%d" % bonus, true)
		benefit.add_theme_color_override("font_color", Color("58a56b"))
		action_box = VBoxContainer.new()
		action_box.add_theme_constant_override("separation", 8)
		sheet_column.add_child(action_box)
		var build_button := button(action_box, t("build_confirm"), construct.bind(preview_kind), true)
		build_button.disabled = game.budget < Catalog.cost(preview_kind)
		var cancel := button(action_box, t("cancel"), close_sheet)
		cancel.custom_minimum_size.y = 72
	elif selected >= 0 and Catalog.LEVELS.has(game.buildings[selected]):
		build_building_sheet()
	elif selected >= 0:
		action_height = 190
		header(t(game.buildings[selected]))
		details = label(23, sheet_column, t("occupied") % [t(game.buildings[selected]), selected + 1])
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func fit_sheet_width(available: float) -> void:
	# A single unwrapped label or button wider than the screen widens the whole
	# window and pushes it off the right edge. Wrap or clip those controls.
	if sheet_column == null or not sheet.visible:
		return
	var queue: Array = [sheet_column]
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		for child in node.get_children():
			queue.append(child)
		if node is Label:
			var text_label := node as Label
			if text_label.autowrap_mode == TextServer.AUTOWRAP_OFF and text_label.get_combined_minimum_size().x > available:
				text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				text_label.custom_minimum_size.x = 0
		elif node is Button:
			var text_button := node as Button
			if text_button.get_combined_minimum_size().x > available:
				text_button.clip_text = true
				text_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				text_button.custom_minimum_size.x = 0

func configure_building_card_scroll(enabled: bool) -> void:
	# Full-screen sheets must never inherit a horizontal minimum width from a
	# long title, button or card. Keep the content inside the viewport and let
	# only the vertical scroll container handle overflow.
	if enabled:
		if sheet_column.get_parent() == sheet:
			sheet.remove_child(sheet_column)
		if sheet_scroll.get_parent() != sheet:
			sheet.add_child(sheet_scroll)
		if sheet_column.get_parent() != sheet_scroll:
			sheet_scroll.add_child(sheet_column)
		sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		sheet_scroll.custom_minimum_size = Vector2.ZERO
		sheet_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sheet_column.custom_minimum_size.x = 0
		sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet.move_child(sheet_scroll, 0)
		return
	if sheet_column.get_parent() == sheet_scroll:
		sheet_scroll.remove_child(sheet_column)
	if sheet_scroll.get_parent() == sheet:
		sheet.remove_child(sheet_scroll)
	if sheet_column.get_parent() != sheet:
		sheet.add_child(sheet_column)
	sheet_column.custom_minimum_size.x = 0
	sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.move_child(sheet_column, 0)
func choose_preview(kind: String) -> void:
	preview_kind = kind
	refresh()

func outline(point: Vector3, color: Color) -> void:
	for z in [-4.5, 4.5]:
		Art.box(highlights, point + Vector3(0, 0.26, z), Vector3(9.1, 0.08, 0.13), color)
	for x in [-4.5, 4.5]:
		Art.box(highlights, point + Vector3(x, 0.26, 0), Vector3(0.13, 0.08, 9.1), color)

func outline_land_cell(point: Vector3, color: Color) -> void:
	var half_cell := TerritoryGrid.CELL_SIZE * 0.5
	for z in [-half_cell, half_cell]:
		Art.box(highlights, point + Vector3(0, 0.26, z), Vector3(TerritoryGrid.CELL_SIZE, 0.08, 0.13), color)
	for x in [-half_cell, half_cell]:
		Art.box(highlights, point + Vector3(x, 0.26, 0), Vector3(0.13, 0.08, TerritoryGrid.CELL_SIZE), color)

func influence_targets(index: int, kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var point: Vector3 = game.building_world(index)
	for entry: Dictionary in game.all_buildings():
		var relevant: bool = entry.type_id in ["cafe", "park"] if kind == "house" else entry.type_id == "house"
		if entry.get("legacy_plot", -1) != index and relevant and entry.position.distance_to(point) < Simulation.AMENITY_RADIUS:
			result.append(entry)
	return result

func update_preview() -> void:
	clear_children(stop_candidate_visuals)
	stop_marker_cells.clear()
	# Любой выход из предпросмотра восстанавливает реальную модель.
	for object in territory_visuals.get_children():
		if object.has_meta("grid_instance_id"):
			object.visual_root.show()
	if preview != null:
		world.remove_child(preview)
		preview.queue_free()
		preview = null
	clear_children(highlights)
	if game.campaign_stage == 11 and game.territory.river_frontier_ready() and not game.territory.bridge_built:
		var site: Vector2i = game.territory.bridge_site
		for dx in range(2):
			outline_land_cell(game.territory.cell_world(site.x + dx, site.y), Color("ffcb36"))
	if selection_kind == "territory":
		var selected_type := service_type if territory_tool == "service" else territory_tool
		draw_buildable_hints(selected_type)
		if territory_cell.x < 0:
			return
		var color := Color("8ed6f8") if territory_reason() == "" else Color("e18470")
		var footprint := Vector2i.ONE if territory_tool in ["clear", "road"] else Catalog.footprint_cells(selected_type)
		for dy in range(footprint.y):
			for dx in range(footprint.x):
				var point: Vector3 = game.territory.cell_world(territory_cell.x + dx, territory_cell.y + dy)
				for side in [-1, 1]:
					Art.box(highlights, point + Vector3(side * 2.3, 0.3, 0), Vector3(0.15, 0.08, 4.6), color)
					Art.box(highlights, point + Vector3(0, 0.3, side * 2.3), Vector3(4.6, 0.08, 0.15), color)
		if territory_tool not in ["clear", "road"]:
			var point: Vector3 = game.territory.cell_world(territory_cell.x, territory_cell.y) + Vector3((footprint.x - 1) * TerritoryGrid.CELL_SIZE / 2, 0.2, (footprint.y - 1) * TerritoryGrid.CELL_SIZE / 2)
			preview = create_object(world, selected_type, "grid_build_preview", point)
			make_ghost(preview, color)
		return
	if selection_kind == "land_cell" and territory_cell.x >= 0:
		var selected_center: Vector3 = game.territory.cell_world(territory_cell.x, territory_cell.y)
		outline_land_cell(selected_center, Color("8ed6f8"))
		return
	if selection_kind == "grid_road" and road_selected_cell.x >= 0:
		var road_center: Vector3 = game.territory.cell_world(road_selected_cell.x, road_selected_cell.y)
		outline_land_cell(road_center, Color("f1c75b"))
		return
	if selection_kind in ["grid_house", "grid_upgrade"]:
		var entry: Dictionary = game.territory.building_by_id(grid_selected_id)
		if entry.is_empty():
			return
		var point: Vector3 = game.territory.building_center(entry)
		outline(point, Color("8ed6f8"))
		if selection_kind == "grid_upgrade":
			var current := territory_visuals.get_node_or_null(NodePath(grid_selected_id))
			if current != null:
				current.visual_root.hide()
			preview = create_object(world, entry.type_id, "grid_upgrade_preview", point)
			preview.set_level(mini(3, int(entry.get("level", 1)) + 1))
			preview.interaction_area.collision_layer = 0
			preview.set_language(game.language)
		else:
			if entry.type_id in ["logistics_center", "warehouse"]:
				for delivered: Dictionary in game.logistics_covered_buildings(entry.instance_id):
					outline(delivered.position, Color("83c99a"))
			var route: Array = game.service_route(grid_selected_id)
			for index in range(1, route.size()):
				var first := map_position(route[index - 1]) + Vector3(0, 0.3, 0)
				var second := map_position(route[index]) + Vector3(0, 0.3, 0)
				var edge := Art.box(highlights, (first + second) / 2, Vector3(0.17, 0.06, first.distance_to(second)), Color("8ed6f8"))
				edge.rotation.y = atan2(second.x - first.x, second.z - first.z)
		return
	if placing_stop:
		if moving_stop_index >= 0 and moving_stop_index < tline().stops.size():
			var source: Vector3 = tline().stop_position(tline().stops[moving_stop_index], game.territory)
			outline_land_cell(source, Color("ffc164"))
		stop_marker_cells = displayed_stop_cells()
		for cell: Vector2i in stop_marker_cells:
			var point: Vector3 = game.territory.cell_world(cell.x, cell.y)
			var candidate := Sprite3D.new()
			candidate.name = "stop_candidate_%d_%d" % [cell.x, cell.y]
			candidate.texture = load("res://assets/icons/bus_stop_candidate.svg")
			candidate.pixel_size = 0.0126
			candidate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			candidate.no_depth_test = true
			candidate.position = point + Vector3(0, 2.4, 0)
			if cell == stop_preview_cell:
				candidate.modulate = Color("a7f384")
				candidate.scale = Vector3.ONE * 1.25
			stop_candidate_visuals.add_child(candidate)
		return
	if selection_kind == "upgrade" and selected >= 0:
		var point := map_position(game.plot_position(selected))
		outline(point, Color("8ed6f8"))
		preview = create_object(world, game.buildings[selected], "plot_%d" % selected, point)
		preview.set_level(game.building_level(selected) + 1)
		preview.set_serviced(game.has_water(selected) if game.buildings[selected] == "house" else true)
		preview.set_language(game.language)
		preview.interaction_area.collision_layer = 0
		plots.get_node("plot_%d" % selected).visual_root.hide()
		return
	if selection_kind != "plot" or selected < 0:
		return
	var point := map_position(game.plot_position(selected))
	outline(point, Color("8ed6f8"))
	if game.buildings[selected] != "empty":
		return
	preview = create_object(world, preview_kind, "construction_preview", point)
	preview.interaction_area.collision_layer = 0
	preview.set_language(game.language)
	var ghost := StandardMaterial3D.new()
	ghost.albedo_color = Color(0.48, 0.79, 1, 0.48)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.cull_mode = BaseMaterial3D.CULL_DISABLED
	for item in preview.visual_root.find_children("*", "GeometryInstance3D", true, false):
		item.material_override = ghost
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for entry: Dictionary in influence_targets(selected, preview_kind):
		outline(entry.position, Color("a7f384"))

func format_budget_display(value: int) -> String:
	return str(value)

func draw_buildable_hints(type_id: String) -> void:
	if type_id == "" or highlights == null:
		return
	if type_id in ["logistics_center", "warehouse"] and not game.logistics_building_allowed(type_id):
		return
	var footprint := Vector2i.ONE if type_id in ["clear", "road"] or Catalog.is_landscaping(type_id) else Catalog.footprint_cells(type_id)
	if game.budget < catalog_cost(type_id):
		return
	if type_id not in ["clear", "road"] and maxi(game.city_level(), game.campaign_stage) < Catalog.unlock_level(type_id):
		return
	var placements: Array[Vector3] = []
	# Preview only nearby build sites; this is recalculated on map pan. A full
	# 96x96 search on every catalog click stalls phones as a district grows.
	var hint_radius := minf(camera.size * 0.65, 48.0) if camera != null else 34.0
	var min_col := clampi(floori((focus_point.x - hint_radius - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE), 0, TerritoryGrid.WIDTH - 1)
	var max_col := clampi(ceili((focus_point.x + hint_radius - TerritoryGrid.ORIGIN.x) / TerritoryGrid.CELL_SIZE), 0, TerritoryGrid.WIDTH - 1)
	var min_row := clampi(floori((focus_point.z - hint_radius - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE), 0, TerritoryGrid.HEIGHT - 1)
	var max_row := clampi(ceili((focus_point.z + hint_radius - TerritoryGrid.ORIGIN.z) / TerritoryGrid.CELL_SIZE), 0, TerritoryGrid.HEIGHT - 1)
	for row in range(min_row, max_row + 1):
		for col in range(min_col, max_col + 1):
			if game.empty_city_mode and not game.territory.is_revealed(col, row):
				continue
			# Skip impossible building footprints before running logistics network searches.
			var requires_cleared_lot := type_id not in ["clear", "road"] and not Catalog.is_landscaping(type_id)
			if requires_cleared_lot:
				var footprint_is_free := true
				for dy in range(footprint.y):
					for dx in range(footprint.x):
						var tile_col := col + dx
						var tile_row := row + dy
						if tile_col >= TerritoryGrid.WIDTH or tile_row >= TerritoryGrid.HEIGHT:
							footprint_is_free = false
							break
						if game.empty_city_mode and not game.territory.is_revealed(tile_col, tile_row):
							footprint_is_free = false
							break
						if game.territory.state_at(tile_col, tile_row) != "free":
							footprint_is_free = false
							break
					if not footprint_is_free:
						break
				if not footprint_is_free:
					continue
				if game.territory.strict_building_frontier:
					if game.territory.lot_alignment_reason(col, row, footprint, type_id) != "":
						continue
					var touches_road := false
					for dy in range(footprint.y):
						for dx in range(footprint.x):
							var tile_col := col + dx
							var tile_row := row + dy
							for edge: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
								if game.territory.state_at(tile_col + edge.x, tile_row + edge.y) == "road":
									touches_road = true
									break
							if touches_road:
								break
						if touches_road:
							break
					if not touches_road:
						continue
			if type_id in ["logistics_center", "warehouse"] and not game.logistics_site_allowed(type_id, col, row):
				continue
			var kind := "landscaping" if Catalog.is_landscaping(type_id) else type_id
			if game.territory.placement_reason(col, row, kind) != "":
				continue
			var offset := Vector3((footprint.x - 1) * TerritoryGrid.CELL_SIZE * 0.5, 0.24, (footprint.y - 1) * TerritoryGrid.CELL_SIZE * 0.5)
			placements.append(game.territory.cell_world(col, row) + offset)
	if placements.is_empty():
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plane
	multimesh.instance_count = placements.size()
	var patch_size := Vector3(footprint.x * TerritoryGrid.CELL_SIZE - 0.9, 1.0, footprint.y * TerritoryGrid.CELL_SIZE - 0.9)
	for index in range(placements.size()):
		multimesh.set_instance_transform(index, Transform3D(Basis().scaled(patch_size), placements[index]))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.72, 0.9, 0.5, 0.42) if type_id == "clear" else Color(0.4, 0.9, 0.7, 0.4)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hint := MultiMeshInstance3D.new()
	hint.name = "BuildableFrontierHints"
	hint.multimesh = multimesh
	hint.material_override = material
	hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	highlights.add_child(hint)

func make_ghost(object: Node3D, color: Color) -> void:
	object.interaction_area.collision_layer = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for item in object.visual_root.find_children("*", "GeometryInstance3D", true, false):
		item.material_override = material
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dispatch() -> void:
	if game.dispatch(selection_kind):
		audio.play("siren", "Effects", game.vehicle)
	else:
		audio.play_ui("deny")
	refresh()

func ensure_legacy_visuals() -> void:
	if world == null or scenery == null:
		return
	if game.job != "" and game.job != "fire" and (car == null or not is_instance_valid(car)):
		car = create_object(world, "repair_van", "crew_0", map_position(game.vehicle))
	if game.job == "fire" and (fire_car == null or not is_instance_valid(fire_car)):
		fire_car = create_object(world, "fire_engine", "fire_engine_0", map_position(game.vehicle))
		fire_car.set_language(game.language)
	if game.legacy_problem_available("leak"):
		if leak_effect == null or not is_instance_valid(leak_effect):
			leak_effect = create_object(world, "water_leak", "leak_0", map_position(Vector3(-9, 0.24, 6)))
		make_marker("LeakMarker", map_position(Vector3(-9, 5, 6)))
	else:
		if leak_effect != null and is_instance_valid(leak_effect):
			leak_effect.queue_free()
			leak_effect = null
		var old_leak_marker := world.get_node_or_null("LeakMarker")
		if old_leak_marker != null:
			old_leak_marker.queue_free()
	if game.legacy_problem_available("signal"):
		if signal_object == null or not is_instance_valid(signal_object):
			signal_object = scenery.traffic_controller.get_problem_signal()
			if signal_object == null:
				signal_object = create_object(world, "traffic_signal", "LegacyProblemSignal", Vector3(-14.4, 0.18, 0))
		make_marker("SignalMarker", Vector3(-14.4, 5, 0))
	else:
		if signal_object != null and is_instance_valid(signal_object):
			signal_object.queue_free()
			signal_object = null
		var old_signal_marker := world.get_node_or_null("SignalMarker")
		if old_signal_marker != null:
			old_signal_marker.queue_free()
	if game.job == "" and car != null and is_instance_valid(car):
		car.queue_free()
		car = null

func dispatch_fire() -> void:
	if game.dispatch_fire(selected_fire_id):
		var assignment: Dictionary = game.fire_assignment(selected_fire_id)
		audio.play("siren", "Effects", assignment.get("vehicle", game.vehicle))
	else:
		audio.play_ui("deny")
	refresh()

func act_on_city_problem() -> void:
	if not game.incidents.has(selected_problem_id):
		close_sheet()
		return
	var incident: Dictionary = game.incidents[selected_problem_id]
	var kind := str(incident.get("type", ""))
	var target_id := str(incident.get("target_id", ""))
	if kind in ["leak", "neglect", "electricity"]:
		if not game.has_service_building("depot"):
			open_service_catalog("depot")
			return
		if game.dispatch_to_building(target_id):
			audio.play("siren", "Effects", game.vehicle)
		else:
			audio.play_ui("deny")
		refresh()
	elif kind == "supply":
		open_food_access_catalog()
	elif kind == "disease":
		if not game.has_service_building("hospital"):
			open_service_catalog("hospital")
			return
		if not start_ambulance(selected_problem_id):
			audio.play_ui("deny")
			refresh()
			return
		game.accept_problem(selected_problem_id)
		audio.play("siren", "Effects", ambulance_jobs[ambulance_jobs.size() - 1].position)
		close_sheet()
	elif kind == "traffic_jam":
		if not game.has_service_building("police_station"):
			open_service_catalog("police_station")
			return
		game.resolve_problem_with_service(selected_problem_id, "police_station")
		close_sheet()
	elif kind == "strike":
		if not game.has_service_building("police_station"):
			open_service_catalog("police_station")
			return
		if game.dispatch_police(selected_problem_id):
			audio.play("siren", "Effects", game.police_job.vehicle)
		else:
			audio.play_ui("deny")
		refresh()

func build_city_problem_sheet() -> void:
	if not game.incidents.has(selected_problem_id):
		selection_kind = "district_status"
		build_district_sheet()
		return
	var incident: Dictionary = game.incidents[selected_problem_id]
	var kind := str(incident.get("type", ""))
	var target_id := str(incident.get("target_id", ""))
	var names := {
		"leak": tr_text("Протечка", "Water leak"),
		"supply": tr_text("Нехватка снабжения", "Supply shortage"),
		"electricity": tr_text("Поломка электросети", "Power fault"),
		"disease": tr_text("Заболевание", "Illness"),
		"traffic_jam": tr_text("Пробка", "Traffic jam"),
		"neglect": tr_text("Дом ветшает", "Home deterioration"),
		"strike": tr_text("Беспорядки", "Public disorder")
	}
	action_height = 330
	header(str(names.get(kind, tr_text("Проблема района", "District problem"))), kind)
	var remaining := float(incident.get("reaction_left", 0.0))
	city_problem_timer_label = label(20, sheet_column, city_problem_time_text(incident), true)
	var explanation := ""
	match kind:
		"leak": explanation = tr_text("Утечка возникла на подключённой жилой сети после износа. У вас есть время вызвать коммунальную бригаду; без ремонта ущерб начнёт расти постепенно.", "A leak has developed on the connected residential network after wear. You have time to call maintenance; damage will grow gradually if it is left unresolved.")
		"supply": explanation = tr_text("Поблизости нет подключённого к дороге магазина, а доставка не покрывает дом. Постройте магазин или кафе у дороги либо подключите логистику.", "There is no nearby grocery store connected to roads, and deliveries do not cover this home. Build a roadside shop/café or connect logistics.")
		"electricity": explanation = tr_text("Локальная электросеть перегружена. Коммунальная служба ускорит восстановление; без неё состояние дома постепенно ухудшается.", "The local power grid is overloaded. Maintenance speeds recovery; without it the home gradually deteriorates.")
		"disease": explanation = tr_text("Плохие условия вызвали рост заболеваемости. Больница устраняет угрозу, а качество и снабжение уменьшают риск повторения.", "Poor conditions have caused illness. A hospital resolves the threat, while quality and supply reduce recurrence.")
		"traffic_jam": explanation = tr_text("Нагрузка на улицу превысила её пропускную способность. Полиция помогает восстановить поток, не отменяя обычные правила движения.", "Street demand exceeded capacity. Police help restore flow without disabling normal traffic rules.")
		"neglect": explanation = tr_text("Низкое качество и накопившееся обслуживание ухудшают дом. Коммунальная бригада может провести обслуживание; улучшите и окружение, чтобы причина не вернулась.", "Poor conditions and overdue maintenance are damaging this home. Send a maintenance crew and improve its surroundings to prevent recurrence.")
		"strike": explanation = tr_text("Продолжительное недовольство вызвало беспорядки. Полиция снижает опасность и восстанавливает порядок, но качество жизни и причину недовольства нужно исправлять отдельно.", "Prolonged dissatisfaction has caused disorder. Police reduce the danger and restore order, but the underlying quality-of-life issue still needs attention.")
	var detail := label(19, sheet_column, explanation)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var consequence := ""
	match kind:
		"disease": consequence = tr_text("Если игнорировать: жильцы болеют, настроение падает, дом ветшает на 4% в минуту и со временем превращается в лачугу.", "If ignored: residents stay ill, mood falls, the home decays 4% a minute and eventually turns into a shanty.")
		"leak": consequence = tr_text("Если игнорировать: вода портит дом, он теряет состояние и может загореться.", "If ignored: water damages the home, it loses condition and may catch fire.")
		"electricity": consequence = tr_text("Если игнорировать: дом без света, настроение падает, здание ветшает.", "If ignored: the home stays dark, mood falls and the building decays.")
		"supply": consequence = tr_text("Если игнорировать: жители голодают, настроение падает, дом ветшает.", "If ignored: residents go hungry, mood falls and the home decays.")
		"neglect": consequence = tr_text("Если игнорировать: дом ветшает на 4% в минуту и превращается в лачугу.", "If ignored: the home decays 4% a minute and turns into a shanty.")
		"traffic_jam": consequence = tr_text("Если игнорировать: пробка растёт, доход падает, жители опаздывают.", "If ignored: the jam grows, income drops and residents are late.")
		"strike": consequence = tr_text("Если игнорировать: беспорядки растут, настроение в районе падает.", "If ignored: disorder grows and district mood falls.")
	if consequence != "":
		var warn := label(17, sheet_column, consequence)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.add_theme_color_override("font_color", Color("b35b49"))
	var target_entry: Dictionary = game.territory.building_by_id(target_id)
	var target_name := t(str(target_entry.type_id)) if not target_entry.is_empty() and TEXT.has(str(target_entry.type_id)) else tr_text("Жилой дом", "Residential home")
	label(18, sheet_column, tr_text("Где: ", "Where: ") + target_name)
	var action_text := ""
	if kind == "supply":
		action_text = tr_text("Открыть коммерческие здания", "Open commercial buildings")
	elif kind == "disease":
		action_text = tr_text("Медицинская помощь", "Medical response") if game.has_service_building("hospital") else tr_text("Построить больницу", "Build a hospital")
	elif kind == "traffic_jam":
		action_text = tr_text("Вызвать полицию", "Call police") if game.has_service_building("police_station") else tr_text("Построить полицейский участок", "Build a police station")
	elif kind == "strike":
		action_text = tr_text("Вызвать полицию", "Call police") if game.has_service_building("police_station") else tr_text("Построить полицейский участок", "Build a police station")
	else:
		action_text = tr_text("Вызвать коммунальную бригаду", "Dispatch maintenance") if game.has_service_building("depot") else tr_text("Построить дом рабочих", "Build a maintenance depot")
	var action_button := button(sheet_column, action_text, act_on_city_problem, true)
	action_button.name = "ResolveCityProblem"
	if kind in ["leak", "neglect", "electricity"]:
		action_button.disabled = game.has_service_building("depot") and (game.job != "" or game.service_route(target_id).is_empty())
	elif kind == "strike":
		action_button.disabled = game.has_service_building("police_station") and (not game.police_job.is_empty() or not game.incidents.has(selected_problem_id))
	if kind in ["strike", "traffic_jam"] and game.has_service_building("police_station"):
		add_helicopter_button(selected_problem_id)
	button(sheet_column, t("cancel"), close_sheet)

func city_problem_time_text(incident: Dictionary) -> String:
	var remaining := float(incident.get("reaction_left", 0.0))
	return tr_text("Время на реакцию: %d сек.", "Time to respond: %d sec.") % ceili(remaining) if remaining > 0 else tr_text("Последствия нарастают постепенно", "Consequences are building gradually")

func add_helicopter_button(incident_id: String) -> void:
	var text := tr_text("Вызвать вертолёт · $%d", "Call helicopter · $%d") % game.HELI_COST
	var heli_button := button(sheet_column, text, call_helicopter.bind(incident_id), true)
	heli_button.name = "CallHelicopter"
	heli_button.disabled = not game.can_call_helicopter(incident_id)
	if not game.heli_job.is_empty():
		heli_button.text = tr_text("Вертолёт уже в воздухе", "Helicopter is airborne")
	elif game.heli_cooldown > 0.0:
		heli_button.text = tr_text("Вертолёт заправляется…", "Helicopter is refuelling…")
	if heli_button.disabled:
		var reason := helicopter_disabled_reason(incident_id)
		if reason != "":
			var hint := label(15, sheet_column, reason)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_color_override("font_color", Color("a1352c"))

func helicopter_disabled_reason(incident_id: String) -> String:
	if not game.has_police_base():
		return tr_text("Нужен полицейский участок.", "A police station is required.")
	if not game.heli_job.is_empty():
		return tr_text("Вертолёт уже выполняет вызов.", "The helicopter is already responding.")
	if game.heli_cooldown > 0.0:
		return tr_text("Вертолёт заправляется: %d сек.", "Refuelling: %d sec.") % ceili(game.heli_cooldown)
	if game.budget < game.HELI_COST:
		return tr_text("Вызов стоит $%d. Нужно ещё $%d.", "Call cost: $%d. Need $%d more.") % [game.HELI_COST, game.HELI_COST - game.budget]
	if not game.heli_target_valid(incident_id):
		return tr_text("Вертолёт вызывается только на активный затор или беспорядки.", "The helicopter only handles an active jam or riot.")
	return tr_text("Вертолёт сейчас недоступен.", "The helicopter is currently unavailable.")

func call_helicopter(incident_id: String) -> void:
	if game.call_helicopter(incident_id):
		audio.play("siren", "Effects", game.heli_job.pos)
		close_sheet()
	else:
		audio.play_ui("deny")
		refresh()

func call_police_for_jam() -> void:
	if game.dispatch_police(selected_fire_id):
		audio.play("siren", "Effects", game.police_job.vehicle)
	else:
		audio.play_ui("deny")
	refresh()

func open_police_station_build() -> void:
	open_service_catalog("police_station")
	refresh()

func open_service_catalog(type_id: String, target_cell: Vector2i = Vector2i(-1, -1)) -> void:
	active_tab = "build_tab"
	catalog_category = "services"
	catalog_screen_mode = "items"
	catalog_target_plot = -1
	catalog_grid_target = target_cell
	territory_cell = Vector2i(-1, -1)
	territory_tool = "service"
	service_type = type_id
	selection_kind = "catalog"
	selected = -1
	service_catalog_refresh_pending = true

func orient_service_vehicle_to_route(node: Node3D, assignment: Dictionary) -> void:
	var route: Array = assignment.get("route", [])
	var route_index_value := int(assignment.get("route_index", 0))
	if route_index_value >= route.size():
		return
	var current_world := map_position(assignment.get("vehicle", Vector3.ZERO))
	var target_world := map_position(route[route_index_value])
	if current_world.distance_to(target_world) < 0.02 and route_index_value + 1 < route.size():
		target_world = map_position(route[route_index_value + 1])
	var direction := target_world - current_world
	if direction.length() > 0.01:
		node.rotation.y = atan2(direction.x, direction.z)

func building_status_specs() -> Array[Dictionary]:
	return WorldStatusIndicators.specs_for(game)

func sync_building_status_indicators() -> void:
	if world_status_indicators != null and is_instance_valid(world_status_indicators):
		world_status_indicators.sync(building_status_specs())

func sync_fire_engine_nodes() -> void:
	var active_ids: Dictionary = {}
	var active_siren_ids: Dictionary = {}
	for assignment: Dictionary in game.fire_assignments():
		var identifier: String = str(assignment.vehicle_id)
		var is_primary: bool = bool(assignment.get("primary", false))
		active_siren_ids[identifier] = true
		if is_primary:
			fire_car.visible = true
			fire_car.instance_id = identifier
			var primary_offset := Vector3.ZERO
			if assignment.phase == "repair" and bool(assignment.get("jam_cleared", false)):
				primary_offset = Vector3(0, 0, -2.4)
			fire_car.position = map_position(assignment.vehicle) + Vector3(0, 0.18, 0) + primary_offset
			orient_service_vehicle_to_route(fire_car, assignment)
			fire_car.set_emergency_lights(assignment.phase == "travel", elapsed)
			if audio != null:
				audio.set_loop("fire_siren_" + identifier, "siren", "Effects", assignment.phase == "travel", assignment.vehicle, 0.28)
			continue
		active_ids[identifier] = true
		var engine: Node3D = fire_engine_nodes.get(identifier)
		if engine == null or not is_instance_valid(engine):
			engine = create_object(world, "fire_engine", identifier, map_position(assignment.vehicle))
			fire_engine_nodes[identifier] = engine
		engine.visible = true
		var roadside_offset := Vector3(0, 0, -2.4) if assignment.phase == "repair" and bool(assignment.get("jam_cleared", false)) else Vector3.ZERO
		engine.position = map_position(assignment.vehicle) + Vector3(0, 0.18, 0) + roadside_offset
		orient_service_vehicle_to_route(engine, assignment)
		engine.set_emergency_lights(assignment.phase == "travel", elapsed)
		if audio != null:
			audio.set_loop("fire_siren_" + identifier, "siren", "Effects", assignment.phase == "travel", assignment.vehicle, 0.28)
	for identifier in fire_engine_nodes:
		var engine: Node3D = fire_engine_nodes[identifier]
		if is_instance_valid(engine):
			engine.visible = active_ids.has(identifier)
		if audio != null and not active_ids.has(identifier):
			audio.set_loop("fire_siren_" + identifier, "siren", "Effects", false)
	if not game.fire_assignments().any(func(assignment): return bool(assignment.get("primary", false))):
		if fire_car != null and is_instance_valid(fire_car):
			fire_car.queue_free()
			fire_car = null
	for identifier in fire_engine_nodes.keys():
		if active_ids.has(identifier):
			continue
		var inactive_engine: Node3D = fire_engine_nodes[identifier]
		if is_instance_valid(inactive_engine):
			inactive_engine.queue_free()
		fire_engine_nodes.erase(identifier)
	if audio != null:
		for loop_key in audio.loops.keys():
			if str(loop_key).begins_with("fire_siren_") and not active_siren_ids.has(str(loop_key).trim_prefix("fire_siren_")):
				audio.set_loop(str(loop_key), "siren", "Effects", false)

func sync_police_vehicle() -> void:
	var police := world.get_node_or_null("PoliceVehicle") as Node3D
	if game.police_job.is_empty():
		if police != null:
			police.queue_free()
		if audio != null:
			audio.set_loop("police_siren", "siren", "Effects", false)
		return
	if police == null:
		police = create_object(world, "police_car", "PoliceVehicle", map_position(game.police_job.vehicle))
		police.name = "PoliceVehicle"
	police.visible = true
	police.position = map_position(game.police_job.vehicle) + Vector3(0, 0.18, 0)
	if int(game.police_job.route_index) < game.police_job.route.size():
		var point: Vector3 = map_position(game.police_job.route[int(game.police_job.route_index)])
		var direction := point - police.position
		if direction.length() > 0.01:
			police.rotation.y = atan2(direction.x, direction.z)
	police.set_emergency_lights(game.police_job.phase == "travel", elapsed)
	if audio != null:
		audio.set_loop("police_siren", "siren", "Effects", game.police_job.phase == "travel", game.police_job.vehicle, 0.3)

func sync_helicopter() -> void:
	var heli := world.get_node_or_null("PoliceHelicopter") as Node3D
	if game.heli_job.is_empty():
		if heli != null:
			heli.queue_free()
		if audio != null:
			audio.set_loop("heli", "siren", "Effects", false)
		return
	if heli == null:
		heli = HelicopterModel.build()
		world.add_child(heli)
	var here: Vector3 = map_position(game.heli_job.pos)
	var phase := str(game.heli_job.phase)
	var goal: Vector3 = map_position(game.heli_job.target if phase == "fly" else game.heli_job.origin)
	var direction := goal - here
	if phase != "hover" and direction.length() > 0.05:
		var wanted := atan2(direction.x, direction.z)
		heli.rotation.y = lerp_angle(heli.rotation.y, wanted, 0.12)
	heli.position = here
	var body := heli.get_node("Body") as Node3D
	(body.get_node("Rotor") as Node3D).rotation.y += 0.9
	(body.get_node("TailRotor") as Node3D).rotation.x += 0.9
	body.position.y = 7.5 + sin(elapsed * 3.0) * 0.12
	body.rotation.x = 0.1 if phase != "hover" else 0.0
	var blink := int(elapsed * 4.0) % 2 == 0
	(body.get_node("LightBlue") as MeshInstance3D).visible = blink
	(body.get_node("LightRed") as MeshInstance3D).visible = not blink
	(heli.get_node("Beam") as Node3D).visible = phase == "hover"

func sync_service_vehicle_parking() -> void:
	if game == null or territory_visuals == null:
		return
	for entry: Dictionary in game.territory.buildings:
		if str(entry.type_id) not in ["depot", "fire_station", "police_station", "hospital"]:
			continue
		var station_id := str(entry.instance_id)
		var station := territory_visuals.get_node_or_null(station_id) as Node3D
		if station != null:
			if str(entry.type_id) == "fire_station":
				var active_engines := game.fire_assignments().filter(func(assignment: Dictionary) -> bool: return str(assignment.get("depot_instance_id", "")) == station_id).size()
				# Only one engine is displayed in the yard. The reserve crew stays
				# inside the garage and remains available for a second fire call.
				station.set_parked_service_vehicle_count(1 if active_engines == 0 else 0)
			else:
				station.set_parked_service_vehicle_visible(not game.has_active_service_dispatch(station_id))

func open_fire_station_build() -> void:
	open_service_catalog("fire_station")
	refresh()

func construct(kind: String) -> void:
	if game.start_legacy_construction(selected, kind):
		audio.play_construction(game.plot_position(selected), kind)
		selection_kind = "construction_job"
		refresh()
	else:
		audio.play_ui("deny")

func update_crew_status() -> void:
	if status == null or not is_instance_valid(status):
		return
	if game.job == "":
		status.text = t("crew_available")
	else:
		var phase_text: String = t("return") if game.job_phase == "return" else (t("travel") if game.route_index < game.route.size() else t("repairing") % ceili(game.repair_left))
		status.text = t("busy") % [t(game.job), phase_text]

var prof := {}

func pf(name: String, start_usec: int) -> void:
	var spent: int = Time.get_ticks_usec() - start_usec
	var entry: Array = prof.get(name, [0, 0, 0])
	entry[0] += spent
	entry[1] = maxi(entry[1], spent)
	entry[2] += 1
	prof[name] = entry

func prof_report() -> Dictionary:
	var out := {}
	for name: String in prof:
		var entry: Array = prof[name]
		out[name] = "avg %.2f max %.1f ms" % [float(entry[0]) / maxf(1.0, float(entry[2])) / 1000.0, float(entry[1]) / 1000.0]
	prof.clear()
	for name: String in game.tick_prof:
		var entry: Array = game.tick_prof[name]
		out[name] = "avg %.2f max %.1f ms" % [float(entry[0]) / maxf(1.0, float(entry[2])) / 1000.0, float(entry[1]) / 1000.0]
	game.tick_prof.clear()
	return out

func _process(delta: float) -> void:
	sync_fog_view()
	var _pt := Time.get_ticks_usec()
	var _frame_start := _pt
	update_quest_button(delta)
	align_hud_toggle()
	update_hall_coin_marker(delta)
	update_power_fault_fx(delta)
	if world == null or camera == null:
		return
	_pt = Time.get_ticks_usec()
	ensure_legacy_visuals()
	pf("legacy_visuals", _pt)
	elapsed += delta
	external_location_elapsed += delta
	_pt = Time.get_ticks_usec()
	for campus: RegionalCampus in regional_campuses.values():
		if campus.visible:
			campus.animate(delta)
	pf("campus_animate", _pt)
	RegionalFog.animate(regional_fog, external_location_elapsed)
	achievement_notice_clock -= delta
	if achievement_notice_clock <= 0.0:
		achievement_notice_clock = 2.0
		show_achievement_news()
	backup_clock -= delta
	if backup_clock <= 0.0:
		backup_clock = 300.0
		autosave_backup()
	regional_refresh_clock -= delta
	if regional_refresh_clock <= 0.0:
		regional_refresh_clock = 0.6
		sync_region_events()
		update_region_button_badge()
		_pt = Time.get_ticks_usec()
		refresh_regional_campuses()
		pf("regional_refresh", _pt)
	completion_left = maxf(0, completion_left - delta)
	if fire_notice_left > 0:
		fire_notice_left = maxf(0, fire_notice_left - delta)
		fire_notice.visible = fire_notice_left > 0
		if fire_notice_left <= 0.0 and fire_notice_centered:
			fire_notice_centered = false
			layout_side_notices()
	blink_side_handles()
	announce_repair_phase()
	announce_season()
	announce_links()
	if game.market_order_fresh:
		game.market_order_fresh = false
		show_short_notice(tr_text("Новый заказ города: нужно %d продукции, награда %d монет.", "New city order: %d goods needed, reward %d coins.") % [game.market_order_amount, game.market_order_reward], 5.0)
	if energy_icon != null and energy_icon.visible:
		# Low or missing power blinks: fast and red when short, slow and amber when tight.
		var power_now: float = game.power_ratio
		if power_now < 0.85:
			var blink_speed := 7.0 if power_now < 0.6 else 3.0
			var pulse := 0.35 + 0.65 * absf(sin(elapsed * blink_speed))
			energy_icon.modulate.a = pulse
			energy_label.modulate.a = pulse
		else:
			energy_icon.modulate.a = 1.0
			energy_label.modulate.a = 1.0
	jam_notice_cooldown = maxf(0.0, jam_notice_cooldown - delta)
	if game.completed and not game.fire_triggered and elapsed >= 5.0:
		if game.start_fire():
			refresh()
	_pt = Time.get_ticks_usec()
	update_mission_visibility()
	pf("mission_vis", _pt)
	if selection_kind == "vehicle" and selected_vehicle_type in ["civilian_car", "delivery_truck", "city_bus"]:
		backoff_refresh_timer += delta
		if backoff_refresh_timer >= 0.5:
			backoff_refresh_timer = 0.0
			if backoff_state_key() != backoff_sheet_state:
				refresh()
	if selection_kind == "city_problem" and is_instance_valid(city_problem_timer_label) and game.incidents.has(selected_problem_id):
		city_problem_timer_label.text = city_problem_time_text(game.incidents[selected_problem_id])
	if OS.is_debug_build() and OS.has_feature("android"):
		diagnostic_clock += delta
		if diagnostic_clock >= 5:
			diagnostic_clock = 0
			print("FMT_METRICS ", JSON.stringify({"quality": quality, "fps": Engine.get_frames_per_second(), "citizens_pool": citizen_pool.get_child_count() if citizen_pool != null else 0, "citizens_on_screen": on_screen_citizen_count(), "map_size": str(viewport_container.get_child(0).size), "draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "safe_top": safe_top, "safe_bottom": safe_bottom, "selection": selection_kind, "job": game.job, "leak_fixed": game.leak_fixed, "signal_fixed": game.signal_fixed}))
			print("FMT_PROF ", JSON.stringify(prof_report()))
			print("FMT_CAMPAIGN ", JSON.stringify({"stage": game.campaign_stage, "empty_city_mode": game.empty_city_mode, "pending": game.campaign_complete_pending, "finished": game.campaign_finished, "goal_met": game.campaign_stage_goal_met(), "crystals": game.crystals, "need": game.campaign_crystal_need(), "logi_entry": not game.logistics_center_entry().is_empty(), "logi_allowed": game.can_build_logistics_center(), "farm_module0": game.farm_module_built(0), "farm_road": game.external_locations.road_built("farm_campus"), "intro_ack": game.campaign_intro_acknowledged_stage}))
	scenery.traffic_controller.signal_fixed = game.signal_fixed
	scenery.traffic_controller.service_position = car.position if car != null else Vector3(1000, 0, 1000)
	scenery.traffic_controller.service_active = game.job != "" and game.job != "fire" and car != null
	scenery.traffic_controller.blocking_positions.clear()
	_pt = Time.get_ticks_usec()
	tick_logistics_vehicles(delta)
	check_logistics_jam_notice()
	pf("logistics", _pt)
	_pt = Time.get_ticks_usec()
	tick_road_police(delta)
	pf("police", _pt)
	_pt = Time.get_ticks_usec()
	tick_ambulance(delta)
	pf("ambulance", _pt)
	_pt = Time.get_ticks_usec()
	sync_construction_site()
	pf("construction_sync", _pt)
	var fire_motion: Dictionary = {}
	for assignment: Dictionary in game.fire_assignments():
		var fire_id: String = str(assignment.instance_id)
		if assignment.phase == "repair" and not bool(assignment.get("jam_cleared", false)):
			scenery.traffic_controller.blocking_positions.append({"id": str(assignment.vehicle_id), "incident_id": fire_id, "position": map_position(assignment.vehicle)})
		fire_motion[fire_id] = 1.0
		if assignment.phase in ["travel", "return"] and int(assignment.route_index) < assignment.route.size():
			var current_fire := map_position(assignment.vehicle)
			var next_fire := map_position(assignment.route[int(assignment.route_index)])
			var fire_delta := next_fire - current_fire
			var fire_axis := "H" if absf(fire_delta.x) >= absf(fire_delta.z) else "V"
			var fire_direction := int(signf(fire_delta.x if fire_axis == "H" else fire_delta.z))
			var urgent_response: bool = str(assignment.get("phase", "")) == "travel"
			scenery.traffic_controller.blocking_positions.append({"id": str(assignment.vehicle_id), "position": current_fire, "moving_vehicle": true, "emergency": urgent_response, "axis": fire_axis, "direction": fire_direction, "half_extents": scenery.traffic_controller.service_half_extents("fire_engine", fire_axis)})
			var proposed_fire := current_fire.move_toward(next_fire, delta * 2.6)
			var intended_fire := current_fire.distance_to(proposed_fire)
			# The primary engine is evaluated below through movement_fraction. A
			# secondary engine uses priority only on the outbound emergency leg;
			# its return trip observes the ordinary signal phase.
			if intended_fire > 0.0001 and not bool(assignment.get("primary", false)):
				fire_motion[fire_id] = scenery.traffic_controller.service_travel_distance(current_fire, proposed_fire, delta, str(assignment.vehicle_id), urgent_response, "", "fire_engine") / intended_fire
	if not game.police_job.is_empty():
		var police_actor_id := "police_" + str(game.police_job.get("depot_instance_id", ""))
		if game.police_job.phase == "clearing":
			# The patrol pulls over to the kerb while clearing: it must not become the jam itself.
			fire_motion["police"] = 1.0
		if game.police_job.phase in ["travel", "return"] and int(game.police_job.route_index) < game.police_job.route.size():
			var police_current := map_position(game.police_job.vehicle)
			var police_next := map_position(game.police_job.route[int(game.police_job.route_index)])
			var police_delta := police_next - police_current
			var police_axis := "H" if absf(police_delta.x) >= absf(police_delta.z) else "V"
			var police_direction := int(signf(police_delta.x if police_axis == "H" else police_delta.z))
			var urgent_police_call: bool = str(game.police_job.phase) == "travel"
			scenery.traffic_controller.blocking_positions.append({"id": police_actor_id, "position": police_current, "moving_vehicle": true, "emergency": urgent_police_call, "axis": police_axis, "direction": police_direction, "half_extents": scenery.traffic_controller.service_half_extents("police_car", police_axis)})
			var police_proposed := police_current.move_toward(police_next, delta * 2.8)
			var police_intended := police_current.distance_to(police_proposed)
			if police_intended > 0.0001:
				var ignored_incident := str(game.police_job.get("incident_id", "")) if urgent_police_call else ""
				fire_motion["police"] = scenery.traffic_controller.service_travel_distance(police_current, police_proposed, delta, police_actor_id, urgent_police_call, ignored_incident, "police_car") / police_intended
	if scenery.traffic_controller.vehicles.size() > 2:
		scenery.traffic_controller.vehicles[2].managed = game.transit.active
	_pt = Time.get_ticks_usec()
	scenery.animate(elapsed)
	pf("scenery_animate", _pt)
	_pt = Time.get_ticks_usec()
	check_traffic_jam_notice()
	pf("jam_notice", _pt)
	_pt = Time.get_ticks_usec()
	game.transit.tick(delta, scenery.traffic_controller, game.territory)
	update_extra_buses(delta)
	pf("transit", _pt)
	_pt = Time.get_ticks_usec()
	if citizen_pool != null and is_instance_valid(citizen_pool):
		citizen_pool.tick(delta)
	pf("citizens", _pt)
	if transit_stats != null and is_instance_valid(transit_stats) and transit_stats.visible:
		transit_stats_clock += delta
		if transit_stats_clock >= 0.5:
			transit_stats_clock = 0.0
			update_transit_stats()
	var movement_fraction := 1.0
	if game.job != "" and game.route_index < game.route.size():
		var current := map_position(game.vehicle)
		var proposed := map_position(game.proposed_vehicle(delta))
		var intended := current.distance_to(proposed)
		if intended > 0.0001:
			var emergency_call: bool = game.job == "fire" and game.job_phase == "travel"
			var crew_vehicle_type := "fire_engine" if game.job == "fire" else "repair_van"
			var movement_actor_id := str(game.job_vehicle_id) if game.job == "fire" and str(game.job_vehicle_id) != "" else "crew_0"
			movement_fraction = scenery.traffic_controller.service_travel_distance(current, proposed, delta, movement_actor_id, emergency_call, "", crew_vehicle_type) / intended
	var construction_was_active: bool = not game.construction_job.is_empty()
	var completed_construction: Dictionary = game.construction_job.duplicate(true)
	_pt = Time.get_ticks_usec()
	var ticked: bool = game.tick(delta, true, movement_fraction, fire_motion)
	pf("game_tick", _pt)
	if ticked:
		if construction_was_active and game.construction_job.is_empty():
			territory_signature = ""
			audio.play_ui("success")
			handle_construction_finish(completed_construction)
		else:
			refresh()
	_pt = Time.get_ticks_usec()
	sync_construction_site()
	pf("construction_sync", _pt)
	if not game.parallel_finished.is_empty():
		game.parallel_finished.clear()
		territory_signature = ""
		audio.play_ui("success")
		refresh()
	_pt = Time.get_ticks_usec()
	audio.sync(game, camera.size / 2.2, delta)
	pf("audio_sync", _pt)
	_pt = Time.get_ticks_usec()
	audio.sync_traffic_ambience(scenery.traffic_controller.vehicles, camera.global_position)
	pf("audio_traffic", _pt)
	_pt = Time.get_ticks_usec()
	audio.sync_building_sounds(game.all_buildings(), camera.global_position, delta)
	pf("audio_buildings", _pt)
	_pt = Time.get_ticks_usec()
	update_crew_status()
	pf("crew_status", _pt)
	if car != null and is_instance_valid(car):
		car.position = map_position(game.vehicle) + Vector3(0, 0.18, 0)
		car.visible = game.job != "fire" and game.job != ""
	if fire_car != null and is_instance_valid(fire_car):
		fire_car.visible = game.job == "fire"
	if fire_car != null and is_instance_valid(fire_car) and fire_car.visual_root.get_child_count() > 0:
		var primary_model: Node = fire_car.visual_root.get_child(0)
		if primary_model.has_method("set_emergency_lights"):
			primary_model.set_emergency_lights(game.job == "fire" and game.job_phase == "travel", elapsed)
	if car != null and game.job != "" and game.job != "fire" and game.route_index < game.route.size():
		var direction: Vector3 = map_position(game.route[game.route_index]) - car.position
		if direction.length() > 0.01:
			car.rotation.y = atan2(direction.x, direction.z)
			if absf(direction.x) > absf(direction.z):
				car.position.z += signf(direction.x)
			else:
				car.position.x -= signf(direction.z)
	_pt = Time.get_ticks_usec()
	sync_fire_engine_nodes()
	pf("fire_nodes", _pt)
	_pt = Time.get_ticks_usec()
	sync_police_vehicle()
	sync_helicopter()
	pf("police_vehicle", _pt)
	_pt = Time.get_ticks_usec()
	sync_service_vehicle_parking()
	pf("parking", _pt)
	_pt = Time.get_ticks_usec()
	sync_building_status_indicators()
	pf("status_indicators", _pt)
	harvest_check_clock += delta
	if harvest_check_clock >= 0.5:
		harvest_check_clock = 0.0
		update_harvest_button()
	day_visual_clock += delta
	if day_visual_clock >= 0.5:
		day_visual_clock = 0.0
		apply_day_night()
	if leak_effect != null and is_instance_valid(leak_effect):
		leak_effect.visual_root.position.y = sin(elapsed * 6) * 0.12
	for marker_name in ["LeakMarker", "SignalMarker"]:
		var marker := world.get_node_or_null(marker_name) as Node3D
		if marker != null:
			marker.position.y = 5.2 + sin(elapsed * 2) * 0.15
	for road_signal in territory_visuals.get_children():
		if not road_signal.has_meta("expansion_intersection"):
			continue
		var offset: float = road_signal.get_meta("signal_offset", 0.0)
		road_signal.set_traffic_state(scenery.traffic_controller.phase("H", elapsed + offset), scenery.traffic_controller.phase("V", elapsed + offset))
	update_fire_visuals()
	update_city_problem_visuals()
	save_clock += delta
	if save_clock > 2:
		game.save_game()
		save_clock = 0
	pf("process_total", _frame_start)

func check_logistics_jam_notice() -> void:
	if jam_notice_cooldown > 0.0 or not game.police_job.is_empty() or scenery == null:
		return
	for vehicle: Dictionary in logistics_vehicles:
		var identifier := str(vehicle.get("id", ""))
		var truck: Node3D = vehicle.get("object")
		if identifier.is_empty() or truck == null or not is_instance_valid(truck) or not truck.visible:
			continue
		var stalled := float(vehicle.get("stalled_time", 0.0))
		if stalled < 0.5:
			logistics_jam_reported.erase(identifier)
		if stalled < 2.5 or bool(logistics_jam_reported.get(identifier, false)):
			continue
		if game.create_traffic_jam_at(truck.position):
			logistics_jam_reported[identifier] = true
			fire_notice_left = 5.0
			notice_portrait.texture = TownArt.art("police")
			fire_notice_label.text = tr_text("Затор у логистического грузовика · Откройте уведомление и вызовите полицию.", "Logistics truck jam · Open the notice and call police.")
			fire_notice.show()
			jam_notice_cooldown = 5.0
			return

func check_traffic_jam_notice() -> void:
	if jam_notice_cooldown > 0.0 or not game.police_job.is_empty() or scenery == null:
		return
	var jam_id := ""
	var blocker_position := Vector3.ZERO
	for blocker: Dictionary in scenery.traffic_controller.blocking_positions:
		var incident := str(blocker.get("incident_id", ""))
		if incident != "":
			jam_id = incident
			blocker_position = blocker.position
			break
	if jam_id == "":
		return
	for vehicle: Dictionary in scenery.traffic_controller.vehicles:
		if vehicle.node.type_id == "city_bus" or not vehicle.node.visible:
			continue
		if vehicle.node.position.distance_to(blocker_position) < 14.0 and scenery.traffic_controller.travel_distance(vehicle, 0.12) < 0.01:
			selected_fire_id = jam_id
			fire_notice_left = 4.0
			notice_portrait.texture = TownArt.art("police")
			fire_notice_label.text = tr_text("Затор у пожарной машины · Нажмите на технику и вызовите полицию.", "Fire engine traffic jam · Tap the vehicle and call police.")
			fire_notice.show()
			jam_notice_cooldown = 4.0
			return

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if placing_stop:
			cancel_stop_placement()
		else:
			close_sheet()
		get_viewport().set_input_as_handled()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		game.save_game_now()
		if audio != null:
			audio.shutdown()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		game.save_game_now()
		set_process(false)
		if audio != null:
			audio.set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_process(true)
		if audio != null:
			audio.set_paused(false)

func load_graphics() -> void:
	if OS.has_feature("mobile"):
		quality = "medium"
	if FileAccess.file_exists(settings_path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(settings_path))
		if data is Dictionary and data.get("quality") in ["low", "medium", "high"]:
			quality = data.quality

func set_quality(value: String) -> void:
	if value not in ["low", "medium", "high"]:
		return
	quality = value
	apply_quality()
	var file := FileAccess.open(settings_path + ".tmp", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"quality": quality}))
		file.close()
		DirAccess.rename_absolute(settings_path + ".tmp", settings_path)

func apply_quality() -> void:
	viewport_container.stretch_shrink = {"high": 1, "medium": 2, "low": 3}[quality]
	sunlight.shadow_enabled = quality != "low"
	var viewport := viewport_container.get_child(0) as SubViewport
	viewport.msaa_3d = Viewport.MSAA_DISABLED if quality == "low" else (Viewport.MSAA_2X if quality == "medium" else Viewport.MSAA_4X)
	if not game.empty_city_mode:
		scenery.traffic_controller.set_active_count(8 if quality == "low" else (16 if quality == "medium" else 24))
	else:
		sync_city_traffic()
	if citizen_pool != null and is_instance_valid(citizen_pool):
		citizen_pool.set_quality(quality)
	Engine.max_fps = 30 if quality == "low" else 60
	update_layout()

func sync_city_traffic() -> void:
	if not game.empty_city_mode or scenery == null or territory_visuals == null:
		return
	var signals: Array = []
	for node in territory_visuals.get_children():
		if node.get_meta("expansion_intersection", false):
			signals.append(node)
	var count := 0
	if game.population() > 0:
		count = 3 if quality == "low" else (5 if quality == "medium" else 8)
	var started_usec := Time.get_ticks_usec()
	scenery.traffic_controller.configure_grid(game.territory, count, game.transit.active, signals)
	_add_profile_service_refresh_stage("traffic_configure_grid_ms", started_usec)

func on_screen_citizen_count() -> int:
	if citizen_pool == null or camera == null or viewport_container.get_child_count() == 0:
		return 0
	var viewport := viewport_container.get_child(0) as SubViewport
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var count := 0
	for walker: Dictionary in citizen_pool.walkers:
		var visual: Sprite3D = walker.visual
		if not visual.visible or camera.is_position_behind(visual.global_position):
			continue
		if bounds.has_point(camera.unproject_position(visual.global_position)):
			count += 1
	return count


func open_settings() -> void:
	close_sheet()
	var dialog := AcceptDialog.new()
	dialog.theme = ui_theme
	dialog.title = "Настройки" if game.language == "ru" else "Settings"
	dialog.ok_button_text = t("audio_done")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	dialog.add_child(column)
	var quality_label := label(24, column, "Качество 3D" if game.language == "ru" else "3D quality", true)
	quality_label.custom_minimum_size.x = 400
	quality_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var quality_buttons := VBoxContainer.new()
	quality_buttons.add_theme_constant_override("separation", 8)
	column.add_child(quality_buttons)
	for value in ["low", "medium", "high"]:
		var caption: String = ({"low": "Экономное · A22", "medium": "Сбалансированное", "high": "Высокое · S21+"} if game.language == "ru" else {"low": "Low · A22", "medium": "Balanced", "high": "High · S21+"})[value]
		var choice := button(quality_buttons, caption, set_quality_from_menu.bind(value, dialog))
		choice.name = "Quality_" + value
		choice.set_meta("quality", value)
		choice.add_theme_font_size_override("font_size", 24)
		if value == quality:
			choice.add_theme_stylebox_override("normal", style(Color("d6eafa"), 12, Color("aad2ee")))
	var language_choice := button(column, "English / Русский", switch_language)
	language_choice.custom_minimum_size.y = 72
	var zoom_row := hbox(column)
	button(zoom_row, "−", change_zoom.bind(7.0))
	button(zoom_row, "+", change_zoom.bind(-7.0))
	button(column, tr_text("Копия сохранения…", "Save backup…"), open_save_transfer)
	if OS.is_debug_build():
		button(column, "Тест: +200 кристаллов", func():
			game.add_crystals(200)
			game.save_game_now()
			show_short_notice("Добавлено 200 ◆", 2.0)
		).name = "DebugAddCrystals"
		var perf_row := VBoxContainer.new()
		perf_row.name = "PerfToggles"
		perf_row.add_theme_constant_override("separation", 6)
		column.add_child(perf_row)
		label(16, perf_row, "FPS-диагностика (только отладка)", true)
		for entry in [["perf_pools", "Пятна света фонарей"], ["perf_trees", "Деревья"], ["perf_fog", "Туман/горизонт"], ["perf_campuses", "Локации целиком"]]:
			var group_name: String = entry[0]
			var toggle := button(perf_row, "%s: %s" % [entry[1], "ВКЛ" if not perf_hidden.get(group_name, false) else "выкл"], toggle_perf_group.bind(group_name, str(entry[1])))
			toggle.name = "Perf_" + group_name
			toggle.add_theme_font_size_override("font_size", 18)
			toggle.custom_minimum_size.y = 48
	button(column, t("audio"), open_audio_settings)
	reset_button = button(column, t("reset"), confirm_reset)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	decorate_dialog(dialog)
	popup_safe_dialog(dialog, Vector2i(450, 980 if OS.is_debug_build() else 770))
# ------------------------------------------------------ save copies
var perf_hidden := {}

func toggle_perf_group(group_name: String, caption: String) -> void:
	var hide: bool = not perf_hidden.get(group_name, false)
	perf_hidden[group_name] = hide
	if group_name == "perf_campuses":
		refresh_regional_campuses()
	else:
		get_tree().call_group(group_name, "set_visible", not hide)
	for node in find_children("Perf_" + group_name, "Button", true, false):
		node.text = "%s: %s" % [caption, "выкл" if hide else "ВКЛ"]

func open_save_transfer() -> void:
	var dialog := AcceptDialog.new()
	dialog.theme = ui_theme
	dialog.title = tr_text("Копия сохранения", "Save backup")
	dialog.ok_button_text = t("audio_done")
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	dialog.add_child(column)
	var note := label(18, column, tr_text("Сохраните город куда угодно: в память телефона, на Google Диск или другое облако через системное окно выбора.", "Save your city anywhere: phone storage, Google Drive or another cloud through the system picker."))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 400
	var export_button := button(column, tr_text("Сохранить в файл / на Диск…", "Save to file / Drive…"), pick_export_location.bind(dialog), true)
	export_button.name = "SaveExport"
	var import_button := button(column, tr_text("Загрузить из файла…", "Load from file…"), pick_import_file.bind(dialog))
	import_button.name = "SaveImport"
	var backups := SaveTransfer.backups()
	label(18, column, tr_text("Автокопии (последние)", "Automatic copies (latest)"), true)
	if backups.is_empty():
		label(16, column, tr_text("Пока нет — копия делается каждые 5 минут и перед загрузкой.", "None yet — a copy is made every 5 minutes and before a load."))
	for index in range(mini(4, backups.size())):
		var file_name: String = backups[index]
		var restore := button(column, restore_caption(file_name), confirm_restore_backup.bind(file_name, dialog))
		restore.add_theme_font_size_override("font_size", 18)
		restore.custom_minimum_size.y = 56
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	decorate_dialog(dialog)
	popup_safe_dialog(dialog, Vector2i(450, 700))

func restore_caption(file_name: String) -> String:
	var base := file_name.get_basename()
	var parts := base.split("_")
	var kind := tr_text("до загрузки", "before load") if parts[0] == "before" else tr_text("авто", "auto")
	var stamp := parts[parts.size() - 2] + " " + parts[parts.size() - 1] if parts.size() >= 2 else base
	if stamp.length() >= 15:
		stamp = "%s.%s %s:%s" % [stamp.substr(6, 2), stamp.substr(4, 2), stamp.substr(9, 2), stamp.substr(11, 2)]
	return tr_text("Восстановить: %s · %s", "Restore: %s · %s") % [kind, stamp]

func can_use_native_file_dialog() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)

func pick_export_location(dialog: Window) -> void:
	game.save_game_now()
	var name := SaveTransfer.export_name()
	if not can_use_native_file_dialog():
		var fallback := "user://exports/" + name
		DirAccess.make_dir_recursive_absolute("user://exports")
		var done := SaveTransfer.export_to(fallback, game.save_path)
		show_short_notice(tr_text("Копия сохранена: %s", "Copy saved: %s") % ProjectSettings.globalize_path(fallback) if done else tr_text("Не удалось сохранить копию", "Could not save the copy"), 6.0)
		return
	DisplayServer.file_dialog_show(tr_text("Сохранить город", "Save city"), "", name, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.json ; Fix My Town"]), on_export_location_picked)

func on_export_location_picked(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		return
	var ok := SaveTransfer.export_to(paths[0], game.save_path)
	show_short_notice(tr_text("Город сохранён в выбранное место.", "City saved to the chosen place.") if ok else tr_text("Не удалось записать в это место. Выберите другое, например «Загрузки».", "Could not write there. Pick another place, such as Downloads."), 6.0)

func pick_import_file(dialog: Window) -> void:
	if not can_use_native_file_dialog():
		show_short_notice(tr_text("Выбор файла недоступен на этом устройстве.", "File picking is not available on this device."), 5.0)
		return
	DisplayServer.file_dialog_show(tr_text("Загрузить город", "Load city"), "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.json ; Fix My Town"]), on_import_file_picked)

func on_import_file_picked(status: bool, paths: PackedStringArray, _filter: int) -> void:
	if not status or paths.is_empty():
		return
	var text := SaveTransfer.read_text(paths[0])
	var info := SaveTransfer.inspect(text)
	if not bool(info.get("ok", false)):
		show_short_notice(tr_text("Это не сохранение Fix My Town или файл повреждён.", "This is not a Fix My Town save, or the file is damaged."), 6.0)
		return
	confirm_import(text, info)

func confirm_import(text: String, info: Dictionary) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.theme = ui_theme
	dialog.title = t("confirm")
	dialog.dialog_text = tr_text("Заменить текущий город сохранением из файла (этап %d)? Текущий город сначала сохранится в автокопию.", "Replace the current city with the file (stage %d)? The current city is backed up first.") % int(info.stage)
	dialog.ok_button_text = t("ok")
	dialog.cancel_button_text = t("cancel")
	add_child(dialog)
	dialog.confirmed.connect(func():
		game.save_game()
		var result := SaveTransfer.import_text(text, game.save_path)
		if bool(result.get("ok", false)):
			get_tree().reload_current_scene()
		else:
			show_short_notice(tr_text("Не удалось загрузить сохранение.", "Could not load the save."), 5.0))
	dialog.close_requested.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	decorate_dialog(dialog)
	popup_safe_dialog(dialog)

func confirm_restore_backup(file_name: String, dialog: Window) -> void:
	var text := SaveTransfer.read_text(SaveTransfer.BACKUP_DIR + "/" + file_name)
	var info := SaveTransfer.inspect(text)
	if not bool(info.get("ok", false)):
		show_short_notice(tr_text("Эта копия повреждена.", "This copy is damaged."), 4.0)
		return
	dialog.queue_free()
	confirm_import(text, info)

func autosave_backup() -> void:
	SaveTransfer.make_backup(game.save_path, "auto")

func confirm_reset() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.theme = ui_theme
	dialog.title = t("confirm")
	dialog.dialog_text = t("reset_info")
	dialog.ok_button_text = t("ok")
	dialog.cancel_button_text = t("cancel")
	add_child(dialog)
	dialog.confirmed.connect(func():
		var previous_language: String = game.language
		audio.reset_state()
		game = Simulation.new(false)
		game.defer_saves = DisplayServer.get_name() != "headless"
		game.start_empty_city()
		game.language = previous_language
		# Persist the clean city before reloading; deferred autosave would restore
		# the previous city on the next _ready().
		game.save_pending = false
		game.save_flush_clock = 0.0
		game.save_game_now()
		get_tree().reload_current_scene())
	dialog.close_requested.connect(dialog.queue_free)
	dialog.canceled.connect(func():
		audio.play_ui("cancel")
		dialog.queue_free())
	dialog.get_ok_button().custom_minimum_size.y = 72
	dialog.get_cancel_button().custom_minimum_size.y = 72
	decorate_dialog(dialog)
	popup_safe_dialog(dialog)


func open_audio_settings() -> void:
	close_sheet()
	var dialog := AcceptDialog.new()
	dialog.theme = ui_theme
	dialog.title = t("audio")
	dialog.ok_button_text = t("audio_done")
	dialog.min_size = Vector2i(420, 320)
	var column := VBoxContainer.new()
	dialog.add_child(column)
	for channel: String in AudioManager.CHANNELS:
		var row := HBoxContainer.new()
		column.add_child(row)
		var name_label := label(18, row)
		name_label.text = t(channel)
		name_label.custom_minimum_size.x = 140
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.value = audio.levels[channel] * 100
		slider.custom_minimum_size = Vector2(180, 72)
		row.add_child(slider)
		slider.value_changed.connect(func(value: float): audio.set_level(channel, value / 100.0))
	var note := label(14, column)
	note.text = t("music_note")
	note.custom_minimum_size = Vector2(390, 50)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	dialog.get_ok_button().custom_minimum_size.y = 72
	decorate_dialog(dialog)
	popup_safe_dialog(dialog, Vector2i(450, 470))


func _exit_tree() -> void:
	if audio != null and is_instance_valid(audio):
		audio.shutdown()
	# Compact cards detach this reusable container from the scene tree.
	# Detached nodes are not freed with the scene's children.
	if is_instance_valid(sheet_scroll) and sheet_scroll.get_parent() == null:
		sheet_scroll.free()

func viewport_point(world_point: Vector3) -> Vector2:
	return viewport_container.get_global_transform_with_canvas() * (camera.unproject_position(world_point) * viewport_container.stretch_shrink)

func set_quality_from_menu(value: String, dialog: Window) -> void:
	set_quality(value)
	for item in dialog.find_children("Quality_*", "Button", true, false):
		var active: bool = item.get_meta("quality") == quality
		item.add_theme_stylebox_override("normal", style(Color("d6eafa") if active else Color("f2f2ee"), 12, Color("aad2ee") if active else Color("dddcd6")))

func decorate_dialog(dialog: AcceptDialog) -> void:
	var buttons: Array[Button] = [dialog.get_ok_button()]
	if dialog is ConfirmationDialog:
		buttons.append(dialog.get_cancel_button())
	for item in buttons:
		item.custom_minimum_size = Vector2(140, 72)
		item.add_theme_font_size_override("font_size", 24)
		item.add_theme_stylebox_override("normal", style(Color("eef1ee"), 12, Color("d6d9d4")))
		item.add_theme_stylebox_override("hover", style(Color("dceafa")))
		item.add_theme_stylebox_override("pressed", style(Color("c5e2f5")))
		for property_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			item.add_theme_color_override(property_name, INK)

func popup_safe_dialog(dialog: AcceptDialog, requested: Vector2i = Vector2i(420, 300)) -> void:
	# A settings action may open another modal before its parent is freed.
	# Release the old exclusive window before showing the replacement.
	for existing in get_children():
		if existing is AcceptDialog and existing != dialog and existing.visible:
			existing.hide()
			existing.queue_free()
	# Native dialog_text imposes an unwrapped minimum width. Put all content
	# in a bounded scroll area; keep confirmation/cancel buttons outside it.
	var available := screen.size - Vector2(safe_left + safe_right + 32, safe_top + safe_bottom + 72)
	var width := mini(requested.x, int(available.x))
	var height := mini(requested.y, int(available.y))
	dialog.theme = ui_theme.duplicate()
	for dialog_type in ["AcceptDialog", "ConfirmationDialog"]:
		dialog.theme.set_constant("buttons_min_width", dialog_type, mini(140, maxi(100, (width - 48) / 2)))
	var contents := VBoxContainer.new()
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog.get_label().autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog.get_label().custom_minimum_size.x = 0
	if dialog.dialog_text != "":
		var message := Label.new()
		message.text = dialog.dialog_text
		message.add_theme_font_size_override("font_size", 20)
		contents.add_child(message)
		dialog.dialog_text = ""
	for child in dialog.get_children():
		if child is Control and child != dialog.get_label() and not child.is_ancestor_of(dialog.get_ok_button()):
			dialog.remove_child(child)
			contents.add_child(child)
	var scroll := ScrollContainer.new()
	scroll.name = "DialogContentScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2(0, 20)
	scroll.add_child(contents)
	dialog.add_child(scroll)
	for item in contents.find_children("*", "Control", true, false):
		item.custom_minimum_size.x = 0
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if item is Label or item is Button:
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if item is Button:
			item.clip_text = true
	for item in [dialog.get_ok_button(), dialog.get_cancel_button() if dialog is ConfirmationDialog else null]:
		if item != null:
			item.custom_minimum_size.x = 0
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.clip_text = true
			if width < 400:
				item.add_theme_font_size_override("font_size", 18)
	dialog.min_size = Vector2i.ZERO
	dialog.popup_centered(Vector2i(width, height))
	# Label wrapping updates minimum sizes deferred. Refit after those updates,
	# otherwise Window retains the old unwrapped width even with smaller content.
	call_deferred("fit_safe_dialog", dialog, requested)

func fit_safe_dialog(dialog: AcceptDialog, requested: Vector2i) -> void:
	if not is_instance_valid(dialog) or not dialog.visible:
		return
	var available := screen.size - Vector2(safe_left + safe_right + 32, safe_top + safe_bottom + 72)
	dialog.min_size = Vector2i.ZERO
	dialog.size = Vector2i(mini(requested.x, int(available.x)), mini(requested.y, int(available.y)))
	dialog.position = Vector2i(int(safe_left + 16 + (available.x - dialog.size.x) / 2), int(safe_top + 40 + (available.y - dialog.size.y) / 2))

func tr_text(ru: String, en: String) -> String:
	return ru if game.language == "ru" else en

func quality_name(score: float) -> String:
	if score < 0:
		return tr_text("Нет данных", "No data")
	return QUALITY_NAMES[0 if game.language == "ru" else 1][Simulation.quality_band(score)]

func quality_color(score: float) -> Color:
	return QUALITY_COLORS[Simulation.quality_band(score)]

func open_district_status() -> void:
	selection_kind = "district_status"
	selected = -1
	active_tab = "district"
	refresh()

func toggle_quality() -> void:
	close_sheet()
	quality_mode = not quality_mode
	refresh()

func toggle_hud() -> void:
	hud_collapsed = not hud_collapsed
	if audio != null:
		audio.play_ui("tap")
	update_layout()
	if region_overview_active:
		rebuild_region_chips()

func start_quest() -> void:
	if quest_game != null or not game.quest_available():
		return
	var kind: String = game.quest_kind()
	quest_game = quest_script(kind).new()
	screen.add_child(quest_game)
	quest_game.setup(kind, game.language)
	quest_game.finished.connect(on_quest_finished)
	quest_button.visible = false

func quest_script(kind: String) -> GDScript:
	match kind:
		"ambulance": return AmbulanceDrive
		"police": return PoliceChase
		"fire": return FireRescue
		"pizza": return PizzaCourier
	return QuestGame

func quest_title(kind: String) -> String:
	return quest_script(kind).title_of(kind, game.language)

func on_quest_finished(kind: String, success: bool) -> void:
	var played := 0.0
	if quest_game != null:
		var total: Variant = quest_game.get("duration")
		if total == null:
			total = quest_game.get("DURATION")
		var left: Variant = quest_game.get("time_left")
		if total != null and left != null:
			played = maxf(0.0, float(total) - float(left))
		quest_game.queue_free()
		quest_game = null
	var reward: Dictionary = game.finish_quest(success, played)
	var title := quest_title(kind)
	if success:
		var detail := ""
		if reward.has("cash"):
			detail = tr_text("Награда: %d монет", "Reward: %d coins") % int(reward.cash)
		elif reward.has("boost"):
			var boost_name := str(reward.boost)
			for entry: Dictionary in BOOST_CATALOG:
				if str(entry.id) == boost_name:
					detail = tr_text("Награда: буст «%s» на 1 час", "Reward: boost “%s” for 1 hour") % tr_text(str(entry.ru), str(entry.en))
		show_short_notice("★ " + title + " · ◆ +%d" % int(reward.get("crystals", 0)) + (" · " + detail if detail != "" else ""), 5.0, true)
	else:
		show_short_notice(title + " · " + tr_text("не успели, в следующий раз получится!", "too slow, next time!") + (" · ◆ +%d" % int(reward.get("crystals", 0)) if int(reward.get("crystals", 0)) > 0 else ""), 4.0, true)
	refresh()

func call_candidate_helicopter() -> void:
	var incident_id: String = game.helicopter_candidate()
	if incident_id != "":
		call_helicopter(incident_id)

func update_heli_button() -> void:
	if heli_button == null:
		return
	var incident_id: String = game.helicopter_candidate() if game.has_police_base() else ""
	heli_button.visible = incident_id != "" and quest_game == null
	if not heli_button.visible:
		return
	heli_button.disabled = not game.can_call_helicopter(incident_id)
	heli_button.tooltip_text = tr_text("Вызвать полицейский вертолёт · $%d", "Call police helicopter · $%d") % game.HELI_COST
	heli_button.position = Vector2(screen.size.x - safe_right - 92.0, maxf(screen.size.y * 0.28, safe_top + 90.0) + 96.0)

func update_quest_button(delta: float) -> void:
	# A dialog or overlay created while a mini game runs (construction finished,
	# stage intro, subsidy offer) would sit above it and swallow every tap.
	if quest_game != null and is_instance_valid(quest_game) and quest_game.get_parent() == screen and quest_game.get_index() != screen.get_child_count() - 1:
		screen.move_child(quest_game, screen.get_child_count() - 1)
	if quest_button == null:
		return
	quest_check_clock -= delta
	if quest_check_clock <= 0.0:
		quest_check_clock = 1.0
		update_mission_visibility()
		quest_button.visible = quest_game == null and game.quest_available()
		update_heli_button()
		check_tips()
		var quest_id: String = game.quest_kind()
		quest_button.icon = TownArt.art({"ambulance":"disease", "fire":"fire", "pizza":"pizza", "police":"police"}.get(quest_id, "star"))
		quest_button.tooltip_text = tr_text("Мини-квест: ", "Mini quest: ") + quest_title(quest_id)
	if quest_button.visible:
		var quest_y := region_overview_button.position.y + region_overview_button.size.y + 12.0
		if region_chip_row.visible:
			quest_y = maxf(quest_y, region_chip_row.get_rect().end.y + 10.0)
		quest_button.position = Vector2(screen.size.x - safe_right - quest_button.size.x, quest_y)
		heli_button.position = quest_button.position + Vector2(0, 96)

# One-time, low-key hints: each appears once per device, never while another
# notice is on screen, and at most one every ~25 seconds.
func check_tips() -> void:
	if not tips_loaded:
		tips_loaded = true
		if FileAccess.file_exists(TIPS_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIPS_PATH))
			if parsed is Dictionary:
				tips_seen = parsed
	tip_cooldown -= 1.0
	if game != null and game.key_building_lost != "":
		var lost_name: String = t(game.key_building_lost)
		game.key_building_lost = ""
		show_short_notice(tr_text("Снесено: %s. Он нужен для заданий — постройте заново в другом месте.", "Demolished: %s. Quests need it — rebuild it elsewhere.") % lost_name, 6.0)
	if tip_cooldown > 0.0 or game == null or quest_game != null or fire_notice.visible:
		return
	if world == null or region_overview_active:
		return
	if game.empty_city_mode and game.budget <= 0 and game.can_offer_subsidy():
		offer_tip("subsidy", "Деньги закончились: нажмите на мэрию (золотой $) — город окажет поддержку.", "Out of money: tap the city hall (golden $) — the city will help.")
	elif quest_button != null and quest_button.visible:
		offer_tip("quest", "Доступна мини-игра — кнопка справа. За победу даются кристаллы ◆ для новых этапов.", "A mini game is ready — button on the right. Winning gives ◆ crystals for new stages.")
	elif Art.night_on:
		offer_tip("night", "Ночью включите режим «Состояние»: здания подсветятся неоновыми рамками.", "At night try the Condition view: buildings get neon outlines.")
	elif game.territory.buildings.size() >= 4 and game.power_ratio < 0.5:
		offer_tip("power", "Не хватает энергии: постройте ветряк, солнечную панель или электростанцию.", "Not enough power: build a wind turbine, solar panel or power plant.")

func offer_tip(id: String, ru: String, en: String) -> void:
	if bool(tips_seen.get(id, false)):
		return
	tips_seen[id] = true
	tip_cooldown = 25.0
	var file := FileAccess.open(TIPS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(tips_seen))
	show_short_notice(tr_text(ru, en), 6.0)

# Broken power plants crackle: lightning arcs, sparks jumping over the blocks,
# a flickering light and a warning sign.
func update_power_fault_fx(delta: float) -> void:
	if game == null or world == null:
		return
	for identifier in game.power_faults.keys():
		var id := str(identifier)
		if not power_fault_fx.has(id) or not is_instance_valid(power_fault_fx[id].root):
			var entry: Dictionary = game.territory.building_by_id(id)
			if entry.is_empty():
				continue
			power_fault_fx[id] = make_power_fault_fx(game.territory.building_center(entry))
			if not power_fault_known.has(id):
				power_fault_known[id] = true
				show_short_notice(tr_text("⚡ Авария на электростанции! Нажмите на неё и почините — иначе убыток и отключения.", "⚡ Power plant failure! Tap it and repair it, or you will lose coins and power."), 6.0)
				audio.play_ui("deny")
		animate_power_fault_fx(power_fault_fx[id], delta)
	for identifier in power_fault_fx.keys():
		if not game.power_faults.has(identifier):
			var fx: Dictionary = power_fault_fx[identifier]
			if is_instance_valid(fx.root):
				fx.root.queue_free()
			power_fault_fx.erase(identifier)
			power_fault_known.erase(identifier)

func make_power_fault_fx(center: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "PowerFaultFx"
	root.position = center
	world.add_child(root)
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color("ffe24a")
	var bolt_material := StandardMaterial3D.new()
	bolt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_material.albedo_color = Color("2cc4ff")
	var sparks: Array[MeshInstance3D] = []
	for i in 10:
		var spark := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.3, 0.3, 0.3)
		spark.mesh = mesh
		spark.material_override = spark_material
		spark.visible = false
		root.add_child(spark)
		sparks.append(spark)
	var segments: Array[MeshInstance3D] = []
	for i in 18:
		var seg := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.26, 0.26, 1.0)
		seg.mesh = mesh
		seg.material_override = bolt_material
		seg.visible = false
		root.add_child(seg)
		segments.append(seg)
	var light := OmniLight3D.new()
	light.light_color = Color("a8e4ff")
	light.omni_range = 14.0
	light.light_energy = 0.0
	light.position = Vector3(0, 4.0, 0)
	root.add_child(light)
	var sign_label := Label3D.new()
	sign_label.text = "⚡!"
	sign_label.font_size = 200
	sign_label.pixel_size = 0.012
	sign_label.modulate = Color("ffd23a")
	sign_label.outline_modulate = Color("7a2a00")
	sign_label.outline_size = 34
	sign_label.no_depth_test = true
	sign_label.shaded = false
	sign_label.double_sided = true
	sign_label.position = Vector3(0, 9.5, 0)
	root.add_child(sign_label)
	return {"root": root, "sparks": sparks, "segments": segments, "light": light, "sign": sign_label, "clock": 0.0, "bolt_clock": 0.0}

func animate_power_fault_fx(fx: Dictionary, delta: float) -> void:
	var root: Node3D = fx.root
	fx.clock = float(fx.clock) + delta
	fx.bolt_clock = float(fx.bolt_clock) - delta
	var sign_label: Label3D = fx.sign
	sign_label.position.y = 9.5 + sin(float(fx.clock) * 5.0) * 0.5
	sign_label.visible = fposmod(float(fx.clock), 1.0) < 0.7
	var light: OmniLight3D = fx.light
	light.light_energy = 0.0 if randf() < 0.55 else randf_range(1.5, 4.5)
	for spark: MeshInstance3D in fx.sparks:
		if randf() < 0.18:
			spark.visible = true
			spark.position = Vector3(randf_range(-4.6, 1.2), randf_range(0.8, 4.6), randf_range(-3.6, 3.4)) if randf() < 0.45 else Vector3([-3.5, 0.5][randi() % 2] + randf_range(-0.9, 0.9), randf_range(1.2, 3.0), randf_range(3.6, 4.8))
			var size := randf_range(0.35, 0.8)
			spark.scale = Vector3.ONE * size / 0.3
		elif randf() < 0.5:
			spark.visible = false
	# A new lightning arc every fraction of a second, then it fades.
	if float(fx.bolt_clock) <= 0.0:
		fx.bolt_clock = randf_range(0.1, 0.35)
		var segments: Array = fx.segments
		var arcs := 3
		var per_arc := segments.size() / arcs
		for arc in arcs:
			var show_arc := randf() < 0.75
			var point := Vector3([-3.5, 0.5, -1.2][randi() % 3] + randf_range(-0.6, 0.6), randf_range(2.6, 5.4), randf_range(3.8, 4.4) if randf() < 0.6 else randf_range(0.5, 3.0))
			var target := Vector3(randf_range(-4.5, 4.5), randf_range(0.3, 2.0), randf_range(-4.5, 4.5))
			for step in per_arc:
				var seg: MeshInstance3D = segments[arc * per_arc + step]
				seg.visible = show_arc
				if not show_arc:
					continue
				var next := point.lerp(target, 1.0 / float(per_arc - step))
				next += Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 0.4), randf_range(-0.8, 0.8)) * (1.0 if step < per_arc - 1 else 0.0)
				var length := maxf(point.distance_to(next), 0.05)
				var dir := next - point
				var up := Vector3.RIGHT if absf(dir.normalized().y) > 0.95 else Vector3.UP
				seg.position = (point + next) * 0.5
				var look := Basis.looking_at(dir.normalized(), up)
				seg.basis = Basis(look.x, look.y, look.z * length)
				point = next

func update_hall_coin_marker(_delta: float) -> void:
	# A golden spinning dollar over the city hall tells a broke player where
	# to tap for city support.
	var wanted: bool = game != null and game.empty_city_mode and game.budget <= 0 and game.can_offer_subsidy() and world != null
	if not wanted:
		if hall_coin_marker != null and is_instance_valid(hall_coin_marker):
			hall_coin_marker.visible = false
		return
	if hall_coin_marker == null or not is_instance_valid(hall_coin_marker):
		hall_coin_marker = Label3D.new()
		hall_coin_marker.name = "HallCoinMarker"
		hall_coin_marker.text = "$"
		hall_coin_marker.font_size = 220
		hall_coin_marker.pixel_size = 0.0084
		hall_coin_marker.modulate = Color("ffc928")
		hall_coin_marker.outline_modulate = Color("8a5a00")
		hall_coin_marker.outline_size = 36
		hall_coin_marker.double_sided = true
		hall_coin_marker.no_depth_test = true
		hall_coin_marker.shaded = false
		world.add_child(hall_coin_marker)
	var hall_pos: Variant = null
	for entry: Dictionary in game.territory.buildings:
		if entry.type_id == "city_hall":
			hall_pos = game.territory.building_center(entry)
			break
	if hall_pos == null:
		hall_coin_marker.visible = false
		return
	hall_coin_marker.visible = true
	var seconds := Time.get_ticks_msec() / 1000.0
	hall_coin_marker.position = (hall_pos as Vector3) + Vector3(0, 9.0 + sin(seconds * 2.4) * 0.6, 0)
	hall_coin_marker.rotation.y = seconds * 2.2

var boosts_settle_frames: int = 0
var hud_was_shown: bool = false

# Column widths of the HUD grid. The cell above and the cell below share a
# column, so both rows always have identical cell sizes.
func hud_column_widths() -> Array[float]:
	var compact_width: float = roundf(hud.size.x)
	return [
		clampf(compact_width * 0.35, 168.0, 184.0),
		roundf(clampf(compact_width * 0.21, 96.0, 104.0)),
		roundf(clampf(compact_width * 0.19, 88.0, 96.0)),
		68.0,
	]

func normalize_hud_button_sizes() -> void:
	if audio_button == null or boosts_button == null or hud == null:
		return
	var widths := hud_column_widths()
	var columns := [[day_panel, energy_panel], [budget_card, state_button], [rating_card, orders_button], [audio_button, boosts_button]]
	for index in range(columns.size()):
		var cell := Vector2(widths[index], 62.0)
		for item in columns[index]:
			if item != null:
				item.custom_minimum_size = cell
				item.size = cell
				item.size_flags_horizontal = Control.SIZE_FILL
				item.size_flags_vertical = Control.SIZE_FILL
	if day_panel != null and day_panel.has_node("TimeCard"):
		(day_panel.get_node("TimeCard") as Control).custom_minimum_size.x = widths[0]

func align_hud_toggle() -> void:
	if hud_toggle_button == null:
		return
	var edge_x: float = screen.size.x - safe_right - HUD_HANDLE_W
	if hud_collapsed:
		hud_toggle_button.position = Vector2(edge_x, safe_top + 8.0)
		hud_toggle_button.size = Vector2(HUD_HANDLE_W, 62)
		return
	# The crown is a regular cell in HudGrid. Only the edge handle is positioned
	# manually, so the crown cannot drift below the Region button.
	hud_toggle_button.position = Vector2(edge_x, hud.position.y)
	hud_toggle_button.size = Vector2(HUD_HANDLE_W, hud.size.y)


func order_status_text(status: String) -> String:
	match status:
		"active": return tr_text("Активный", "Active")
		"completed": return tr_text("Выполнен", "Completed")
		"expired": return tr_text("Просрочен", "Expired")
	return status

func build_orders_sheet() -> void:
	action_height = 520
	header(tr_text("Кристаллы", "Crystals"))
	var count_row := hbox(sheet_column, 12)
	var gem := TextureRect.new()
	gem.texture = TownArt.art("crystal")
	gem.custom_minimum_size = Vector2(64, 64)
	gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	count_row.add_child(gem)
	var count := label(40, count_row, str(game.crystals), true)
	count.name = "CrystalCount"
	var need: int = game.campaign_crystal_need()
	var stage_text := (tr_text("Для этапа %d нужно: %d", "Stage %d needs: %d") % [game.campaign_stage, need]) if need > 0 else (tr_text("Этап %d: кристаллы не нужны.", "Stage %d needs no crystals.") % game.campaign_stage)
	var stage_line := label(19, sheet_column, stage_text, true)
	stage_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var upgrade_line := label(17, sheet_column, tr_text("Улучшения: ◆2 для 2-го уровня, ◆4 для 3-го.", "Upgrades: ◆2 for level 2, ◆4 for level 3."))
	upgrade_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var how := label(17, sheet_column, tr_text("Кристаллы: победа — %d, честная игра до конца без победы — 1. Мини-игра открывается, когда построено нужное здание:", "Crystals: a win gives %d, a fair game played to the end gives 1. A mini game unlocks when its building is built:") % game.quest_crystal_reward(true))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var names := {"ambulance": [tr_text("Скорая", "Ambulance"), tr_text("Больница", "Hospital")], "police": [tr_text("Полиция", "Police"), tr_text("Полицейский участок", "Police station")], "fire": [tr_text("Пожарные", "Firefighters"), tr_text("Пожарная часть", "Fire station")], "pizza": [tr_text("Пицца", "Pizza"), tr_text("Пиццерия", "Pizzeria")]}
	for kind in ["ambulance", "police", "fire", "pizza"]:
		var unlocked: bool = game.quest_unlocked(kind)
		var wait: int = maxi(0, int(game.quest_ready.get(kind, 0)) - int(Time.get_unix_time_from_system()))
		var state_text: String
		if not unlocked:
			state_text = tr_text("постройте: %s", "build: %s") % names[kind][1]
		elif wait > 0:
			state_text = tr_text("через %d сек.", "in %d s") % wait
		else:
			state_text = tr_text("✓ доступна", "✓ ready")
		var line := label(19, sheet_column, "%s · %s" % [names[kind][0], state_text])
		line.add_theme_color_override("font_color", Color("337b52") if unlocked and wait <= 0 else (INK if unlocked else Color("9b6259")))

func open_achievement_gallery() -> void:
	selection_kind = "achievement_gallery"
	selected = -1
	active_tab = "district"
	refresh()

func achievement_rarity_color(id: String) -> Color:
	var def := Achievements.definition(id)
	return Achievements.RARITY_COLORS.get(str(def.get("rarity", "common")), Color("8c9aa8"))

# Art from assets/achievements/<id>.png when it exists; otherwise a coloured
# emblem (category colour + symbol), never a grey stub.
func achievement_art(id: String, size_px: int) -> Control:
	var def := Achievements.definition(id)
	var done: bool = game.achievement_completed(id)
	var cat: Dictionary = Achievements.CATEGORIES.get(str(def.get("category", "growth")), {})
	var color: Color = cat.get("color", Color("4f9a45"))
	var holder := PanelContainer.new()
	holder.custom_minimum_size = Vector2(size_px, size_px)
	holder.add_theme_stylebox_override("panel", style(color.darkened(0.35 if done else 0.1).lerp(Color("f4efe2"), 0.0 if done else 0.55), size_px / 6, achievement_rarity_color(id)))
	var texture := Achievements.art_texture(id)
	if texture != null:
		var rect := TextureRect.new()
		rect.texture = texture
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.modulate = Color.WHITE if done else Color(1, 1, 1, 0.55)
		holder.add_child(rect)
	else:
		var glyph := Label.new()
		glyph.text = str(cat.get("symbol", "★"))
		glyph.add_theme_font_size_override("font_size", int(size_px * 0.5))
		glyph.add_theme_color_override("font_color", Color("fff3c4") if done else color.darkened(0.2))
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		holder.add_child(glyph)
	return holder

var achievement_notice_clock := 4.0

func show_achievement_news() -> void:
	if game == null or game.achievement_news.is_empty():
		return
	var ids: Array = game.achievement_news.duplicate()
	game.achievement_news.clear()
	if ids.size() == 1:
		var def := Achievements.definition(str(ids[0]))
		show_short_notice(tr_text("Новая ачивка: %s", "New achievement: %s") % tr_text(str(def.ru), str(def.en)), 4.0)
	else:
		show_short_notice(tr_text("Новых ачивок: %d. Откройте галерею в разделе «Район».", "New achievements: %d. Open the gallery in the District tab.") % ids.size(), 5.0)

func open_achievement_card(id: String) -> void:
	var def := Achievements.definition(id)
	if def.is_empty():
		return
	game.evaluate_achievements()
	var record: Dictionary = game.achievement_record(id)
	var done: bool = bool(record.get("completed", false))
	var rarity_color := achievement_rarity_color(id)
	var dialog := AcceptDialog.new()
	dialog.name = "AchievementCard"
	dialog.theme = ui_theme
	dialog.title = tr_text("Ачивка", "Achievement")
	dialog.ok_button_text = tr_text("Закрыть", "Close")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 560)
	dialog.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)
	var art := achievement_art(id, 200)
	art.name = "AchievementCardArt"
	var art_center := HBoxContainer.new()
	art_center.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(art_center)
	art.custom_minimum_size = Vector2(200, 200)
	art_center.add_child(art)
	var title := label(26, column, tr_text(str(def.ru), str(def.en)), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rarity := label(19, column, Achievements.RARITY_NAMES[str(def.rarity)][game.language] if Achievements.RARITY_NAMES[str(def.rarity)].has(game.language) else str(def.rarity), true)
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity.add_theme_color_override("font_color", rarity_color.darkened(0.15))
	var description := label(18, column, tr_text(str(def.ru_d), str(def.en_d)))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var condition := label(17, column, tr_text("Условие: ", "Condition: ") + tr_text(str(def.ru_d), str(def.en_d)))
	condition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	condition.add_theme_color_override("font_color", Color("506477"))
	var bar := ProgressBar.new()
	bar.name = "AchievementProgress"
	bar.custom_minimum_size.y = 14
	bar.max_value = float(def.target)
	bar.value = minf(float(record.get("progress", 0.0)), float(def.target))
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", style(rarity_color, 7))
	column.add_child(bar)
	label(17, column, tr_text("Прогресс: ", "Progress: ") + game.achievement_progress_text(id))
	var reward_kind := str(def.reward.get("kind", ""))
	var reward := label(18, column, tr_text("Награда: ", "Reward: ") + tr_text(str(def.reward.ru), str(def.reward.en)), true)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward.add_theme_color_override("font_color", Color("337b52"))
	var status_text := tr_text("Получена локально", "Received locally")
	var received := str(record.get("received_at", ""))
	if done and received != "":
		status_text += " · " + received.substr(0, 10)
	var status := label(17, column, status_text if done else tr_text("Ещё не получена", "Not received yet"))
	status.add_theme_color_override("font_color", Color("337b52") if done else Color("6c7882"))
	var sync := label(14, column, Achievements.SYNC_NOTE_RU if game.language == "ru" else Achievements.SYNC_NOTE_EN)
	sync.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sync.add_theme_color_override("font_color", Color("8b6a99"))
	if done:
		var pinned: bool = game.pinned_achievement == id
		var pin_button := button(column, tr_text("Открепить", "Unpin") if pinned else tr_text("Закрепить в профиле", "Pin to profile"), func() -> void:
			game.pin_achievement("" if pinned else id)
			dialog.queue_free()
			open_achievement_card(id)
		)
		pin_button.name = "AchievementPinButton"
		if reward_kind in ["frame", "title"]:
			var equipped: bool = (reward_kind == "frame" and game.profile_frame == str(def.reward.id)) or (reward_kind == "title" and game.mayor_title == str(def.reward.id))
			var equip_button := button(column, tr_text("Надето", "Equipped") if equipped else tr_text("Надеть", "Equip"), func() -> void:
				game.equip_achievement_reward(id)
				dialog.queue_free()
				open_achievement_card(id)
			)
			equip_button.name = "AchievementEquipButton"
			equip_button.disabled = equipped
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	popup_safe_dialog(dialog, Vector2i(470, 680))

func build_achievement_gallery_sheet() -> void:
	action_height = 720
	header(tr_text("Галерея достижений", "Achievement gallery"), "star")
	game.evaluate_achievements()
	var total := Achievements.DEFS.size()
	var summary := label(20, sheet_column, tr_text("Получено: %d из %d", "Received: %d of %d") % [game.completed_achievement_count(), total], true)
	summary.add_theme_color_override("font_color", Color("b27a1b"))
	var intro := label(16, sheet_column, Achievements.SYNC_NOTE_RU if game.language == "ru" else Achievements.SYNC_NOTE_EN)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", Color("506477"))
	if game.mayor_title != "" or game.profile_frame != "":
		var gear := label(16, sheet_column, tr_text("Титул: %s · Рамка: %s", "Title: %s · Frame: %s") % [game.mayor_title if game.mayor_title != "" else "—", game.profile_frame if game.profile_frame != "" else "—"])
		gear.add_theme_color_override("font_color", Color("6b5aa6"))
	for category_id: String in Achievements.CATEGORY_ORDER:
		var cat: Dictionary = Achievements.CATEGORIES[category_id]
		var heading := label(21, sheet_column, "%s %s" % [cat.symbol, tr_text(str(cat.ru), str(cat.en))], true)
		heading.add_theme_color_override("font_color", (cat.color as Color).darkened(0.2))
		for def: Dictionary in Achievements.DEFS:
			if str(def.category) != category_id:
				continue
			var id := str(def.id)
			var done: bool = game.achievement_completed(id)
			var rarity_color := achievement_rarity_color(id)
			var card := PanelContainer.new()
			card.name = "Achievement_" + id
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			card.gui_input.connect(func(event: InputEvent) -> void:
				if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
					open_achievement_card(id)
			)
			card.add_theme_stylebox_override("panel", style(rarity_color.darkened(0.6) if done else Color("f3efe4"), 16, rarity_color if done else rarity_color.lightened(0.3)))
			sheet_column.add_child(card)
			var margin := MarginContainer.new()
			for side in ["left", "right", "top", "bottom"]:
				margin.add_theme_constant_override("margin_" + side, 10)
			margin.mouse_filter = Control.MOUSE_FILTER_PASS
			card.add_child(margin)
			var row := hbox(margin, 12)
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(achievement_art(id, 72))
			var text_column := VBoxContainer.new()
			text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_column.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(text_column)
			var name_label := label(19, text_column, tr_text(str(def.ru), str(def.en)), true)
			name_label.add_theme_color_override("font_color", Color("fff3c4") if done else INK)
			var progress := label(15, text_column, ("✓ " + tr_text("получено", "received")) if done else game.achievement_progress_text(id))
			progress.add_theme_color_override("font_color", Color("9be0a8") if done else Color("6c7882"))
			var tag := label(13, text_column, Achievements.RARITY_NAMES[str(def.rarity)][game.language])
			tag.add_theme_color_override("font_color", rarity_color.lightened(0.3) if done else rarity_color.darkened(0.2))
	button(sheet_column, t("cancel"), close_sheet).name = "CloseAchievementGallery"

func build_district_sheet() -> void:
	action_height = 420
	header(t("district_name"), "mayor")
	if game.empty_city_mode:
		label(20, sheet_column, tr_text("Этап %d · %s", "Stage %d · %s") % [game.campaign_stage, game.campaign_stage_title()], true)
		if game.post_campaign_available():
			var prestige := game.refresh_city_prestige()
			var prestige_label := label(21, sheet_column, tr_text("Престиж города: %d", "City prestige: %d") % prestige, true)
			prestige_label.add_theme_color_override("font_color", Color("b27a1b"))
			label(18, sheet_column, tr_text("Режим развития: улучшайте районы, службы и внешние зоны.", "Development mode: improve districts, services and regional zones."))
			var post_goal := label(19, sheet_column, game.post_campaign_goal_text())
			post_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			post_goal.add_theme_color_override("font_color", Color("337b52"))
			var post_progress := ProgressBar.new()
			post_progress.custom_minimum_size.y = 10
			post_progress.max_value = 1.0
			post_progress.value = game.post_campaign_goal_progress()
			post_progress.show_percentage = false
			post_progress.add_theme_stylebox_override("fill", style(Color("d49b29"), 5))
			sheet_column.add_child(post_progress)
		else:
			label(18, sheet_column, campaign_goal_text(game.campaign_stage))
		var chronicle := label(18, sheet_column, game.time_achievement_status())
		chronicle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chronicle.add_theme_color_override("font_color", Color("6b5aa6"))
		button(sheet_column, tr_text("Открыть галерею достижений", "Open achievement gallery"), open_achievement_gallery, true).name = "AchievementGalleryButton"
		if game.campaign_crystal_need() > 0:
			button(sheet_column, tr_text("Кристаллы: %d из %d  ›", "Crystals: %d of %d  ›") % [game.crystals, game.campaign_crystal_need()], open_orders_sheet)
	button(sheet_column, t("catalog_title"), open_catalog)
	if not game.fires.is_empty() or game.legacy_problem_available("leak") or game.legacy_problem_available("signal"):
		button(sheet_column, t("services"), select_tab.bind("services"), true)
	var score: float = game.district_quality()
	var condition := label(24, sheet_column, "● " + quality_name(score) + "  " + quality_trend, true)
	condition.add_theme_color_override("font_color", quality_color(score) if score >= 0 else INK)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	bar.value = maxf(0, score)
	bar.add_theme_stylebox_override("fill", style(quality_color(score) if score >= 0 else Color("a5acb0"), 6))
	sheet_column.add_child(bar)
	label(21, sheet_column, t("residents") % [game.population(), game.income()])
	var mood_report: Dictionary = game.district_happiness_report()
	if int(mood_report.score) >= 0:
		label(20, sheet_column, tr_text("Радость жителей: %d", "Resident happiness: %d") % int(mood_report.score)).name = "DistrictHappiness"
		for reason_key: String in mood_report.reasons:
			var reason_label := label(16, sheet_column, "• " + game.happiness_label(reason_key))
			reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			reason_label.add_theme_color_override("font_color", Color("b36b49"))
	var farm_capacity: float = game.farm_storage_capacity()
	if farm_capacity > 0.0:
		var farm_line := label(19, sheet_column, tr_text("Ферма: запас %d из %d · выпуск %d в минуту", "Farm: stock %d of %d · output %d per minute") % [roundi(game.farm_stock), roundi(farm_capacity), roundi(game.farm_production_per_minute())])
		farm_line.name = "FarmStock"
	add_farm_guidance()
	var hospitals: int = game.farm_type_count("hospital")
	var patrols: int = game.farm_type_count("police_station")
	var engines: int = game.farm_type_count("fire_station") * 2
	if hospitals + patrols + engines > 0:
		var service_line := label(18, sheet_column, tr_text("Службы свободны: скорые %d из %d · патрули %d из %d · пожарные машины %d из %d", "Services free: ambulances %d of %d · patrols %d of %d · fire engines %d of %d") % [hospitals - ambulance_jobs.size(), hospitals, patrols - road_police_units.size(), patrols, maxi(0, engines - game.fire_assignments().size()), engines])
		service_line.name = "ServiceCapacityLine"
		service_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if game.power_enabled():
		var power_line := label(19, sheet_column, tr_text("Энергия: даёт %d · нужно %d · накопитель %d из %d", "Power: supply %d · demand %d · battery %d of %d") % [roundi(game.power_supply()), roundi(game.power_demand()), roundi(game.battery_charge), roundi(game.battery_capacity())])
		power_line.name = "PowerLine"
		power_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if game.power_ratio < 0.6:
			power_line.add_theme_color_override("font_color", Color("b36b49"))
	if game.seasons_enabled():
		var heat_line := label(19, sheet_column, tr_text("Сезон: %s · тепло: даёт %d · нужно %d", "Season: %s · heat: supply %d · demand %d") % [season_label(game.season_key()), roundi(game.heat_supply()), roundi(game.heat_demand())])
		heat_line.name = "HeatLine"
		heat_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if game.is_winter() and game.heat_ratio() < 0.85:
			heat_line.add_theme_color_override("font_color", Color("b3402f"))
	var task_done := game.district_task_progress()
	label(18, sheet_column, tr_text("Построено домов: %d/%d", "Homes built: %d/%d") % [game.district_house_count(), game.district_house_limit])
	label(18, sheet_column, tr_text("Заданий выполнено: %d/%d", "Tasks complete: %d/%d") % [task_done, game.district_tasks.size()])
	var district_progress := ProgressBar.new()
	district_progress.custom_minimum_size.y = 10
	district_progress.max_value = maxf(1.0, float(game.district_tasks.size()))
	district_progress.value = task_done
	district_progress.show_percentage = false
	district_progress.add_theme_stylebox_override("fill", style(Color("5b9bd5"), 5))
	sheet_column.add_child(district_progress)
	var next_goal := ""
	if game.completed:
		var has_new_road := false
		var has_new_house := false
		for entry: Dictionary in game.all_buildings():
			if not entry.has("legacy_plot"):
				has_new_house = has_new_house or entry.type_id == "house"
		for row in range(game.territory.expansion_rows.x, game.territory.expansion_rows.y + 1):
			for col in range(game.territory.expansion_cols.x, game.territory.expansion_cols.y + 1):
				if game.territory.state_at(col, row) == "road":
					has_new_road = true
		if not has_new_road:
			next_goal = t("next_goal_clear")
		elif not has_new_house:
			next_goal = t("next_goal_house")
		else:
			next_goal = t("next_goal_expand")
	else:
		next_goal = t("next_goal_expand")
	var goal_label := label(18, sheet_column, next_goal)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label.add_theme_color_override("font_color", Color("506477"))
	var row := hbox(sheet_column)
	button(row, tr_text("Состояние", "Condition"), toggle_quality)
	button(row, tr_text("Транспорт", "Transit"), open_transit).name = "DistrictTransitButton"

func house_problems(index: int) -> Array:
	var data: Dictionary = game.house_quality(index)
	var issues: Array = []
	if not data.water:
		issues.append([tr_text("Нет воды — устраните протечку", "No water — repair the leak"), "leak"])
	if not data.services:
		issues.append([tr_text("Службы задерживаются — почините светофор", "Services delayed — repair the signal"), "signal"])
	if not data.transport:
		issues.append([tr_text("Нет транспорта — подключите остановку к маршруту", "No transit — connect a stop to a route"), "transit"])
	if data.environment < 20:
		issues.append([tr_text("Мало удобств — постройте парк или кафе", "Few amenities — build a park or café"), "build_tab"])
	return issues

func build_house_sheet() -> void:
	build_building_sheet()

func selected_grid_record() -> Dictionary:
	for entry: Dictionary in game.all_buildings():
		if entry.instance_id == grid_selected_id:
			return entry
	return {}

func build_grid_house_sheet() -> void:
	var entry := selected_grid_record()
	if entry.is_empty():
		return
	if entry.type_id != "house":
		action_height = 270 + (170 if game.power_fault_active(str(entry.instance_id)) else 0)
		header(t(entry.type_id) + (" · %d/3" % entry.level if Catalog.LEVELS.has(entry.type_id) else ""), entry.type_id)
		var premium_damage := game.house_damage(entry.instance_id)
		if premium_damage > 0:
			label(18, sheet_column, t("fire_damaged") % premium_damage).add_theme_color_override("font_color", Color("c96b52"))
			if not game.fires.has(str(entry.instance_id)):
				var restoration_cost: int = game.ruin_rebuild_cost(str(entry.instance_id)) if game.is_ruined(entry.instance_id) else 40 + premium_damage
				var restore_premium := button(sheet_column, (tr_text("Восстановить здание", "Restore building") if game.is_ruined(entry.instance_id) else tr_text("Устранить повреждения", "Repair damage")) + " · %d" % restoration_cost, func():
					if game.repair_fire_damage(entry.instance_id):
						show_short_notice(tr_text("Ремонт · Здание восстановлено.", "Repair · Building restored."), 3.0)
						audio.play_ui("success")
						close_sheet()
					else:
						audio.play_ui("deny")
						refresh(), true)
				restore_premium.disabled = game.budget < restoration_cost or game.construction_busy()
		if game.power_fault_active(str(entry.instance_id)):
			var fault_cost: int = game.power_fault_repair_cost(str(entry.instance_id))
			var fault_label := label(18, sheet_column, tr_text("⚡ Авария: выработка снижена, убыток около %d монет в минуту. Если не чинить — станция встанет.", "⚡ Failure: output is down, losing about %d coins a minute. Left alone, the plant stops.") % game.power_fault_loss_per_minute())
			fault_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fault_label.add_theme_color_override("font_color", Color("c96b52"))
			var fault_button := button(sheet_column, tr_text("Починить станцию · %d", "Repair plant · %d") % fault_cost, func():
				if game.repair_power_fault(str(entry.instance_id)):
					show_short_notice(tr_text("Ремонт · Электростанция работает.", "Repair · Power plant is running."), 3.0)
					audio.play_ui("success")
					close_sheet()
				else:
					audio.play_ui("deny")
					refresh(), true)
			fault_button.name = "RepairPowerPlant"
			fault_button.disabled = game.budget < fault_cost
		add_building_explanation(str(entry.type_id))
		if Catalog.is_farm(str(entry.type_id)):
			add_farm_status(entry)
		if Catalog.LEVELS.has(entry.type_id):
			label(20, sheet_column, building_effect(entry.type_id, entry.level)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if entry.type_id == "logistics_center":
				label(18, sheet_column, tr_text("Склады: %d / %d · в зоне доставки: %d зданий", "Warehouses: %d / %d · %d buildings in delivery range") % [game.logistics_warehouse_count(), game.logistics_warehouse_limit(), game.logistics_covered_buildings(entry.instance_id).size()]).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			elif entry.type_id == "warehouse":
				var logistics_center := game.logistics_center_entry()
				var supplied_by_center: bool = not logistics_center.is_empty() and game.territory.road_distance_between_buildings(logistics_center, entry, game.logistics_center_range()) >= 0
				label(18, sheet_column, tr_text("Связь с центром: %s · объектов вокруг: %d", "Connected to center: %s · nearby buildings: %d") % [tr_text("есть", "yes") if supplied_by_center else tr_text("нет", "no"), game.logistics_covered_buildings(entry.instance_id).size()]).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var next_price: int = Catalog.level_data(entry.type_id, entry.level).upgrade_cost
			var next_crystals: int = 0 if entry.type_id == "house" else game.upgrade_crystal_cost(entry.level)
			var improve := button(sheet_column, tr_text("Улучшить · %d", "Upgrade · %d") % next_price, func():
				selection_kind = "grid_upgrade"
				refresh(), true)
			var upgrade_unlocked: bool = not game.empty_city_mode or game.campaign_stage > entry.level or entry.type_id == "house"
			improve.text = tr_text("Улучшить · %d · ◆%d", "Upgrade · %d · ◆%d") % [next_price, next_crystals]
			improve.disabled = entry.level >= 3 or game.budget < next_price or game.crystals < next_crystals or game.construction_busy() or not upgrade_unlocked or not game.logistics_upgrade_allowed(entry)
			if not upgrade_unlocked:
				label(15, sheet_column, tr_text("Улучшение откроется на этапе %d", "Upgrade unlocks at stage %d") % (entry.level + 1))
			elif entry.type_id == "warehouse" and not game.logistics_upgrade_allowed(entry):
				label(15, sheet_column, tr_text("Сначала улучшите логистический центр", "Upgrade the logistics center first"))
		else:
			label(20, sheet_column, tr_text("Занимает участок и сохраняет своё состояние.", "Occupies the lot and keeps its own state."))
		if game.can_demolish_grid_building(entry.instance_id):
			button(sheet_column, tr_text("Ещё", "More"), open_grid_more).name = "MoreButton"
		elif entry.type_id == "city_hall":
			label(18, sheet_column, tr_text("Постоянный городской центр района.", "Permanent civic center of the district."))
			if game.can_offer_subsidy():
				button(sheet_column, tr_text("Получить поддержку города", "Get city support"), func():
					close_sheet()
					maybe_offer_subsidy(), true)
			if OS.is_debug_build():
				var reward_amount := game.debug_rewarded_placeholder_amount()
				button(sheet_column, tr_text("Тест рекламы · +%d монет", "Test ad · +%d coins") % reward_amount, show_rewarded_placeholder)
		return
	action_height = 430
	header(t("house") + " · %d/3" % entry.level, "house")
	var data: Dictionary = game.record_quality(entry)
	var condition := label(25, sheet_column, "● " + quality_name(data.score), true)
	condition.add_theme_color_override("font_color", quality_color(data.score))
	var resident_mood: Dictionary = game.house_happiness(entry)
	label(20, sheet_column, tr_text("Радость жителей: %d", "Resident happiness: %d") % int(resident_mood.score)).name = "ResidentHappiness"
	for issue_key: String in game.happiness_issues(resident_mood, 2):
		var issue_label := label(16, sheet_column, "• " + game.happiness_label(issue_key))
		issue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		issue_label.add_theme_color_override("font_color", Color("b36b49"))
	if bool(entry.get("shanty", false)):
		label(20, sheet_column, tr_text("Лачуга: жители протестуют. Снесите её и постройте обычный дом заново.", "Shanty: residents are protesting. Demolish it and rebuild a regular home from the start.")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var neglect_percent := game.housing_neglect_percent(entry.instance_id)
	var neglect_rate := game.housing_neglect_rate(entry.instance_id)
	if neglect_percent > 0 or neglect_rate > 0:
		var neglect_text := tr_text("Износ: %d%%", "Wear: %d%%") % neglect_percent
		if neglect_rate > 0:
			neglect_text += tr_text(" · +%d%% в минуту", " · +%d%% per minute") % neglect_rate
		label(18, sheet_column, neglect_text).add_theme_color_override("font_color", Color("b36b49"))
	if not data.transport:
		var issue := label(20, sheet_column, tr_text("Нет транспорта — нужна остановка на полезном маршруте", "No transit — a stop on a useful route is needed"))
		issue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not data.services:
		label(20, sheet_column, tr_text("Службы задерживаются — проверьте дорогу и светофор", "Services delayed — check the road and signal")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grid_damage := game.house_damage(grid_selected_id)
	var grid_ruined := game.is_ruined(grid_selected_id)
	if grid_damage > 0:
		label(20, sheet_column, t("fire_damaged") % grid_damage).add_theme_color_override("font_color", Color("c96b52"))
		if not game.fires.has(grid_selected_id):
			var grid_repair_price: int = game.ruin_rebuild_cost(grid_selected_id) if game.is_ruined(grid_selected_id) else 40 + grid_damage
			var grid_restore := button(sheet_column, (tr_text("Восстановить дом", "Rebuild home") if game.is_ruined(grid_selected_id) else tr_text("Восстановить дом", "Restore home")) + " · %d" % grid_repair_price, func():
				if game.repair_fire_damage(grid_selected_id):
					show_short_notice(tr_text("Ремонт · Здание восстановлено.", "Repair · Building restored."), 3.0)
					audio.play_ui("success")
					close_sheet()
				else:
					audio.play_ui("deny")
					refresh(), true)
			grid_restore.name = "RestoreDamagedHouse"
			grid_restore.disabled = game.budget < grid_repair_price
	add_building_explanation("house")
	var owned_house_sets: Array[Dictionary] = []
	for art_entry: Dictionary in CRYSTAL_SHOP_CATALOG:
		if str(art_entry.get("art_kind", "")) == "house" and game.crystal_art_owned(str(art_entry.id)):
			owned_house_sets.append(art_entry)
	if not owned_house_sets.is_empty():
		label(19, sheet_column, tr_text("Оформление дома", "House appearance"), true)
		var current_art_set := game.building_art_set(str(entry.instance_id))
		for art_entry: Dictionary in owned_house_sets:
			var art_id := str(art_entry.id)
			var art_button := button(sheet_column, tr_text(str(art_entry.ru), str(art_entry.en)) + (" ✓" if current_art_set == art_id else ""), func():
				if game.set_building_art_set(str(entry.instance_id), art_id):
					var house_object := territory_visuals.get_node_or_null(NodePath(str(entry.instance_id)))
					if house_object != null and house_object.has_method("set_art_set"):
						house_object.set_art_set(art_id)
					show_short_notice(tr_text("Оформление дома сохранено.", "House appearance saved."), 2.0)
					refresh()
			, current_art_set != art_id)
			art_button.name = "HouseArt_" + art_id
	label(20, sheet_column, t("residents") % [game.record_residents(entry), Catalog.level_data("house", entry.level).income])
	var narrow_screen: bool = screen.size.x < 420
	var row: HBoxContainer
	if not narrow_screen:
		row = hbox(sheet_column)
	var price: int = Catalog.level_data("house", entry.level).upgrade_cost
	var crystal_price: int = 0 if entry.type_id == "house" else game.upgrade_crystal_cost(entry.level)
	var improve := button(sheet_column if narrow_screen else row, tr_text("Улучшить · %d", "Upgrade · %d") % price if entry.level < 3 else tr_text("Максимум", "Maximum"), func():
		selection_kind = "grid_upgrade"
		refresh(), true)
	improve.name = "UpgradeButton"
	var next_house_stage_unlocked: bool = not game.empty_city_mode or game.campaign_stage > entry.level or entry.type_id == "house"
	if entry.level < 3:
		improve.text = tr_text("Улучшить · %d", "Upgrade · %d") % price if entry.type_id == "house" else tr_text("Улучшить · %d · ◆%d", "Upgrade · %d · ◆%d") % [price, crystal_price]
	improve.disabled = grid_ruined or bool(entry.get("shanty", false)) or entry.level >= 3 or game.crystals < crystal_price or game.construction_busy() or not next_house_stage_unlocked
	if grid_ruined:
		label(18, sheet_column, tr_text("Руины нельзя улучшать. Сначала восстановите дом.", "Ruins cannot be upgraded. Rebuild the home first.")).add_theme_color_override("font_color", Color("b35b49"))
	elif bool(entry.get("shanty", false)):
		label(18, sheet_column, tr_text("Эту постройку нельзя улучшить: сначала снесите лачугу, затем постройте дом заново.", "This structure cannot be upgraded: demolish the shanty, then build a new home.")).add_theme_color_override("font_color", Color("b35b49"))
	elif not next_house_stage_unlocked:
		label(16, sheet_column, tr_text("Новый архитектурный этап откроется на уровне %d.", "The next architectural stage unlocks at level %d.") % (entry.level + 1))
	button(sheet_column if narrow_screen else row, tr_text("Ещё", "More"), open_grid_more).name = "MoreButton"
	var inspected: bool = bool(entry.get("inspected", false))
	if not inspected:
		var inspect_button := button(sheet_column, tr_text("Проверить выезд бригады", "Check crew access"), dispatch_grid_inspection)
		inspect_button.name = "InspectGridHouse"
		inspect_button.disabled = game.job != "" or game.service_route(grid_selected_id).is_empty()
		status = label(19, sheet_column)
		update_crew_status()

func dispatch_grid_inspection() -> void:
	if game.dispatch_to_building(grid_selected_id):
		audio.play("siren", "Effects", game.vehicle)
	else:
		audio.play_ui("deny")
	refresh()

func build_grid_upgrade_sheet() -> void:
	var entry := selected_grid_record()
	if entry.is_empty():
		return
	action_height = 320
	header(tr_text("Предпросмотр · %d/3", "Preview · %d/3") % mini(3, entry.level + 1))
	label(22, sheet_column, building_effect(entry.type_id, mini(3, entry.level + 1))).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var price: int = Catalog.level_data(entry.type_id, entry.level).upgrade_cost
	var confirm := button(sheet_column, tr_text("Улучшить · %d", "Upgrade · %d") % price, func():
		if game.start_grid_upgrade(grid_selected_id):
			audio.play_construction(DistrictWorld.logical_position(entry.position), entry.type_id)
			selection_kind = "construction_job"
		else:
			selection_kind = "grid_house"
		refresh(), true)
	confirm.name = "ConfirmGridUpgrade"
	confirm.disabled = entry.level >= 3 or game.budget < price or game.construction_busy() or not game.logistics_upgrade_allowed(entry)
	button(sheet_column, t("cancel"), func():
		selection_kind = "grid_house"
		refresh()).name = "CancelGridUpgrade"

func open_grid_more() -> void:
	var entry := selected_grid_record()
	if entry.is_empty() or not game.can_demolish_grid_building(grid_selected_id):
		return
	var dialog := ConfirmationDialog.new()
	dialog.name = "GridDemolitionConfirmation"
	dialog.theme = ui_theme
	dialog.title = tr_text("Подтвердите снос", "Confirm demolition")
	dialog.ok_button_text = tr_text("Снести", "Demolish")
	dialog.cancel_button_text = t("cancel")
	var residents := game.record_residents(entry)
	var income_value := game.record_income(entry)
	dialog.dialog_text = tr_text("%s будет разобран примерно за 6 секунд. Участок освободится.\nЖители: −%d · доход: −%d/12 сек.\nТранспортный спрос и качество пересчитаются.\nВозврат: %d", "%s will be dismantled in about 6 seconds, freeing the lot.\nResidents: −%d · income: −%d/12 sec.\nTransit demand and quality will be recalculated.\nRefund: %d") % [t(entry.type_id), residents, income_value, game.grid_demolition_refund(grid_selected_id)]
	if game.is_last_key_building(entry):
		dialog.dialog_text += tr_text("\n\nВнимание: это единственное такое здание: оно нужно для заданий или этапа. После сноса его придётся построить заново.", "\n\nWarning: this is your only one. Quests or the stage need it, so you will have to rebuild it.")
	if Catalog.is_landscaping(entry.type_id):
		dialog.dialog_text = tr_text("Объект благоустройства будет удалён за 6 секунд; клетка освободится для нового оформления.", "The landscaping item will be removed in 6 seconds; the cell will be freed for another item.")
	var identifier := grid_selected_id
	var busy: bool = game.job != "" and game.target_instance_id == identifier
	if busy:
		dialog.dialog_text = tr_text("Дождитесь возвращения бригады в депо.", "Wait for the crew to return to the depot.")
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.get_ok_button().disabled = busy or not game.can_demolish_grid_building(identifier) or game.construction_busy()
	dialog.confirmed.connect(func():
		if game.start_grid_demolition(identifier):
			selection_kind = "construction_job"
			refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	popup_safe_dialog(dialog, Vector2i(480, 380))

func build_building_sheet() -> void:
	action_height = 0
	var kind: String = game.buildings[selected]
	var level_value: int = game.building_level(selected)
	var legacy_ruined := game.is_ruined("pine_district_legacy_%d" % selected)
	header(t(kind) + " · %d/3" % level_value, kind)
	var issues: Array = []
	if kind == "house":
		var data: Dictionary = game.house_quality(selected)
		var condition := label(25, sheet_column, "● " + quality_name(data.score), true)
		condition.add_theme_color_override("font_color", quality_color(data.score))
		issues = house_problems(selected)
		for i in range(mini(2, issues.size())):
			var issue := label(20, sheet_column, issues[i][0])
			issue.set_meta("house_problem", true)
		var damage := game.house_damage("pine_district_legacy_%d" % selected)
		if damage > 0:
			label(20, sheet_column, t("fire_damaged") % damage).add_theme_color_override("font_color", Color("c96b52"))
			if not game.fires.has("pine_district_legacy_%d" % selected):
				var house_id := "pine_district_legacy_%d" % selected
				var repair_price: int = game.ruin_rebuild_cost(house_id) if game.is_ruined(house_id) else 40 + damage
				var restore := button(sheet_column, (tr_text("Восстановить дом", "Rebuild home") if game.is_ruined(house_id) else tr_text("Восстановить дом", "Restore home")) + " · %d" % repair_price, func():
					if game.repair_fire_damage(house_id):
						show_short_notice(tr_text("Ремонт · Здание восстановлено.", "Repair · Building restored."), 3.0)
						audio.play_ui("success")
						close_sheet()
					else:
						audio.play_ui("deny")
						refresh(), true)
				restore.add_theme_font_size_override("font_size", 21 if screen.size.x < 420 else 24)
				restore.disabled = game.budget < repair_price
	else:
		label(22, sheet_column, building_effect(kind, level_value))
	if level_value < 3:
		label(20, sheet_column, tr_text("Следующий: ", "Next: ") + building_effect(kind, level_value + 1))
	else:
		label(20, sheet_column, tr_text("Достигнут третий уровень", "Level three reached"))
	var narrow_screen: bool = screen.size.x < 420
	var action_row: HBoxContainer
	if not narrow_screen:
		action_row = hbox(sheet_column)
	var improve_parent: Node = sheet_column if narrow_screen else action_row
	var improve := button(improve_parent, tr_text("Улучшить · %d", "Upgrade · %d") % game.upgrade_cost(selected) if level_value < 3 else tr_text("Максимум", "Maximum"), begin_upgrade, true)
	improve.name = "UpgradeButton"
	var legacy_crystals := 0 if kind == "house" else game.upgrade_crystal_cost(level_value)
	if level_value < 3:
		improve.text = tr_text("Улучшить · %d", "Upgrade · %d") % game.upgrade_cost(selected) if kind == "house" else tr_text("Улучшить · %d · ◆%d", "Upgrade · %d · ◆%d") % [game.upgrade_cost(selected), legacy_crystals]
	improve.disabled = legacy_ruined or level_value >= 3 or game.crystals < legacy_crystals or game.construction_busy()
	if legacy_ruined:
		label(18, sheet_column, tr_text("Руины нельзя улучшать. Сначала восстановите дом.", "Ruins cannot be upgraded. Rebuild the home first.")).add_theme_color_override("font_color", Color("b35b49"))
	var more := button(sheet_column if narrow_screen else action_row, tr_text("Ещё", "More"), open_building_more)
	if not narrow_screen:
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.custom_minimum_size.x = 100
	more.name = "MoreButton"
	button(sheet_column, tr_text("Маршрут автобуса", "Bus route"), open_transit).name = "BuildingTransitButton"
	if not issues.is_empty() and issues[0][1] != "transit":
		var key: String = issues[0][1]
		var caption: String = (tr_text("Устранить протечку", "Fix the leak") if key == "leak" else tr_text("Починить светофор", "Fix the signal")) if key in ["leak", "signal"] else tr_text("Открыть транспорт", "Open transit") if key == "transit" else t("build_tab")
		button(sheet_column, caption, house_action.bind(key))
	action_height = sheet_column.get_combined_minimum_size().y + 34

func house_action(key: String) -> void:
	if key in ["leak", "signal"]:
		select_problem(key)
	elif key == "transit":
		open_transit()
	else:
		select_tab("build_tab")

func house_details() -> void:
	if selected < 0:
		return
	var data: Dictionary = game.house_quality(selected)
	var dialog := AcceptDialog.new()
	dialog.theme = ui_theme
	dialog.title = t("house")
	dialog.ok_button_text = t("audio_done")
	dialog.dialog_text = tr_text("Качество жизни", "Quality of life") + ": %d/100 · %s\n" % [data.score, quality_name(data.score)]
	dialog.dialog_text += tr_text("Уровень здания: %d/3", "Building level: %d/3") % game.building_level(selected) + "\n"
	dialog.dialog_text += tr_text("Вода: ", "Water: ") + (tr_text("есть", "available") if data.water else tr_text("нет — устраните протечку", "none — repair the leak")) + "\n"
	dialog.dialog_text += tr_text("Службы: ", "Services: ") + (tr_text("доступны", "available") if data.services else tr_text("задержка — почините светофор", "delayed — repair the signal")) + "\n"
	dialog.dialog_text += tr_text("Транспорт: ", "Transit: ") + (tr_text("маршрут соединяет нужные точки", "route connects useful destinations") if data.transport else tr_text("нужны остановки и маршрут", "stops and a route are needed")) + "\n"
	dialog.dialog_text += tr_text("Окружение: ", "Amenities: ") + str(data.environment) + "/30"
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	popup_safe_dialog(dialog, Vector2i(490, 390))

func tline() -> RefCounted:
	return game.line_at(transit_line)

func open_transit() -> void:
	selection_kind = "transit"
	selected = -1
	placing_stop = false
	moving_stop_index = -1
	selected_stop_index = -1
	refresh()

func open_stop_card(index: int) -> void:
	if index < 0 or index >= tline().stops.size():
		return
	selection_kind = "stop"
	selected_stop_index = index
	selected = -1
	placing_stop = false
	moving_stop_index = -1
	active_tab = "district"
	refresh()

func tapped_existing_stop(point: Vector2) -> int:
	for index in range(tline().stops.size()):
		var marker := camera.unproject_position(tline().stop_position(tline().stops[index], game.territory) + Vector3(0, 1.2, 0))
		if marker.distance_to(point) <= stop_tap_radius():
			return index
	return -1

func tapped_stop_candidate(point: Vector2) -> int:
	var best := -1
	var best_distance := stop_tap_radius()
	for stop: Variant in tline().stops:
		var existing: Vector3 = tline().stop_position(stop, game.territory)
		best_distance = minf(best_distance, camera.unproject_position(existing + Vector3(0, 1.2, 0)).distance_to(point))
	for index in range(stop_marker_cells.size()):
		var cell := stop_marker_cells[index]
		var marker := camera.unproject_position(game.territory.cell_world(cell.x, cell.y) + Vector3(0, 2.4, 0))
		var distance := marker.distance_to(point)
		if distance < best_distance:
			best = index
			best_distance = distance
	return best

func stop_tap_radius() -> float:
	return 46.0 * render_scale / viewport_container.stretch_shrink

func displayed_stop_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var visible_rect := Rect2(Vector2.ZERO, screen.size / viewport_container.stretch_shrink)
	var center := (focus_point - TerritoryGrid.ORIGIN) / TerritoryGrid.CELL_SIZE
	# Сначала ограничиваем область и видимость, затем проверяем связность.
	for row in range(maxi(0, floori(center.z - 3)), mini(TerritoryGrid.HEIGHT, ceili(center.z + 3) + 1)):
		for col in range(maxi(0, floori(center.x - 3)), mini(TerritoryGrid.WIDTH, ceili(center.x + 3) + 1)):
			var point: Vector3 = game.territory.cell_world(col, row)
			if point.distance_to(focus_point) > 14.4 or not visible_rect.has_point(camera.unproject_position(point + Vector3(0, 2.4, 0))):
				continue
			var cell := Vector2i(col, row)
			if game.valid_stop_cell(cell, -1, transit_line):
				result.append(cell)
				if result.size() >= 12:
					return result
	return result

func stop_label(stop: Variant) -> String:
	var point: Vector3 = tline().stop_position(stop, game.territory)
	return "%.0f, %.0f" % [point.x, point.z]

func build_transit_sheet() -> void:
	transit_line = clampi(transit_line, 0, game.transit_lines().size() - 1)
	action_height = 470
	header(tr_text("Транспорт", "Transit"), "driver")
	transit_stats = label(22, sheet_column)
	transit_stats.visible = not placing_stop
	transit_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	update_transit_stats()
	if not game.transit_available():
		var locked := label(22, sheet_column, tr_text("Сначала постройте автобусное депо.", "Build a bus depot first."))
		locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	# line tabs: one button per line, plus "new line" when a depot allows it
	var tabs := hbox(sheet_column)
	var lines: Array = game.transit_lines()
	for number in range(lines.size()):
		var tab := button(tabs, tr_text("Линия %d", "Line %d") % (number + 1), select_transit_line.bind(number), number == transit_line)
		tab.name = "TransitLineTab%d" % (number + 1)
		tab.add_theme_color_override("font_color", lines[number].line_color().darkened(0.25))
	if game.can_add_line():
		button(tabs, "+", add_transit_line).name = "AddTransitLine"
	if lines.size() < Simulation.MAX_LINES and not game.can_add_line():
		var depot_hint := label(17, sheet_column, tr_text("Новая линия: постройте автобусное депо (каждое открывает ещё две линии).", "New line: build a bus depot (each one opens two more lines)."))
		depot_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if tline().stops.size() < Transit.MAX_STOPS:
		button(sheet_column, tr_text("Добавить остановку · 40", "Add a stop · 40"), begin_stop_placement, true)
	if tline().stops.size() > 0:
		var move_row := hbox(sheet_column)
		label(17, move_row, tr_text("Перенести:", "Move:"))
		for index in range(tline().stops.size()):
			button(move_row, "№%d" % (index + 1), begin_move_stop.bind(index)).name = "MoveStop%d" % (index + 1)
	if tline().stops.size() > 2 or (tline().stops.size() > 0 and not tline().active):
		button(sheet_column, tr_text("Убрать последнюю остановку", "Remove the last stop"), remove_last_stop).name = "RemoveLastStop"
	if tline().stops.size() >= 2:
		var launch := button(sheet_column, tr_text("Маршрут работает", "Route running") if tline().active else tr_text("Запустить автобус · 60", "Start bus · 60"), launch_transit, true)
		launch.disabled = tline().active or game.budget < 60
	if transit_line > 0:
		button(sheet_column, tr_text("Закрыть линию", "Close this line"), close_transit_line).name = "CloseTransitLine"
	var note := label(20, sheet_column, tr_text("Автобус ходит по остановкам туда и обратно. Линии с общей остановкой дают жителям выбор маршрутов. Каждый рейс приносит плату за проезд.", "Buses run back and forth. Lines sharing a stop give residents a choice. Every trip earns fares."))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func select_transit_line(number: int) -> void:
	transit_line = clampi(number, 0, game.transit_lines().size() - 1)
	transit_signature = ""
	refresh()

func add_transit_line() -> void:
	var number: int = game.add_line()
	if number >= 0:
		transit_line = number
		audio.play_ui("success")
	else:
		audio.play_ui("deny")
	transit_signature = ""
	refresh()

func close_transit_line() -> void:
	if game.remove_line(transit_line):
		transit_line = 0
		audio.play_ui("success")
	transit_signature = ""
	refresh()

func remove_last_stop() -> void:
	if game.remove_stop(tline().stops.size() - 1, transit_line):
		audio.play_ui("success")
	else:
		audio.play_ui("deny")
	transit_signature = ""
	refresh()

func build_bus_sheet() -> void:
	action_height = 430
	header(tr_text("Городской автобус", "City bus"), "pin")
	var metrics: Dictionary = game.transit_metrics()
	label(21, sheet_column, tr_text("Маршрут: %d остановки · охват %d жителей\nПолезные связи: %d · загрузка %d/%d\nЗадержка: %.0f сек.", "Route: %d stops · coverage %d residents\nUseful links: %d · load %d/%d\nDelay: %.0f sec.") % [game.transit.stops.size(), metrics.covered, metrics.served, metrics.load, metrics.capacity, maxf(game.transit.delay, game.transit.last_delay)])
	for index in range(game.transit.stops.size()):
		label(18, sheet_column, tr_text("Остановка %d · дорога %s" % [index + 1, stop_label(game.transit.stops[index])], "Stop %d · road %s" % [index + 1, stop_label(game.transit.stops[index])]))
	add_manual_traffic_control_action()
	button(sheet_column, tr_text("Открыть транспорт", "Open transit"), open_transit)

func manual_backoff_reason(identifier: String) -> String:
	if identifier == "" or scenery == null or scenery.traffic_controller == null:
		return "not_stuck"
	if selected_vehicle_type == "delivery_truck":
		return logistics_backoff_reason(identifier)
	if scenery.traffic_controller.manual_backoff_vehicle_id != "":
		return "busy"
	return scenery.traffic_controller.manual_backoff_block_reason(identifier)

func add_manual_traffic_control_action() -> void:
	if selected_vehicle_id == "" or scenery == null or scenery.traffic_controller == null:
		return
	if selected_vehicle_type not in ["civilian_car", "delivery_truck", "city_bus"]:
		return
	var reason := manual_backoff_reason(selected_vehicle_id)
	backoff_sheet_state = backoff_state_key()
	if reason == "":
		var control := button(sheet_column, tr_text("Разрулить затор", "Clear the gridlock"), request_selected_vehicle_backoff, true)
		control.name = "ManualTrafficControlButton"
		var note := label(16, sheet_column, tr_text("Машина сдаст назад до свободного перекрёстка и поедет другим путём, не возвращаясь на это место.", "The vehicle will reverse to a free intersection and take another route, never returning to this spot."))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_road_police_action()
		return
	var hint := tr_text("Откат работает у последней машины в пробке. Нажмите на ту, что стоит в хвосте.", "Backing off works on the last vehicle of a jam. Tap the one at the tail.")
	if reason == "not_stuck":
		hint = tr_text("Эта машина сейчас едет или стоит недолго. Откат доступен, когда она застряла в пробке.", "This vehicle is moving or has only just stopped. Backing off unlocks once it is stuck in a jam.")
	elif reason == "no_room":
		hint = tr_text("Позади нет свободного места для отката. Вызовите полицию.", "There is no free road behind it. Call the police.")
	elif reason == "busy":
		hint = tr_text("Другая машина уже сдаёт назад.", "Another vehicle is already reversing.")
	var hint_label := label(16, sheet_column, hint)
	hint_label.name = "ManualTrafficHint"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_road_police_action()

func request_selected_vehicle_backoff() -> void:
	if selected_vehicle_id == "" or scenery == null or scenery.traffic_controller == null:
		return
	var accepted := false
	if selected_vehicle_type == "delivery_truck":
		accepted = request_logistics_backoff(selected_vehicle_id)
	else:
		accepted = scenery.traffic_controller.request_manual_backoff(selected_vehicle_id)
	if accepted:
		audio.play_ui("success")
		close_sheet()

func build_stop_sheet() -> void:
	action_height = 290
	if selected_stop_index < 0 or selected_stop_index >= tline().stops.size():
		selection_kind = "transit"
		build_transit_sheet()
		return
	header(tr_text("Остановка", "Bus stop"), "pin")
	label(21, sheet_column, tr_text("Остановка %d · охват маршрута: %d жителей", "Stop %d · route coverage: %d residents") % [selected_stop_index + 1, game.transit_metrics().covered])
	button(sheet_column, tr_text("Перенести", "Move stop"), begin_move_stop.bind(selected_stop_index), true).name = "MoveStopButton"
	button(sheet_column, t("cancel"), open_transit).name = "CloseStopButton"

func build_stop_placement_sheet() -> void:
	action_height = 325
	var moving := moving_stop_index >= 0
	header(tr_text("Перенос №%d", "Move stop %d") % (moving_stop_index + 1) if moving else tr_text("Новая остановка", "New bus stop"), "pin")
	var instruction := label(21, sheet_column, tr_text("Старая точка отмечена жёлтым. Выберите значок у дороги вне перекрёстка.", "Old stop in yellow. Pick a road marker outside a junction.") if moving else tr_text("Выберите значок у дороги вне перекрёстка.", "Pick a road marker outside a junction."))
	instruction.name = "MoveStopInstruction"
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var confirm := button(sheet_column, tr_text("Подтвердить перенос", "Confirm move") if moving else tr_text("Поставить · 40", "Place · 40"), confirm_stop, true)
	confirm.name = "ConfirmStopPlacement"
	confirm.disabled = stop_preview_cell.x < 0
	button(sheet_column, tr_text("Отмена", "Cancel"), cancel_stop_placement).name = "CancelStopPlacement"

func begin_stop_placement() -> void:
	placing_stop = true
	moving_stop_index = -1
	selected_stop_index = -1
	selection_kind = "stop_place"
	stop_preview_cell = Vector2i(-1, -1)
	refresh()

func begin_move_stop(index: int) -> void:
	if index < 0 or index >= tline().stops.size():
		return
	placing_stop = true
	moving_stop_index = index
	selected_stop_index = index
	selection_kind = "stop_place"
	stop_preview_cell = Vector2i(-1, -1)
	var target_point: Vector3 = tline().stop_position(tline().stops[index], game.territory)
	set_camera_focus(target_point + Vector3(7, 0, 7))
	refresh()

func confirm_stop() -> void:
	var success: bool = game.move_stop(moving_stop_index, stop_preview_cell, transit_line) if moving_stop_index >= 0 else game.place_stop(stop_preview_cell, transit_line)
	if success:
		placing_stop = false
		moving_stop_index = -1
		selected_stop_index = -1
		selection_kind = "transit"
		transit_signature = ""
		audio.play_ui("success")
	else:
		audio.play_ui("deny")
	stop_preview_cell = Vector2i(-1, -1)
	refresh()

func cancel_stop_placement() -> void:
	placing_stop = false
	moving_stop_index = -1
	stop_preview_cell = Vector2i(-1, -1)
	selection_kind = "stop" if selected_stop_index >= 0 else "transit"
	refresh()

func launch_transit() -> void:
	if game.start_transit(transit_line):
		audio.play_ui("success")
	refresh()

func update_transit_stats() -> void:
	if transit_stats == null or not is_instance_valid(transit_stats):
		return
	var metrics: Dictionary = game.transit_metrics(transit_line)
	var line_total: int = game.transit_lines().size()
	transit_stats.text = tr_text("Линия %d из %d · остановок: %d/%d\nОхват: %d жителей · полезных связей: %d\nЗагрузка ≈ %d/%d · задержка рейса: %.0f сек.\nПроезд: %d монет за рейс · расход 3 за 12 сек.", "Line %d of %d · stops: %d/%d\nCoverage: %d residents · useful links: %d\nLoad ≈ %d/%d · trip delay: %.0f sec\nFare: %d coins a trip · cost 3 per 12 sec") % [transit_line + 1, line_total, tline().stops.size(), Transit.MAX_STOPS, metrics.covered, metrics.served, metrics.load, metrics.capacity, maxf(tline().delay, tline().last_delay), int(round(float(metrics.load) * Transit.FARE_PER_RIDER))]
	if tline().active and not tline().funded:
		transit_stats.text += tr_text("\nНет средств на обслуживание", "\nMaintenance is not funded")

func redraw_transit() -> void:
	var show_routes: bool = selection_kind in ["transit", "bus", "stop", "stop_place"]
	var signature := str([game.transit_lines().map(func(line): return line.stops), show_routes, transit_line])
	if signature == transit_signature:
		return
	transit_signature = signature
	clear_children(transit_visuals)
	var lines: Array = game.transit_lines()
	var drawn: Dictionary = {}
	for number in range(lines.size()):
		var line: RefCounted = lines[number]
		var colour: Color = line.line_color()
		for index in range(line.stops.size()):
			var cell: Vector2i = line.stop_cell(line.stops[index], game.territory)
			var key := "%d:%d" % [cell.x, cell.y]
			if not drawn.has(key):
				var stop := create_object(transit_visuals, "bus_stop", ("bus_stop_%d" % index) if number == 0 else ("bus_stop_%d_%d" % [number, index]), line.stop_position(line.stops[index], game.territory))
				if game.stop_orientation(line.stops[index]) == "horizontal":
					stop.rotation.y = PI / 2.0
				stop.interaction_area.collision_layer = 0
				drawn[key] = {"line_numbers": [], "position": line.stop_position(line.stops[index], game.territory)}
			drawn[key].line_numbers.append(number + 1)
		if show_routes and line.stops.size() >= 2:
			var path: Array[Vector3] = []
			for index in range(line.stops.size() - 1):
				path.append_array(line.route_for(game.territory, index, index + 1))
			for index in range(1, path.size()):
				var first: Vector3 = path[index - 1] + Vector3(0, 0.36 + 0.03 * number, 0)
				var second: Vector3 = path[index] + Vector3(0, 0.36 + 0.03 * number, 0)
				if first.distance_to(second) < 0.01:
					continue
				var edge := Art.box(transit_visuals, (first + second) / 2, Vector3(0.3, 0.08, first.distance_to(second)), colour)
				edge.rotation.y = atan2(second.x - first.x, second.z - first.z)
	# Every stop shows the numbers of the lines that call there.
	for key in drawn:
		var badge := Label3D.new()
		badge.text = " · ".join(drawn[key].line_numbers.map(func(n): return str(n)))
		badge.font_size = 120
		badge.pixel_size = 0.0084
		badge.outline_size = 24
		badge.outline_modulate = Color("20303c")
		badge.modulate = lines[int(drawn[key].line_numbers[0]) - 1].line_color().lightened(0.35)
		badge.no_depth_test = true
		badge.shaded = false
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.position = drawn[key].position + Vector3(0, 4.2, 0)
		transit_visuals.add_child(badge)

# Buses of lines 2-4 run on their own (no shared traffic); they live in a
# separate node so redrawing stops never clears them.
func update_extra_buses(delta: float) -> void:
	if game == null or world == null:
		return
	if extra_bus_root == null or not is_instance_valid(extra_bus_root):
		extra_bus_root = Node3D.new()
		extra_bus_root.name = "ExtraBuses"
		world.add_child(extra_bus_root)
	var lines: Array = game.extra_lines
	for number in range(lines.size()):
		var line: RefCounted = lines[number]
		line.tick_free(delta, game.territory)
		var key := number + 1
		var node: Node3D = extra_bus_nodes.get(key, null)
		if not line.active or line.route_points.is_empty():
			if node != null and is_instance_valid(node):
				node.visible = false
			continue
		if node == null or not is_instance_valid(node):
			node = create_object(extra_bus_root, "city_bus", "line_bus_%d" % key, line.bus_position)
			node.interaction_area.collision_layer = 0
			Art.box(node, Vector3(0, 2.55, 0), Vector3(1.5, 0.18, 3.2), line.line_color())
			extra_bus_nodes[key] = node
		node.visible = true
		var heading: Vector3 = line.heading()
		var lane: Vector3 = heading.cross(Vector3.UP).normalized() * 0.7 if heading.length() > 0.01 else Vector3.ZERO
		node.position = line.bus_position + lane
		if heading.length() > 0.01:
			node.rotation.y = atan2(heading.x, heading.z)
	for key in extra_bus_nodes.keys():
		if int(key) > lines.size():
			var stale: Node3D = extra_bus_nodes[key]
			if is_instance_valid(stale):
				stale.queue_free()
			extra_bus_nodes.erase(key)

func redraw_logistics_vehicles() -> void:
	if logistics_visuals == null:
		return
	var signature := territory_signature
	if signature == logistics_visual_signature:
		return
	logistics_visual_signature = signature
	clear_logistics_traffic_blockers()
	clear_children(logistics_visuals)
	logistics_vehicles.clear()
	var center := game.logistics_center_entry()
	if center.is_empty():
		return
	var center_routes := game.logistics_vehicle_routes(str(center.instance_id))
	var fleet_size: int = maxi(1, int(center.get("level", 1)))
	var center_groups: Array = []
	center_groups.resize(fleet_size)
	for index in range(fleet_size):
		center_groups[index] = []
	for route_index in range(center_routes.size()):
		center_groups[route_index % fleet_size].append(center_routes[route_index])
	for index in range(fleet_size):
		if not center_groups[index].is_empty():
			create_logistics_vehicle(str(center.instance_id), index, center_groups[index])
	for warehouse: Dictionary in game.territory.buildings:
		if warehouse.type_id != "warehouse":
			continue
		var local_routes := game.logistics_vehicle_routes(str(warehouse.instance_id))
		if not local_routes.is_empty():
			create_logistics_vehicle(str(warehouse.instance_id), 0, local_routes)

func clear_logistics_traffic_blockers() -> void:
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	if traffic_controller == null:
		return
	traffic_controller.clear_external_vehicle_state("delivery_")
	var retained: Array[Dictionary] = []
	for blocker: Dictionary in traffic_controller.blocking_positions:
		if not str(blocker.get("id", "")).begins_with("delivery_"):
			retained.append(blocker)
	traffic_controller.blocking_positions = retained

static func logistics_lane_offset(direction: Vector3) -> Vector3:
	if absf(direction.x) >= absf(direction.z):
		return Vector3(0, 0, signf(direction.x) * 0.68)
	return Vector3(-signf(direction.z) * 0.68, 0, 0)

static func logistics_driving_route(road_route: Array) -> Array:
	# Road routes contain cell centres. Stay in the incoming lane through the
	# junction, then begin the outgoing lane shift after the truck has turned.
	# Connecting both offsets through the exact center made the truck drive
	# sideways twice, which looked like a counter-clockwise loop on right turns.
	var driving_route: Array = []
	if road_route.size() < 2:
		return driving_route
	for segment in range(1, road_route.size()):
		var first: Vector3 = road_route[segment - 1]
		var second: Vector3 = road_route[segment]
		var direction := (second - first).normalized()
		if direction.length_squared() < 0.0001:
			continue
		var lane_start := first + logistics_lane_offset(direction) + Vector3(0, 0.32, 0)
		var lane_end := second + logistics_lane_offset(direction) + Vector3(0, 0.32, 0)
		if driving_route.is_empty():
			driving_route.append(lane_start)
		driving_route.append(lane_end)
		if segment < road_route.size() - 1:
			var next: Vector3 = road_route[segment + 1]
			var next_direction := (next - second).normalized()
			if direction.dot(next_direction) < 0.999:
				var turn_advance := minf(1.2, second.distance_to(next) * 0.25)
				driving_route.append(second + next_direction * turn_advance + logistics_lane_offset(direction) + Vector3(0, 0.32, 0))
	return driving_route

static func logistics_vehicle_half_extents(direction: Vector3) -> Vector2:
	var heading := Vector2(direction.x, direction.z).normalized()
	if heading.length_squared() < 0.0001:
		heading = Vector2.RIGHT
	# The scaled 3D cargo body spans about 3.3 m by 1.76 m. Reserve its real
	# half-footprint, including the cab, and rotate that footprint on turns.
	return Vector2(1.13 * absf(heading.x) + 0.60 * absf(heading.y), 1.13 * absf(heading.y) + 0.60 * absf(heading.x))

func set_logistics_traffic_blocker(identifier: String, position_value: Vector3, half_extents: Vector2, heading: Vector3) -> void:
	if scenery == null or scenery.traffic_controller == null:
		return
	var blockers: Array = scenery.traffic_controller.blocking_positions
	var axis := "H" if absf(heading.x) >= absf(heading.z) else "V"
	var direction := int(signf(heading.x if axis == "H" else heading.z))
	for index in range(blockers.size()):
		if str(blockers[index].get("id", "")) == identifier:
			blockers[index].position = position_value
			blockers[index].half_extents = half_extents
			blockers[index].moving_vehicle = true
			blockers[index].axis = axis
			blockers[index].direction = direction
			return
	blockers.append({"id": identifier, "position": position_value, "half_extents": half_extents, "moving_vehicle": true, "axis": axis, "direction": direction})

func create_logistics_vehicle(source_id: String, index: int, routes: Array) -> void:
	var driving_routes: Array = []
	for road_route: Array in routes:
		var driving_route := logistics_driving_route(road_route)
		if driving_route.size() >= 2:
			var nodes: Array[String] = []
			var directions: Array[String] = []
			for node_index in range(driving_route.size()):
				var point: Vector3 = driving_route[node_index]
				nodes.append("(%.2f,%.2f)" % [point.x, point.z])
				if node_index > 0:
					var delta: Vector3 = point - driving_route[node_index - 1]
					directions.append("(%.2f,%.2f)" % [delta.x, delta.z])
			print("[FMT_LOGISTICS_ROUTE] source=%s route=%d nodes=%s directions=%s" % [source_id, driving_routes.size(), nodes, directions])
			driving_routes.append(driving_route)
	if driving_routes.is_empty():
		return
	var first_route: Array = driving_routes[0]
	if first_route.size() < 2:
		return
	# Dispatch trucks from staggered positions on their assigned tour. Starting
	# every truck at the same depot frontage made their footprints mutually block.
	var first_route_length := 0.0
	for segment in range(1, first_route.size()):
		first_route_length += first_route[segment - 1].distance_to(first_route[segment])
	if first_route_length <= 0.01:
		return
	var spawn_blockers := logistics_spawn_blockers()
	var initial_progress := logistics_spawn_progress(first_route, 0.8 + float(index) * 4.2, spawn_blockers)
	if initial_progress < 0.0:
		return
	var initial_pose := logistics_route_pose(first_route, initial_progress)
	var identifier := "delivery_%s_%d" % [source_id, index]
	var truck := create_object(logistics_visuals, "delivery_truck", identifier, initial_pose.position)
	truck.interaction_area.collision_layer = 0
	truck.set_language(game.language)
	truck.visual_root.scale = Vector3.ONE * 0.68
	var first_direction: Vector3 = initial_pose.direction
	truck.position = initial_pose.position + Vector3(0, -0.10, 0)
	truck.rotation.y = atan2(first_direction.x, first_direction.z)
	var speed_slot := posmod(identifier.hash(), 6)
	var delivery_speed := 4.0 + float(speed_slot) * 0.36
	logistics_vehicles.append({"id": identifier, "object": truck, "routes": driving_routes, "route_index": 0, "progress": initial_progress, "speed": delivery_speed})

static func logistics_route_pose(route: Array, progress_value: float) -> Dictionary:
	var remaining := progress_value
	for segment in range(1, route.size()):
		var first: Vector3 = route[segment - 1]
		var second: Vector3 = route[segment]
		var length_value := first.distance_to(second)
		if remaining <= length_value or segment == route.size() - 1:
			return {"position": first.lerp(second, clampf(remaining / maxf(length_value, 0.001), 0.0, 1.0)), "direction": (second - first).normalized()}
		remaining -= length_value
	return {"position": route[0], "direction": (route[1] - route[0]).normalized()}

static func logistics_route_length(route: Array) -> float:
	var total := 0.0
	for segment in range(1, route.size()):
		total += route[segment - 1].distance_to(route[segment])
	return total

static func logistics_spawn_progress(route: Array, preferred_progress: float, blockers: Array) -> float:
	var route_length := logistics_route_length(route)
	if route_length <= 0.01:
		return 0.0
	var attempts := maxi(1, int(ceil(route_length / 2.5)))
	for attempt in range(attempts):
		var candidate := fposmod(preferred_progress + float(attempt) * 2.5, route_length)
		var pose := logistics_route_pose(route, candidate)
		var truck_half := logistics_vehicle_half_extents(pose.direction)
		var clear := true
		for blocker: Dictionary in blockers:
			var blocker_position: Vector3 = blocker.get("position", Vector3.ZERO)
			var blocker_half: Vector2 = blocker.get("half_extents", Vector2(0.85, 0.85))
			if absf(pose.position.x - blocker_position.x) < truck_half.x + blocker_half.x + 0.55 and absf(pose.position.z - blocker_position.z) < truck_half.y + blocker_half.y + 0.55:
				clear = false
				break
		if clear:
			return candidate
	return -1.0

func logistics_spawn_blockers() -> Array:
	var blockers: Array = []
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	if traffic_controller != null:
		# The grid traffic node can still hold its placeholder position after a
		# refresh while Transit already has the saved bus position. Publish the
		# authoritative position before choosing delivery-truck spawn slots, or a
		# truck can spawn inside the bus and both vehicles can deadlock.
		if game.transit.active:
			for vehicle: Dictionary in traffic_controller.vehicles:
				if vehicle.node.type_id == "city_bus" and vehicle.node.visible:
					game.transit.place_bus(vehicle, traffic_controller)
					break
		for vehicle: Dictionary in traffic_controller.vehicles:
			if not vehicle.node.visible:
				continue
			blockers.append({"position": vehicle.node.position, "half_extents": traffic_controller.grid_half_extents(vehicle)})
	for vehicle: Dictionary in logistics_vehicles:
		var truck: Node3D = vehicle.get("object")
		if truck == null or not is_instance_valid(truck):
			continue
		var heading := Vector3(sin(truck.rotation.y), 0, cos(truck.rotation.y))
		blockers.append({"position": truck.position, "half_extents": logistics_vehicle_half_extents(heading)})
	return blockers

static func logistics_progress_after_motion(routes: Array, start_route_index: int, start_progress: float, requested_advance: float, moved_fraction: float) -> Dictionary:
	if routes.is_empty():
		return {"route_index": 0, "progress": 0.0}
	var route_index := posmod(start_route_index, routes.size())
	var progress := start_progress + requested_advance * clampf(moved_fraction, 0.0, 1.0)
	var route_guard := 0
	while route_guard < routes.size():
		var route_length := logistics_route_length(routes[route_index])
		if route_length <= 0.01 or progress < route_length:
			break
		progress -= route_length
		route_index = (route_index + 1) % routes.size()
		route_guard += 1
	return {"route_index": route_index, "progress": progress}

func tick_logistics_vehicles(delta: float) -> void:
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	# Register every truck's current lane/footprint before moving any of them.
	for parked_vehicle: Dictionary in logistics_vehicles:
		var parked_truck: Node3D = parked_vehicle.get("object")
		if parked_truck == null or not is_instance_valid(parked_truck):
			continue
		var heading := Vector3(sin(parked_truck.rotation.y), 0, cos(parked_truck.rotation.y))
		set_logistics_traffic_blocker(str(parked_vehicle.get("id", "")), parked_truck.position, logistics_vehicle_half_extents(heading), heading)
	for vehicle: Dictionary in logistics_vehicles:
		var truck: Node3D = vehicle.get("object")
		if truck == null or not is_instance_valid(truck):
			continue
		var routes: Array = vehicle.routes
		if routes.is_empty():
			continue
		var last_truck_position: Vector3 = vehicle.get("last_position", truck.position)
		vehicle.stalled_time = float(vehicle.get("stalled_time", 0.0)) + delta if truck.position.distance_to(last_truck_position) < 0.02 else 0.0
		vehicle.last_position = truck.position
		if float(vehicle.get("backoff_remaining", 0.0)) > 0.0:
			step_logistics_backoff(vehicle, delta, traffic_controller)
			continue
		if float(vehicle.get("backoff_hold", 0.0)) > 0.0:
			vehicle.backoff_hold = maxf(0.0, float(vehicle.backoff_hold) - delta)
			continue
		var previous_route_index: int = int(vehicle.route_index)
		var previous_progress: float = float(vehicle.progress)
		var requested_advance: float = delta * float(vehicle.speed)
		var route_index := previous_route_index
		var route: Array = routes[route_index]
		if route.size() < 2:
			continue
		var original_route_length := logistics_route_length(route)
		var lengths: Array[float] = []
		var total_length := original_route_length
		for segment in range(1, route.size()):
			lengths.append(route[segment - 1].distance_to(route[segment]))
		if total_length <= 0.01:
			continue
		var progress := previous_progress + requested_advance
		while progress >= total_length:
			progress -= total_length
			route_index = (route_index + 1) % routes.size()
			route = routes[route_index]
			if route.size() < 2:
				break
			lengths.clear()
			total_length = 0.0
			for segment in range(1, route.size()):
				var segment_length: float = route[segment - 1].distance_to(route[segment])
				lengths.append(segment_length)
				total_length += segment_length
		if total_length <= 0.01:
			continue
		var remaining := progress
		for segment in range(lengths.size()):
			var segment_length: float = lengths[segment]
			if remaining > segment_length:
				remaining -= segment_length
				continue
			var first: Vector3 = route[segment]
			var second: Vector3 = route[segment + 1]
			var direction := second - first
			var center_position: Vector3 = first.lerp(second, clampf(remaining / maxf(segment_length, 0.001), 0.0, 1.0))
			var proposed_position: Vector3 = center_position + Vector3(0, -0.10, 0)
			var current_position: Vector3 = truck.position
			var intended_distance := current_position.distance_to(proposed_position)
			var allowed_distance := intended_distance
			if traffic_controller != null:
				if intended_distance > 0.0001:
					allowed_distance = traffic_controller.service_travel_distance(
						current_position, proposed_position, delta, str(vehicle.get("id", "")), false, "", "delivery_truck"
					)
			var truck_half_extents := logistics_vehicle_half_extents(direction)
			if traffic_controller != null and not traffic_controller.external_vehicle_step_is_clear(current_position, current_position.move_toward(proposed_position, allowed_distance), truck_half_extents.x, truck_half_extents.y, str(vehicle.get("id", "")), direction):
				allowed_distance = 0.0
			var moved_fraction := clampf(allowed_distance / intended_distance, 0.0, 1.0) if intended_distance > 0.0001 else 0.0
			# Commit only the part that physically moved. Previously `progress`
			# advanced to its full desired value even when a red light or another
			# vehicle held the truck still, causing it to jump ahead on later frames.
			var committed := logistics_progress_after_motion(routes, previous_route_index, previous_progress, requested_advance, moved_fraction)
			vehicle.route_index = int(committed.route_index)
			vehicle.progress = float(committed.progress)
			truck.position = current_position.move_toward(proposed_position, allowed_distance)
			truck.rotation.y = atan2(direction.x, direction.z)
			set_logistics_traffic_blocker(str(vehicle.get("id", "")), truck.position, logistics_vehicle_half_extents(direction), direction)
			if traffic_controller != null:
				traffic_controller.release_external_reservations_for_vehicle(str(vehicle.get("id", "")), truck.position)
			break

const LOGISTICS_BACKOFF_DISTANCE := 14.4
const LOGISTICS_BACKOFF_SPEED := 2.6
const LOGISTICS_BACKOFF_HOLD := 14.0

func logistics_vehicle_by_id(identifier: String) -> Dictionary:
	for vehicle: Dictionary in logistics_vehicles:
		if str(vehicle.get("id", "")) == identifier:
			return vehicle
	return {}

# A delivery truck is the tail of a jam when it has been standing for a few
# seconds and no other vehicle is queued right behind it.
func logistics_backoff_reason(identifier: String) -> String:
	var vehicle := logistics_vehicle_by_id(identifier)
	var truck: Node3D = vehicle.get("object") if not vehicle.is_empty() else null
	if truck == null or not is_instance_valid(truck):
		return "not_stuck"
	if float(vehicle.get("backoff_remaining", 0.0)) > 0.0 or float(vehicle.get("backoff_hold", 0.0)) > 0.0:
		return "busy"
	if float(vehicle.get("stalled_time", 0.0)) < 3.0:
		return "not_stuck"
	var heading := Vector3(sin(truck.rotation.y), 0, cos(truck.rotation.y))
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	if traffic_controller == null:
		return "not_stuck"
	var probe: Vector3 = truck.position - heading * 3.6
	var half := logistics_vehicle_half_extents(heading)
	if traffic_controller != null:
		if not traffic_controller.external_vehicle_step_is_clear(truck.position, probe, half.x, half.y, identifier, heading):
			return "not_tail"
	for other: Dictionary in logistics_vehicles:
		var other_truck: Node3D = other.get("object")
		if other_truck == null or str(other.get("id", "")) == identifier or not is_instance_valid(other_truck):
			continue
		if other_truck.position.distance_to(probe) < 2.4:
			return "not_tail"
	return ""

func request_logistics_backoff(identifier: String) -> bool:
	if logistics_backoff_reason(identifier) != "":
		return false
	var vehicle := logistics_vehicle_by_id(identifier)
	vehicle.backoff_remaining = LOGISTICS_BACKOFF_DISTANCE
	vehicle.stalled_time = 0.0
	return true

func step_logistics_backoff(vehicle: Dictionary, delta: float, traffic_controller: Variant) -> void:
	var truck: Node3D = vehicle.get("object")
	var routes: Array = vehicle.routes
	var route_index := posmod(int(vehicle.route_index), routes.size())
	var progress := float(vehicle.progress)
	var step := minf(LOGISTICS_BACKOFF_SPEED * delta, float(vehicle.backoff_remaining))
	progress -= step
	while progress < 0.0:
		route_index = posmod(route_index - 1, routes.size())
		var previous_length := logistics_route_length(routes[route_index])
		if previous_length <= 0.01:
			progress = 0.0
			break
		progress += previous_length
	var pose := logistics_route_pose(routes[route_index], progress)
	var proposed: Vector3 = pose.position + Vector3(0, -0.10, 0)
	var heading: Vector3 = pose.direction
	var half := logistics_vehicle_half_extents(heading)
	if traffic_controller != null and not traffic_controller.external_vehicle_step_is_clear(truck.position, proposed, half.x, half.y, str(vehicle.get("id", "")), heading):
		# Something is behind the truck: stop reversing and wait out the jam.
		vehicle.backoff_remaining = 0.0
		vehicle.backoff_hold = LOGISTICS_BACKOFF_HOLD
		return
	truck.position = proposed
	vehicle.route_index = route_index
	vehicle.progress = progress
	vehicle.backoff_remaining = maxf(0.0, float(vehicle.backoff_remaining) - step)
	set_logistics_traffic_blocker(str(vehicle.get("id", "")), truck.position, half, heading)
	if float(vehicle.backoff_remaining) <= 0.0:
		vehicle.backoff_hold = LOGISTICS_BACKOFF_HOLD

const AMBULANCE_SPEED := 7.0
const AMBULANCE_TREAT_SECONDS := 5.0

func hospital_world_position(target: Vector3 = Vector3.ZERO) -> Vector3:
	return game.nearest_station_center(["hospital"], target)

# Every hospital keeps one ambulance. A call goes to the closest hospital whose
# ambulance is free; with all of them out, the call waits.
func free_hospital_for(target: Vector3) -> Dictionary:
	for station: Dictionary in game.stations_by_distance("hospital", target):
		if not ambulance_jobs.any(func(job: Dictionary) -> bool: return str(job.station_id) == str(station.instance_id)):
			return station
	return {}

func ambulance_available() -> bool:
	return not free_hospital_for(Vector3.ZERO).is_empty()

# The ambulance drives from the hospital to the sick home; treatment starts on
# arrival and the problem is resolved only after it, then the crew drives back.
func start_ambulance(problem_id: String) -> bool:
	var incident: Dictionary = game.incidents.get(problem_id, {})
	if incident.is_empty() or ambulance_jobs.any(func(job: Dictionary) -> bool: return str(job.problem_id) == problem_id):
		return false
	var home_id := str(incident.get("target_id", ""))
	var home_position: Vector3 = game.building_world_for_id(home_id)
	var hospital := free_hospital_for(home_position)
	if hospital.is_empty():
		return false
	var station: Vector3 = game.territory.building_center(hospital)
	var path: Array[Vector2i] = game.territory.road_path(game.territory.nearest_road(station), game.territory.nearest_road(home_position))
	if path.is_empty():
		return false
	var route: Array = []
	for cell: Vector2i in path:
		route.append(game.territory.cell_world(cell.x, cell.y) + Vector3(0, 0.18, 0))
	ambulance_jobs.append({"problem_id": problem_id, "station_id": str(hospital.instance_id), "phase": "travel", "route": route, "index": 0, "position": route[0], "treat_left": AMBULANCE_TREAT_SECONDS})
	return true

func tick_ambulance(delta: float) -> void:
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	var live_names: Dictionary = {}
	for job: Dictionary in ambulance_jobs.duplicate():
		var node_name := "Ambulance_" + str(job.station_id)
		live_names[node_name] = true
		if not tick_ambulance_job(job, node_name, delta, traffic_controller):
			ambulance_jobs.erase(job)
			live_names.erase(node_name)
	for child in world.get_children():
		if str(child.name).begins_with("Ambulance_") and not live_names.has(str(child.name)):
			child.queue_free()

# Returns false once the ambulance is back at its hospital.
func tick_ambulance_job(job: Dictionary, node_name: String, delta: float, traffic_controller: Variant) -> bool:
	var node := world.get_node_or_null(node_name) as Node3D
	var phase := str(job.phase)
	var position_value: Vector3 = job.position
	var route: Array = job.route
	if phase == "treat":
		job.treat_left = float(job.treat_left) - delta
		if float(job.treat_left) <= 0.0:
			game.resolve_problem_with_service(str(job.problem_id), "hospital")
			route.reverse()
			job.index = 0
			job.phase = "return"
			refresh()
	else:
		var index := int(job.index)
		if index >= route.size():
			if phase == "travel":
				job.phase = "treat"
			else:
				if node != null:
					node.queue_free()
				return false
		else:
			var point: Vector3 = route[index]
			var step := delta * AMBULANCE_SPEED
			if traffic_controller != null and phase == "travel":
				var allowed: float = traffic_controller.service_travel_distance(position_value, position_value.move_toward(point, step), delta, "ambulance", true, "", "ambulance")
				step = minf(step, allowed) if allowed >= 0.0 else step
			job.position = position_value.move_toward(point, step)
			if job.position.distance_to(point) < 0.05:
				job.index = index + 1
	if node == null:
		node = create_object(world, "ambulance", node_name, job.position)
		node.name = node_name
	var index_now := mini(int(job.index), route.size() - 1)
	var heading: Vector3 = route[index_now] - job.position
	node.position = job.position
	if heading.length() > 0.05:
		node.rotation.y = atan2(heading.x, heading.z)
	node.set_emergency_lights(str(job.phase) != "return", elapsed)
	if traffic_controller != null and str(job.phase) != "return":
		traffic_controller.blocking_positions.append({"id": node_name, "position": job.position, "half_extents": Vector2(1.2, 1.2)})
	return true

const ROAD_POLICE_SPEED := 7.0
const ROAD_POLICE_CLEAR_RADIUS := 11.0
const ROAD_POLICE_VANISH_INTERVAL := 0.8
const ROAD_POLICE_RESPAWN := 9.0
const ROAD_POLICE_QUEUE_LIMIT := 5

func selected_vehicle_world_position() -> Vector3:
	if selected_vehicle_type == "delivery_truck":
		var truck_entry := logistics_vehicle_by_id(selected_vehicle_id)
		var truck: Node3D = truck_entry.get("object") if not truck_entry.is_empty() else null
		return truck.position if truck != null and is_instance_valid(truck) else Vector3.INF
	for vehicle: Dictionary in scenery.traffic_controller.vehicles:
		if str(vehicle.get("id", "")) == selected_vehicle_id and vehicle.node.visible:
			return vehicle.node.position
	return Vector3.INF

# A queue that creeps forward keeps resetting its stall timer, so a short
# threshold and a wide radius also catch jams on long stretches like the bridge,
# where the tapped car may be far from the tail.
const ROAD_JAM_STALL_SECONDS := 1.5
const ROAD_JAM_RADIUS := 22.0

func road_jam_stalled_vehicles(center: Vector3, radius: float) -> Array:
	var result: Array = []
	if scenery == null or scenery.traffic_controller == null:
		return result
	for vehicle: Dictionary in scenery.traffic_controller.vehicles:
		if not vehicle.node.visible or vehicle.get("managed", false) or vehicle.get("manual_backoff", false):
			continue
		if float(vehicle.get("stalled_time", 0.0)) < ROAD_JAM_STALL_SECONDS or str(vehicle.get("waiting_reason", "")) in ["signal", "manual_backoff"]:
			continue
		if vehicle.node.position.distance_to(center) <= radius:
			result.append({"kind": "car", "vehicle": vehicle, "position": vehicle.node.position})
	for entry: Dictionary in logistics_vehicles:
		var truck: Node3D = entry.get("object")
		if truck == null or not is_instance_valid(truck) or not truck.visible:
			continue
		if float(entry.get("stalled_time", 0.0)) >= ROAD_JAM_STALL_SECONDS and truck.position.distance_to(center) <= radius:
			result.append({"kind": "truck", "vehicle": entry, "position": truck.position})
	return result

func road_jam_here(center: Vector3) -> bool:
	if center == Vector3.INF:
		return false
	var stalled := road_jam_stalled_vehicles(center, ROAD_JAM_RADIUS)
	# A blocked logistics truck is itself a reportable delivery incident.
	for entry: Dictionary in stalled:
		if str(entry.get("kind", "")) == "truck":
			return true
	return stalled.size() >= 3

func backoff_state_key() -> String:
	var jam := "0"
	if selected_vehicle_id != "" and scenery != null and scenery.traffic_controller != null:
		jam = "1" if road_jam_here(selected_vehicle_world_position()) else "0"
	return manual_backoff_reason(selected_vehicle_id) + "|" + jam + "|" + str(road_police_units.size())

func road_police_station_position(target: Vector3 = Vector3.ZERO) -> Vector3:
	return game.nearest_station_center(["police_station", "depot"], target)

func add_road_police_action() -> void:
	var center := selected_vehicle_world_position()
	if not road_jam_here(center):
		return
	var has_station := road_police_station_position() != Vector3.INF
	var queued := road_police_queue.size()
	var text := tr_text("Вызвать полицию", "Call police")
	if queued > 0 or not road_police_units.is_empty():
		text = tr_text("Вызвать полицию · в очереди %d", "Call police · queued %d") % (queued + road_police_units.size())
	var police_button := button(sheet_column, text if has_station else tr_text("Нужен участок полиции", "A police station is needed"), call_police_for_road_jam, true)
	police_button.name = "CallRoadPolice"
	police_button.disabled = not has_station or queued >= ROAD_POLICE_QUEUE_LIMIT
	var police_note := label(16, sheet_column, tr_text("Патруль подъедет по очереди и уберёт машины перед собой и рядом.", "A patrol arrives in turn and removes the cars ahead and beside it."))
	police_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func call_police_for_road_jam() -> void:
	var center := selected_vehicle_world_position()
	if not road_jam_here(center) or road_police_queue.size() >= ROAD_POLICE_QUEUE_LIMIT or road_police_station_position() == Vector3.INF:
		audio.play_ui("deny")
		return
	road_police_queue.append(center)
	audio.play_ui("success")
	close_sheet()

func road_police_route(from_world: Vector3, to_world: Vector3) -> Array:
	var start: Vector2i = game.territory.nearest_road(from_world)
	var finish: Vector2i = game.territory.nearest_road(to_world)
	if start.x < 0 or finish.x < 0:
		return []
	var path: Array[Vector2i] = game.territory.road_path(start, finish)
	if path.is_empty():
		return []
	var route: Array = []
	for cell: Vector2i in path:
		route.append(game.territory.cell_world(cell.x, cell.y) + Vector3(0, 0.18, 0))
	return route

func begin_road_police_return() -> bool:
	if road_police.is_empty():
		return false
	var home: Dictionary = game.territory.building_by_id(str(road_police.get("station_id", "")))
	var station: Vector3 = game.territory.building_center(home) if not home.is_empty() else road_police_station_position(road_police.position)
	if station == Vector3.INF:
		return false
	var route := road_police_route(road_police.position, station)
	if route.is_empty():
		return false
	road_police.route = route
	road_police.index = 0
	road_police.phase = "return"
	return true

func free_police_station_for(target: Vector3) -> Dictionary:
	for type_id in ["police_station", "depot"]:
		for station: Dictionary in game.stations_by_distance(type_id, target):
			if not road_police_units.any(func(unit: Dictionary) -> bool: return str(unit.station_id) == str(station.instance_id)):
				return station
	return {}

# 1 = patrol sent, 0 = no route (drop the call), -1 = every patrol is busy (keep waiting).
func start_road_police(target: Vector3) -> int:
	var station_entry := free_police_station_for(target)
	if station_entry.is_empty():
		return -1
	var route := road_police_route(game.territory.building_center(station_entry), target)
	if route.is_empty():
		# The tapped car can stand on a cell the router does not reach (a bridge
		# ramp, say): try the road beside it and drive as close as possible.
		for offset: Vector3 in [Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4), Vector3(8, 0, 0), Vector3(-8, 0, 0), Vector3(0, 0, 8), Vector3(0, 0, -8), Vector3(12, 0, 0), Vector3(-12, 0, 0), Vector3(0, 0, 12), Vector3(0, 0, -12)]:
			route = road_police_route(game.territory.building_center(station_entry), target + offset)
			if not route.is_empty():
				break
	if route.is_empty():
		return 0
	road_police_units.append({"station_id": str(station_entry.instance_id), "phase": "travel", "route": route, "index": 0, "position": route[0], "target": target, "vanish_left": 0.0, "clear_left": 45.0, "station": route[0]})
	return 1

func road_police_node() -> Node3D:
	var node_name := "RoadPolice_" + current_police_id
	var node := world.get_node_or_null(node_name) as Node3D
	if node == null and not road_police.is_empty():
		node = create_object(world, "police_car", node_name, road_police.position)
		node.name = node_name
	return node

func tick_road_police(delta: float) -> void:
	var traffic_controller: Variant = scenery.traffic_controller if scenery != null else null
	if traffic_controller == null:
		return
	# Vanished vehicles reappear once the spot is free again.
	for index in range(road_police_vanished.size() - 1, -1, -1):
		var item: Dictionary = road_police_vanished[index]
		item.left = float(item.left) - delta
		if float(item.left) > 0.0:
			continue
		if item.kind == "car":
			var vehicle: Dictionary = item.vehicle
			if traffic_controller.vehicle_spot_clear(vehicle):
				vehicle.node.show()
				vehicle.stalled_time = 0.0
				vehicle.erase("waiting_on")
				road_police_vanished.remove_at(index)
		else:
			var truck_entry: Dictionary = item.vehicle
			var truck: Node3D = truck_entry.get("object")
			if truck == null or not is_instance_valid(truck):
				road_police_vanished.remove_at(index)
			else:
				var heading := Vector3(sin(truck.rotation.y), 0, cos(truck.rotation.y))
				var half := logistics_vehicle_half_extents(heading)
				if traffic_controller.external_vehicle_step_is_clear(truck.position, truck.position, half.x, half.y, str(truck_entry.get("id", "")), heading):
					truck.show()
					truck_entry.stalled_time = 0.0
					road_police_vanished.remove_at(index)
	while not road_police_queue.is_empty() and game.police_job.is_empty():
		var next_target: Vector3 = road_police_queue[0]
		if road_jam_stalled_vehicles(next_target, 22.0).is_empty():
			road_police_queue.pop_front()
			continue
		var started := start_road_police(next_target)
		if started < 0:
			break
		road_police_queue.pop_front()
		if started == 0:
			show_short_notice(tr_text("Патруль не смог проехать к затору: проверьте дорогу к участку полиции.", "The patrol could not reach the jam: check the road to the police station."), 4.0)
	for unit: Dictionary in road_police_units.duplicate():
		road_police = unit
		current_police_id = str(unit.station_id)
		tick_road_police_unit(delta, traffic_controller)
		if road_police.is_empty() or str(road_police.get("phase", "")) == "done":
			road_police_units.erase(unit)
	road_police = {}
	current_police_id = ""
	for child in world.get_children():
		if str(child.name).begins_with("RoadPolice_") and not road_police_units.any(func(unit: Dictionary) -> bool: return "RoadPolice_" + str(unit.station_id) == str(child.name)):
			child.queue_free()
	if road_police_units.is_empty() and audio != null:
		audio.set_loop("road_police_siren", "siren", "Effects", false)

func tick_road_police_unit(delta: float, traffic_controller: Variant) -> void:
	var phase := str(road_police.phase)
	var position_value: Vector3 = road_police.position
	if phase == "travel" or phase == "return":
		var route: Array = road_police.route
		var index := int(road_police.index)
		if index >= route.size():
			if phase == "travel":
				road_police.phase = "clearing"
			else:
				sync_road_police_node(false)
				road_police.phase = "done"
				return
		else:
			var point: Vector3 = route[index]
			var step := delta * ROAD_POLICE_SPEED
			var urgent_response := phase == "travel"
			if phase == "travel":
				# Stop a little short of the tail so the patrol never needs a free lane.
				if position_value.distance_to(road_police.target) < 7.0 and not road_jam_stalled_vehicles(position_value, ROAD_POLICE_CLEAR_RADIUS).is_empty():
					road_police.phase = "clearing"
					road_police.clear_left = 45.0
					sync_road_police_node(true)
					return
			var proposed := position_value.move_toward(point, step)
			var intended := position_value.distance_to(proposed)
			if intended > 0.0001:
				var allowed: float = traffic_controller.service_travel_distance(position_value, proposed, delta, "road_police_" + current_police_id, urgent_response, "", "police_car")
				step = minf(step, allowed) if allowed >= 0.0 else step
			road_police.position = position_value.move_toward(point, step)
			if road_police.position.distance_to(point) < 0.05:
				road_police.index = index + 1
	elif phase == "clearing":
		road_police.clear_left = float(road_police.clear_left) - delta
		road_police.vanish_left = float(road_police.vanish_left) - delta
		var targets := road_jam_stalled_vehicles(position_value, ROAD_POLICE_CLEAR_RADIUS)
		if targets.is_empty():
			var ahead := road_jam_stalled_vehicles(position_value, 30.0)
			if ahead.is_empty() or float(road_police.clear_left) <= 0.0:
				begin_road_police_return()
		elif float(road_police.vanish_left) <= 0.0:
			targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.position.distance_to(position_value) < b.position.distance_to(position_value))
			var victim: Dictionary = targets[0]
			if victim.kind == "car":
				victim.vehicle.node.hide()
			else:
				var vanished_truck: Node3D = victim.vehicle.get("object")
				vanished_truck.hide()
				traffic_controller.blocking_positions = traffic_controller.blocking_positions.filter(func(blocker: Dictionary) -> bool: return str(blocker.get("id", "")) != str(victim.vehicle.get("id", "")))
			road_police_vanished.append({"kind": victim.kind, "vehicle": victim.vehicle, "left": ROAD_POLICE_RESPAWN + float(road_police_vanished.size()) * 0.3})
			road_police.vanish_left = ROAD_POLICE_VANISH_INTERVAL
	sync_road_police_node(true)
	if not road_police.is_empty() and road_police.phase != "clearing":
		var route: Array = road_police.route
		var index := mini(int(road_police.index), route.size() - 1)
		var route_delta: Vector3 = route[index] - road_police.position if not route.is_empty() else Vector3.FORWARD
		var route_axis := "H" if absf(route_delta.x) >= absf(route_delta.z) else "V"
		var route_direction := int(signf(route_delta.x if route_axis == "H" else route_delta.z))
		traffic_controller.blocking_positions.append({"id": "road_police_" + current_police_id, "position": road_police.position, "moving_vehicle": true, "emergency": road_police.phase == "travel", "axis": route_axis, "direction": route_direction, "half_extents": traffic_controller.service_half_extents("police_car", route_axis)})

func sync_road_police_node(active: bool) -> void:
	if not active or road_police.is_empty():
		var node := world.get_node_or_null("RoadPolice_" + current_police_id)
		if node != null:
			node.queue_free()
		if audio != null:
			audio.set_loop("road_police_siren_" + current_police_id, "siren", "Effects", false)
		return
	var police := road_police_node()
	var route: Array = road_police.route
	var index := mini(int(road_police.index), route.size() - 1)
	var direction: Vector3 = route[index] - road_police.position
	police.position = road_police.position
	if direction.length() > 0.05:
		police.rotation.y = atan2(direction.x, direction.z)
	police.set_emergency_lights(road_police.phase != "return", elapsed)
	if audio != null:
		audio.set_loop("road_police_siren_" + current_police_id, "siren", "Effects", road_police.phase != "return", road_police.position, 0.3)

const BUILDING_EXPLAIN := {
	"city_hall": {"does": ["Центр района: от него считаются дороги, службы и задания.", "District center: roads, services and tasks are counted from here."], "needs": ["Ничего: стоит с самого начала и не сносится.", "Nothing: it is there from the start and cannot be demolished."], "gives": ["Бюджет района и задания развития.", "District budget and development tasks."]},
	"house": {"does": ["Здесь живут горожане и платят налог.", "Citizens live here and pay tax."], "needs": ["Дорога, вода, остановка рядом, магазин или доставка еды.", "A road, water, a nearby stop, a shop or food delivery."], "gives": ["Доход и жители. Что огорчает жителей, видно строкой ниже.", "Income and residents. What upsets them is listed below."]},
	"elite_residence": {"does": ["Дорогое жильё для состоятельных жителей.", "Premium housing for wealthy residents."], "needs": ["Дорога, вода и хорошее окружение рядом.", "A road, water and good amenities nearby."], "gives": ["Больше жителей и налога, чем обычный дом.", "More residents and tax than a regular home."]},
	"business_tower": {"does": ["Офисная башня с рабочими местами.", "An office tower with jobs."], "needs": ["Дорога и транспорт для сотрудников.", "A road and transit for employees."], "gives": ["Рабочие места для жителей и налог.", "Jobs for residents and tax."]},
	"cafe": {"does": ["Кормит жителей поблизости.", "Feeds nearby residents."], "needs": ["Дорога и запас еды. Склад и логистика пополняют его сами.", "A road and food stock. The warehouse and logistics refill it."], "gives": ["Доход и бонус окружения для домов рядом.", "Income and an amenity bonus for nearby homes."]},
	"supermarket": {"does": ["Большой магазин: кормит целый район.", "A large shop that feeds a whole area."], "needs": ["Дорога и запас еды. Нужна логистика.", "A road and food stock. Logistics is required."], "gives": ["Еда для домов в радиусе и доход.", "Food for homes in range and income."]},
	"park": {"does": ["Зелёная зона для отдыха.", "A green area for relaxation."], "needs": ["Место рядом с домами. Содержание стоит денег.", "A place near homes. Upkeep costs money."], "gives": ["Улучшает окружение и радость соседних домов.", "Improves amenities and the mood of nearby homes."]},
	"fire_station": {"does": ["Выезжает на пожары.", "Responds to fires."], "needs": ["Дорога до района без заторов.", "A road to the district without jams."], "gives": ["Тушит огонь и чинит повреждения.", "Puts out fires and repairs damage."]},
	"police_station": {"does": ["Наводит порядок и разбирает заторы.", "Keeps order and clears traffic jams."], "needs": ["Дорога без перекрытий.", "An open road."], "gives": ["Полиция освобождает дорогу в пробке.", "Police free a jammed road."]},
	"hospital": {"does": ["Лечит заболевших жителей.", "Treats sick residents."], "needs": ["Дорога для скорой.", "A road for the ambulance."], "gives": ["Скорая выезжает на вызовы и лечит болезни.", "The ambulance answers calls and cures illness."]},
	"depot": {"does": ["База ремонтной бригады.", "Home of the repair crew."], "needs": ["Дорога до проблемы.", "A road to the problem."], "gives": ["Починка протечек, светофоров и повреждений.", "Fixes leaks, signals and damage."]},
	"logistics_center": {"does": ["Развозит еду со складов по магазинам и домам.", "Delivers food from warehouses to shops and homes."], "needs": ["Склады в радиусе и дорога до них.", "Warehouses in range and a road to them."], "gives": ["Магазины пополняются сами. Ферма даёт им бонус.", "Shops refill themselves. The farm adds a bonus."]},
	"warehouse": {"does": ["Хранит товары для логистики.", "Stores goods for logistics."], "needs": ["Связь с логистическим центром.", "A link to the logistics center."], "gives": ["Запас еды для района вокруг.", "A food reserve for the surrounding area."]},
	"bridge": {"does": ["Соединяет город с фермой за рекой.", "Connects the city to the farm across the river."], "needs": ["Дороги на обоих берегах.", "Roads on both banks."], "gives": ["Проезд к ферме. Затор на мосту задерживает товар.", "Access to the farm. A jam on the bridge delays goods."]},
	"field": {"does": ["Растит зерно. Готовое собирается тапом по иконке.", "Grows grain. Tap the icon when it is ready."], "needs": ["Дорога к городу и место на складе фермы.", "A road to the city and room in the farm storage."], "gives": ["Зерно для мельницы. Без мельницы идёт на склад как есть.", "Grain for the mill. Without a mill it goes to storage as is."]},
	"pasture": {"does": ["Луга дают молоко. Готовое собирается тапом.", "Meadows give milk. Tap to collect when ready."], "needs": ["Дорога к городу и место на складе фермы.", "A road to the city and room in the farm storage."], "gives": ["Молочные товары на склад фермы.", "Dairy goods for the farm storage."]},
	"livestock_yard": {"does": ["Скотный двор: молоко и мясо. Собирается тапом.", "Livestock yard: milk and meat. Tap to collect."], "needs": ["Дорога к городу и место на складе фермы.", "A road to the city and room in the farm storage."], "gives": ["Больше всего товаров среди ферм.", "The biggest goods output on the farm."]},
	"mill": {"does": ["Перемалывает зерно полей в муку: 1 зерно даёт 1,5 муки.", "Grinds field grain into flour: 1 grain makes 1.5 flour."], "needs": ["Поля, которые уже отдали зерно. Без зерна мельница стоит.", "Fields that have handed over grain. Without grain the mill idles."], "gives": ["Мука на склад фермы (собирается тапом).", "Flour for the farm storage (collect by tapping)."]},
	"bakery": {"does": ["Печёт хлеб из муки мельницы: 1 мука даёт 2 хлеба.", "Bakes bread from mill flour: 1 flour makes 2 loaves."], "needs": ["Мельница, которая уже отдала муку. Без муки пекарня стоит.", "A mill that has handed over flour. Without flour the bakery idles."], "gives": ["Хлеб на склад фермы (собирается тапом): самый ценный товар цепочки.", "Bread for the farm storage (collect by tapping): the most valuable goods of the chain."]},
	"street_lamp": {"does": ["Освещает улицу ночью.", "Lights the street at night."], "needs": ["Электричество: при нехватке не горит.", "Electricity: it stays dark when power is short."], "gives": ["Дома рядом не получают штраф за тёмную улицу.", "Homes nearby avoid the dark-street penalty."]},
	"wind_turbine": {"does": ["Даёт электричество от ветра, 60 в пике.", "Makes electricity from wind, up to 60."], "needs": ["Ничего, но сила ветра меняется в течение суток.", "Nothing, but wind strength changes through the day."], "gives": ["Питание города. Дёшев, но нестабилен.", "City power. Cheap but unreliable."]},
	"solar_panel": {"does": ["Даёт электричество днём, до 45.", "Makes electricity in daytime, up to 45."], "needs": ["Солнце: ночью не работает.", "Sunlight: idle at night."], "gives": ["Дневная энергия. Излишек заряжает накопитель.", "Daytime power. Surplus charges the battery."]},
	"power_plant": {"does": ["Даёт стабильные 180 в любое время суток.", "Makes a steady 180 at any time."], "needs": ["Большой бюджет.", "A large budget."], "gives": ["Основа ночного питания большого города.", "The backbone of night power for a big city."]},
	"bus_depot": {"does": ["Открывает ещё две автобусные линии (всего до четырёх).", "Opens two more bus lines (up to four in total)."], "needs": ["Место у дороги и бюджет на строительство.", "A spot by the road and a construction budget."], "gives": ["Больше линий — больше жителей рядом с остановкой и больше доходов от проезда.", "More lines mean more homes near a stop and more fare income."]},
	"heat_plant": {"does": ["Греет жилые дома зимой: 80 тепла на станцию.", "Heats homes in winter: 80 heat per plant."], "needs": ["Электричество: при блэкауте станция остывает. Одной станции хватает примерно на 16 домов.", "Electricity: a blackout cools it down. One plant covers about 16 homes."], "gives": ["Без тепла зимой жители теряют счастье.", "Without heat residents lose happiness in winter."]},
	"battery": {"does": ["Запасает излишки энергии на ночь.", "Stores surplus power for the night."], "needs": ["Станции, дающие больше, чем нужно днём.", "Stations producing more than needed by day."], "gives": ["Отдаёт запас, когда не хватает света и ветра.", "Releases stored power when sun and wind are short."]},
	"fitness_club": {"does": ["Спортзал для жителей района.", "A gym for the district."], "needs": ["Дорога и электричество.", "A road and electricity."], "gives": ["Радость и меньше болезней рядом.", "Happiness and fewer illnesses nearby."]},
	"pizzeria": {"does": ["Печёт пиццу из товаров фермы, 2 в минуту.", "Bakes pizza from farm goods, 2 per minute."], "needs": ["Запас на складе фермы (хлеб, мука).", "Stock in the farm storage (bread, flour)."], "gives": ["Радость жителей рядом и доход. Без запаса почти не действует.", "Resident happiness nearby and income. Barely works without stock."]},
	"theatre": {"does": ["Вечерние спектакли.", "Evening shows."], "needs": ["Электричество и дорога.", "Electricity and a road."], "gives": ["Сильный бонус к радости, особенно вечером и ночью.", "A strong happiness bonus, especially in the evening and at night."]},
	"aquapark": {"does": ["Большой водный парк.", "A big water park."], "needs": ["Электричество (30 в минуту) и вода.", "Electricity (30) and water."], "gives": ["Большой бонус к радости и хороший доход.", "A large happiness bonus and strong income."]},
	"amusement_park": {"does": ["Аттракционы для всего города.", "Rides for the whole city."], "needs": ["Много электричества (40) и хорошие дороги.", "Lots of electricity (40) and good roads."], "gives": ["Самый большой бонус к радости и доход.", "The biggest happiness bonus and income."]},
	"barn": {"does": ["Хранит урожай фермы.", "Stores the farm harvest."], "needs": ["Дорога к городу.", "A road to the city."], "gives": ["+300 к складу фермы за уровень. С 2 уровня бригада сама собирает готовое (без бонуса).", "+300 farm storage per level. From level 2 a crew collects ready goods automatically (no bonus)."]},
	"farm_warehouse": {"does": ["Большой склад фермы.", "The large farm storage."], "needs": ["Дорога к городу.", "A road to the city."], "gives": ["+600 к складу фермы за уровень.", "+600 farm storage per level."]},
}

func add_building_explanation(type_id: String) -> void:
	var info: Dictionary = BUILDING_EXPLAIN.get(type_id, {})
	if info.is_empty():
		return
	var titles := {"does": tr_text("Что делает: ", "What it does: "), "needs": tr_text("Что нужно: ", "What it needs: "), "gives": tr_text("Что даёт: ", "What it gives: ")}
	for key: String in ["does", "needs", "gives"]:
		var pair: Array = info[key]
		var line := label(17, sheet_column, titles[key] + tr_text(pair[0], pair[1]))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_color_override("font_color", Color("4f5d66"))
		line.name = "Explain_" + key

func farm_suggestion_reason(suggestion: Dictionary) -> String:
	match str(suggestion.reason):
		"start": return tr_text("С поля начинается вся ферма: оно даёт зерно.", "The farm starts with a field: it grows grain.")
		"storage": return tr_text("Урожаю нужно место: склад фермы почти полон или ещё мал.", "The harvest needs room: farm storage is small or nearly full.")
		"chain": return tr_text("Мельница превратит зерно в муку: на 50% больше товара.", "The mill turns grain into flour: 50% more goods.")
	return tr_text("Ещё одно здание сделает ферму разнообразнее и продуктивнее.", "Another building makes the farm more varied and productive.")

func add_farm_guidance() -> void:
	var restorable: Array = game.farm_restorable()
	if not game.farm_blueprint.is_empty():
		var cost: int = game.farm_restore_cost()
		var missing := label(17, sheet_column, tr_text("Снесено зданий фермы: %d. Можно восстановить на прежних местах: %d (за %d).", "Demolished farm buildings: %d. Can be restored in place: %d (for %d).") % [game.farm_blueprint.size(), restorable.size(), cost])
		missing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing.name = "FarmDemolishedLine"
		if not restorable.is_empty():
			var restore := button(sheet_column, tr_text("Восстановить ферму · %d", "Restore the farm · %d") % cost, restore_farm, true)
			restore.name = "RestoreFarmButton"
			restore.disabled = game.budget < Catalog.cost(str(restorable[0].type_id))
	var suggestion: Dictionary = game.farm_next_suggestion()
	if suggestion.is_empty():
		return
	var name_text := t(str(suggestion.type_id))
	var advice := label(17, sheet_column, tr_text("Следующий шаг фермы: %s. ", "Next farm step: %s. ") % name_text + farm_suggestion_reason(suggestion))
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice.name = "FarmNextStep"
	if suggestion.site == Vector2i(-1, -1):
		var no_site := label(16, sheet_column, tr_text("Свободных подготовленных участков нет: расчистите место у фермерской улицы или снесите ненужное здание.", "No prepared lots are free: clear space by the farm street or demolish something unused."))
		no_site.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		no_site.add_theme_color_override("font_color", Color("b36b49"))
		return
	var build := button(sheet_column, tr_text("Построить: %s · %d", "Build: %s · %d") % [name_text, int(suggestion.price)], build_farm_suggestion, true)
	build.name = "BuildFarmSuggestionButton"
	build.disabled = not bool(suggestion.affordable)

func build_farm_suggestion() -> void:
	var suggestion: Dictionary = game.farm_next_suggestion()
	if not suggestion.is_empty() and game.farm_build_suggestion():
		show_short_notice(tr_text("Построено: %s", "Built: %s") % t(str(suggestion.type_id)))
		audio.play_ui("success")
	else:
		show_short_notice(tr_text("Сейчас построить нельзя: не хватает средств или места.", "Cannot build now: not enough funds or space."))
		audio.play_ui("deny")
	refresh()

func restore_farm() -> void:
	var count: int = game.farm_restore_all()
	if count > 0:
		show_short_notice(tr_text("Восстановлено зданий фермы: %d", "Farm buildings restored: %d") % count)
		audio.play_ui("success")
	else:
		show_short_notice(tr_text("Не хватает средств или место занято.", "Not enough funds or the spot is taken."))
		audio.play_ui("deny")
	refresh()

func apply_day_night() -> void:
	if sunlight == null or world_environment == null or not game.empty_city_mode:
		return
	var light: float = game.daylight()
	sunlight.light_energy = lerpf(0.06, 0.65, light)
	sunlight.light_color = Color("ffb36b").lerp(Color("fff9ec"), clampf(light * 1.6, 0.0, 1.0)) if light > 0.0 else Color("7f95c9")
	var env := world_environment.environment
	env.ambient_light_energy = lerpf(0.28, 0.8, light)
	env.ambient_light_color = Color("5a6c9a").lerp(Color("d9e4e2"), light)
	var sky_tint := Color("1f2a40").lerp(RegionalFog.FOG_COLOR, light)
	env.background_color = sky_tint
	RegionalFog.set_tint(regional_fog, sky_tint)
	var night_now: bool = game.is_night()
	var lamps_now: bool = night_now and game.lamp_lit()
	if night_now != Art.night_on or lamps_now != Art.lamps_on:
		Art.night_on = night_now
		Art.lamps_on = lamps_now
		get_tree().call_group("night_glow", "set_visible", night_now)
		get_tree().call_group("night_lamps", "set_visible", lamps_now)
		get_tree().call_group("night_visuals", "set_night", night_now)
	var hour: float = game.game_hour()
	var text_value := "%02d:%02d" % [int(hour), int((hour - floorf(hour)) * 60.0)]
	text_value += (tr_text(" ночь", " night") if game.is_night() else tr_text(" день", " day"))
	if game.seasons_enabled():
		text_value += " · " + season_label(game.season_key())
	day_clock_label.add_theme_font_size_override("font_size", 16 if game.seasons_enabled() else 18)
	day_clock_label.text = text_value
	var has_power: bool = game.power_enabled()
	energy_icon.visible = true
	energy_label.visible = true
	if has_power:
		energy_label.text = "%d%% · %d/%d" % [roundi(game.power_ratio * 100.0), roundi(game.battery_charge), roundi(game.battery_capacity())]
		energy_label.tooltip_text = tr_text("Энергия · запас %d из %d", "Energy · reserve %d of %d") % [roundi(game.battery_charge), roundi(game.battery_capacity())]
		var tint := Color("8be28b") if game.power_ratio >= 0.85 else (Color("f4c430") if game.power_ratio >= 0.6 else Color("ff6a5c"))
		energy_label.add_theme_color_override("font_color", tint)
	else:
		energy_label.text = "— · 0/0"
		energy_label.tooltip_text = tr_text("Энергия отключена · запас 0 из 0", "Power offline · reserve 0 of 0")
		energy_label.add_theme_color_override("font_color", Color("89949b"))
	var status_visible := not bool(harvest_all_button.get_meta("menu_hidden", false))
	day_panel.visible = status_visible
	energy_panel.visible = status_visible

func farm_effect_text(kind: String, level_value: int) -> String:
	var mult := float(clampi(level_value, 1, 3))
	if kind == "barn":
		return tr_text("Склад +%d%s", "Storage +%d%s") % [int(300 * mult), tr_text(" · бригада сама собирает готовое", " · crew auto-collects") if level_value >= Simulation.AUTO_COLLECT_BARN_LEVEL else ""]
	if kind == "farm_warehouse":
		return tr_text("Склад +%d", "Storage +%d") % int(600 * mult)
	if kind == "bakery":
		return tr_text("Печёт хлеб из %d муки в минуту", "Bakes bread from %d flour per minute") % int(Simulation.BAKERY_THROUGHPUT_PER_MINUTE * mult)
	if kind == "mill":
		return tr_text("Мелет %d зерна в минуту", "Grinds %d grain per minute") % int(Simulation.MILL_THROUGHPUT_PER_MINUTE * mult)
	return tr_text("Выпуск %d в минуту", "Output %d per minute") % int(float(Simulation.FARM_OUTPUT_PER_MINUTE.get(kind, 0.0)) * mult)

func farm_issue_text(issue: String) -> String:
	match issue:
		"damaged": return tr_text("Здание повреждено: сначала почините его.", "The building is damaged: repair it first.")
		"no_grain": return tr_text("Нет зерна: соберите урожай с полей.", "No grain: collect the harvest from the fields.")
		"no_flour": return tr_text("Нет муки: соберите её на мельнице.", "No flour: collect it at the mill.")
		"storage_full": return tr_text("Склад фермы полон: постройте амбар или улучшите склад.", "Farm storage is full: build a barn or upgrade the storage.")
	return ""

func farm_resource_text(kind: String) -> String:
	match kind:
		"field": return tr_text("🌾 зерно", "🌾 grain")
		"mill": return tr_text("🥣 мука", "🥣 flour")
		"bakery": return tr_text("🍞 хлеб", "🍞 bread")
	return tr_text("📦 продукция", "📦 goods")

func add_farm_status(entry: Dictionary) -> void:
	var type_id := str(entry.type_id)
	var storage := label(18, sheet_column, tr_text("Склад фермы: %d из %d · зерно для мельницы: %d · мука для пекарни: %d", "Farm storage: %d of %d · grain for the mill: %d · flour for the bakery: %d") % [roundi(game.farm_stock), roundi(game.farm_storage_capacity()), roundi(game.farm_grain), roundi(game.farm_flour)])
	storage.name = "FarmStorageLine"
	if game.market_order_amount > 0:
		var order_text := tr_text("Заказ города: %d продукции за %d монет · осталось дней: %d", "City order: %d goods for %d coins · days left: %d") % [game.market_order_amount, game.market_order_reward, game.market_order_days_left]
		var order_label := label(18, sheet_column, order_text)
		order_label.name = "MarketOrderLine"
		order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		order_label.add_theme_color_override("font_color", Color("2f7d4f") if game.market_order_ready() else Color("b36b49"))
		var deliver := button(sheet_column, tr_text("Выполнить заказ · +%d", "Fulfil order · +%d") % game.market_order_reward, func():
			var paid: int = game.market_order_reward
			if game.market_order_fulfill():
				audio.play_ui("success")
				var fulfilled_text := tr_text("Заказ выполнен · +%d монет", "Order fulfilled · +%d coins") % paid
				show_short_notice(fulfilled_text, 3.0)
				game.record_notification("order", tr_text("Заказ выполнен", "Order completed"), fulfilled_text, {"reward": paid})
				close_sheet()
		, true)
		deliver.name = "MarketOrderButton"
		deliver.disabled = not game.market_order_ready()
	if not game.is_farm_producer(type_id):
		return
	var capacity: float = game.farm_building_capacity(entry)
	var ready: float = game.farm_ready_amount(entry)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 14
	bar.show_percentage = false
	bar.max_value = maxf(1.0, capacity)
	bar.value = ready
	bar.add_theme_stylebox_override("fill", style(Color("e0a93a") if ready < capacity else Color("6bb04f"), 7))
	sheet_column.add_child(bar)
	var rate: float = game.farm_building_rate(entry)
	var status_line := label(19, sheet_column, tr_text("Готово: %d из %d · темп %d в минуту", "Ready: %d of %d · rate %d per minute") % [roundi(ready), roundi(capacity), roundi(rate)])
	status_line.name = "FarmReadyLine"
	var issue: String = game.farm_building_issue(entry)
	if issue != "":
		var issue_label := label(17, sheet_column, farm_issue_text(issue))
		issue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		issue_label.add_theme_color_override("font_color", Color("b36b49"))
		issue_label.name = "FarmIssueLine"
	if game.farm_is_ready(entry):
		var timely: bool = ready >= capacity and float(entry.get("ready_age", 0.0)) <= Simulation.FARM_TIMELY_MINUTES
		var caption := tr_text("Собрать · +%d", "Collect · +%d") % roundi(ready * (Simulation.FARM_TIMELY_BONUS if timely else 1.0))
		if timely:
			caption += tr_text(" (бонус за вовремя)", " (on-time bonus)")
		var collect := button(sheet_column, caption, collect_farm_building.bind(str(entry.instance_id)), true)
		collect.name = "CollectFarmButton"
		collect.disabled = issue == "damaged" or issue == "storage_full"

func season_label(key: String) -> String:
	match key:
		"spring": return tr_text("весна", "spring")
		"summer": return tr_text("лето", "summer")
		"autumn": return tr_text("осень", "autumn")
		"winter": return tr_text("зима", "winter")
	return ""

func announce_links() -> void:
	if game.link_events.is_empty():
		return
	var ids: Array[String] = game.link_events.duplicate()
	game.link_events.clear()
	for location_id in ids:
		var definition: Dictionary = ExternalLocations.DEFINITIONS[location_id]
		show_short_notice(tr_text("%s соединён с городом: доход и бонусы в полном размере!", "%s is linked to the city: full income and bonuses!") % tr_text(str(definition.title_ru), str(definition.title_en)), 5.0)
	redraw_territory()
	refresh_regional_campuses()
	rebuild_region_chips()

func announce_season() -> void:
	if game.season_notice == "":
		return
	var key: String = game.season_notice
	game.season_notice = ""
	match key:
		"winter_soon":
			show_short_notice(tr_text("Скоро зима, а тепла не хватает. Постройте теплостанцию!", "Winter is near and heat is short. Build a heat plant!"), 6.0)
		"winter":
			show_short_notice(tr_text("Пришла зима. Жителям нужно тепло: следите за теплостанцией.", "Winter has come. Residents need heat: watch your heat plant."), 6.0)
		"spring":
			show_short_notice(tr_text("Весна. Зима позади, дома согрелись.", "Spring. Winter is over."), 4.0)
		"summer":
			show_short_notice(tr_text("Лето. Дни длиннее, энергии от солнца больше.", "Summer. Long days and more solar power."), 4.0)
		"autumn":
			show_short_notice(tr_text("Осень. Готовьтесь к зиме.", "Autumn. Prepare for winter."), 4.0)

func announce_repair_phase() -> void:
	# Repair crews get the same dispatch banners as fire engines: on the way, working, finished.
	var key: String = "" if game.job == "" or game.job == "fire" else game.job_phase
	if key == last_repair_phase:
		return
	var previous := last_repair_phase
	last_repair_phase = key
	match key:
		"travel":
			if previous == "":
				show_short_notice(tr_text("Ремонт · Бригада выехала на вызов.", "Repair · The crew is on its way."), 4.0)
		"repair":
			show_short_notice(tr_text("Ремонт · Бригада на месте, работы идут.", "Repair · The crew is on site and working."), 4.0)
		"return":
			show_short_notice(tr_text("Ремонт завершён · Бригада возвращается на базу.", "Repair done · The crew is heading back."), 4.0)
		"":
			if previous == "return":
				show_short_notice(tr_text("Ремонт · Бригада свободна.", "Repair · The crew is free."), 3.0)

var fire_notice_centered := false

func show_short_notice(text_value: String, seconds: float = 3.0, centered: bool = false) -> void:
	fire_notice_centered = centered
	fire_notice_left = seconds
	notice_portrait.texture = TownArt.art("mayor")
	fire_notice_label.text = text_value
	fire_notice.show()
	layout_side_notices()

func _on_energy_card_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		tapped = event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	elif event is InputEventScreenTouch:
		tapped = event.pressed
	if not tapped:
		return
	var supply := game.power_supply()
	var demand := game.power_demand()
	var text_value: String
	if not game.power_enabled():
		text_value = tr_text("Энергия 0% · нет активного источника. Постройте электростанцию или подключите её к сети.", "Energy 0% · no active source. Build a power plant or connect it to the grid.")
	elif demand <= 0.0:
		text_value = tr_text("Энергия 0% · потребителей пока нет. Постройте здания с подключением к сети.", "Energy 0% · there are no consumers yet. Build buildings connected to the grid.")
	elif supply < demand and game.battery_charge <= 0.0:
		text_value = tr_text("Энергии не хватает: производство %.0f из спроса %.0f. Постройте или улучшите электростанцию.", "Power is short: production %.0f versus demand %.0f. Build or upgrade a power plant.") % [supply, demand]
	else:
		text_value = tr_text("Энергия %.0f%% · запас %.0f из %.0f. Ночью расход выше.", "Energy %.0f%% · reserve %.0f of %.0f. Demand is higher at night.") % [game.power_ratio * 100.0, game.battery_charge, game.battery_capacity()]
	show_short_notice(text_value, 6.0)

func _on_budget_card_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		tapped = event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	elif event is InputEventScreenTouch:
		tapped = event.pressed
	if not tapped:
		return
	if game.budget <= 0 and game.can_offer_subsidy():
		maybe_offer_subsidy()
		return
	if game.budget <= 0:
		show_short_notice(tr_text("Монет нет. Нажмите на мэрию — там можно получить поддержку.", "Out of coins. Tap the city hall for support."), 5.0)
	else:
		show_short_notice(tr_text("Доход в минуту: %+d", "Income per minute: %+d") % game.net_income(), 4.0)

func _on_rating_card_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		tapped = event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	elif event is InputEventScreenTouch:
		tapped = event.pressed
	if not tapped:
		return
	var report := game.district_happiness_report()
	var score := int(report.get("score", game.happiness()))
	var reasons: Array = report.get("reasons", [])
	var reason_text := tr_text("Причины пока не выявлены.", "No major causes detected yet.")
	if not reasons.is_empty():
		var labels: Array[String] = []
		for reason in reasons:
			labels.append(game.happiness_label(str(reason)))
		reason_text = tr_text("Главные причины: %s.", "Main causes: %s.") % ", ".join(labels)
	show_short_notice(tr_text("Рейтинг района: %d/100. %s", "District rating: %d/100. %s") % [score, reason_text], 6.0)

func collect_farm_building(identifier: String) -> void:
	var result: Dictionary = game.farm_collect(identifier)
	if result.is_empty():
		var entry: Dictionary = game.territory.building_by_id(identifier)
		var issue: String = game.farm_building_issue(entry) if not entry.is_empty() else ""
		show_short_notice(farm_issue_text(issue) if issue != "" else tr_text("Пока нечего собирать.", "Nothing to collect yet."))
		audio.play_ui("deny")
	else:
		var text_value := tr_text("Собрано: %s +%d", "Collected: %s +%d") % [farm_resource_text(str(result.get("kind", ""))), roundi(float(result.amount))]
		if float(result.bonus) >= 1.0:
			text_value += tr_text(" · бонус за вовремя +%d", " · on-time bonus +%d") % roundi(float(result.bonus))
		show_short_notice(text_value)
		game.record_notification("harvest", tr_text("Сбор урожая", "Harvest"), text_value, {"kind": str(result.get("kind", "")), "amount": float(result.amount)})
		audio.play_ui("success")
		game.save_game()
	sync_building_status_indicators()
	update_harvest_button()
	refresh()

func collect_all_farm() -> void:
	var result: Dictionary = game.farm_collect_all()
	if int(result.count) <= 0:
		show_short_notice(tr_text("Пока нечего собирать.", "Nothing to collect yet."))
		audio.play_ui("deny")
	else:
		var totals: Array[String] = []
		for resource_kind in result.get("by_resource", {}):
			totals.append("%s +%d" % [farm_resource_text(str(resource_kind)), roundi(float(result.by_resource[resource_kind]))])
		var text_value := tr_text("Собрано с %d зданий: %s", "Collected from %d buildings: %s") % [int(result.count), ", ".join(totals)]
		if float(result.bonus) >= 1.0:
			text_value += tr_text(" · бонус +%d", " · bonus +%d") % roundi(float(result.bonus))
		show_short_notice(text_value)
		game.record_notification("harvest", tr_text("Сбор урожая", "Harvest"), text_value, {"by_resource": result.get("by_resource", {})})
		audio.play_ui("success")
		game.save_game()
	sync_building_status_indicators()
	update_harvest_button()
	refresh()

func update_harvest_button() -> void:
	if harvest_all_button == null:
		return
	harvest_ready_count = game.farm_ready_count()
	harvest_all_button.text = tr_text("Собрать всё · %d", "Collect all · %d") % harvest_ready_count
	harvest_all_button.visible = false

func building_effect(kind: String, level_value: int) -> String:
	var data := Catalog.level_data(kind, level_value)
	if kind == "logistics_center":
		return tr_text("Прямой радиус %d дорожных клеток · разрешает %d склада", "Direct range %d road cells · permits %d warehouses") % [data.delivery_range, data.warehouse_limit]
	if kind == "warehouse":
		return tr_text("Запас %d единиц · местный радиус %d дорожных клеток", "Stores %d units · local range %d road cells") % [data.storage_capacity, data.delivery_range]
	if Catalog.is_farm(kind):
		return farm_effect_text(kind, level_value)
	if kind == "house":
		return tr_text("До %d жителей · доход %d/12 сек. при воде", "Up to %d residents · income %d/12 sec with water") % [data.residents, data.income]
	if kind == "cafe":
		return tr_text("Доход +%d · окружение +%d", "Income +%d · amenities +%d") % [data.income, data.environment]
	return tr_text("Окружение +%d · расход %d/12 сек.", "Amenities +%d · cost %d/12 sec") % [data.environment, -data.income]

func begin_upgrade() -> void:
	if selected < 0 or game.upgrade_cost(selected) <= 0:
		return
	selection_kind = "upgrade"
	set_camera_focus(game.building_world(selected) + Vector3(7, 0, 7))
	refresh()

func cancel_upgrade() -> void:
	selection_kind = "plot"
	refresh()

func build_upgrade_sheet() -> void:
	action_height = 360
	var kind: String = game.buildings[selected]
	var level_value: int = game.building_level(selected)
	header(tr_text("Предпросмотр · %d/3", "Preview · %d/3") % mini(3, level_value + 1))
	label(22, sheet_column, building_effect(kind, mini(3, level_value + 1)))
	var changes: Dictionary = game.project_change(selected)
	label(20, sheet_column, change_summary(changes))
	var crystal_price := 0 if kind == "house" else game.upgrade_crystal_cost(level_value)
	var confirm_label := tr_text("Улучшить · %d", "Upgrade · %d") % game.upgrade_cost(selected) if kind == "house" else tr_text("Улучшить · %d · ◆%d", "Upgrade · %d · ◆%d") % [game.upgrade_cost(selected), crystal_price]
	var confirm := button(sheet_column, confirm_label, confirm_upgrade.bind(selected, kind, level_value), true)
	confirm.name = "ConfirmUpgrade"
	confirm.disabled = game.upgrade_cost(selected) <= 0 or game.budget < game.upgrade_cost(selected) or game.crystals < crystal_price
	if game.crystals < crystal_price:
		label(17, sheet_column, tr_text("Нужно кристаллов: %d. Получайте их в мини-играх и событиях.", "Crystals needed: %d. Earn them in mini-games and events.") % crystal_price).add_theme_color_override("font_color", Color("b36b49"))
	button(sheet_column, t("cancel"), cancel_upgrade).name = "CancelUpgrade"

func confirm_upgrade(index: int, kind: String, expected_level: int) -> void:
	if game.buildings[index] == kind and game.building_level(index) == expected_level and game.start_legacy_upgrade(index):
		audio.play_construction(game.plot_position(index), kind)
		selection_kind = "construction_job"
	else:
		audio.play_ui("deny")
	refresh()

func change_summary(after: Dictionary) -> String:
	var before: Dictionary = game.metrics()
	return tr_text("Жители: %+d · доход: %+d/12 сек.\nРейтинг: %+d · спрос на автобус: %+d", "Residents: %+d · income: %+d/12 sec\nRating: %+d · bus demand: %+d") % [after.population - before.population, after.income - before.income, after.rating - before.rating, after.demand - before.demand]

func open_building_more() -> void:
	if selected < 0:
		return
	var index := selected
	var dialog := AcceptDialog.new()
	dialog.theme = ui_theme
	dialog.title = tr_text("Ещё", "More")
	dialog.ok_button_text = t("cancel")
	var column := VBoxContainer.new()
	dialog.add_child(column)
	if game.buildings[index] == "house":
		button(column, tr_text("Подробнее", "Details"), func():
			dialog.queue_free()
			house_details())
	button(column, tr_text("Снести…", "Demolish…"), func():
		dialog.queue_free()
		request_demolition(index))
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	popup_safe_dialog(dialog, Vector2i(420, 250))

func request_demolition(index: int) -> void:
	if not Catalog.LEVELS.has(game.buildings[index]):
		return
	var kind: String = game.buildings[index]
	var level_value: int = game.building_level(index)
	var after: Dictionary = game.project_change(index, true)
	var dialog := ConfirmationDialog.new()
	dialog.name = "DemolitionConfirmation"
	dialog.theme = ui_theme
	dialog.title = tr_text("Подтвердите снос", "Confirm demolition")
	dialog.ok_button_text = tr_text("Снести", "Demolish")
	dialog.cancel_button_text = t("cancel")
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 420
	dialog.add_child(column)
	var message := label(22, column)
	message.custom_minimum_size.x = 420
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.text = t(kind) + tr_text(" · уровень %d\n", " · level %d\n") % level_value
	message.text += tr_text("Здание исчезнет, участок освободится.\n", "The building will be removed, freeing the plot.\n")
	message.text += change_summary(after)
	message.text += tr_text("\nОхват жителей: %d → %d\nПолезное сообщение: %d → %d", "\nResidents covered: %d → %d\nUseful connections: %d → %d") % [game.transit_metrics().covered, after.covered, game.transit_metrics().served, after.served]
	message.text += tr_text("\nСостояние района: %s → %s", "\nDistrict condition: %s → %s") % [quality_name(game.district_quality()), quality_name(after.quality)]
	message.text += tr_text("\nВозврат средств: %d\nБонус соседства и окружение пересчитаются. Экскаватор и грузовик будут работать около 6 секунд.", "\nRefund: %d\nNeighbor bonuses and amenities will be recalculated. The excavator and dump truck will work for about 6 seconds.") % game.demolition_refund(index)
	add_child(dialog)
	decorate_dialog(dialog)
	dialog.confirmed.connect(func():
		if game.buildings[index] == kind and game.building_level(index) == level_value and game.start_legacy_demolition(index):
			selection_kind = "construction_job"
			refresh()
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)
	popup_safe_dialog(dialog, Vector2i(480, 570))

func apply_mission_slide() -> void:
	if mission == null:
		return
	var closed_x: float = screen.size.x + 12.0
	mission.position.x = lerpf(safe_left, closed_x, mission_slide)
	mission_handle.text = "›" if mission_open else "‹"

func toggle_mission() -> void:
	mission_open = not mission_open
	if mission_open:
		for side_id in side_state:
			set_side_open(side_id, false)
	if mission_tween != null:
		mission_tween.kill()
	mission_tween = create_tween()
	mission_tween.tween_method(func(value: float) -> void:
		mission_slide = value
		apply_mission_slide(), mission_slide, 0.0 if mission_open else 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func open_event_notice() -> void:
	var location_id: String = game.external_locations.active_event_location()
	if location_id != "":
		open_region_sheet(location_id)

func thin_handle(parent: Node, text_value: String, callback: Callable, width: float) -> Button:
	var handle := button(parent, text_value, callback, true)
	handle.custom_minimum_size = Vector2(width, 0)
	handle.add_theme_font_size_override("font_size", 22)
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var thin: StyleBox = handle.get_theme_stylebox(style_name).duplicate()
		thin.content_margin_left = 0
		thin.content_margin_right = 0
		handle.add_theme_stylebox_override(style_name, thin)
		handle.set_meta("blue_" + style_name, thin)
	var orange: StyleBoxFlat = (handle.get_meta("blue_normal") as StyleBoxFlat).duplicate()
	orange.bg_color = Color("f08a24")
	orange.border_color = Color("c4640f")
	handle.set_meta("orange", orange)
	handle.visible = false
	return handle

func side_card(id: String) -> Button:
	return event_notice if id == "event" else region_goal_label

func side_handle(id: String) -> Button:
	return event_handle if id == "event" else goal_handle

func toggle_side_notice(id: String) -> void:
	set_side_open(id, not bool(side_state[id].open))

# Only one slide-out panel is open at a time, so notices never pile up.
func set_side_open(id: String, open_value: bool) -> void:
	var state: Dictionary = side_state[id]
	if bool(state.open) == open_value:
		return
	state.open = open_value
	state.unread = false
	if open_value:
		for other_id in side_state:
			if other_id != id:
				set_side_open(other_id, false)
		if mission_open:
			toggle_mission()
	var target := 0.0 if open_value else 1.0
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void:
		state.slide = value
		layout_side_notices(), float(state.slide), target, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# Notices stack above the stage card, right-aligned, each with its own thin
# handle. New text makes the handle blink instead of covering the screen.
func layout_side_notices() -> void:
	if event_notice == null or mission == null:
		return
	var base_y: float = (mission.position.y if mission.visible else navbar.position.y) - 32.0
	var width: float = screen.size.x - safe_left - HUD_HANDLE_W - 4.0
	var y: float = base_y
	for id in ["event", "goal"]:
		var card_node := side_card(id)
		var handle_node := side_handle(id)
		if not card_node.visible:
			handle_node.visible = false
			continue
		var state: Dictionary = side_state[id]
		y -= SIDE_NOTICE_H
		card_node.size = Vector2(width, SIDE_NOTICE_H)
		card_node.position = Vector2(lerpf(safe_left, screen.size.x + 12.0, float(state.slide)), y)
		handle_node.visible = true
		handle_node.size = Vector2(HUD_HANDLE_W, SIDE_NOTICE_H)
		handle_node.position = Vector2(screen.size.x - HUD_HANDLE_W, y)
		handle_node.text = "›" if bool(state.open) else "‹"
		y -= 6.0
	var notice_w: float = minf(screen.size.x - safe_left - safe_right, 440.0)
	var notice_lines: int = maxi(1, int(ceil(float(fire_notice_label.text.length()) * 9.6 / maxf(80.0, notice_w - 108.0))))
	var notice_h: float = maxf(88.0, float(notice_lines) * 24.0 + 22.0)
	fire_notice.size = Vector2(notice_w, notice_h)
	fire_notice.position = Vector2(safe_left, y - notice_h)
	if fire_notice_centered:
		fire_notice.position = Vector2((screen.size.x - fire_notice.size.x) * 0.5, (screen.size.y - fire_notice.size.y) * 0.5)

func update_side_notices() -> void:
	var location_id: String = game.external_locations.active_event_location()
	var show_event: bool = location_id != "" and not sheet.visible
	event_notice.visible = show_event
	var event_text := ""
	if show_event:
		var info := region_event_summary(location_id)
		event_text = "⚠ %s\n%s" % [tr_text(str(info.title_ru), str(info.title_en)), tr_text("%s Нажмите — решить (%d)", "%s Tap to fix (%d)") % [tr_text(str(info.effect_ru), str(info.effect_en)), ExternalLocations.EVENT_FIX_COST]]
		event_notice.icon = TownArt.art(TownArt.ROLES.get(location_id, "mayor"))
		event_notice.expand_icon = true
		event_notice.add_theme_constant_override("icon_max_width", 48)
		event_notice.text = event_text
	var show_goal: bool = region_overview_active and not sheet.visible and not show_event and region_goal_label.text != "" and not region_goal_label.disabled
	region_goal_label.visible = show_goal
	for pair in [["event", event_text if show_event else ""], ["goal", region_goal_label.text if show_goal else ""]]:
		var state: Dictionary = side_state[str(pair[0])]
		var key := str(pair[1])
		if key != str(state.key):
			if key != "" and str(state.key) == "":
				state.unread = true
				state.open = false
				state.slide = 1.0
			elif key != "":
				state.unread = true
			state.key = key
	mission_handle.visible = mission.visible
	layout_side_notices()

func blink_side_handles() -> void:
	var pulse := 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() / 260.0))
	for id in ["event", "goal"]:
		var handle_node := side_handle(id)
		var unread: bool = bool(side_state[id].unread) and handle_node.visible
		var orange: StyleBoxFlat = handle_node.get_meta("orange") as StyleBoxFlat
		if unread:
			orange.bg_color = Color("ffb347").lerp(Color("e8730f"), pulse)
		for style_name in ["normal", "hover", "pressed"]:
			handle_node.add_theme_stylebox_override(style_name, orange if unread else handle_node.get_meta("blue_" + style_name))

func update_event_notice() -> void:
	update_side_notices()

func update_mission_visibility() -> void:
	if game.empty_city_mode:
		var stage_content_ready: bool = game.campaign_stage != 11 or game.territory.river_frontier_ready()
		mission.visible = not sheet.visible and not game.campaign_complete_pending and stage_content_ready
	else:
		mission.visible = not sheet.visible and (not game.completed or completion_left > 0)
	update_event_notice()

func maybe_offer_subsidy() -> void:
	if not game.can_offer_subsidy() or (subsidy_dialog != null and is_instance_valid(subsidy_dialog)):
		return
	var overlay := ColorRect.new()
	overlay.name = "SubsidyOfferOverlay"
	overlay.color = Color(0.09, 0.12, 0.14, 0.48)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(overlay)
	var panel := PanelContainer.new()
	panel.name = "SubsidyOfferCard"
	panel.theme = ui_theme
	panel.add_theme_stylebox_override("panel", style(PAPER, 18, Color("e4ded2")))
	overlay.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title_row := hbox(column, 4)
	var heading := label(23, title_row, tr_text("Поддержка города", "City support"), true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_button := button(title_row, "×", Callable(self, "close_subsidy_offer"))
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.custom_minimum_size = Vector2(56, 56)
	var subheading := label(21, column, tr_text("Бюджет исчерпан", "The city budget is empty"), true)
	var terms := label(18, column)
	terms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	terms.text = tr_text("500 монет: удержание 100 за каждые 1000 дохода.\n1000 монет: удержание 200 за каждые 2000 дохода.\nДоход между порогами накапливается. Новая субсидия — после полного погашения долга.", "500 coins: repay 100 for each 1,000 income.\n1,000 coins: repay 200 for each 2,000 income.\nIncome between thresholds accumulates. Another grant is available after full repayment.")
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 8)
	column.add_child(options)
	subsidy_dialog = overlay
	var grant_500 := button(options, tr_text("Получить 500 монет", "Receive 500 coins"), func(): choose_subsidy(500), true)
	var grant_1000 := button(options, tr_text("Получить 1000 монет", "Receive 1,000 coins"), func(): choose_subsidy(1000))
	grant_500.custom_minimum_size.y = 72
	grant_1000.custom_minimum_size.y = 72
	if OS.is_debug_build():
		var reward_amount := game.debug_rewarded_placeholder_amount()
		var reward_button := button(options, tr_text("Тест рекламы · награда %d", "Test ad · reward %d") % reward_amount, show_rewarded_placeholder)
		reward_button.name = "DebugRewardedPlaceholder"
	layout_subsidy_offer()

func show_rewarded_placeholder() -> void:
	if not OS.is_debug_build() or (rewarded_dialog != null and is_instance_valid(rewarded_dialog)):
		return
	var overlay := ColorRect.new()
	overlay.name = "DebugRewardedPlaceholderOverlay"
	overlay.color = Color(0.09, 0.12, 0.14, 0.58)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(overlay)
	rewarded_dialog = overlay
	var center := CenterContainer.new()
	center.name = "DebugRewardedSafeArea"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "DebugRewardedPlaceholderCard"
	panel.theme = ui_theme
	panel.add_theme_stylebox_override("panel", style(PAPER, 18, Color("e4ded2")))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var heading := label(23, column, tr_text("Реклама · тестовая заглушка", "Advertisement · test placeholder"), true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var amount := game.debug_rewarded_placeholder_amount()
	var reward_label := label(20, column, tr_text("Награда до нажатия: %d монет", "Reward before continuing: %d coins") % amount)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
