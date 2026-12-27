extends StaticBody2D

@export var size := Vector2(200, 60)

func _ready():
	add_to_group("wall")
	var shape := RectangleShape2D.new()
	shape.size = size
	$CollisionShape2D.shape = shape
	queue_redraw()

func _draw():
	var r := Rect2(-size / 2.0, size)
	draw_rect(r, Color(0.35, 0.37, 0.42))
	draw_rect(r, Color(1, 1, 1, 0.25), false, 3.0)
