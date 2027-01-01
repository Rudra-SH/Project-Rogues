extends Area2D

var pickup_delay := 0.0
var age := 0.0

func _ready():
	add_to_group("relic")
	z_index = 1

func _physics_process(delta):
	pickup_delay = maxf(pickup_delay - delta, 0.0)
	age += delta
	queue_redraw()
	if pickup_delay > 0.0 or get_tree().current_scene.get("round_over"):
		return
	for body in get_overlapping_bodies():
		if body.is_queued_for_deletion() or not body.is_in_group("fighter"):
			continue
		var n: int = body.get("relics")
		if n >= Relics.MAX_CARRY:
			continue
		body.set("relics", n + 1)
		body.queue_redraw()
		queue_free()
		return

func _draw():
	var s := 1.0 + 0.1 * sin(age * 4.0)
	var pts := PackedVector2Array([Vector2(0, -26) * s, Vector2(18, 0) * s, Vector2(0, 26) * s, Vector2(-18, 0) * s])
	draw_colored_polygon(pts, Color.GOLD)
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.8), 2.0)
