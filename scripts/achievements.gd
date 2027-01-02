extends RefCounted
# Offline achievement catalogue. Progress is derived from simulation stats, the
# records are saved locally and carry the fields a future account server needs.
# No network is used: sync_status stays "local" and server_serial stays empty.

const CATEGORIES := {
	"growth": {"ru": "Развитие города", "en": "City growth", "symbol": "▲", "color": Color("4f9a45")},
	"services": {"ru": "Службы", "en": "Services", "symbol": "✚", "color": Color("3f7fbf")},
	"rescue": {"ru": "Пожар и спасение", "en": "Fire and rescue", "symbol": "♨", "color": Color("d9572a")},
	"transport": {"ru": "Транспорт", "en": "Transport", "symbol": "➜", "color": Color("d49b29")},
	"farm": {"ru": "Ферма и производство", "en": "Farm and production", "symbol": "❦", "color": Color("8a9a3c")},
	"mood": {"ru": "Настроение жителей", "en": "Resident mood", "symbol": "☺", "color": Color("d9728f")},
	"expansion": {"ru": "Расширение", "en": "Expansion", "symbol": "⬈", "color": Color("6b5aa6")},
	"stable": {"ru": "Стабильный город", "en": "Stable city", "symbol": "◆", "color": Color("3a9a9a")},
	"time": {"ru": "Время игры", "en": "Time played", "symbol": "★", "color": Color("b27a1b")},
}
const CATEGORY_ORDER := ["growth", "services", "rescue", "transport", "farm", "mood", "expansion", "stable", "time"]

const RARITY_COLORS := {
	"common": Color("8c9aa8"), "uncommon": Color("4f9a45"), "rare": Color("3f7fbf"),
	"epic": Color("9b62c4"), "legendary": Color("e0a92b"),
}
const RARITY_NAMES := {
	"common": {"ru": "Обычная", "en": "Common"}, "uncommon": {"ru": "Необычная", "en": "Uncommon"},
	"rare": {"ru": "Редкая", "en": "Rare"}, "epic": {"ru": "Эпическая", "en": "Epic"},
	"legendary": {"ru": "Легендарная", "en": "Legendary"},
}

# reward kinds: frame (profile frame), decor (decorative object), art (cosmetic
# art variant), title (mayor title), mood (+% resident mood), income (+% income).
# None of them gives a gameplay advantage beyond tiny capped bonuses.
const DEFS := [
	{"id": "growth_first_home", "category": "growth", "rarity": "common", "stat": "houses", "target": 1, "ru": "Первый дом", "en": "First home", "ru_d": "Постройте первый жилой дом.", "en_d": "Build the first home.", "reward": {"kind": "title", "id": "newcomer", "ru": "Титул «Новосёл»", "en": "Title “Newcomer”"}},
	{"id": "growth_street", "category": "growth", "rarity": "uncommon", "stat": "houses", "target": 8, "ru": "Целая улица", "en": "A whole street", "ru_d": "Постройте 8 жилых домов.", "en_d": "Build 8 homes.", "reward": {"kind": "frame", "id": "frame_green", "ru": "Зелёная рамка профиля", "en": "Green profile frame"}},
	{"id": "growth_level3", "category": "growth", "rarity": "rare", "stat": "house_l3", "target": 1, "ru": "Дом мечты", "en": "Dream home", "ru_d": "Улучшите жилой дом до 3 уровня.", "en_d": "Upgrade a home to level 3.", "reward": {"kind": "art", "id": "house_set_01", "ru": "Косметический арт домов", "en": "Cosmetic house art"}},
	{"id": "growth_stage_5", "category": "growth", "rarity": "epic", "stat": "stage", "target": 5, "ru": "Новый горизонт", "en": "New horizon", "ru_d": "Завершите 5 этапов кампании.", "en_d": "Complete 5 campaign stages.", "reward": {"kind": "title", "id": "builder", "ru": "Титул «Градостроитель»", "en": "Title “City builder”"}},
	{"id": "services_first", "category": "services", "rarity": "common", "stat": "service_types", "target": 1, "ru": "Город под защитой", "en": "City under protection", "ru_d": "Постройте первую городскую службу.", "en_d": "Build the first city service.", "reward": {"kind": "mood", "value": 0.005, "ru": "+0,5% настроения жителей", "en": "+0.5% resident mood"}},
	{"id": "services_full", "category": "services", "rarity": "rare", "stat": "service_types", "target": 4, "ru": "Полный комплект", "en": "Full set", "ru_d": "Постройте пожарную станцию, полицию, больницу и депо.", "en_d": "Build fire, police, hospital and depot.", "reward": {"kind": "decor", "id": "city_flagpole", "ru": "Декор: флагшток у мэрии", "en": "Decor: City Hall flagpole"}},
	{"id": "rescue_first_fire", "category": "rescue", "rarity": "common", "stat": "fires_out", "target": 1, "ru": "Первое спасение", "en": "First rescue", "ru_d": "Потушите первый пожар.", "en_d": "Put out the first fire.", "reward": {"kind": "frame", "id": "frame_red", "ru": "Красная рамка профиля", "en": "Red profile frame"}},
	{"id": "rescue_ten_fires", "category": "rescue", "rarity": "rare", "stat": "fires_out", "target": 10, "ru": "Огнеборец", "en": "Firefighter", "ru_d": "Потушите 10 пожаров.", "en_d": "Put out 10 fires.", "reward": {"kind": "title", "id": "fire_chief", "ru": "Титул «Друг пожарных»", "en": "Title “Friend of firefighters”"}},
	{"id": "rescue_problems", "category": "rescue", "rarity": "uncommon", "stat": "problems_fixed", "target": 10, "ru": "Решала", "en": "Fixer", "ru_d": "Устраните 10 городских проблем.", "en_d": "Resolve 10 city problems.", "reward": {"kind": "income", "value": 0.01, "ru": "+1% к доходу города", "en": "+1% city income"}},
	{"id": "transport_first_line", "category": "transport", "rarity": "common", "stat": "bus_lines", "target": 1, "ru": "Первый маршрут", "en": "First route", "ru_d": "Запустите первую автобусную линию.", "en_d": "Start the first bus line.", "reward": {"kind": "decor", "id": "bus_shelter", "ru": "Декор: красивая остановка", "en": "Decor: fancy bus shelter"}},
	{"id": "transport_network", "category": "transport", "rarity": "rare", "stat": "bus_lines", "target": 3, "ru": "Городская сеть", "en": "City network", "ru_d": "Запустите 3 автобусные линии.", "en_d": "Run 3 bus lines.", "reward": {"kind": "income", "value": 0.01, "ru": "+1% к доходу города", "en": "+1% city income"}},
	{"id": "farm_bridge", "category": "farm", "rarity": "uncommon", "stat": "bridge", "target": 1, "ru": "За рекой", "en": "Across the river", "ru_d": "Соедините берега мостом.", "en_d": "Connect both banks with a bridge.", "reward": {"kind": "frame", "id": "frame_river", "ru": "Речная рамка профиля", "en": "River profile frame"}},
	{"id": "farm_village", "category": "farm", "rarity": "rare", "stat": "farm_buildings", "target": 4, "ru": "Деревенская жизнь", "en": "Village life", "ru_d": "Постройте 4 фермерских объекта.", "en_d": "Build 4 farm buildings.", "reward": {"kind": "title", "id": "farmer", "ru": "Титул «Фермерский друг»", "en": "Title “Friend of farmers”"}},
	{"id": "farm_production", "category": "farm", "rarity": "epic", "stat": "production_buildings", "target": 3, "ru": "Цепочка поставок", "en": "Supply chain", "ru_d": "Постройте мельницу, пекарню и склад.", "en_d": "Build a mill, a bakery and a warehouse.", "reward": {"kind": "art", "id": "farm_set", "ru": "Косметический арт фермы", "en": "Cosmetic farm art"}},
	{"id": "mood_happy_block", "category": "mood", "rarity": "uncommon", "stat": "happy_houses", "target": 3, "ru": "Довольный квартал", "en": "Happy block", "ru_d": "Держите 3 дома в хорошем настроении.", "en_d": "Keep 3 homes happy.", "reward": {"kind": "mood", "value": 0.005, "ru": "+0,5% настроения жителей", "en": "+0.5% resident mood"}},
	{"id": "mood_bright_city", "category": "mood", "rarity": "epic", "stat": "happy_houses", "target": 10, "ru": "Счастливый город", "en": "Bright city", "ru_d": "Держите 10 домов в хорошем настроении.", "en_d": "Keep 10 homes happy.", "reward": {"kind": "title", "id": "beloved_mayor", "ru": "Титул «Любимый мэр»", "en": "Title “Beloved mayor”"}},
	{"id": "expansion_first", "category": "expansion", "rarity": "uncommon", "stat": "expansion", "target": 3, "ru": "Шире границы", "en": "Wider borders", "ru_d": "Откройте 3 расширения территории города.", "en_d": "Open 3 territory expansions.", "reward": {"kind": "frame", "id": "frame_violet", "ru": "Фиолетовая рамка профиля", "en": "Violet profile frame"}},
	{"id": "expansion_two", "category": "expansion", "rarity": "rare", "stat": "expansion", "target": 6, "ru": "Большой город", "en": "Big city", "ru_d": "Откройте 6 расширений территории города.", "en_d": "Open 6 territory expansions.", "reward": {"kind": "decor", "id": "border_arch", "ru": "Декор: въездная арка", "en": "Decor: entrance arch"}},
	{"id": "stable_10", "category": "stable", "rarity": "uncommon", "stat": "calm_minutes", "target": 10, "ru": "Тихие десять минут", "en": "Ten quiet minutes", "ru_d": "Проведите 10 минут игры без пожаров и проблем.", "en_d": "Play 10 minutes with no fires or problems.", "reward": {"kind": "mood", "value": 0.005, "ru": "+0,5% настроения жителей", "en": "+0.5% resident mood"}},
	{"id": "stable_30", "category": "stable", "rarity": "epic", "stat": "calm_minutes", "target": 30, "ru": "Город без происшествий", "en": "Incident-free city", "ru_d": "Проведите 30 минут игры без пожаров и проблем.", "en_d": "Play 30 minutes with no fires or problems.", "reward": {"kind": "title", "id": "steady_hand", "ru": "Титул «Твёрдая рука»", "en": "Title “Steady hand”"}},
	{"id": "time_7", "category": "time", "rarity": "common", "stat": "active_days", "target": 7, "ru": "Первая неделя", "en": "First week", "ru_d": "Играйте 7 активных дней.", "en_d": "Play 7 active days.", "reward": {"kind": "frame", "id": "frame_bronze", "ru": "Бронзовая рамка профиля", "en": "Bronze profile frame"}},
	{"id": "time_30", "category": "time", "rarity": "rare", "stat": "active_days", "target": 30, "ru": "Город укоренился", "en": "The city takes root", "ru_d": "Играйте 30 активных дней.", "en_d": "Play 30 active days.", "reward": {"kind": "income", "value": 0.01, "ru": "+1% к доходу города", "en": "+1% city income"}},
	{"id": "time_100", "category": "time", "rarity": "epic", "stat": "active_days", "target": 100, "ru": "Опытный мэр", "en": "Experienced mayor", "ru_d": "Играйте 100 активных дней.", "en_d": "Play 100 active days.", "reward": {"kind": "title", "id": "veteran", "ru": "Титул «Старожил»", "en": "Title “Old-timer”"}},
	{"id": "time_365", "category": "time", "rarity": "legendary", "stat": "active_days", "target": 365, "ru": "Год развития", "en": "A year of growth", "ru_d": "Играйте 365 активных дней.", "en_d": "Play 365 active days.", "reward": {"kind": "frame", "id": "frame_gold", "ru": "Золотая рамка профиля", "en": "Golden profile frame"}},
	{"id": "time_730", "category": "time", "rarity": "legendary", "stat": "active_days", "target": 730, "ru": "Городская хроника", "en": "City chronicle", "ru_d": "Играйте 730 активных дней.", "en_d": "Play 730 active days.", "reward": {"kind": "title", "id": "chronicler", "ru": "Титул «Летописец»", "en": "Title “Chronicler”"}},
	{"id": "time_1825", "category": "time", "rarity": "legendary", "stat": "active_days", "target": 1825, "ru": "Основатель города", "en": "City founder", "ru_d": "Играйте 1825 активных дней.", "en_d": "Play 1825 active days.", "reward": {"kind": "title", "id": "founder", "ru": "Титул «Основатель»", "en": "Title “Founder”"}},
]

const BONUS_CAP := 0.05
const SYNC_NOTE_RU := "Локальная ачивка. После подключения аккаунта она сможет получить подтверждение сервера."
const SYNC_NOTE_EN := "Local achievement. After an account is connected it can receive server confirmation."

static func definition(id: String) -> Dictionary:
	for item: Dictionary in DEFS:
		if str(item.id) == id:
			return item
	return {}

static func art_path(id: String) -> String:
	return "res://assets/achievements/%s.png" % id

# Loads the real art when it exists in the shared repository; null otherwise.
static func art_texture(id: String) -> Texture2D:
	var path := art_path(id)
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Texture2D:
			return loaded
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			return ImageTexture.create_from_image(image)
	return null

static func new_record(def: Dictionary, account_id: String) -> Dictionary:
	return {
		"id": str(def.id), "progress": 0.0, "completed": false, "received_at": "",
		"rarity": str(def.rarity), "reward": (def.reward as Dictionary).duplicate(),
		"art_variant": "default", "local_account_id": account_id,
		"sync_status": "local", "server_serial": "", "owner_account_id": "",
	}

static func make_account_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "local-%08x%08x" % [rng.randi(), rng.randi()]
