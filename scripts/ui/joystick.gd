extends Control

const RADIUS = 110.0
const DEADZONE = 0.15

var output := Vector2.ZERO
var touch_index := -1

func _ready():
	add_to_group("joystick")

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			touch_index = event.index
			_update(event.position)
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			output = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update(event.position)

func _update(pos: Vector2):
	var center = global_position + size / 2.0
	output = ((pos - center) / RADIUS).limit_length(1.0)
	if output.length() < DEADZONE:
		output = Vector2.ZERO
	queue_redraw()

func _draw():
	var c = size / 2.0
	draw_circle(c, RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_circle(c + output * RADIUS, 40.0, Color(1, 1, 1, 0.45))
