extends Node2D

const RADIUS := 130.0

var team := "blue"
var progress := {}

func _ready():
	add_to_group("altar")

func channel_time(carried: int) -> float:
	var overtime = get_tree().current_scene.get("overtime")
	var base := 0.6 if overtime else 1.0
	var per := 0.3 if overtime else 0.4
	return base + per * carried

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		return
	var seen := {}
	for f in get_tree().get_nodes_in_group("fighter"):
		if f.is_queued_for_deletion() or f.get("team") != team:
			continue
		var id: int = f.get_instance_id()
		seen[id] = true
		var carried: int = f.get("relics")
		var inside: bool = f.global_position.distance_to(global_position) <= RADIUS
		var interrupted: bool = Time.get_ticks_msec() < int(f.get("interrupt_until_ms"))
		if inside and carried > 0 and not interrupted:
			progress[id] = float(progress.get(id, 0.0)) + delta
			if progress[id] >= channel_time(carried):
				progress.erase(id)
				f.set("relics", 0)
				f.queue_redraw()
				get_tree().current_scene.add_score(team, carried)
		else:
			progress.erase(id)
	for id in progress.keys():
		if not seen.has(id):
			progress.erase(id)

func _process(_delta):
	queue_redraw()

func _draw():
	var col := Color.DODGER_BLUE if team == "blue" else Color.RED
	draw_circle(Vector2.ZERO, RADIUS, Color(col, 0.12))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 64, Color(col, 0.7), 4.0)
	for id in progress.keys():
		var f = instance_from_id(id)
		if f == null or not is_instance_valid(f):
			continue
		var carried := int(f.get("relics"))
		var frac: float = float(progress[id]) / channel_time(carried)
		draw_arc(to_local(f.global_position), 52.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, col, 7.0)
