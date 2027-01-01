class_name Teams
extends RefCounted

static func nearest_enemy(from: Node2D, group: String = "fighter", max_dist: float = INF) -> Node2D:
	var best: Node2D = null
	var best_dist := max_dist
	for n in from.get_tree().get_nodes_in_group(group):
		if n == from or n.is_queued_for_deletion():
			continue
		if n.get("team") == from.get("team"):
			continue
		if Stealth.is_hidden_from(n, from.get("team")):
			continue
		var d := from.global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	return best

static func count_alive(tree: SceneTree, team: String) -> int:
	var c := 0
	for n in tree.get_nodes_in_group("fighter"):
		if n.get("team") == team and not n.is_queued_for_deletion():
			c += 1
	return c
