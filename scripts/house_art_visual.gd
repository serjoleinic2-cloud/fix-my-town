extends Node3D

## House visual: transparent art first, readable 3D fallback if the texture is unavailable.
@export_range(1, 3) var visual_level: int = 1

var sprite: Sprite3D

func _ready() -> void:
    var art_path := "res://assets/town_art/house/house_level_%d.png" % clampi(visual_level, 1, 3)
    var texture := load(art_path) as Texture2D
    if texture != null:
        sprite = Sprite3D.new()
        sprite.name = "HouseArt2D"
        sprite.texture = texture
        sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
        sprite.pixel_size = 0.006
        sprite.position = Vector3(0, 3.0, 0)
        sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sprite.shaded = false
        sprite.no_depth_test = true
        sprite.render_priority = 20
        sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
        add_child(sprite)
    else:
        push_warning("House art missing, using visible fallback: %s" % art_path)
        _build_visible_house()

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
