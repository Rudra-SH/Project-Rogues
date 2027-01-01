class_name Nav
extends RefCounted

static func path(from_node: Node2D, to: Vector2) -> PackedVector2Array:
	var map: RID = from_node.get_world_2d().navigation_map
	return NavigationServer2D.map_get_path(map, from_node.global_position, to, true)
