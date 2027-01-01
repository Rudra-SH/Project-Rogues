class_name Relics
extends RefCounted

const MAX_CARRY := 3
const SLOW_PER_RELIC := 0.0

static func speed_mult(count: int) -> float:
	return 1.0 - SLOW_PER_RELIC * count

static func drop(from: Node2D, count: int) -> void:
	if count <= 0:
		return
	var scene: PackedScene = load("res://scenes/objectives/relic.tscn")
	var root := from.get_tree().current_scene
	for i in count:
		var r = scene.instantiate()
		r.position = from.global_position + Vector2.from_angle(TAU * i / count) * 70.0
		r.pickup_delay = 0.6
		root.call_deferred("add_child", r)
