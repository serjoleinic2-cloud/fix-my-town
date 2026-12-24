extends RefCounted

const SHEETS := {
	"town": "house elite_residence business_tower city_hall fire_station police_station hospital depot cafe pizzeria supermarket bakery bus_depot logistics_center warehouse bridge",
	"country": "field barn pasture livestock_yard mill farm_warehouse solar_panel wind_turbine power_plant heat_plant battery park amusement_park aquapark theatre fitness_club",
	"ui": "district build services crown coin crystal star energy flower_bed bush street_tree street_lamp lawn orders settings helicopter",
	"crew": "fire police disease leak electricity supply farmer driver pizza barista gardener architect mayor pilot conductor trainer"
}
const ROLES := {
	"fire_station":"fire", "police_station":"police", "hospital":"disease", "depot":"leak",
	"traffic_jam":"police", "strike":"police", "neglect":"leak", "bus_depot":"driver",
	"warehouse":"supply", "logistics_center":"supply", "supermarket":"supply",
	"energy_complex":"electricity", "farm_campus":"farmer", "rail_depot":"conductor", "airport":"pilot",
	"city_hall":"mayor", "pizzeria":"pizza", "cafe":"barista", "bakery":"pizza",
	"fitness_club":"trainer", "park":"gardener", "business_tower":"architect",
	"power_plant":"electricity", "wind_turbine":"electricity", "solar_panel":"electricity",
	"heat_plant":"electricity", "battery":"electricity", "farm_warehouse":"farmer",
	"pasture":"farmer", "field":"farmer", "livestock_yard":"farmer", "barn":"farmer", "mill":"farmer"
}
static var _cache := {}

static func tile(sheet: String, index: int, n: int) -> Texture2D:
	var key := sheet + str(index)
	if not _cache.has(key):
		var source := load("res://assets/town_art/%s.webp" % sheet) as Texture2D
		var cell := source.get_size() / n
		var texture := AtlasTexture.new()
		texture.atlas = source
		texture.region = Rect2((Vector2(index % n, floori(float(index) / n)) * cell).round() + Vector2.ONE, cell.floor() - Vector2.ONE * 2)
		texture.filter_clip = true
		if sheet in ["crew", "ui"]:
			# The Button.icon path does not use a TextureRect material.
			# Cache the cleaned tile itself so buttons and portraits match.
			var image := texture.get_image()
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			var side := mini(image.get_width(), image.get_height())
			if side > 192:
				image.resize(192, 192, Image.INTERPOLATE_LANCZOS)
				side = 192
			var pending := PackedVector2Array()
			for i in range(side):
				pending.append(Vector2(i, 0))
				pending.append(Vector2(i, side - 1))
				pending.append(Vector2(0, i))
				pending.append(Vector2(side - 1, i))
			var cursor := 0
			while cursor < pending.size():
				var p := Vector2i(pending[cursor])
				cursor += 1
				var c := image.get_pixelv(p)
				if c.a < 0.01 or c.r < 0.61 or c.g < 0.81 or c.b < 0.86 or c.g < c.r + 0.035 or c.b < c.g - 0.025:
					continue
				image.set_pixelv(p, Color.TRANSPARENT)
				for delta in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = p + delta
					if q.x >= 0 and q.y >= 0 and q.x < side and q.y < side:
						pending.append(q)
			if sheet == "crew":
				var radius := side * 0.2
				for y in range(side):
					for x in range(side):
						var d := Vector2(maxf(0, radius - mini(x, side-1-x)), maxf(0, radius - mini(y, side-1-y)))
						if d.length() > radius:
							image.set_pixel(x, y, Color.TRANSPARENT)
			image.fix_alpha_edges()
			image.generate_mipmaps()
			_cache[key] = ImageTexture.create_from_image(image)
		else:
			_cache[key] = texture
	return _cache[key]

static func art(key: String) -> Texture2D:
	for sheet: String in SHEETS:
		var index := str(SHEETS[sheet]).split(" ").find(key)
		if index >= 0:
			return tile(sheet, index, 4)
	return null

static func resident(person: int, emotion: int) -> Texture2D:
	return tile("r%d" % int(person / 5), emotion * 5 + person % 5, 5)

static func picture(parent: Control, texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture

	rect.custom_minimum_size = Vector2.ONE * side
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect
