Warning: truncated output (original token count: 14482)
Total output lines: 1322

extends RefCounted

const Catalog = preload("res://scripts/asset_catalog.gd")

const WIDTH: int = 96
const HEIGHT: int = 96
const CELL_SIZE: float = 4.8
const ORIGIN := Vector3(-57.6, 0, -43.2) # world-space centre of cell (0, 0)
const EXPANSION_COLS := Vector2i(8, 17)
const EXPANSION_ROWS := Vector2i(19, 27)
const DISTRICT_ID := "pine_district"
const CITY_HALL_TYPE := "city_hall"
const CITY_HALL_SITE := Vector2i(12, 19)
const RIVER_COLS := Vector2i(27, 28)
const BRIDGE_SITE := Vector2i(27, 19)
const RIVER_LAYOUT_VERSION: int = 2
const BUILDINGS = ["city_hall", "house", "cafe", "supermarket", "park", "depot", "fire_station", "police_station", "hospital", "bus_depot", "logistics_center", "warehouse", "bridge", "field", "barn", "mill", "bakery", "pasture", "livestock_yard", "farm_warehouse", "elite_residence", "business_tower", "wind_turbine", "solar_panel", "power_plant", "battery", "heat_plant", "fitness_club", "pizzeria", "theatre", "aquapark", "amusement_park", "lawn", "flower_bed", "street_tree", "bush", "street_lamp"]
var cells: Array = []
var buildings: Array = []
var revealed: Array = []
var expansion_cols: Vector2i = EXPANSION_COLS
var expansion_rows: Vector2i = EXPANSION_ROWS
var strict_building_frontier: bool = false
var river_frontier_enabled: bool = true
var bridge_built: bool = false
var extra_bridge_rows: Array = []
var river_cols: Vector2i = RIVER_COLS
var bridge_site: Vector2i = BRIDGE_SITE
var river_layout_version: int = 0
var _expanded_level: int = -1
var _expanded_cells: Array = []
var _expanded_halls: Array = []
var _routing_revision: int = 0
var _frontage_cache: Dictionary = {}
var _route_cache: Dictionary = {}
var _routing_cache_hits: int = 0
var _routing_cache_misses: int = 0

func _init() -> void:
	reset()

func reset() -> void:
	_expanded_level = -1
	_expanded_cells.clear()
	_expanded_halls.clear()
	expansion_cols = EXPANSION_COLS
	expansion_rows = EXPANSION_ROWS
	strict_building_frontier = false
	river_frontier_enabled = true
	bridge_built =…13482 tokens truncated…y) -> bool: return str(entry.get("type_id", "")) == "bridge")
	extra_bridge_rows.clear()
	var saved_river_cols: Variant = value.get("river_cols", null)
	var saved_bridge_site: Variant = value.get("bridge_site", null)
	if saved_river_cols is Array and saved_river_cols.size() == 2 and saved_bridge_site is Array and saved_bridge_site.size() == 2:
		river_cols = Vector2i(int(saved_river_cols[0]), int(saved_river_cols[1]))
		bridge_site = Vector2i(int(saved_bridge_site[0]), int(saved_bridge_site[1]))
		river_layout_version = maxi(1, int(value.get("river_layout_version", 1)))
	else:
		river_cols = RIVER_COLS
		bridge_site = BRIDGE_SITE
		river_layout_version = RIVER_LAYOUT_VERSION
	river_frontier_enabled = true
	rebuild_bridge_rows()
	if bridge_built and river_layout_version > 0 and river_layout_version < RIVER_LAYOUT_VERSION:
		migrate_legacy_farm_road_contours()
		river_layout_version = RIVER_LAYOUT_VERSION
	if bridge_built and river_layout_version >= 1:
		ensure_bridge_network()
	_expanded_level = -1
	invalidate_routing_cache()
	if new_revealed is Array and new_revealed.size() == HEIGHT and new_revealed.all(func(line): return line is Array and line.size() == WIDTH):
		revealed = new_revealed.duplicate(true)
	else:
		revealed.clear()
		for row in range(HEIGHT):
			var visibility_line: Array = []
			visibility_line.resize(WIDTH)
			visibility_line.fill(true)
			revealed.append(visibility_line)
	var saved_cols: Variant = value.get("expansion_cols", null)
	var saved_rows: Variant = value.get("expansion_rows", null)
	if saved_cols is Array and saved_cols.size() == 2 and saved_rows is Array and saved_rows.size() == 2:
		if int(saved_cols[0]) >= 0 and int(saved_cols[1]) < WIDTH and int(saved_cols[0]) <= int(saved_cols[1]) and int(saved_rows[0]) >= 0 and int(saved_rows[1]) < HEIGHT and int(saved_rows[0]) <= int(saved_rows[1]):
			expansion_cols = Vector2i(int(saved_cols[0]), int(saved_cols[1]))
			expansion_rows = Vector2i(int(saved_rows[0]), int(saved_rows[1]))
	return true

