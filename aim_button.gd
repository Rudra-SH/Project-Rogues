extends Control

signal fired(direction, strength)

@export var group_name := "aim_button"
@export var drag_radius := 110.0
@export var tint := Color(1, 0.6, 0.2, 0.5)

var tap_deadzone := 40.0
var touch_index := -1
var start_pos := Vector2.ZERO
var offset := Vector2.ZERO
var aiming := false
var aim_dir := Vector2.ZERO
var aim_strength := 0.0
var cooldown_frac := 0.0
var cooldown_secs := 0.0

func _ready():
	add_to_group(group_name)
	tap_deadzone = drag_radius * 0.36

func _input(event):
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			touch_index = event.index
			start_pos = event.position
			_update(event.position)
		elif not event.pressed and event.index == touch_index:
			var dir = aim_dir if aiming else Vector2.ZERO
			var strength = aim_strength
			touch_index = -1
			offset = Vector2.ZERO
			aiming = false
			aim_dir = Vector2.ZERO
			aim_strength = 0.0
			queue_redraw()
			fired.emit(dir, strength)
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update(event.position)

func _update(pos: Vector2):
	offset = (pos - start_pos).limit_length(drag_radius)
	aiming = offset.length() > tap_deadzone
	aim_dir = offset.normalized() if aiming else Vector2.ZERO
	if aiming:
		aim_strength = clampf((offset.length() - tap_deadzone) / (drag_radius - tap_deadzone), 0.0, 1.0)
	else:
		aim_strength = 0.0
	queue_redraw()

func _draw():
	var c := size / 2.0
	draw_circle(c, drag_radius, Color(1, 1, 1, 0.12))
	draw_arc(c, drag_radius, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	draw_arc(c, tap_deadzone, 0, TAU, 32, Color(1, 1, 1, 0.2), 2.0)
	draw_circle(c + offset, drag_radius * 0.41, tint)
	if cooldown_frac > 0.0:
		draw_circle(c, drag_radius, Color(0, 0, 0, 0.5))
		draw_arc(c, drag_radius - 4.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cooldown_frac), 48, Color(1, 1, 1, 0.8), 6.0)
		draw_string(ThemeDB.fallback_font, Vector2(0, c.y + 11.0), str(ceili(cooldown_secs)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 32)
