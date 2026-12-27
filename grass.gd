extends Node2D

@export var size := Vector2(240, 200)

func _ready():
	add_to_group("grass")
	queue_redraw()

func contains(p: Vector2) -> bool:
	return Rect2(global_position - size / 2.0, size).has_point(p)

func _draw():
	var r := Rect2(-size / 2.0, size)
	draw_rect(r, Color(0.15, 0.45, 0.2, 0.55))
	draw_rect(r, Color(0.3, 0.7, 0.35, 0.7), false, 3.0)
	var x := r.position.x + 20.0
	while x < r.end.x - 10.0:
		draw_line(Vector2(x, r.end.y - 6.0), Vector2(x + 10.0, r.end.y - 28.0), Color(0.3, 0.7, 0.35, 0.7), 2.0)
		x += 28.0
