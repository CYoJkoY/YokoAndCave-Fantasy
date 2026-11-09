extends Effect

const SOUL_SCALING: float = 4.0

static func get_id() -> String:
    return "fantasy_inmo_soul_crystal"

func get_args(player_index: int) -> Array:
    return [Utils.ncl_get_dmg_text_with_scaling_stats(value,
        [[Utils.stat_fantasy_soul_hash, SOUL_SCALING]], {"player_index": player_index})]
