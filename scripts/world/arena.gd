class_name Arena
extends RefCounted

const BOUNDS := Rect2(60, 60, 1800, 2280)
const MARGIN := 40.0

static func rotate_180(p: Vector2) -> Vector2:
	return BOUNDS.get_center() * 2.0 - p

static func clamp_pos(p: Vector2) -> Vector2:
	return Vector2(
		clampf(p.x, BOUNDS.position.x + MARGIN, BOUNDS.end.x - MARGIN),
		clampf(p.y, BOUNDS.position.y + MARGIN, BOUNDS.end.y - MARGIN))
