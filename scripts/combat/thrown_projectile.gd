class_name ThrownProjectile
extends Node2D

const BODY_RADIUS := 24.0
const BOOM_TIME := 0.3
const WARN_TIME := 0.35

var target := Vector2.ZERO
var element: Element.Type = Element.Type.JUNGLE
var team := "blue"
var damage := 15.0
var radius := 110.0
var flight_time := 0.9
var arc_height := 140.0
var neutral_out := false

var start := Vector2.ZERO
var t := 0.0
var landed := false
var boom_t := 0.0

var pierce := false
var status_kind := ""
var status_time := 0.0
var status_amount := 0.0

static func spawn(thrower: Node2D, point: Vector2, s: RogueStats, team_name: String) -> void:
	var to: Vector2 = point - thrower.global_position
	if to.length() > s.projectile_range:
		point = thrower.global_position + to.normalized() * s.projectile_range
	var dist: float = thrower.global_position.distance_to(point)
	var th = load("res://scenes/combat/thrown_projectile.tscn").instantiate()
	th.global_position = thrower.global_position
	th.target = point
	th.element = s.element
	th.team = team_name
	th.damage = s.damage
	th.radius = s.splash_radius
	th.arc_height = s.arc_height
	if s.throw_style == RogueStats.ThrowStyle.BOWL:
		th.flight_time = maxf(dist / s.throw_speed, 0.2)
	else:
		th.flight_time = s.flight_time
	th.neutral_out = Time.get_ticks_msec() < int(thrower.get("overdrive_until_ms"))
	thrower.get_tree().current_scene.add_child(th)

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
			var mult = Element.resolve(Element.get_multiplier(element, n.element), neutral_out, n)
			n.take_damage(damage * mult, mult)
			if status_kind != "" and n.has_method("apply_status"):
				n.apply_status(status_kind, status_time, status_amount)

func _draw():
	var col = Element.get_color(element)
	if not landed:
		var height := sin(PI * t)
		var seconds_left := flight_time * (1.0 - t)
		if WARN_TIME > 0.0 and seconds_left <= WARN_TIME:
			var a := 1.0 - seconds_left / WARN_TIME
			var local_target := to_local(target)
			draw_circle(local_target, radius, Color(col, 0.12 * a))
			draw_arc(local_target, radius, 0, TAU, 40, Color(col, 0.7 * a), 3.0)
		draw_circle(Vector2.ZERO, 22.0 - 12.0 * height, Color(0, 0, 0, 0.35 - 0.2 * height))
		draw_circle(Vector2(0, -height * arc_height), 14.0 + 10.0 * height, col)
	else:
		var k := boom_t / BOOM_TIME
		draw_circle(Vector2.ZERO, radius * (0.6 + 0.4 * k), Color(col, 0.5 * (1.0 - k)))
