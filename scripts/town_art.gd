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
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform vec3 key_color = vec3(0.78, 0.94, 0.97); void fragment(){ vec4 c = texture(TEXTURE, UV); float d = distance(c.rgb, key_color); c.a *= smoothstep(0.035, 0.13, d); COLOR = c; }"
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	rect.custom_minimum_size = Vector2.ONE * side
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect
