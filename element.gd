class_name Element
extends RefCounted

enum Type { FIRE, WATER, WIND, EARTH, JUNGLE, ELECTRIC }

const COLORS = [
	Color.ORANGE_RED,
	Color.DODGER_BLUE,
	Color.LIGHT_CYAN,
	Color.SADDLE_BROWN,
	Color.FOREST_GREEN,
	Color.YELLOW,
]

# Rows = attacker, columns = defender
# Order: Fire, Water, Wind, Earth, Jungle, Electric
const CHART = [
	[1.0, 0.85, 1.0, 1.0, 1.2, 1.0],   # Fire
	[1.2, 1.0, 1.0, 1.2, 0.85, 0.85],  # Water
	[1.0, 1.0, 1.0, 0.85, 1.2, 1.0],   # Wind
	[1.2, 0.85, 1.2, 1.0, 0.85, 1.2],  # Earth
	[0.85, 1.2, 0.85, 1.2, 1.0, 1.0],  # Jungle
	[1.0, 1.2, 1.0, 0.85, 1.2, 1.0],   # Electric
]

static func get_multiplier(attacker: Type, defender: Type) -> float:
	return CHART[attacker][defender]

static func get_color(t: Type) -> Color:
	return COLORS[t]
