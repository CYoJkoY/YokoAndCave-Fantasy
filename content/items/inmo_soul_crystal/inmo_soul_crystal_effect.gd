extends Effect

export(Array, Array) var scaling_stats = []

static func get_id() -> String:
    return "fantasy_inmo_soul_crystal"

func apply(player_index: int) -> void:
    RunData.get_player_effects(player_index)[key_hash].append([value, Utils.convert_to_hash_array(scaling_stats)])

func unapply(player_index: int) -> void:
    RunData.get_player_effects(player_index)[key_hash].erase([value, Utils.convert_to_hash_array(scaling_stats)])

func get_args(player_index: int) -> Array:
    return [Utils.ncl_get_dmg_text_with_scaling_stats(value,
        Utils.convert_to_hash_array(scaling_stats), {"player_index": player_index})]

func serialize() -> Dictionary:
    var serialized: Dictionary = .serialize()
    serialized.scaling_stats = scaling_stats
    return serialized

func deserialize_and_merge(serialized: Dictionary) -> void:
    .deserialize_and_merge(serialized)
    scaling_stats = Utils.convert_to_hash_array(serialized.scaling_stats)
