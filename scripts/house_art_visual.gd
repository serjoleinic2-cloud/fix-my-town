extends Node3D

const Art = preload("res://scripts/art.gd")
## House visual: art is preloaded into the APK; fallback is only a last resort.
@export_range(1, 3) var visual_level: int = 1

const HOUSE_ART_1: Texture2D = preload("res://assets/town_art/house/house_level_1.png")
const HOUSE_ART_2: Texture2D = preload("res://assets/town_art/house/house_level_2.png")
const HOUSE_ART_3: Texture2D = preload("res://assets/town_art/house/house_level_3.png")

func _ready() -> void:
    if visual_level == 1:
        _add_exact_2x2_foundation()
    var textures: Array[Texture2D] = [HOUSE_ART_1, HOUSE_ART_2, HOUSE_ART_3]
    var texture := textures[clampi(visual_level, 1, 3) - 1]
    if texture != null:
        var sprite := Sprite3D.new()
        sprite.name = "HouseArt2D"
        sprite.texture = texture
        sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
        var level_scale := [1.0, 1.18, 1.38][clampi(visual_level, 1, 3) - 1]
        sprite.pixel_size = 0.0125 * level_scale
        sprite.position = Vector3(0, 3.25 + float(clampi(visual_level, 1, 3) - 1) * 0.35, 0)
        sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sprite.shaded = false
        sprite.no_depth_test = true
        sprite.render_priority = 20
        sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
        add_child(sprite)
    else:
        _build_visible_house()

func _add_exact_2x2_foundation() -> void:
    # One house occupies four 4.8m cells. The border is aligned to the
    # world grid, not to the generated art texture.
    var half := 4.8
    var edge := Color("d6c9a9")
    Art.box(self, Vector3(0, 0.12, -half), Vector3(9.6, 0.10, 0.14), edge)
    Art.box(self, Vector3(0, 0.12, half), Vector3(9.6, 0.10, 0.14), edge)
    Art.box(self, Vector3(-half, 0.12, 0), Vector3(0.14, 0.10, 9.6), edge)
    Art.box(self, Vector3(half, 0.12, 0), Vector3(0.14, 0.10, 9.6), edge)

func _build_visible_house() -> void:
    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(5.8, 3.6, 4.8)
    body.mesh = body_mesh
    body.position = Vector3(0, 1.8, 0)
    body.material_override = _material(Color("f4eee1"))
    add_child(body)

    var roof := MeshInstance3D.new()
    var roof_mesh := BoxMesh.new()
    roof_mesh.size = Vector3(6.4, 0.5, 5.4)
    roof.mesh = roof_mesh
    roof.position = Vector3(0, 3.9, 0)
    roof.rotation.y = PI * 0.25
    roof.material_override = _material(Color("d85f48"))
    add_child(roof)

    for x in [-1.7, 1.7]:
        var window := MeshInstance3D.new()
        var window_mesh := BoxMesh.new()
        window_mesh.size = Vector3(0.9, 0.9, 0.08)
        window.mesh = window_mesh
        window.position = Vector3(x, 2.0, 2.43)
        window.material_override = _material(Color("8ed3e8"))
        add_child(window)

    var door := MeshInstance3D.new()
    var door_mesh := BoxMesh.new()
    door_mesh.size = Vector3(0.85, 1.7, 0.1)
    door.mesh = door_mesh
    door.position = Vector3(0, 0.85, 2.46)
    door.material_override = _material(Color("6b4b3b"))
    add_child(door)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    return material
