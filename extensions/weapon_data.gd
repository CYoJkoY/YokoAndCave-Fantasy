extends "res://items/global/weapon_data.gd"

# ══════════════════════════════════════════ Extension ══════════════════════════════════════════ #
func duplicate(subresources := false) -> Resource:
    var duplication = .duplicate(subresources)
    for i in effects.size():
        if effects[i].get_id() != "fantasy_change_weapon_every_killed_enemies": continue
        duplication.effects = duplication.effects.duplicate()
        for j in range(i, effects.size()):
            if effects[j].get_id() == "fantasy_change_weapon_every_killed_enemies":
                duplication.effects[j] = effects[j].duplicate()
        break
    return duplication

