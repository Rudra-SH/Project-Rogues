extends Control

signal fired(direction)

const RADIUS = 110.0
const MAX_DRAG = 110.0
const TAP_DEADZONE = 40.0

var touch_index := -1
var start_pos := Vector2.ZERO
var offset := Vector2.ZERO
var aiming := false
var aim_dir := Vector2.ZERO

func _ready():
	add_to_group("aim_button")

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			touch_index = event.index
			start_pos = event.position
			_update(event.position)
		elif not event.pressed and event.index == touch_index:
			var dir = aim_dir if aiming else Vector2.ZERO
			touch_index = -1
			offset = Vector2.ZERO
			aiming = false
			aim_dir = Vector2.ZERO
			queue_redraw()
			fired.emit(dir)
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update(event.position)

func _update(pos: Vector2):
	offset = (pos - start_pos).limit_length(MAX_DRAG)
	aiming = offset.length() > TAP_DEADZONE
	aim_dir = offset.normalized() if aiming else Vector2.ZERO
	queue_redraw()

func _draw():
	var c = size / 2.0
	draw_circle(c, RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_arc(c, TAP_DEADZONE, 0, TAU, 32, Color(1, 1, 1, 0.2), 2.0)
	draw_circle(c + offset, 45.0, Color(1, 0.6, 0.2, 0.5))
