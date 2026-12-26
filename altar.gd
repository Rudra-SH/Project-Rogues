extends Node2D

const RADIUS := 130.0
const HIT_WINDOW_MS := 250

var progress := {}

func _ready():
	add_to_group("altar")

func channel_time() -> float:
	return 1.0 if get_tree().current_scene.get("overtime") else 1.5

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		return
	var need := channel_time()
	for f in get_tree().get_nodes_in_group("fighter"):
		if f.is_queued_for_deletion():
			continue
		var id: int = f.get_instance_id()
		var inside: bool = f.global_position.distance_to(global_position) <= RADIUS
		var carried: int = f.get("relics")
		var hit_recently: bool = Time.get_ticks_msec() - int(f.get("last_damage_ms")) < HIT_WINDOW_MS
		if inside and carried > 0 and not hit_recently:
			progress[id] = float(progress.get(id, 0.0)) + delta
			if progress[id] >= need:
				progress.erase(id)
				f.set("relics", 0)
				f.queue_redraw()
				get_tree().current_scene.add_score(f.get("team"), carried)
		else:
			progress.erase(id)

func _process(_delta):
	queue_redraw()

func _draw():
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 0.85, 0.2, 0.10))
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 64, Color(1, 0.85, 0.2, 0.6), 4.0)
	var need := channel_time()
	for id in progress.keys():
		var f = instance_from_id(id)
		if f == null or not is_instance_valid(f):
			continue
		var frac: float = float(progress[id]) / need
		var col := Color.DODGER_BLUE if f.get("team") == "blue" else Color.RED
		draw_arc(to_local(f.global_position), 52.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, col, 7.0)
