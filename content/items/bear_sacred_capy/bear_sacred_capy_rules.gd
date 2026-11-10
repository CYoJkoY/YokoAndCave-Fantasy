extends Reference

enum Kind { IMPACT, HEAL, HOLY }

const COLORS = {
    Kind.IMPACT: Color("ff514a"),
    Kind.HEAL: Color("c5ff62"),
    Kind.HOLY: Color("ffcd46"),
}

const DROP_DELAY: float = 3.0
const FALL_TIME: float = 0.62
const HOLY_INTERVAL: float = 12.0
const WAVE_TIME: float = 0.36
const WAVE_FADE_TIME: float = 0.12
const WAVE_EDGE: float = 16.0

