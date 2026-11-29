extends Control

# Short 60 second arcade quests: fire dispatcher, pizza courier, ambulance
# dispatcher. Purely for fun: succeed in time and receive a reward.

signal finished(kind: String, success: bool)

const DURATION := 60.0
const KINDS := {
	"fire": {"ru": "Пожарный диспетчер", "en": "Fire dispatcher", "ru_d": "Гасите вспыхнувшие дома, пока не сгорели! Нужно потушить 8.", "en_d": "Put out the flaring houses before they burn! Extinguish 8.", "icon": "🔥", "goal": 8, "life": 4.5, "gap": 1.5, "max_missed": 3},
	"pizza": {"ru": "Курьер-пиццамен", "en": "Pizza courier", "ru_d": "Желтая машина: заберите пиццу в кафе 🍕 и отвезите на дом 🏠. Нужно 6 доставок.", "en_d": "Yellow van: grab pizza at the café 🍕 and deliver it to a house 🏠. 6 deliveries.", "icon": "🍕", "goal": 6, "life": 6.0, "gap": 2.4, "max_missed": 3},
	"ambulance": {"ru": "Диспетчер скорой", "en": "Ambulance dispatcher", "ru_d": "Принимайте экстренные вызовы 🚑 вовремя. Нужно обработать 8.", "en_d": "Answer emergency calls 🚑 in time. Handle 8.", "icon": "🚑", "goal": 8, "life": 4.0, "gap": 1.6, "max_missed": 3},
}

var kind := "fire"
var language := "ru"
var board: Control
var timer_label: Label
var score_label: Label
var hint_label: Label
var bar: ProgressBar
var time_left := DURATION
var score := 0
var missed := 0
var spawn_clock := 0.0
var running := false
var ended := false
var targets: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var intro_panel: PanelContainer

static func title_of(kind_id: String, lang: String) -> String:
	var info: Dictionary = KINDS.get(kind_id, KINDS.fire)
	return str(info.ru if lang == "ru" else info.en)

func setup(kind_id: String, lang: String) -> void:
	kind = kind_id if KINDS.has(kind_id) else "fire"
	language = lang
	rng.randomize()
	# The parent HUD layer has no size of its own, so cover the viewport explicitly.
	var view := get_viewport_rect().size
	position = Vector2.ZERO
	size = view
	z_index = 300
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.12, 0.97)
	dim.position = Vector2.ZERO
	dim.size = view
	add_child(dim)
	var column := VBoxContainer.new()
	column.position = Vector2(18, 70)
	column.size = Vector2(view.x - 36.0, view.y - 140.0)
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var info: Dictionary = KINDS[kind]
	var title := Label.new()
	title.text = "%s %s" % [info.icon, title_of(kind, language)]
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var status := HBoxContainer.new()
	column.add_child(status)
	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 28)
	timer_label.add_theme_color_override("font_color", Color("ffd24a"))
	timer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(timer_label)
	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 28)
	score_label.add_theme_color_override("font_color", Color("8be36b"))
	status.add_child(score_label)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = DURATION
	bar.custom_minimum_size.y = 12
	column.add_child(bar)
	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 18)
	hint_label.add_theme_color_override("font_color", Color("dbe9f5"))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint_label)
	board = Control.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.clip_contents = true
	board.draw.connect(_draw_board)
	column.add_child(board)
	var quit := Button.new()
	quit.text = "✕  " + ("Сдаться" if language == "ru" else "Give up")
	quit.custom_minimum_size.y = 56
	quit.pressed.connect(_end.bind(false))
	column.add_child(quit)
	hint_label.text = str(info.ru_d if language == "ru" else info.en_d)
	_refresh_labels()
	running = true

func _draw_board() -> void:
	var rect := Rect2(Vector2.ZERO, board.size)
	board.draw_rect(rect, Color("7fae5e"))
	var road := Color("5d636b")
	for i in range(1, 4):
		board.draw_rect(Rect2(0, rect.size.y * i / 4.0 - 14, rect.size.x, 28), road)
	for i in range(1, 3):
		board.draw_rect(Rect2(rect.size.x * i / 3.0 - 14, 0, 28, rect.size.y), road)
	for i in range(1, 4):
		board.draw_rect(Rect2(0, rect.size.y * i / 4.0 - 1, rect.size.x, 2), Color("e9e2b0"))

func _refresh_labels() -> void:
	var info: Dictionary = KINDS[kind]
	timer_label.text = "⏱ %d" % ceili(time_left)
	score_label.text = "%d / %d   ✗ %d/%d" % [score, int(info.goal), missed, int(info.max_missed)]
	bar.value = time_left

func _process(delta: float) -> void:
	if not running or ended:
		return
	time_left = maxf(0.0, time_left - delta)
	spawn_clock -= delta
	var info: Dictionary = KINDS[kind]
	if spawn_clock <= 0.0 and targets.size() < 4:
		spawn_clock = float(info.gap) * rng.randf_range(0.8, 1.2)
		_spawn("main")
	for entry in targets.duplicate():
		entry.left = float(entry.left) - delta
		var node: Button = entry.node
		if is_instance_valid(node):
			node.modulate.a = 0.55 + 0.45 * clampf(float(entry.left) / 1.5, 0.0, 1.0) if float(entry.left) < 1.5 else 1.0
		if float(entry.left) <= 0.0:
			_expire(entry)
	_refresh_labels()
	if score >= int(info.goal):
		_end(true)
	elif missed > int(info.max_missed) or time_left <= 0.0:
		_end(false)

func _spawn(stage: String, at: Vector2 = Vector2(-1, -1)) -> void:
	var info: Dictionary = KINDS[kind]
	var button := Button.new()
	button.custom_minimum_size = Vector2(96, 96)
	button.size = Vector2(96, 96)
	button.add_theme_font_size_override("font_size", 52)
	var glyph := str(info.icon)
	if kind == "pizza":
		glyph = "🍕" if stage == "main" else "🏠"
	button.text = glyph
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(1, 1, 1, 0.82)
	flat.set_corner_radius_all(48)
	flat.border_color = Color("ff6b5a") if stage == "main" else Color("3c9ed8")
	flat.set_border_width_all(5)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, flat)
	var margin := 56.0
	var bs := board.size
	var pos := at
	if pos.x < 0.0:
		pos = Vector2(rng.randf_range(margin, maxf(margin + 1.0, bs.x - margin)), rng.randf_range(margin, maxf(margin + 1.0, bs.y - margin)))
	button.position = pos - button.size * 0.5
	board.add_child(button)
	var entry := {"node": button, "left": float(info.life), "stage": stage}
	targets.append(entry)
	button.pressed.connect(_tapped.bind(entry))
	button.scale = Vector2(0.2, 0.2)
	button.pivot_offset = button.size * 0.5
	create_tween().tween_property(button, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)

func _tapped(entry: Dictionary) -> void:
	if ended or not targets.has(entry):
		return
	targets.erase(entry)
	var node: Button = entry.node
	var pos := node.position + node.size * 0.5
	if is_instance_valid(node):
		node.queue_free()
	if kind == "pizza" and str(entry.stage) == "main":
		_spawn("deliver", Vector2(rng.randf_range(80.0, maxf(81.0, board.size.x - 80.0)), rng.randf_range(80.0, maxf(81.0, board.size.y - 80.0))))
		hint_label.text = "→ 🏠" if language == "en" else "→ 🏠 везите!"
		return
	score += 1
	_pop(pos, "+1")

func _expire(entry: Dictionary) -> void:
	targets.erase(entry)
	var node: Button = entry.node
	var pos := node.position + node.size * 0.5
	if is_instance_valid(node):
		node.queue_free()
	missed += 1
	_pop(pos, "✗")

func _pop(pos: Vector2, text: String) -> void:
	var pop := Label.new()
	pop.text = text
	pop.add_theme_font_size_override("font_size", 40)
	pop.add_theme_color_override("font_color", Color("2e9b3a") if text == "+1" else Color("c6382c"))
	pop.position = pos - Vector2(20, 30)
	board.add_child(pop)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(pop, "position:y", pop.position.y - 60.0, 0.6)
	tween.tween_property(pop, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(pop.queue_free)

func _end(success: bool) -> void:
	if ended:
		return
	ended = true
	running = false
	finished.emit(kind, success)
