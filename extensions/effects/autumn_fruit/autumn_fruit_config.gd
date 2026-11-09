extends Resource

export(float) var interval
export(int) var materials
export(float, 0.0, 1.0) var bonus_chance

func get_bonus_chance(luck: float) -> float:
    return clamp(bonus_chance * (1.0 + luck / 100.0), 0.0, 1.0)

func get_bonus_materials(luck: float) -> int:
    return int(max(0, floor(materials * (1.0 + luck / 100.0))))
