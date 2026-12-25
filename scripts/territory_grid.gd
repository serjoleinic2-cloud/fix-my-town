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
var river_frontier_enabled: bool = false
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
	river_frontier_enabled = false
	bridge_built = false
	extra_bridge_rows.clear()
	river_cols = RIVER_COLS
	bridge_site = BRIDGE_SITE
	river_layout_version = 0
	cells.clear()
	revealed.clear()
	for row in range(HEIGHT):
		var line: Array = []
		line.resize(WIDTH)
		line.fill("forest")
		cells.append(line)
		var visibility_line: Array = []
		visibility_line.resize(WIDTH)
		visibility_line.fill(true)
		revealed.append(visibility_line)
	buildings.clear()
	invalidate_routing_cache()

func invalidate_routing_cache() -> void:
	_routing_revision += 1
	_frontage_cache.clear()
	_route_cache.clear()

func routing_revision() -> int:
	return _routing_revision

func routing_cache_stats() -> Dictionary:
	return {"hits": _routing_cache_hits, "misses": _routing_cache_misses, "revision": _routing_revision}

func reset_routing_cache_stats() -> void:
	_routing_cache_hits = 0
	_routing_cache_misses = 0

func _routing_building_key(entry: Dictionary) -> String:
	return "%s:%d:%d:%d:%d:%s" % [str(entry.get("instance_id", "")), int(entry.get("col", -1)), int(entry.get("row", -1)), int(entry.get("width", 0)), int(entry.get("height", 0)), str(entry.get("arch_axis", ""))]

func initialize_legacy_road_network() -> void:
	# Used by the old-save loader and explicit test fixtures only.
	for row in range(HEIGHT):
		for col in range(WIDTH):
			if (row <= 18 and row % 3 == 0) or (col <= 18 and col % 3 == 0 and row <= 18):
				cells[row][col] = "road"
	invalidate_routing_cache()

func initialize_natural_terrain(start_col: int = 12, start_row: int = 20, visible_radius: int = 3) -> void:
	# A new city starts as uninterrupted forest. Legacy roads belong to the old
	# showcase layout and must never leak into a clean sandbox.
	reset()
	for row in range(HEIGHT):
		for col in range(WIDTH):
			cells[row][col] = "forest"
	reset_visibility()
	river_cols = RIVER_COLS
	bridge_site = BRIDGE_SITE
	river_layout_version = RIVER_LAYOUT_VERSION
	river_frontier_enabled = true
	reveal_area(start_col, start_row, visible_radius)

func install_starting_city_hall() -> bool:
	strict_building_frontier = true
	if buildings.any(func(entry: Dictionary) -> bool: return entry.type_id == CITY_HALL_TYPE):
		return true
	var footprint := Catalog.footprint_cells(CITY_HALL_TYPE)
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var col := CITY_HALL_SITE.x + dx
			var row := CITY_HALL_SITE.y + dy
			if not in_bounds(col, row) or state_at(col, row) not in ["forest", "free"]:
				return false
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			cells[CITY_HALL_SITE.y + dy][CITY_HALL_SITE.x + dx] = "free"
	return place_building(CITY_HALL_SITE.x, CITY_HALL_SITE.y, CITY_HALL_TYPE)

func set_expansion_level(level: int) -> void:
	if level >= 11:
		if river_layout_version < 1:
			configure_river_frontier()
		river_frontier_enabled = true
		# Stage 11 exposes a compact riverbank and the bridge site. The far bank
		# remains hidden until the bridge is completed.
		if _expanded_level < 11 or river_layout_version < 1:
			for row in range(bridge_site.y - 6, bridge_site.y + 8):
				for col in range(river_cols.x - 3, river_cols.y + 2):
					if in_bounds(col, row):
						revealed[row][col] = true
	if level >= 12 and bridge_built and level != _expanded_level:
		ensure_bridge_network(level)
		reveal_farm_frontier(level)
	# Catalogue availability reads the level repeatedly. Re-reveal only when
	# the level or actual land/hall layout changes, not for every UI query.
	var halls: Array = []
	for entry: Dictionary in buildings:
		if entry.type_id == CITY_HALL_TYPE:
			halls.append([entry.col, entry.row, entry.width, entry.height])
	if level == _expanded_level and halls == _expanded_halls and cells == _expanded_cells:
		return
	# Reveal new land as a frontier around the town centre and connected roads;
	# city level increases the reach without revealing an arbitrary rectangle.
	var radius := 3 + maxi(0, level - 1) * 3
	for entry: Dictionary in buildings:
		if entry.type_id == CITY_HALL_TYPE:
			reveal_area(entry.col, entry.row, radius + 1)
	for row in range(HEIGHT):
		for col in range(WIDTH):
			if cells[row][col] == "road" and connected_road(col, row):
				reveal_area(col, row, maxi(1, radius - 2))
	# Kept as compatibility metadata for old UI/save consumers only.
	var growth := maxi(0, level - 1) * 6
	expansion_cols = Vector2i(maxi(1, EXPANSION_COLS.x - growth), mini(WIDTH - 2, EXPANSION_COLS.y + growth))
	expansion_rows = Vector2i(maxi(1, EXPANSION_ROWS.x - growth), mini(HEIGHT - 2, EXPANSION_ROWS.y + growth))
	_expanded_level = level
	_expanded_cells = cells.duplicate(true)
	_expanded_halls = halls

func reveal_farm_frontier(level: int) -> void:
	# Farming chapters widen the far bank gradually. The river, bridge and old
	# city stay fixed; only visibility expands, so older saves keep their layout.
	var chapter: int = clampi(level - 12, 0, 3)
	var reach: int = 12 + chapter * 6
	var half_height: int = 9 + chapter * 3
	for reveal_row in range(bridge_site.y - half_height, bridge_site.y + half_height + 1):
		for reveal_col in range(river_cols.y + 1, river_cols.y + reach + 1):
			if in_bounds(reveal_col, reveal_row):
				revealed[reveal_row][reveal_col] = true

func configure_river_frontier() -> void:
	# A bridge from an existing save owns its original crossing. Otherwise the
	# river begins immediately beyond the easternmost connected road so the new
	# chapter is visible at the real edge of the player's city.
	for entry: Dictionary in buildings:
		if str(entry.get("type_id", "")) == "bridge":
			bridge_site = Vector2i(int(entry.get("col", BRIDGE_SITE.x)), int(entry.get("row", BRIDGE_SITE.y)))
			river_cols = Vector2i(bridge_site.x, bridge_site.x + 1)
			river_layout_version = RIVER_LAYOUT_VERSION
			return
	var eastern_col := -1
	var candidate_rows: Array[int] = []
	for row in range(HEIGHT):
		for col in range(WIDTH):
			if state_at(col, row) != "road" or not connected_road(col, row):
				continue
			if col > eastern_col:
				eastern_col = col
				candidate_rows = [row]
			elif col == eastern_col:
				candidate_rows.append(row)
	if eastern_col < 0 or eastern_col + 2 >= WIDTH:
		return
	var preferred_row := CITY_HALL_SITE.y
	if not candidate_rows.is_empty():
		candidate_rows.sort_custom(func(a: int, b: int) -> bool: return absi(a - CITY_HALL_SITE.y) < absi(b - CITY_HALL_SITE.y))
		preferred_row = clampi(candidate_rows[0], 1, HEIGHT - 3)
	river_cols = Vector2i(eastern_col + 1, eastern_col + 2)
	bridge_site = Vector2i(river_cols.x, preferred_row)
	river_layout_version = RIVER_LAYOUT_VERSION

func is_river_cell(col: int, row: int) -> bool:
	if not river_frontier_enabled or river_layout_version < 1 or not in_bounds(col, row) or col < river_cols.x or col > river_cols.y:
		return false
	if is_bridge_road_cell(col, row):
		return false
	# Never cover handcrafted content from an older save. The river claims only
	# untouched natural/cleared cells when stage 11 is introduced.
	return state_at(col, row) in ["forest", "free"]

func is_river_column_cell(col: int, row: int) -> bool:
	return river_frontier_enabled and river_layout_version >= 1 and in_bounds(col, row) and col >= river_cols.x and col <= river_cols.y

func is_bridge_road_cell(col: int, row: int) -> bool:
	return bridge_built and (row == bridge_site.y or row in extra_bridge_rows) and col in range(bridge_site.x, bridge_site.x + 2)

func rebuild_bridge_rows() -> void:
	extra_bridge_rows.clear()
	for entry: Dictionary in buildings:
		if str(entry.get("type_id", "")) == "bridge" and int(entry.get("row", -1)) != bridge_site.y:
			extra_bridge_rows.append(int(entry.row))

func extra_bridge_row_ready(col: int, row: int) -> bool:
	# Additional crossings: any dry-bank row with a connected road on the west
	# side, two clear river cells and at least 3 rows from another bridge.
	if not bridge_built or absi(col - river_cols.x) > 2 or not in_bounds(river_cols.x + 1, row) or not is_revealed(river_cols.x, row):
		return false
	col = river_cols.x
	for other: int in [bridge_site.y] + extra_bridge_rows:
		if absi(other - row) < 3:
			return false
	for dx in range(2):
		if state_at(col + dx, row) not in ["forest", "free"]:
			return false
	if not connected_road(river_cols.x - 1, row):
		return false
	return in_bounds(river_cols.y + 1, row) and state_at(river_cols.y + 1, row) in ["forest", "free", "road"]

func bridge_site_ready_any(col: int, row: int) -> bool:
	if Vector2i(col, row) == bridge_site:
		return bridge_site_ready()
	return extra_bridge_row_ready(col, row)

func farm_start_sites() -> Array[Vector2i]:
	var sites := farm_campaign_sites()
	return [sites[0], sites[1]]

func farm_campaign_sites() -> Array[Vector2i]:
	# Keep the whole farm chapter around one shared access street.  The six
	# 2x2 lots form three pairs instead of growing a separate road ring around
	# every farm building (which used to manufacture rows of fake junctions).
	var access_col := river_cols.y + 4
	while posmod(access_col - CITY_HALL_SITE.x, 3) != 2:
		access_col += 1
	var west_col := access_col - 2
	var east_col := access_col + 1
	var upper_row := bridge_site.y - 2
	while posmod(upper_row - CITY_HALL_SITE.y, 3) != 0:
		upper_row -= 1
	var lower_row := bridge_site.y + 1
	while posmod(lower_row - CITY_HALL_SITE.y, 3) != 0:
		lower_row += 1
	return [
		Vector2i(west_col, upper_row), Vector2i(east_col, upper_row),
		Vector2i(west_col, lower_row), Vector2i(east_col, lower_row),
		Vector2i(west_col, lower_row + 3), Vector2i(east_col, lower_row + 3),
	]

func is_farm_start_cell(col: int, row: int) -> bool:
	for site: Vector2i in farm_campaign_sites():
		if col in range(site.x, site.x + 2) and row in range(site.y, site.y + 2):
			return true
	return false

func farm_lot_taken_nearby(col: int, row: int) -> bool:
	# Saves from older versions may already have farm buildings off the prepared
	# plots; those exact anchors stay valid (rebuilding after demolition).
	for entry: Dictionary in buildings:
		if Catalog.is_farm(str(entry.get("type_id", ""))) and int(entry.get("col", -1)) == col and int(entry.get("row", -1)) == row:
			return true
	return false

func farm_start_ready_once() -> bool:
	# True once the first two farm lots are cleared, so the markers move on to the rest.
	for site: Vector2i in farm_start_sites():
		for dy in range(2):
			for dx in range(2):
				if state_at(site.x + dx, site.y + dy) == "forest":
					return false
	return true

func farm_access_col() -> int:
	return farm_campaign_sites()[0].x + 2

func migrate_legacy_farm_road_contours() -> void:
	# Versions before layout 2 gave every farm its own road ring. Those saved
	# rings turn a single farm street into a dense grid of crossings and signals.
	# Remove only contour cells belonging to saved farm buildings; preserve the
	# bridge approach and the shared north-south access street.
	var access_col := farm_access_col()
	for entry: Dictionary in buildings:
		if not Catalog.is_farm(str(entry.get("type_id", ""))):
			continue
		var entry_col := int(entry.get("col", 0))
		var entry_row := int(entry.get("row", 0))
		var entry_width := int(entry.get("width", 2))
		var entry_height := int(entry.get("height", 2))
		for contour_row in range(entry_row - 1, entry_row + entry_height + 1):
			for contour_col in range(entry_col - 1, entry_col + entry_width + 1):
				var inside := contour_col >= entry_col and contour_col < entry_col + entry_width and contour_row >= entry_row and contour_row < entry_row + entry_height
				if inside or not in_bounds(contour_col, contour_row) or state_at(contour_col, contour_row) != "road":
					continue
				var shared_approach := contour_row == bridge_site.y and contour_col >= river_cols.y + 1 and contour_col <= access_col
				var shared_access := contour_col == access_col
				if shared_approach or shared_access:
					continue
				cells[contour_row][contour_col] = "free" if is_revealed(contour_col, contour_row) else "forest"

func farm_frontier_ready() -> bool:
	if not bridge_built:
		return false
	for road_col in range(river_cols.y + 1, farm_access_col() + 1):
		if state_at(road_col, bridge_site.y) != "road" or not is_revealed(road_col, bridge_site.y):
			return false
	for site: Vector2i in farm_start_sites():
		for dy in range(2):
			for dx in range(2):
				if not is_revealed(site.x + dx, site.y + dy) or state_at(site.x + dx, site.y + dy) not in ["free", "occupied"]:
					return false
	return true

func ensure_bridge_network(level: int = 12) -> void:
	if not bridge_built or not in_bounds(bridge_site.x + 1, bridge_site.y):
		return
	# The crossing is one road lane wide. Older builds stored a 2x2 asphalt
	# square; normalize it into one continuous east-west segment.
	for bridge_col in range(bridge_site.x, bridge_site.x + 2):
		cells[bridge_site.y][bridge_col] = "road"
		if in_bounds(bridge_col, bridge_site.y + 1) and cells[bridge_site.y + 1][bridge_col] == "road":
			cells[bridge_site.y + 1][bridge_col] = "forest"
	for entry: Dictionary in buildings:
		if str(entry.get("type_id", "")) == "bridge":
			entry.width = 2
			entry.height = 1
			entry.passable_road = true
	# A dry, connected farm street continues from the bridge. Two prepared 2x2
	# sites sit on opposite sides of it, so stage 12 is genuinely buildable.
	var access_col: int = farm_access_col()
	for road_col in range(river_cols.y + 1, access_col + 1):
		if in_bounds(road_col, bridge_site.y) and state_at(road_col, bridge_site.y) in ["forest", "free", "road"]:
			cells[bridge_site.y][road_col] = "road"
		reveal_area(road_col, bridge_site.y, 2)
	var available_site_count: int = 2
	if level >= 13:
		available_site_count = 4
	if level >= 14:
		available_site_count = 5
	if level >= 15:
		available_site_count = 6
	var available_sites: Array[Vector2i] = []
	var all_sites := farm_campaign_sites()
	for index in range(available_site_count):
		available_sites.append(all_sites[index])
	for site: Vector2i in available_sites:
		for dy in range(2):
			for dx in range(2):
				if in_bounds(site.x + dx, site.y + dy) and state_at(site.x + dx, site.y + dy) == "forest":
					cells[site.y + dy][site.x + dx] = "free"
			reveal_area(site.x, site.y, 2)
	var min_access_row: int = mini(bridge_site.y, available_sites.map(func(site: Vector2i) -> int: return site.y).min())
	var max_access_row: int = maxi(bridge_site.y, available_sites.map(func(site: Vector2i) -> int: return site.y + 1).max())
	for access_row in range(min_access_row, max_access_row + 1):
		if in_bounds(access_col, access_row) and state_at(access_col, access_row) in ["forest", "free", "road"]:
			cells[access_row][access_col] = "road"
		reveal_area(access_col, access_row, 1)
	invalidate_routing_cache()

func bridge_site_ready() -> bool:
	if not river_frontier_ready() or bridge_built:
		return false
	for dy in range(2):
		for dx in range(2):
			var col := bridge_site.x + dx
			var row := bridge_site.y + dy
			if not is_revealed(col, row) or state_at(col, row) not in ["forest", "free"]:
				return false
	return bridge_has_road_access()

func bridge_has_road_access() -> bool:
	for row in range(bridge_site.y, bridge_site.y + 2):
		if connected_road(bridge_site.x - 1, row):
			return true
	return false

func river_frontier_ready() -> bool:
	if not river_frontier_enabled or river_layout_version < 1:
		return false
	for row in range(maxi(0, bridge_site.y - 6), mini(HEIGHT, bridge_site.y + 8)):
		for col in range(river_cols.x, river_cols.y + 1):
			if is_revealed(col, row) and is_river_cell(col, row):
				return true
	return false

func place_extra_bridge(col: int, row: int) -> bool:
	if not extra_bridge_row_ready(col, row):
		return false
	col = river_cols.x
	for dx in range(2):
		cells[row][col + dx] = "road"
	buildings.append({"type_id": "bridge", "instance_id": "bridge_row_%d" % row, "col": col, "row": row, "width": 2, "height": 1, "level": 1, "inspected": false, "passable_road": true})
	extra_bridge_rows.append(row)
	var landing := river_cols.y + 1
	if state_at(landing, row) in ["forest", "free"]:
		cells[row][landing] = "road"
	# Continue the far-bank street until it meets the farm access road.
	var access_col: int = farm_access_col()
	for road_col in range(landing, access_col + 1):
		if state_at(road_col, row) in ["forest", "free"]:
			cells[row][road_col] = "road"
		elif state_at(road_col, row) != "road":
			break
	reveal_area(landing, row, 2)
	invalidate_routing_cache()
	return true

func place_bridge(col: int, row: int) -> bool:
	if bridge_built:
		return place_extra_bridge(col, row)
	if Vector2i(col, row) != bridge_site:
		return false
	if not bridge_site_ready():
		return false
	for dx in range(2):
		cells[row][col + dx] = "road"
	buildings.append({"type_id": "bridge", "instance_id": "pine_district_bridge", "col": col, "row": row, "width": 2, "height": 1, "level": 1, "inspected": false, "passable_road": true})
	bridge_built = true
	for landing_col in [river_cols.x - 1, river_cols.y + 1]:
		if in_bounds(landing_col, row) and state_at(landing_col, row) in ["forest", "free"]:
			cells[row][landing_col] = "road"
		reveal_area(landing_col, row, 2)
	ensure_bridge_network()
	# Reveal a usable first farming pocket on the far bank. Future stages can
	# widen it without changing the bridge or existing city.
	for reveal_row in range(row - 8, row + 10):
		for reveal_col in range(river_cols.y + 1, river_cols.y + 13):
			if in_bounds(reveal_col, reveal_row):
				revealed[reveal_row][reveal_col] = true
	invalidate_routing_cache()
	return true

func farm_site_allowed(col: int, row: int, footprint: Vector2i) -> bool:
	if not bridge_built:
		return false
	# Agricultural construction belongs to the unlocked far bank. Keeping it
	# east of the promenade prevents farm lots from appearing in the old city.
	return col > river_cols.y and col + footprint.x <= WIDTH and row >= 0 and row + footprint.y <= HEIGHT

func migrate_legacy(legacy_buildings: Array) -> void:
	for index in range(24):
		var kind: String = legacy_buildings[index]
		var logical := Vector3(-9 + (index % 4) * 6, 0, -7.5 + int(index / 4) * 3)
		var world := Vector3(logical.x * 2.4, 0, logical.z * 4.8)
		var col := floori((world.x - ORIGIN.x) / CELL_SIZE)
		var row := floori((world.z - ORIGIN.z) / CELL_SIZE)
		var cells_to_mark := "free" if kind == "empty" else "occupied"
		for dy in range(2):
			for dx in range(2):
				if in_bounds(col + dx, row + dy) and cells[row + dy][col + dx] != "road":
					cells[row + dy][col + dx] = cells_to_mark
		if kind != "empty":
			buildings.append({"type_id": kind, "instance_id": "pine_district_legacy_%d" % index, "col": col, "row": row, "width": 2, "height": 2, "legacy_plot": index})
			reveal_area(col, row, 3)
	invalidate_routing_cache()

func reset_visibility() -> void:
	_expanded_level = -1
	revealed.clear()
	for row in range(HEIGHT):
		var line: Array = []
		line.resize(WIDTH)
		line.fill(false)
		revealed.append(line)

func reveal_area(col: int, row: int, radius: int = 3) -> void:
	if revealed.size() != HEIGHT:
		reset_visibility()
	for current_row in range(row - radius, row + radius + 1):
		for current_col in range(col - radius, col + radius + 1):
			if in_bounds(current_col, current_row) and max(abs(current_col - col), abs(current_row - row)) <= radius:
				revealed[current_row][current_col] = true

func is_revealed(col: int, row: int) -> bool:
	return in_bounds(col, row) and revealed.size() == HEIGHT and bool(revealed[row][col])

func in_bounds(col: int, row: int) -> bool:
	return col >= 0 and col < WIDTH and row >= 0 and row < HEIGHT

func sync_legacy(legacy_buildings: Array) -> void:
	# Снос/застройка старого квартала должны обновлять и новую сетку.
	if legacy_buildings.size() != 24:
		return
	for building in buildings:
		if not building.has("legacy_plot"):
			continue
		for dy in range(2):
			for dx in range(2):
				var col: int = building.col + dx
				var row: int = building.row + dy
				if in_bounds(col, row) and cells[row][col] == "occupied":
					cells[row][col] = "free"
	buildings = buildings.filter(func(entry): return not entry.has("legacy_plot"))
	migrate_legacy(legacy_buildings)

func cell_world(col: int, row: int) -> Vector3:
	return ORIGIN + Vector3(col * CELL_SIZE, 0, row * CELL_SIZE)

func state_at(col: int, row: int) -> String:
	return cells[row][col] if in_bounds(col, row) else "outside"

func clear_cell(col: int, row: int) -> bool:
	if not in_bounds(col, row) or cells[row][col] != "forest":
		return false
	cells[row][col] = "free"
	reveal_area(col, row, 1)
	return true

func pave_gate_cell(cell: Vector2i) -> void:
	if not in_bounds(cell.x, cell.y):
		return
	if cells[cell.y][cell.x] in ["forest", "free"]:
		cells[cell.y][cell.x] = "road"
		reveal_area(cell.x, cell.y, 1)
		invalidate_routing_cache()

func connected_road(col: int, row: int) -> bool:
	if not in_bounds(col, row) or cells[row][col] != "road":
		return false
	var queue: Array[Vector2i] = [Vector2i(col, row)]
	var visited: Dictionary = {Vector2i(col, row): true}
	var reaches_city := row <= 18 and ((row % 3 == 0) or (col <= 18 and col % 3 == 0))
	if reaches_city:
		return true
	var cursor := 0
	var halls: Array[Dictionary] = []
	for entry: Dictionary in buildings:
		if entry.type_id == CITY_HALL_TYPE:
			halls.append(entry)
	while cursor < queue.size():
		var current: Vector2i = queue[cursor]
		cursor += 1
		if current.y == 18 and current.x >= 0 and current.x < WIDTH:
			return true
		for hall: Dictionary in halls:
			if hall_access_cell(hall, current):
				return true
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + offset
			if in_bounds(next.x, next.y) and cells[next.y][next.x] == "road" and not visited.has(next):
				visited[next] = true
				queue.append(next)
	return reaches_city

# True when a road that belongs to the town network touches the cell or one of its neighbours.
func gate_linked(cell: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if connected_road(cell.x + dx, cell.y + dy):
				return true
	return false

func is_city_hall_access_cell(cell: Vector2i) -> bool:
	for entry: Dictionary in buildings:
		if entry.type_id != CITY_HALL_TYPE:
			continue
		if hall_access_cell(entry, cell):
			return true
	return false

func hall_access_cell(entry: Dictionary, cell: Vector2i) -> bool:
	if true:
		var inside_x: bool = cell.x >= int(entry.col) and cell.x < int(entry.col) + int(entry.width)
		var inside_y: bool = cell.y >= int(entry.row) and cell.y < int(entry.row) + int(entry.height)
		if (inside_x and cell.y in [entry.row - 1, entry.row + entry.height]) or (inside_y and cell.x in [entry.col - 1, entry.col + entry.width]):
			return true
	return false

func road_orientation(col: int, row: int) -> String:
	# Остановка ориентируется вдоль оси улицы. На узлах выбираем ось с
	# горизонтальным продолжением, чтобы модель не вставала поперёк проезжей части.
	if state_at(col, row) != "road":
		return ""
	var links: Array[Vector2i] = []
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if state_at(col + offset.x, row + offset.y) == "road":
			links.append(offset)
	var has_horizontal := Vector2i.LEFT in links or Vector2i.RIGHT in links
	var has_vertical := Vector2i.UP in links or Vector2i.DOWN in links
	if has_horizontal:
		return "horizontal"
	if has_vertical:
		return "vertical"
	return ""

func place_road(col: int, row: int) -> bool:
	if not in_bounds(col, row) or cells[row][col] != "free":
		return false
	var adjacent := false
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var next: Vector2i = Vector2i(col, row) + offset
		if in_bounds(next.x, next.y) and cells[next.y][next.x] == "road" and connected_road(next.x, next.y):
			adjacent = true
	if not adjacent:
		return false
	cells[row][col] = "road"
	reveal_area(col, row, 1)
	invalidate_routing_cache()
	return true

func build_house(col: int, row: int) -> bool:
	return place_building(col, row, "house")

func place_building(col: int, row: int, type_id: String) -> bool:
	if type_id not in BUILDINGS:
		return false
	if type_id == "bridge":
		return place_bridge(col, row)
	if type_id == CITY_HALL_TYPE:
		for existing: Dictionary in buildings:
			if existing.type_id == CITY_HALL_TYPE:
				return false
		if Vector2i(col, row) != CITY_HALL_SITE:
			return false
	var footprint: Vector2i = Catalog.footprint_cells(type_id)
	if lot_alignment_reason(col, row, footprint, type_id) != "":
		return false
	if not in_bounds(col, row) or not in_bounds(col + footprint.x - 1, row + footprint.y - 1):
		return false
	var has_access := false
	var arch_axis := ""
	if type_id == "elite_residence" and footprint == Vector2i(4, 4):
		if elite_residence_placement_reason(col, row, footprint) != "":
			return false
		arch_axis = elite_residence_arch_axis(col, row, footprint)
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var cell_state: String = cells[row + dy][col + dx]
			var road_slot: bool = (arch_axis == "horizontal" and dy in [1, 2] and cell_state == "road") or (arch_axis == "vertical" and dx in [1, 2] and cell_state == "road")
			if cell_state != "free" and not road_slot and not (arch_axis != "" and cell_state == "road"):
				return false
			if road_slot:
				has_access = true
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = Vector2i(col + dx, row + dy) + offset
				if in_bounds(next.x, next.y) and cells[next.y][next.x] == "road" and connected_road(next.x, next.y):
					has_access = true
	if type_id not in ["lawn", "flower_bed", "street_tree", "bush", "street_lamp"]:
		var entry_for_access := {"col": col, "row": row, "width": footprint.x, "height": footprint.y}
		var automatic_path := auto_access_path(entry_for_access)
		if not has_constructed_network():
			automatic_path = building_contour(entry_for_access)
		elif strict_building_frontier and not has_access:
			return false
		elif not strict_building_frontier and not has_access and automatic_path.is_empty():
			return false
		for path_cell: Vector2i in automatic_path:
			if state_at(path_cell.x, path_cell.y) in ["free", "forest"]:
				cells[path_cell.y][path_cell.x] = "road"
		# Every new building gets a continuous one-cell road contour. Free ground
		# and forest are converted as part of construction; existing roads join
		# the contour, while occupied building cells remain untouched.
		if not Catalog.is_farm(type_id):
			for contour_cell: Vector2i in building_contour(entry_for_access):
				if state_at(contour_cell.x, contour_cell.y) in ["free", "forest"]:
					cells[contour_cell.y][contour_cell.x] = "road"
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var keep_as_arch_road: bool = (arch_axis == "horizontal" and dy in [1, 2] and cells[row + dy][col + dx] == "road") or (arch_axis == "vertical" and dx in [1, 2] and cells[row + dy][col + dx] == "road")
			if not keep_as_arch_road:
				cells[row + dy][col + dx] = "occupied"
	var prefix := "pine_district_%s" % type_id
	var entry := {"type_id": type_id, "instance_id": "%s_%d_%d" % [prefix, col, row], "col": col, "row": row, "width": footprint.x, "height": footprint.y, "level": 1, "inspected": false}
	if type_id in ["cafe", "supermarket"]:
		entry.food_stock = 240.0 if type_id == "cafe" else 600.0
	if arch_axis != "":
		entry.arch_axis = arch_axis
		entry.arch_offset = elite_residence_arch_offset(col, row, footprint, arch_axis)
	if type_id in ["depot", "fire_station", "police_station", "hospital"]:
		entry.service_building = true
	buildings.append(entry)
	reveal_area(col, row, 3)
	invalidate_routing_cache()
	return true

func path_to_city(col: int, row: int) -> Array[Vector2i]:
	var start: Vector2i = Vector2i(col, row)
	if not connected_road(col, row):
		return []
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {start: Vector2i(-1, -1)}
	var goal: Vector2i = Vector2i(-1, -1)
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if current.y == 18 or is_city_hall_access_cell(current):
			goal = current
			break
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = current + offset
			if in_bounds(next.x, next.y) and cells[next.y][next.x] == "road" and not previous.has(next):
				previous[next] = current
				queue.append(next)
	if goal.x < 0:
		return []
	var path: Array[Vector2i] = []
	var cursor := goal
	while cursor.x >= 0:
		path.push_front(cursor)
		cursor = previous[cursor]
	return path

func building_by_id(identifier: String) -> Dictionary:
	for entry: Dictionary in buildings:
		if entry.instance_id == identifier:
			return entry
	return {}

func building_center(entry: Dictionary) -> Vector3:
	return cell_world(entry.col, entry.row) + Vector3((entry.width - 1) * CELL_SIZE / 2, 0, (entry.height - 1) * CELL_SIZE / 2)

func building_at(col: int, row: int) -> Dictionary:
	# A road passing below an elite residence arch remains a road, not a building tap target.
	if state_at(col, row) == "road":
		return {}
	for entry: Dictionary in buildings:
		if col >= entry.col and col < entry.col + entry.width and row >= entry.row and row < entry.row + entry.height:
			return entry
	return {}

func building_road_frontage(entry: Dictionary) -> Array[Vector2i]:
	var cache_key := _routing_building_key(entry)
	if _frontage_cache.has(cache_key):
		_routing_cache_hits += 1
		var cached_frontage: Array[Vector2i] = []
		cached_frontage.assign(_frontage_cache[cache_key])
		return cached_frontage
	_routing_cache_misses += 1
	var result: Array[Vector2i] = []
	if not entry.has("col") or not entry.has("row") or not entry.has("width") or not entry.has("height"):
		return result
	for dy in range(int(entry.height)):
		for dx in range(int(entry.width)):
			var inside_road := state_at(int(entry.col) + dx, int(entry.row) + dy) == "road"
			if inside_road:
				if str(entry.get("arch_axis", "")) == "horizontal" and dy in [1, 2]:
					var horizontal_cell := Vector2i(int(entry.col) + dx, int(entry.row) + dy)
					if horizontal_cell not in result:
						result.append(horizontal_cell)
				elif str(entry.get("arch_axis", "")) == "vertical" and dx in [1, 2]:
					var vertical_cell := Vector2i(int(entry.col) + dx, int(entry.row) + dy)
					if vertical_cell not in result:
						result.append(vertical_cell)
				continue
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var cell := Vector2i(int(entry.col) + dx, int(entry.row) + dy) + offset
				if state_at(cell.x, cell.y) == "road" and connected_road(cell.x, cell.y) and cell not in result:
					result.append(cell)
	_frontage_cache[cache_key] = result.duplicate()
	return result

func road_route_between_buildings(source: Dictionary, destination: Dictionary, max_distance: int = -1) -> Array[Vector2i]:
	var cache_key := "%s>%s:%d" % [_routing_building_key(source), _routing_building_key(destination), max_distance]
	if _route_cache.has(cache_key):
		_routing_cache_hits += 1
		var cached_route: Array[Vector2i] = []
		cached_route.assign(_route_cache[cache_key])
		return cached_route
	_routing_cache_misses += 1
	var starts := building_road_frontage(source)
	var goals := building_road_frontage(destination)
	if starts.is_empty() or goals.is_empty():
		_route_cache[cache_key] = []
		return []
	var goal_set: Dictionary = {}
	var previous: Dictionary = {}
	var distances: Dictionary = {}
	var queue: Array[Vector2i] = []
	for goal: Vector2i in goals:
		goal_set[goal] = true
	for start: Vector2i in starts:
		previous[start] = Vector2i(-1, -1)
		distances[start] = 0
		queue.append(start)
		break
	var cursor := 0
	while cursor < queue.size():
		var current: Vector2i = queue[cursor]
		cursor += 1
		var current_distance: int = int(distances[current])
		if goal_set.has(current):
			var route: Array[Vector2i] = [current]
			while previous[route[0]].x >= 0:
				route.push_front(previous[route[0]])
			_route_cache[cache_key] = route.duplicate()
			return route
		if max_distance >= 0 and current_distance >= max_distance:
			continue
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := current + offset
			if state_at(next.x, next.y) == "road" and not previous.has(next):
				previous[next] = current
				distances[next] = current_distance + 1
				queue.append(next)
	_route_cache[cache_key] = []
	return []

func road_distance_between_buildings(source: Dictionary, destination: Dictionary, max_distance: int = -1) -> int:
	var route := road_route_between_buildings(source, destination, max_distance)
	return route.size() - 1 if not route.is_empty() else -1

func road_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	return road_path_avoiding(start, goal, [])

func road_path_avoiding(start: Vector2i, goal: Vector2i, avoid: Array) -> Array[Vector2i]:
	if state_at(start.x, start.y) != "road" or state_at(goal.x, goal.y) != "road":
		return []
	var queue: Array[Vector2i] = [start]
	var previous: Dictionary = {start: Vector2i(-1, -1)}
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		if current == goal:
			var result: Array[Vector2i] = []
			while current.x >= 0:
				result.push_front(current)
				current = previous[current]
			return result
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := current + offset
			if state_at(next.x, next.y) == "road" and not previous.has(next) and (next == goal or not avoid.has(next)):
				previous[next] = current
				queue.append(next)
	return []

func road_route_legal_return(outbound: Array[Vector2i]) -> Array[Vector2i]:
	# Find a fresh return route through the road graph. The first edge cannot
	# reverse the outbound arrival; degree-two road cells also cannot be used as
	# turnaround points. A dead end is the only place where a U-turn is allowed.
	if outbound.size() < 2:
		return []
	var destination := outbound[outbound.size() - 1]
	var destination_neighbours := road_neighbours(destination)
	var forbidden_first := outbound[outbound.size() - 2]
	if destination_neighbours.size() <= 1:
		# Cul-de-sac: turning around here is legal and required to leave.
		forbidden_first = Vector2i(-1, -1)
	var source_neighbours := road_neighbours(outbound[0])
	var forbidden_goal_previous := outbound[1]
	if source_neighbours.size() <= 1:
		# The continuous delivery loop can reverse only at a dead-end depot road.
		forbidden_goal_previous = Vector2i(-1, -1)
	return road_path_without_midsegment_uturn(destination, outbound[0], forbidden_first, forbidden_goal_previous)

func road_neighbours(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var neighbour := cell + offset
		if state_at(neighbour.x, neighbour.y) == "road":
			result.append(neighbour)
	return result

func road_path_without_midsegment_uturn(start: Vector2i, goal: Vector2i, forbidden_first: Vector2i = Vector2i(-1, -1), forbidden_goal_previous: Vector2i = Vector2i(-1, -1)) -> Array[Vector2i]:
	if state_at(start.x, start.y) != "road" or state_at(goal.x, goal.y) != "road":
		return []
	var invalid_cell := Vector2i(-1, -1)
	var start_key := "%d,%d|%d,%d" % [invalid_cell.x, invalid_cell.y, start.x, start.y]
	var states: Dictionary = {start_key: {"previous": invalid_cell, "cell": start}}
	var parents: Dictionary = {start_key: ""}
	var queue: Array[String] = [start_key]
	var cursor := 0
	while cursor < queue.size():
		var key := queue[cursor]
		cursor += 1
		var state: Dictionary = states[key]
		var previous: Vector2i = state.previous
		var current: Vector2i = state.cell
		if current == goal and previous != invalid_cell and (forbidden_goal_previous == invalid_cell or previous != forbidden_goal_previous):
			var result: Array[Vector2i] = []
			var path_key := key
			while path_key != "":
				var path_state: Dictionary = states[path_key]
				result.push_front(path_state.cell)
				path_key = str(parents[path_key])
			return result
		var neighbours := road_neighbours(current)
		for neighbour: Vector2i in neighbours:
			if previous == invalid_cell and neighbour == forbidden_first:
				continue
			if previous != invalid_cell and neighbour == previous and neighbours.size() > 1:
				continue
			var next_key := "%d,%d|%d,%d" % [current.x, current.y, neighbour.x, neighbour.y]
			if states.has(next_key):
				continue
			states[next_key] = {"previous": current, "cell": neighbour}
			parents[next_key] = key
			queue.append(next_key)
	return []

func nearest_road(point: Vector3) -> Vector2i:
	var nearest := Vector2i(-1, -1)
	var best := INF
	for row in range(HEIGHT):
		for col in range(WIDTH):
			if cells[row][col] == "road":
				var distance := cell_world(col, row).distance_squared_to(point)
				if distance < best:
					best = distance
					nearest = Vector2i(col, row)
	return nearest

func access_path(entry: Dictionary, start: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for dy in range(entry.height):
		for dx in range(entry.width):
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var edge := Vector2i(entry.col + dx, entry.row + dy) + offset
				if state_at(edge.x, edge.y) != "road":
					continue
				var path := road_path(start, edge)
				if not path.is_empty() and (best.is_empty() or path.size() < best.size()):
					best = path
	return best

func has_constructed_network() -> bool:
	for row in cells:
		for state in row:
			if state == "road":
				return true
	for entry: Dictionary in buildings:
		if entry.type_id not in ["lawn", "flower_bed", "street_tree", "bush", "street_lamp"]:
			return true
	return false

func building_contour(entry: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for row in range(entry.row - 1, entry.row + entry.height + 1):
		for col in range(entry.col - 1, entry.col + entry.width + 1):
			var inside: bool = col >= entry.col and col < entry.col + entry.width and row >= entry.row and row < entry.row + entry.height
			if inside or not in_bounds(col, row) or state_at(col, row) not in ["free", "forest"]:
				continue
			result.append(Vector2i(col, row))
	return result

func auto_access_path(entry: Dictionary) -> Array[Vector2i]:
	# Find a short cleared corridor from the building edge to the existing
	# connected network. The corridor becomes the building's automatic road
	# contour when placement is confirmed.
	var queue: Array[Vector2i] = []
	var previous: Dictionary = {}
	for dy in range(entry.height):
		for dx in range(entry.width):
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var edge := Vector2i(entry.col + dx, entry.row + dy) + offset
				var inside: bool = edge.x >= entry.col and edge.x < entry.col + entry.width and edge.y >= entry.row and edge.y < entry.row + entry.height
				if inside or not in_bounds(edge.x, edge.y):
					continue
				if state_at(edge.x, edge.y) == "road" and connected_road(edge.x, edge.y):
					return [edge]
				if state_at(edge.x, edge.y) == "free" and not previous.has(edge):
					queue.append(edge)
					previous[edge] = Vector2i(-1, -1)
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := current + offset
			if not in_bounds(next.x, next.y) or previous.has(next):
				continue
			if state_at(next.x, next.y) == "road" and connected_road(next.x, next.y):
				var path: Array[Vector2i] = [current]
				var step := current
				while previous[step].x >= 0:
					step = previous[step]
					path.push_front(step)
				return path
			if state_at(next.x, next.y) == "free":
				previous[next] = current
				queue.append(next)
	return []

func placement_reason(col: int, row: int, tool: String) -> String:
	var footprint := Vector2i.ONE if tool in ["clear", "road", "landscaping"] else Catalog.footprint_cells(tool)
	if not in_bounds(col, row) or col + footprint.x > WIDTH or row + footprint.y > HEIGHT:
		return "outside"
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			if not is_revealed(col + dx, row + dy):
				return "outside"
	if tool == "bridge":
		if bridge_built:
			return "" if extra_bridge_row_ready(col, row) else "bridge_site"
		if Vector2i(col, row) != bridge_site:
			return "bridge_site"
		if not bridge_has_road_access():
			return "no_road"
		return "" if bridge_site_ready() else "clear_first"
	if Catalog.is_farm(tool) and not farm_site_allowed(col, row, footprint):
		return "across_river"
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			if is_river_cell(col + dx, row + dy):
				return "river"
	if tool not in ["clear", "road", "landscaping"] and lot_alignment_reason(col, row, footprint, tool) != "":
		return "misaligned"
	if tool == "clear":
		if state_at(col, row) != "forest":
			return "not_forest"
		return "" if not strict_building_frontier or near_connected_road_frontier(col, row, 3) else "no_road"
	if tool == "elite_residence" and footprint == Vector2i(4, 4):
		return elite_residence_placement_reason(col, row, footprint)
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			if state_at(col + dx, row + dy) != "free":
				return "clear_first"
	if tool in ["landscaping", "lawn", "flower_bed", "street_tree", "bush", "street_lamp"]:
		return "" if not strict_building_frontier or footprint_touches_connected_road(col, row, footprint) else "no_road"
	var entry := {"col": col, "row": row, "width": footprint.x, "height": footprint.y}
	if not has_constructed_network():
		return "" if not building_contour(entry).is_empty() else "no_road"
	if strict_building_frontier:
		return "" if footprint_touches_connected_road(col, row, footprint) else "no_road"
	return "" if not auto_access_path(entry).is_empty() else "no_road"

func lot_alignment_reason(col: int, row: int, footprint: Vector2i, type_id: String = "") -> String:
	# New-city parcels use a building-width plus one street-cell rhythm from
	# City Hall. A 2x2 home therefore has one stable 3x3 parcel position; tapping
	# any cell within that lot can resolve to the same anchor instead of shifting
	# the model by a tile. Legacy showcase placement remains untouched.
	if not strict_building_frontier or footprint == Vector2i.ONE:
		return ""
	# Farmland is free-form: a 2x2 farm lot may stand on any cleared ground
	# beside a connected road, not only on the city block rhythm.
	if Catalog.is_farm(type_id):
		return ""
	# Elite redevelopment uses the same 3-cell anchor rhythm as two adjacent starter lots;
	# its special placement rule can preserve the lane between them under an arch.
	var pitch_x: int = 3 if type_id == "elite_residence" else footprint.x + 1
	var pitch_y: int = 3 if type_id == "elite_residence" else footprint.y + 1
	if posmod(col - CITY_HALL_SITE.x, pitch_x) != 0 or posmod(row - CITY_HALL_SITE.y, pitch_y) != 0:
		return "misaligned"
	return ""

func elite_residence_placement_reason(col: int, row: int, footprint: Vector2i) -> String:
	var road_count := 0
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			var state := state_at(col + dx, row + dy)
			if state == "road":
				road_count += 1
			elif state != "free":
				return "clear_first"
	if road_count == 0:
		return "no_road"
	var axis := elite_residence_arch_axis(col, row, footprint)
	if axis == "":
		return "clear_first"
	for offset in range(footprint.x if axis == "horizontal" else footprint.y):
		var lane := 1 if elite_residence_arch_offset(col, row, footprint, axis) == -1 else 2
		var road_cell := Vector2i(col + offset, row + lane) if axis == "horizontal" else Vector2i(col + lane, row + offset)
		if not connected_road(road_cell.x, road_cell.y):
			return "no_road"
	return ""

func elite_residence_arch_axis(col: int, row: int, footprint: Vector2i) -> String:
	return elite_residence_arch_axis_from_cells(cells, col, row, footprint)

func elite_residence_arch_axis_from_cells(source_cells: Array, col: int, row: int, footprint: Vector2i) -> String:
	if footprint.x != 4 or footprint.y != 4:
		return ""
	for local_row in [1, 2]:
		var complete_row := true
		for dx in range(footprint.x):
			if str(source_cells[row + local_row][col + dx]) != "road":
				complete_row = false
				break
		if complete_row:
			return "horizontal"
	for local_col in [1, 2]:
		var complete_column := true
		for dy in range(footprint.y):
			if str(source_cells[row + dy][col + local_col]) != "road":
				complete_column = false
				break
		if complete_column:
			return "vertical"
	return ""

func elite_residence_arch_offset(col: int, row: int, footprint: Vector2i, axis: String) -> int:
	if axis == "horizontal":
		return -1 if state_at(col, row + 1) == "road" else 1
	if axis == "vertical":
		return -1 if state_at(col + 1, row) == "road" else 1
	return 0

func near_connected_road_frontier(col: int, row: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var road_col := col + dx
			var road_row := row + dy
			if in_bounds(road_col, road_row) and state_at(road_col, road_row) == "road" and connected_road(road_col, road_row):
				return true
	return false

func footprint_touches_connected_road(col: int, row: int, footprint: Vector2i) -> bool:
	for dy in range(footprint.y):
		for dx in range(footprint.x):
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var road_cell := Vector2i(col + dx, row + dy) + offset
				if in_bounds(road_cell.x, road_cell.y) and state_at(road_cell.x, road_cell.y) == "road" and connected_road(road_cell.x, road_cell.y):
					return true
	return false

# Why a road cell cannot be removed: {} when it can, otherwise {"kind": "stop"}
# (a bus stop stands here) or {"kind": "access", "building": entry} (that
# building would lose its connection to the city hall).
func road_removal_blocker(col: int, row: int, transit: RefCounted = null) -> Dictionary:
	if state_at(col, row) != "road":
		return {"kind": "not_road"}
	if transit != null:
		for stop in transit.stops:
			if transit.stop_cell(stop, self) == Vector2i(col, row):
				return {"kind": "stop"}
	cells[row][col] = "free"
	var blocker: Dictionary = {}
	# One flood fill from the town centre replaces a path search per building edge.
	var reach := reachable_road_set(Vector2i(12, 18))
	for entry: Dictionary in buildings:
		if entry.type_id in ["lawn", "flower_bed", "street_tree", "bush", "street_lamp"]:
			continue
		if not entry_touches_road_set(entry, reach):
			blocker = {"kind": "access", "building": entry}
			break
	cells[row][col] = "road"
	return blocker

func reachable_road_set(start: Vector2i) -> Dictionary:
	var seen: Dictionary = {}
	if state_at(start.x, start.y) != "road":
		return seen
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := current + offset
			if not seen.has(next) and state_at(next.x, next.y) == "road":
				seen[next] = true
				queue.append(next)
	return seen

func entry_touches_road_set(entry: Dictionary, reach: Dictionary) -> bool:
	for dy in range(entry.height):
		for dx in range(entry.width):
			for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if reach.has(Vector2i(entry.col + dx, entry.row + dy) + offset):
					return true
	return false

func can_remove_road(col: int, row: int, transit: RefCounted = null) -> bool:
	return road_removal_blocker(col, row, transit).is_empty()

func data() -> Dictionary:
	return {"district_id": DISTRICT_ID, "width": WIDTH, "height": HEIGHT, "cells": cells.duplicate(true), "buildings": buildings.duplicate(true), "revealed": revealed.duplicate(true), "expansion_cols": [expansion_cols.x, expansion_cols.y], "expansion_rows": [expansion_rows.x, expansion_rows.y], "river_frontier_enabled": river_frontier_enabled, "bridge_built": bridge_built, "river_cols": [river_cols.x, river_cols.y], "bridge_site": [bridge_site.x, bridge_site.y], "river_layout_version": river_layout_version}

func restore(value: Variant) -> bool:
	if not value is Dictionary or value.get("district_id", DISTRICT_ID) != DISTRICT_ID:
		return false
	if value.has("river_frontier_enabled") and typeof(value.river_frontier_enabled) != TYPE_BOOL:
		return false
	if value.has("bridge_built") and typeof(value.bridge_built) != TYPE_BOOL:
		return false
	var saved_width := int(value.get("width", 0))
	var saved_height := int(value.get("height", 0))
	# Upgrade saves from the original 28x30 prototype into the larger hidden
	# world without moving their buildings or roads.
	if saved_width == 28 and saved_height == 30 and value.get("cells") is Array:
		var old_cells: Array = value.get("cells")
		if old_cells.size() != saved_height:
			return false
		reset()
		for row in range(HEIGHT):
			cells[row].fill("forest")
		for row in range(saved_height):
			if not old_cells[row] is Array or old_cells[row].size() != saved_width:
				return false
			for col in range(saved_width):
				if old_cells[row][col] not in ["forest", "free", "road", "occupied"]:
					return false
				cells[row][col] = old_cells[row][col]
		value = value.duplicate(true)
		value["width"] = WIDTH
		value["height"] = HEIGHT
		value["cells"] = cells.duplicate(true)
		value["revealed"] = revealed.duplicate(true)
	elif saved_width != WIDTH or saved_height != HEIGHT:
		return false
	var new_cells: Variant = value.get("cells")
	var new_buildings: Variant = value.get("buildings")
	var new_revealed: Variant = value.get("revealed", null)
	if not new_cells is Array or new_cells.size() != HEIGHT or not new_buildings is Array:
		return false
	# Older logistics centers (3x3) and business towers (4x4) used oversized
	# lots. Shrink them in-place in the loaded snapshot, keeping their anchor,
	# level and identity while freeing excess occupied cells.
	new_cells = new_cells.duplicate(true)
	new_buildings = new_buildings.duplicate(true)
	for building: Dictionary in new_buildings:
		var type_id := str(building.get("type_id", ""))
		var old_size := Vector2i(int(building.get("width", 0)), int(building.get("height", 0)))
		if type_id == "bridge" and old_size == Vector2i(2, 2):
			var bridge_col := int(building.get("col", -1))
			var bridge_row := int(building.get("row", -1))
			if bridge_col < 0 or bridge_row < 0 or bridge_col + 2 > WIDTH or bridge_row + 2 > HEIGHT:
				return false
			for dx in range(2):
				if str(new_cells[bridge_row + 1][bridge_col + dx]) == "road":
					new_cells[bridge_row + 1][bridge_col + dx] = "forest"
			building["height"] = 1
			old_size = Vector2i(2, 1)
		var legacy_size := Vector2i(3, 3) if type_id == "logistics_center" else (Vector2i(4, 4) if type_id == "business_tower" else Vector2i.ZERO)
		if legacy_size == Vector2i.ZERO or old_size != legacy_size:
			continue
		var old_col := int(building.get("col", -1))
		var old_row := int(building.get("row", -1))
		var target_size := Catalog.footprint_cells(type_id)
		if old_col < 0 or old_row < 0 or old_col + old_size.x > WIDTH or old_row + old_size.y > HEIGHT:
			return false
		for dy in range(old_size.y):
			for dx in range(old_size.x):
				if dx < target_size.x and dy < target_size.y:
					continue
				if str(new_cells[old_row + dy][old_col + dx]) == "occupied":
					new_cells[old_row + dy][old_col + dx] = "free"
		building["width"] = target_size.x
		building["height"] = target_size.y
	for row in new_cells:
		if not row is Array or row.size() != WIDTH:
			return false
		for state in row:
			if state not in ["forest", "free", "road", "occupied"]:
				return false
	var identifiers: Dictionary = {}
	for building in new_buildings:
		if not building is Dictionary or building.get("type_id") not in BUILDINGS or str(building.get("instance_id", "")) == "" or int(building.get("col", -1)) < 0 or int(building.get("row", -1)) < 0:
			return false
		var expected_footprint: Vector2i = Catalog.footprint_cells(str(building.type_id))
		if str(building.type_id) == "bridge":
			expected_footprint = Vector2i(2, 1)
		# Only elite residences retain a 4x4 legacy footprint for their saved arch.
		if str(building.type_id) == "elite_residence" and int(building.get("width", 0)) == 4 and int(building.get("height", 0)) == 4:
			expected_footprint = Vector2i(4, 4)
		if bool(building.get("shanty", false)) and str(building.type_id) == "house":
			expected_footprint = Vector2i.ONE
		if int(building.get("width", 0)) != expected_footprint.x or int(building.get("height", 0)) != expected_footprint.y or int(building.col) + expected_footprint.x > WIDTH or int(building.row) + expected_footprint.y > HEIGHT:
			return false
		var identifier: String = building.instance_id
		var level_value: Variant = building.get("level", 1)
		if not (level_value is int or level_value is float) or not is_finite(float(level_value)) or level_value != int(level_value) or level_value < 1 or level_value > 3:
			return false
		if str(building.type_id) in ["cafe", "supermarket"]:
			var capacity := 240.0 if str(building.type_id) == "cafe" else 600.0
			var stock_value: Variant = building.get("food_stock", capacity * float(level_value))
			if not (stock_value is int or stock_value is float) or not is_finite(float(stock_value)) or float(stock_value) < 0.0 or float(stock_value) > 1000000.0:
				return false
			building.food_stock = minf(float(stock_value), capacity * float(level_value))
		for farm_key in ["ready", "ready_age"]:
			if building.has(farm_key):
				var farm_value: Variant = building[farm_key]
				if not (farm_value is int or farm_value is float) or not is_finite(float(farm_value)):
					return false
				building[farm_key] = clampf(float(farm_value), 0.0, 100000.0)
		if typeof(building.get("inspected", false)) != TYPE_BOOL:
			return false
		if typeof(building.get("shanty", false)) != TYPE_BOOL or (bool(building.get("shanty", false)) and str(building.type_id) != "house"):
			return false
		if identifiers.has(identifier):
			return false
		identifiers[identifier] = true
		var saved_arch_axis := str(building.get("arch_axis", ""))
		if saved_arch_axis not in ["", "horizontal", "vertical"]:
			return false
		if saved_arch_axis != "" and (str(building.type_id) != "elite_residence" or elite_residence_arch_axis_from_cells(new_cells, int(building.col), int(building.row), expected_footprint) != saved_arch_axis):
			return false
		for dy in range(expected_footprint.y):
			for dx in range(expected_footprint.x):
				var saved_state: String = str(new_cells[building.row + dy][building.col + dx])
				var saved_road_slot := (saved_arch_axis == "horizontal" and dy in [1, 2] and saved_state == "road") or (saved_arch_axis == "vertical" and dx in [1, 2] and saved_state == "road")
				if str(building.type_id) == "bridge" and bool(building.get("passable_road", false)) and saved_state == "road":
					saved_road_slot = true
				if saved_state != "occupied" and not saved_road_slot:
					return false
	cells = new_cells.duplicate(true)
	buildings = new_buildings.duplicate(true)
	river_frontier_enabled = bool(value.get("river_frontier_enabled", false))
	bridge_built = bool(value.get("bridge_built", false)) or buildings.any(func(entry: Dictionary) -> bool: return str(entry.get("type_id", "")) == "bridge")
	extra_bridge_rows.clear()
	var saved_river_cols: Variant = value.get("river_cols", null)
	var saved_bridge_site: Variant = value.get("bridge_site", null)
	if saved_river_cols is Array and saved_river_cols.size() == 2 and saved_bridge_site is Array and saved_bridge_site.size() == 2:
		river_cols = Vector2i(int(saved_river_cols[0]), int(saved_river_cols[1]))
		bridge_site = Vector2i(int(saved_bridge_site[0]), int(saved_bridge_site[1]))
		river_layout_version = maxi(1, int(value.get("river_layout_version", 1)))
	else:
		river_layout_version = 0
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
