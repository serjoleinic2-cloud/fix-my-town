extends Node3D

## Lightweight 2.5D house renderer. Gameplay, footprint and collisions remain
## owned by GameObject; this node only supplies the visual level artwork.
@export_range(1, 3) var visual_level: int = 1

var sprite: Sprite3D

func _ready() -> void:
    sprite = Sprite3D.new()
    sprite.name = "HouseArt2D"
    var art_path := "res://assets/town_art/house/house_level_%d.png" % clampi(visual_level, 1, 3)
    sprite.texture = load(art_path) as Texture2D
    if sprite.texture == null:
        push_error("House art missing: %s" % art_path)
        return
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
    sprite.pixel_size = 0.006
    sprite.position = Vector3(0, 3.0, 0)
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.shaded = false
    sprite.no_depth_test = true
    sprite.render_priority = 20
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    add_child(sprite)
