extends Control

signal pressed

const RADIUS := 54.0

var meter := 0.0
var active := false
var touch_index := -1

func _ready():
	add_to_group("overdrive_button")

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			touch_index = event.index
			pressed.emit()
		elif not event.pressed and event.index == touch_index:
			touch_index = -1

func _draw():
	var c := size / 2.0
	var is_full := meter >= 1.0
	draw_circle(c, RADIUS, Color(0, 0, 0, 0.35))
	draw_arc(c, RADIUS - 5.0, -PI / 2.0, -PI / 2.0 + TAU * meter, 48, Color(1, 0.6, 0.15, 1.0 if is_full else 0.7), 8.0)
	draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	if active:
		draw_circle(c, RADIUS - 16.0, Color(1, 0.6, 0.15, 0.6))
