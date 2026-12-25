extends Node2D

const ARC_HEIGHT := 140.0
const BODY_RADIUS := 24.0
const BOOM_TIME := 0.3

var target := Vector2.ZERO
var element: Element.Type = Element.Type.JUNGLE
var team := "blue"
var damage := 15.0
var radius := 110.0
var flight_time := 0.9

var start := Vector2.ZERO
var t := 0.0
var landed := false
var boom_t := 0.0

func _ready():
	start = global_position
	z_index = 5

func _process(delta):
	if not landed:
		t += delta / flight_time
		if t >= 1.0:
			t = 1.0
			global_position = target
			_land()
		else:
			global_position = start.lerp(target, t)
	else:
		boom_t += delta
		if boom_t >= BOOM_TIME:
			queue_free()
	queue_redraw()

func _land():
	landed = true
	if get_tree().current_scene.get("round_over"):
		return
	for n in get_tree().get_nodes_in_group("rogue"):
		if n.is_queued_for_deletion() or n.get("team") == team:
			continue
		if n.global_position.distance_to(target) <= radius + BODY_RADIUS:
			var mult = Element.get_multiplier(element, n.element)
			n.take_damage(damage * mult, mult)

func _draw():
	var col = Element.get_color(element)
	var local_target = to_local(target)
	if not landed:
		draw_circle(local_target, radius, Color(col, 0.15))
		draw_arc(local_target, radius, 0, TAU, 40, Color(col, 0.8), 3.0)
		draw_arc(local_target, radius * t, 0, TAU, 40, Color(col, 0.5), 2.0)
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(0, -sin(PI * t) * ARC_HEIGHT), 18.0, col)
	else:
		var k = boom_t / BOOM_TIME
		draw_circle(Vector2.ZERO, radius * (0.6 + 0.4 * k), Color(col, 0.5 * (1.0 - k)))
