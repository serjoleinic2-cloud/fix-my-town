extends RefCounted

# Speech-bubble pictograms drawn in code so they never depend on emoji fonts.
const SIZE := 64
const TONE_COLOURS := {"angry": Color("d9372b"), "annoyed": Color("e8913a"), "happy": Color("3ea35b"), "info": Color("3b82c4")}
const ICON_FOR_KEY := {
	"food": "food", "home": "repair", "utilities": "drop", "safety": "siren", "leisure": "tree", "transit": "bus",
	"work": "case", "shanty": "repair", "fire": "siren", "supply": "food", "blackout": "bulb", "cold": "flake", "dark": "bulb",
	"happy": "smile", "wait": "bus",
}
static var cache: Dictionary = {}

static func texture(key: String, tone: String) -> Texture2D:
	var icon: String = ICON_FOR_KEY.get(key, "alert")
	var id := icon + ":" + tone
	if cache.has(id):
		return cache[id]
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var border: Color = TONE_COLOURS.get(tone, TONE_COLOURS.info)
	_circle(image, Vector2(32, 28), 27, border)
	_circle(image, Vector2(32, 28), 23.5, Color("fffaf0"))
	_tri(image, Vector2(24, 48), Vector2(40, 48), Vector2(32, 61), border)
	_tri(image, Vector2(26, 46), Vector2(38, 46), Vector2(32, 56), Color("fffaf0"))
	_draw_icon(image, icon, border)
	var result := ImageTexture.create_from_image(image)
	cache[id] = result
	return result

static func _draw_icon(image: Image, icon: String, accent: Color) -> void:
	match icon:
		"food":
			_circle(image, Vector2(32, 31), 10, Color("d9372b"))
			_rect(image, 31, 15, 2, 6, Color("6b422c"))
			_circle(image, Vector2(38, 18), 4, Color("3ea35b"))
		"drop":
			_tri(image, Vector2(32, 13), Vector2(22, 31), Vector2(42, 31), Color("2e86d6"))
			_circle(image, Vector2(32, 32), 10, Color("2e86d6"))
			_circle(image, Vector2(28, 30), 2.5, Color("bfe3ff"))
		"repair":
			_tri(image, Vector2(32, 13), Vector2(17, 28), Vector2(47, 28), Color("c0553a"))
			_rect(image, 22, 28, 20, 13, Color("e2b46b"))
			_rect(image, 29, 33, 6, 8, Color("6b422c"))
			_rect(image, 36, 17, 4, 7, Color("7a8286"))
		"siren":
			_circle(image, Vector2(32, 27), 11, Color("d9372b"))
			_rect(image, 21, 27, 22, 11, Color("d9372b"))
			_rect(image, 19, 38, 26, 4, Color("3a4750"))
			_rect(image, 30, 12, 4, 5, Color("ffd23a"))
		"tree":
			_circle(image, Vector2(32, 24), 11, Color("3ea35b"))
			_circle(image, Vector2(26, 29), 7, Color("52b86d"))
			_circle(image, Vector2(38, 29), 7, Color("2f8c4b"))
			_rect(image, 30, 32, 4, 11, Color("7b4f2e"))
		"bus":
			_rect(image, 16, 18, 32, 20, Color("f0b83a"))
			_rect(image, 19, 21, 8, 7, Color("3a4f63"))
			_rect(image, 30, 21, 8, 7, Color("3a4f63"))
			_rect(image, 41, 21, 5, 7, Color("3a4f63"))
			_circle(image, Vector2(23, 40), 4.5, Color("20262b"))
			_circle(image, Vector2(41, 40), 4.5, Color("20262b"))
		"case":
			_rect(image, 17, 22, 30, 19, Color("8a5a35"))
			_rect(image, 26, 16, 12, 6, Color("5a3a20"))
			_rect(image, 28, 18, 8, 3, Color("fffaf0"))
			_rect(image, 17, 30, 30, 3, Color("d6a35c"))
		"bulb":
			_circle(image, Vector2(32, 26), 11, Color("ffd23a"))
			_rect(image, 27, 35, 10, 7, Color("8f979c"))
			_rect(image, 28, 42, 8, 3, Color("5d666b"))
		"flake":
			_rect(image, 30, 14, 4, 28, Color("4aa8e0"))
			_rect(image, 18, 26, 28, 4, Color("4aa8e0"))
			for offset in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
				_circle(image, Vector2(32, 28) + offset, 2.4, Color("4aa8e0"))
		"smile":
			_circle(image, Vector2(32, 28), 15, Color("ffd23a"))
			_circle(image, Vector2(26, 24), 2.2, Color("3a2a10"))
			_circle(image, Vector2(38, 24), 2.2, Color("3a2a10"))
			for x in range(23, 42):
				var dip := sin((float(x) - 23.0) / 18.0 * PI) * 5.0
				_rect(image, x, int(31 + dip), 1, 2, Color("3a2a10"))
		_:
			_rect(image, 29, 14, 6, 18, accent)
			_circle(image, Vector2(32, 38), 3.5, accent)

static func _circle(image: Image, center: Vector2, radius: float, colour: Color) -> void:
	for y in range(maxi(0, int(center.y - radius) - 1), mini(SIZE, int(center.y + radius) + 2)):
		for x in range(maxi(0, int(center.x - radius) - 1), mini(SIZE, int(center.x + radius) + 2)):
			if Vector2(x + 0.5, y + 0.5).distance_to(center) <= radius:
				image.set_pixel(x, y, colour)

static func _rect(image: Image, x: int, y: int, width: int, height: int, colour: Color) -> void:
	for yy in range(maxi(0, y), mini(SIZE, y + height)):
		for xx in range(maxi(0, x), mini(SIZE, x + width)):
			image.set_pixel(xx, yy, colour)

static func _tri(image: Image, a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
	var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
	for y in range(maxi(0, int(low.y)), mini(SIZE, int(high.y) + 1)):
		for x in range(maxi(0, int(low.x)), mini(SIZE, int(high.x) + 1)):
			var point := Vector2(x + 0.5, y + 0.5)
			var d1 := (point - b).cross(a - b)
			var d2 := (point - c).cross(b - c)
			var d3 := (point - a).cross(c - a)
			var has_neg := d1 < 0 or d2 < 0 or d3 < 0
			var has_pos := d1 > 0 or d2 > 0 or d3 > 0
			if not (has_neg and has_pos):
				image.set_pixel(x, y, colour)
