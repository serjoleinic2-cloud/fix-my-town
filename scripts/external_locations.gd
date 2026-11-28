extends RefCounted

## Data-only foundation for the future regional campuses. They are
## deliberately inactive until their campaign level is enabled.
class_name ExternalLocations

const DEFINITIONS := {
	"energy_complex": {
		"title_ru": "Энергетический комплекс",
		"title_en": "Energy complex",
		"side": "top",
		"activation_level": 7,
		"modules": ["generation", "storage", "grid_control", "safety"],
		"position": Vector3(0, 0, -112),
		"footprint": Vector2(43.2, 43.2)
	},
	"rail_depot": {
		"title_ru": "Железнодорожное депо",
		"title_en": "Rail depot",
		"side": "right",
		"activation_level": 9,
		"modules": ["platform", "freight", "signals", "maintenance"],
		"position": Vector3(100, 0, -28),
		"footprint": Vector2(43.2, 43.2)
	},
	"airport": {
		"title_ru": "Аэропорт",
		"title_en": "Airport",
		"side": "left",
		"activation_level": 10,
		"modules": ["terminal", "runway", "cargo", "control_tower"],
		"position": Vector3(-105, 0, 0),
		"footprint": Vector2(57.6, 43.2)
	},
	"farm_campus": {
		"title_ru": "Фермерский кампус",
		"title_en": "Farm campus",
		"side": "bottom",
		"activation_level": 12,
		"modules": ["fields", "storage", "animals", "processing"],
		"position": Vector3(95, 0, 112),
		"footprint": Vector2(57.6, 43.2)
	}
}

# Every campus opens in four parts. A part needs the city to reach its stage,
# the access road to the campus, the previous part and money, and then gives
# the city something real.
const ROAD_COST := 600
const MODULES := {
	"airport": [
		{"id": "terminal", "stage": 8, "cost": 2400, "income": 30, "title_ru": "Терминал", "title_en": "Terminal", "gives_ru": "Туристы: +30 монет за цикл", "gives_en": "Tourists: +30 coins per cycle"},
		{"id": "runway", "stage": 9, "cost": 3200, "income": 45, "title_ru": "Взлётная полоса", "title_en": "Runway", "gives_ru": "Рейсы: +45 монет за цикл", "gives_en": "Flights: +45 coins per cycle"},
		{"id": "cargo", "stage": 10, "cost": 3600, "income": 25, "order_bonus": 0.15, "title_ru": "Грузовой терминал", "title_en": "Cargo terminal", "gives_ru": "Заказы города оплачиваются на 15% больше", "gives_en": "City orders pay 15% more"},
		{"id": "tower", "stage": 11, "cost": 2800, "income": 40, "title_ru": "Диспетчерская вышка", "title_en": "Control tower", "gives_ru": "Больше рейсов: +40 монет за цикл", "gives_en": "More flights: +40 coins per cycle"}
	],
	"rail_depot": [
		{"id": "platform", "stage": 6, "cost": 1800, "income": 25, "title_ru": "Пассажирская платформа", "title_en": "Passenger platform", "gives_ru": "Пассажиры: +25 монет за цикл", "gives_en": "Passengers: +25 coins per cycle"},
		{"id": "freight", "stage": 7, "cost": 2400, "income": 20, "order_bonus": 0.2, "title_ru": "Грузовой двор", "title_en": "Freight yard", "gives_ru": "Заказы города оплачиваются на 20% больше", "gives_en": "City orders pay 20% more"},
		{"id": "signals", "stage": 9, "cost": 2000, "income": 30, "title_ru": "Сигнализация", "title_en": "Signalling", "gives_ru": "Больше поездов: +30 монет за цикл", "gives_en": "More trains: +30 coins per cycle"},
		{"id": "maintenance", "stage": 10, "cost": 3000, "income": 35, "title_ru": "Ремонтное депо", "title_en": "Repair depot", "gives_ru": "Депо обслуживает составы: +35 монет за цикл", "gives_en": "The depot services trains: +35 coins per cycle"}
	],
	"energy_complex": [
		{"id": "solar", "stage": 16, "cost": 2200, "power": 45.0, "title_ru": "Солнечное поле", "title_en": "Solar field", "gives_ru": "+45 электричества днём", "gives_en": "+45 power by day"},
		{"id": "wind", "stage": 17, "cost": 2600, "power": 60.0, "title_ru": "Ветропарк", "title_en": "Wind park", "gives_ru": "+60 электричества", "gives_en": "+60 power"},
		{"id": "storage", "stage": 18, "cost": 3000, "battery": 3000.0, "title_ru": "Накопители", "title_en": "Storage bank", "gives_ru": "Запас энергии на ночь +3000", "gives_en": "+3000 night reserve"},
		{"id": "grid", "stage": 19, "cost": 3400, "power": 40.0, "title_ru": "Подстанция", "title_en": "Substation", "gives_ru": "+40 электричества и ровная сеть", "gives_en": "+40 power and a steady grid"}
	],
	"farm_campus": [
		{"id": "fields", "stage": 12, "cost": 2000, "farm_boost": 0.15, "title_ru": "Большие поля", "title_en": "Large fields", "gives_ru": "Ферма даёт на 15% больше", "gives_en": "Farms yield 15% more"},
		{"id": "processing", "stage": 13, "cost": 2400, "farm_boost": 0.10, "income": 20, "title_ru": "Переработка", "title_en": "Processing", "gives_ru": "+10% урожая и +20 монет за цикл", "gives_en": "+10% yield and +20 coins per cycle"},
		{"id": "animals", "stage": 14, "cost": 2600, "farm_boost": 0.10, "title_ru": "Животноводческий комплекс", "title_en": "Livestock complex", "gives_ru": "+10% урожая", "gives_en": "+10% yield"},
		{"id": "storage", "stage": 15, "cost": 3000, "income": 30, "order_bonus": 0.10, "title_ru": "Элеватор", "title_en": "Grain elevator", "gives_ru": "Заказы +10% и +30 монет за цикл", "gives_en": "Orders +10% and +30 coins per cycle"}
	]
}

var entries: Dictionary = {}

func _init() -> void:
	reset()

func reset() -> void:
	entries.clear()
	for location_id: String in DEFINITIONS:
		entries[location_id] = {
			"id": location_id,
			"state": "inactive",
			"activation_level": int(DEFINITIONS[location_id].activation_level),
			"module_levels": [0, 0, 0, 0],
			"road_built": false,
			"visual_level": 0,
			"animation_enabled": false,
			"energy_factor": 0.0,
			"materials_factor": 0.0,
			"orders_factor": 0.0,
			"rating_factor": 0.0,
			"failure_clock": 0.0
		}

func data() -> Dictionary:
	return entries.duplicate(true)

func load_data(raw: Variant) -> void:
	reset()
	if not raw is Dictionary:
		return
	for location_id: String in DEFINITIONS:
		var stored: Variant = raw.get(location_id, {})
		if not stored is Dictionary:
			continue
		var target: Dictionary = entries[location_id]
		var state := str(stored.get("state", "inactive"))
		target.state = state if state in ["inactive", "active", "failed"] else "inactive"
		var levels: Array = stored.get("module_levels", []) if stored.get("module_levels", []) is Array else []
		for index in range(mini(4, levels.size())):
			if levels[index] is int or levels[index] is float:
				target.module_levels[index] = clampi(int(levels[index]), 0, 3)
		target.road_built = bool(stored.get("road_built", false))
		target.visual_level = clampi(int(stored.get("visual_level", 0)), 0, 3)
		target.animation_enabled = bool(stored.get("animation_enabled", false)) and target.state == "active"
		for key in ["energy_factor", "materials_factor", "orders_factor", "rating_factor", "failure_clock"]:
			var value: Variant = stored.get(key, 0.0)
			if value is int or value is float:
				target[key] = maxf(0.0, float(value))

func is_visible(location_id: String) -> bool:
	return DEFINITIONS.has(location_id)

func is_active(location_id: String) -> bool:
	return bool(entries.get(location_id, {}).get("state", "inactive") == "active")

func module_count(location_id: String) -> int:
	return (MODULES.get(location_id, []) as Array).size()

func module_def(location_id: String, index: int) -> Dictionary:
	var list: Array = MODULES.get(location_id, [])
	return list[index] if index >= 0 and index < list.size() else {}

func module_built(location_id: String, index: int) -> bool:
	var levels: Array = entries.get(location_id, {}).get("module_levels", [])
	return index >= 0 and index < levels.size() and int(levels[index]) >= 1

func built_count(location_id: String) -> int:
	var total := 0
	for index in range(module_count(location_id)):
		if module_built(location_id, index):
			total += 1
	return total

func road_built(location_id: String) -> bool:
	return bool(entries.get(location_id, {}).get("road_built", false))

func road_stage(location_id: String) -> int:
	return int(module_def(location_id, 0).get("stage", 99))

# "built", "available", "needs_road", "needs_previous" or "locked".
func module_state(location_id: String, index: int, stage: int) -> String:
	if module_built(location_id, index):
		return "built"
	if stage < int(module_def(location_id, index).get("stage", 99)):
		return "locked"
	if not road_built(location_id):
		return "needs_road"
	if index > 0 and not module_built(location_id, index - 1):
		return "needs_previous"
	return "available"

func build_road(location_id: String) -> void:
	if entries.has(location_id):
		entries[location_id].road_built = true

func build_module(location_id: String, index: int) -> void:
	if not entries.has(location_id) or module_def(location_id, index).is_empty():
		return
	entries[location_id].module_levels[index] = 1
	entries[location_id].state = "active"
	entries[location_id].animation_enabled = true

func total_of(key: String) -> float:
	var total := 0.0
	for location_id: String in MODULES:
		for index in range(module_count(location_id)):
			if module_built(location_id, index):
				total += float(module_def(location_id, index).get(key, 0.0))
	return total

func total_income() -> int:
	return int(round(total_of("income")))
