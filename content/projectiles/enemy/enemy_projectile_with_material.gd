extends EnemyProjectile

export(ShaderMaterial) var default_sprite_material

func shoot() -> void:
    if !_has_custom_material:
        set_sprite_material(default_sprite_material)
    .shoot()
