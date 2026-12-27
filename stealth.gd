class_name Stealth
extends RefCounted

const REVEAL_MS := 1500
const NEAR_REVEAL := 160.0

static func in_grass(n: Node2D) -> bool:
	for g in n.get_tree().get_nodes_in_group("grass"):
		if g.contains(n.global_position):
			return true
	return false

static func reveal(n: Node) -> void:
	n.set("revealed_until_ms", Time.get_ticks_msec() + REVEAL_MS)

static func is_hidden_from(target: Node2D, viewer_team: String) -> bool:
	if target.get("team") == viewer_team:
		return false
	var grassy = target.get("in_grass")
	if grassy == null or not grassy:
		return false
	var until = target.get("revealed_until_ms")
	if until != null and Time.get_ticks_msec() < int(until):
		return false
	for f in target.get_tree().get_nodes_in_group("fighter"):
		if f != target and f.get("team") == viewer_team and f.global_position.distance_to(target.global_position) <= NEAR_REVEAL:
			return false
	return true

static func line_clear(from: Node2D, to: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from.global_position, to, 1)
	return from.get_world_2d().direct_space_state.intersect_ray(q).is_empty()
