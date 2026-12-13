extends "res://entities/units/neutral/neutral.gd"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func hurt_area_entered_deferred(hitbox: Area2D) -> void:
    if !is_instance_valid(hitbox):
        return

    if !Utils.fa_is_tree_immune_source(hitbox.from):
        .hurt_area_entered_deferred(hitbox)

func apply_burning(burning_data: BurningData, source: Node = null) -> void:
    if !Utils.fa_is_tree_immune_source(source if is_instance_valid(source) else burning_data.from):
        .apply_burning(burning_data, source)

func take_damage(value: int, args: TakeDamageArgs) -> Array:
    if Utils.fa_has_tree_immunity(args.from_player_index):
        return [0, 0, false]
    return .take_damage(value, args)
