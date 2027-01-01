extends Node2D

const RELIC_SCENE = preload("res://scenes/objectives/relic.tscn")
const ALTAR_SCENE = preload("res://scenes/objectives/altar.tscn")
const RELIC_SPOTS = [Vector2(480, 900), Vector2(1440, 900), Vector2(480, 1500), Vector2(1440, 1500), Vector2(960, 900), Vector2(960, 1500)]
const ALTAR_X := 960.0
const ALTAR_Y_BLUE = [1750.0, 1200.0, 650.0]
const ALTAR_Y_RED = [650.0, 1200.0, 1750.0]
const ALTAR_NAMES = ["HOME", "CENTER", "AWAY"]
const PHASE_ORDER = [0, 1, 2, 1]
const PHASE_TIME := 30.0
const WARN_TIME := 8.0
const OVERTIME_MAX := 45.0
const TELEGRAPH_TIME := 1.5

@export var rules: ModeRules

const WALL_SCENE = preload("res://scenes/world/wall.tscn")
const WALLS = [
	[Vector2(600, 1050), Vector2(260, 60)],
	[Vector2(1320, 1050), Vector2(260, 60)],
	[Vector2(600, 1350), Vector2(260, 60)],
	[Vector2(1320, 1350), Vector2(260, 60)],
	[Vector2(480, 700), Vector2(60, 300)],
	[Vector2(1440, 700), Vector2(60, 300)],
	[Vector2(480, 1700), Vector2(60, 300)],
	[Vector2(1440, 1700), Vector2(60, 300)],
]

const GRASS_SCENE = preload("res://scenes/world/grass.tscn")
const GRASS = [
	[Vector2(330, 1200), Vector2(200, 360)],
	[Vector2(1590, 1200), Vector2(200, 360)],
	[Vector2(690, 1650), Vector2(240, 200)],
	[Vector2(1230, 750), Vector2(240, 200)],
	[Vector2(1230, 1650), Vector2(240, 200)],
	[Vector2(690, 750), Vector2(240, 200)],
]

@onready var message: Label = $HUD/MessageLabel
@onready var restart_button: Button = $HUD/RestartButton
@onready var score_label: Label = $HUD/ScoreLabel
@onready var respawn_label: Label = $HUD/RespawnLabel
@onready var next_button: Button = $HUD/NextButton

var round_over := false
var overtime := false
var score := {"blue": 0, "red": 0}
var time_left := 180.0
var overtime_left := OVERTIME_MAX
var spawn_timer := 1.0
var last_spot := -1
var pending_left := 0.0
var pending_spot := Vector2.ZERO
var player: Node = null
var altars := {}
var phase_idx := 0
var phase_left := PHASE_TIME

const NAV_AGENT_RADIUS := 40.0
var nav_region: NavigationRegion2D

func _build_navigation():
	var poly := NavigationPolygon.new()
	poly.agent_radius = NAV_AGENT_RADIUS
	poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	poly.parsed_collision_mask = 1
	var b: Rect2 = Arena.BOUNDS
	poly.add_outline(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]))
	var source := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(poly, source, self)
	NavigationServer2D.bake_from_source_geometry_data(poly, source)
	print("nav polygons: ", poly.get_polygon_count())
	nav_region = NavigationRegion2D.new()
	nav_region.navigation_polygon = poly
	add_child(nav_region)

func _ready():
	if rules == null:
		rules = ModeRules.new()
	time_left = rules.match_time
	restart_button.visible = false
	restart_button.pressed.connect(_on_restart_pressed)
	next_button.visible = false
	next_button.pressed.connect(_on_next_pressed)
	player = get_tree().get_first_node_in_group("player")
	_spawn_walls()
	_spawn_grass()
	_build_navigation()
	if rules.relics_enabled:
		for t in ["blue", "red"]:
			var a = ALTAR_SCENE.instantiate()
			a.team = t
			add_child(a)
			altars[t] = a
		_apply_phase()
	_update_hud()
	_start_round()

func _draw():
	var b: Rect2 = Arena.BOUNDS
	draw_rect(b, Color(0.12, 0.13, 0.16))
	var step := 200.0
	var x := b.position.x
	while x <= b.end.x:
		draw_line(Vector2(x, b.position.y), Vector2(x, b.end.y), Color(1, 1, 1, 0.06), 2.0)
		x += step
	var y := b.position.y
	while y <= b.end.y:
		draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(1, 1, 1, 0.06), 2.0)
		y += step
	var zone_h := 360.0
	draw_rect(Rect2(b.position.x, b.end.y - zone_h, b.size.x, zone_h), Color(0.2, 0.5, 1.0, 0.10))
	draw_rect(Rect2(b.position.x, b.position.y, b.size.x, zone_h), Color(1.0, 0.3, 0.3, 0.10))
	draw_rect(b, Color(1, 1, 1, 0.3), false, 4.0)
	
	if pending_left > 0.0:
		var k := 1.0 - pending_left / TELEGRAPH_TIME
		draw_circle(pending_spot, 50.0 * k, Color(1, 0.85, 0.2, 0.25))
		draw_arc(pending_spot, 50.0, 0, TAU, 32, Color(1, 0.85, 0.2, 0.8), 3.0)
		
	if rules and rules.relics_enabled and not overtime and phase_left <= WARN_TIME:
		var nxt: int = PHASE_ORDER[(phase_idx + 1) % PHASE_ORDER.size()]
		var a := 0.3 + 0.5 * (1.0 - phase_left / WARN_TIME)
		draw_arc(Vector2(ALTAR_X, ALTAR_Y_BLUE[nxt]), 130.0, 0, TAU, 48, Color(Color.DODGER_BLUE, a), 4.0)
		draw_arc(Vector2(ALTAR_X, ALTAR_Y_RED[nxt]), 130.0, 0, TAU, 48, Color(Color.RED, a), 4.0)

func _start_round():
	get_tree().paused = true
	for text in ["3", "2", "1", "FIGHT!"]:
		message.text = text
		await get_tree().create_timer(0.8).timeout
	message.text = ""
	get_tree().paused = false

func _process(delta):
	if Input.is_action_just_pressed("reset"):
		get_tree().reload_current_scene()
	_update_hud()
	if round_over:
		return
	_tick_relic_spawner(delta)
	_tick_altars(delta)
	_tick_match(delta)
	if rules.win_by == ModeRules.WinBy.ELIMINATION:
		_check_elimination()

func _current_slot() -> int:
	if overtime:
		return 1
	return PHASE_ORDER[phase_idx % PHASE_ORDER.size()]

func _apply_phase():
	if altars.is_empty(): return
	var slot := _current_slot()
	altars["blue"].position = Vector2(ALTAR_X, ALTAR_Y_BLUE[slot])
	altars["red"].position = Vector2(ALTAR_X, ALTAR_Y_RED[slot])

func _tick_altars(delta):
	if overtime or altars.is_empty(): 
		return
	phase_left -= delta
	if phase_left <= WARN_TIME:
		queue_redraw()
	if phase_left <= 0.0:
		phase_idx += 1
		phase_left = PHASE_TIME
		_apply_phase()
		queue_redraw()

func _update_hud():
	var secs := int(ceil(time_left))
	var clock := "OVERTIME" if overtime else "%d:%02d" % [floori(secs / 60.0), secs % 60]
	if rules.win_by == ModeRules.WinBy.RELICS:
		var line2 := "Altars: CENTER (shared)"
		if not overtime:
			line2 = "Your altar: %s   (moves in %d)" % [ALTAR_NAMES[_current_slot()], int(ceil(phase_left))]
		score_label.text = "BLUE %d  -  %d RED     %s\n%s" % [score["blue"], score["red"], clock, line2]
	else:
		score_label.text = "BLUE %d alive  -  %d alive RED     %s" % [Teams.count_alive(get_tree(), "blue"), Teams.count_alive(get_tree(), "red"), clock]
	var player_dead: bool = player != null and is_instance_valid(player) and bool(player.get("dead"))
	if player_dead:
		var rl := float(player.get("respawn_left"))
		respawn_label.text = "Spectating" if is_inf(rl) else "Respawning in %d" % int(ceil(rl))
	else:
		respawn_label.text = ""
	next_button.visible = player_dead and rules.spectate_switch and Teams.count_alive(get_tree(), "blue") >= 2

func _on_next_pressed():
	if player != null and is_instance_valid(player):
		player.call("cycle_spectate")

func _tick_relic_spawner(delta):
	if not rules.relics_enabled: return
	var interval := 3.0 if overtime else 7.0
	var cap := 6 if overtime else 4
	if pending_left > 0.0:
		pending_left -= delta
		if pending_left <= 0.0:
			pending_left = 0.0
			var r = RELIC_SCENE.instantiate()
			r.position = pending_spot
			add_child(r)
			spawn_timer = interval
		queue_redraw()
		return
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	if get_tree().get_nodes_in_group("relic").size() >= cap:
		return
	var idx := randi() % RELIC_SPOTS.size()
	while idx == last_spot:
		idx = randi() % RELIC_SPOTS.size()
	last_spot = idx
	pending_spot = RELIC_SPOTS[idx]
	pending_left = TELEGRAPH_TIME

func _tick_match(delta):
	if not overtime:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			if rules.win_by == ModeRules.WinBy.ELIMINATION:
				_end_round_for(_tiebreak())
			elif score["blue"] != score["red"]:
				_end_round_for("blue" if score["blue"] > score["red"] else "red")
			else:
				_start_overtime()
	else:
		overtime_left -= delta
		if overtime_left <= 0.0:
			_end_round_for(_tiebreak())

func _start_overtime():
	overtime = true
	overtime_left = OVERTIME_MAX
	spawn_timer = 0.5
	_apply_phase()
	queue_redraw()
	message.text = "OVERTIME!"
	await get_tree().create_timer(1.5).timeout
	if not round_over:
		message.text = ""

func _tiebreak() -> String:
	var carried := {"blue": 0, "red": 0}
	var hp := {"blue": 0.0, "red": 0.0}
	for n in get_tree().get_nodes_in_group("fighter"):
		var t: String = n.get("team")
		carried[t] += int(n.get("relics"))
		hp[t] += float(n.get("health"))
	if carried["blue"] != carried["red"]:
		return "blue" if carried["blue"] > carried["red"] else "red"
	if not is_equal_approx(hp["blue"], hp["red"]):
		return "blue" if hp["blue"] > hp["red"] else "red"
	return ["blue", "red"].pick_random()

func add_score(team: String, n: int):
	if round_over:
		return
	score[team] += n
	if score[team] >= rules.win_score or overtime:
		_end_round_for(team)

func _end_round_for(winner: String):
	_end_round("YOU WIN!" if winner == "blue" else "YOU LOSE")

func _end_round(text: String):
	round_over = true
	message.text = text
	restart_button.visible = true

func _on_restart_pressed():
	get_tree().reload_current_scene()
	
func _spawn_walls():
	for w in WALLS:
		var node = WALL_SCENE.instantiate()
		node.position = w[0]
		node.size = w[1]
		add_child(node)
		move_child(node, 0)
		
func _spawn_grass():
	for g in GRASS:
		var node = GRASS_SCENE.instantiate()
		node.position = g[0]
		node.size = g[1]
		add_child(node)
		move_child(node, 0)

func _check_elimination():
	if Teams.count_alive(get_tree(), "red") == 0:
		_end_round_for("blue")
	elif Teams.count_alive(get_tree(), "blue") == 0:
		_end_round_for("red")

func respawn_delay() -> float:
	return rules.respawn_time if rules.respawn_time > 0.0 else INF

func protect_delay() -> float:
	return rules.protect_time
