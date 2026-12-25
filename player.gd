extends CharacterBody2D

signal died

@export var projectile_scene: PackedScene
@export var stats: RogueStats
@export var roster: Array[RogueStats] = []

const THROWN = preload("res://thrown_projectile.tscn")
const MIN_THROW_RANGE := 120.0

var attack_type: int
var splash_radius: float
var flight_time: float
var element: Element.Type
var max_health: float
var speed: float
var damage: float
var max_ammo: int
var reload_time: float
var shot_cooldown: float
var projectile_speed: float
var projectile_range: float
var projectile_scale: float

var health: float
var ammo: int
var reload_progress := 0.0
var cooldown_left := 0.0
var dead := false
var facing := Vector2.UP
var joystick = null
var aim_button = null

var team := "blue"

@onready var bar = $ProgressBar
@onready var label = $DamageLabel

func _ready():
	add_to_group("player")
	add_to_group("rogue")
	add_to_group("fighter")
	if stats == null:
		stats = RogueStats.new()
	apply_stats(stats)
	label.text = ""
	_find_ui.call_deferred()

func apply_stats(s: RogueStats):
	stats = s
	element = s.element
	max_health = s.max_health
	speed = s.speed
	damage = s.damage
	max_ammo = s.max_ammo
	reload_time = s.reload_time
	shot_cooldown = s.shot_cooldown
	projectile_speed = s.projectile_speed
	projectile_range = s.projectile_range
	projectile_scale = s.projectile_scale
	health = max_health
	bar.max_value = max_health
	bar.value = health
	ammo = max_ammo
	reload_progress = 0.0
	$ColorRect.color = Element.get_color(element)
	attack_type = s.attack_type
	splash_radius = s.splash_radius
	flight_time = s.flight_time

func _find_ui():
	joystick = get_tree().get_first_node_in_group("joystick")
	aim_button = get_tree().get_first_node_in_group("aim_button")
	if aim_button:
		aim_button.fired.connect(_on_aim_fired)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var idx = event.keycode - KEY_1
		if idx >= 0 and idx < roster.size():
			apply_stats(roster[idx])

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		velocity = Vector2.ZERO
		queue_redraw()
		return

	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if joystick and joystick.output != Vector2.ZERO:
		dir = joystick.output.normalized()
	velocity = dir * speed
	move_and_slide()
	global_position = Arena.clamp_pos(global_position)
	if dir != Vector2.ZERO:
		facing = dir.normalized()

	cooldown_left = maxf(cooldown_left - delta, 0.0)

	if ammo < max_ammo:
		reload_progress += delta
		if reload_progress >= reload_time:
			ammo += 1
			reload_progress = 0.0
	else:
		reload_progress = 0.0

	if Input.is_action_just_pressed("shoot"):
		if attack_type == RogueStats.AttackType.THROWN:
			try_throw(get_global_mouse_position())
		else:
			try_shoot((get_global_mouse_position() - global_position).normalized())

	queue_redraw()

func _on_aim_fired(dir: Vector2, strength: float):
	if attack_type == RogueStats.AttackType.THROWN:
		var point: Vector2
		if dir == Vector2.ZERO:
			point = auto_aim_point()
		else:
			point = global_position + dir * lerpf(MIN_THROW_RANGE, projectile_range, strength)
		try_throw(point)
	else:
		if dir == Vector2.ZERO:
			dir = auto_aim_direction()
		try_shoot(dir)

func find_target() -> Node2D:
	var view: Rect2 = get_viewport_transform().affine_inverse() * get_viewport_rect()
	var best: Node2D = null
	var best_dist := projectile_range
	for n in get_tree().get_nodes_in_group("rogue"):
		if n == self or n.is_queued_for_deletion() or n.get("team") == team:
			continue
		if not view.has_point(n.global_position):
			continue
		var d := global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	return best

func auto_aim_direction() -> Vector2:
	var t = find_target()
	if t:
		return (t.global_position - global_position).normalized()
	return facing

func auto_aim_point() -> Vector2:
	var t = find_target()
	if t:
		return t.global_position
	return global_position + facing * projectile_range * 0.7
	
func try_throw(point: Vector2):
	if dead or get_tree().current_scene.get("round_over") or cooldown_left > 0.0 or ammo <= 0:
		return
	ammo -= 1
	cooldown_left = shot_cooldown
	var to = point - global_position
	if to.length() > projectile_range:
		point = global_position + to.normalized() * projectile_range
	var th = THROWN.instantiate()
	th.global_position = global_position
	th.target = point
	th.element = element
	th.team = team
	th.damage = damage
	th.radius = splash_radius
	th.flight_time = flight_time
	get_tree().current_scene.add_child(th)

func try_shoot(direction: Vector2):
	if dead or get_tree().current_scene.get("round_over") or cooldown_left > 0.0 or ammo <= 0:
		return
	ammo -= 1
	cooldown_left = shot_cooldown
	shoot(direction)

func shoot(direction: Vector2):
	var p = projectile_scene.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = team
	p.direction = direction
	p.damage = damage
	p.speed = projectile_speed
	p.lifetime = projectile_range / projectile_speed
	p.scale = Vector2.ONE * projectile_scale
	get_tree().current_scene.add_child(p)

func _draw():
	draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, Color.DODGER_BLUE if team == "blue" else Color.RED, 4.0)
	if aim_button and aim_button.aiming:
		if attack_type == RogueStats.AttackType.THROWN:
			var dist = lerpf(MIN_THROW_RANGE, projectile_range, aim_button.aim_strength)
			var p = aim_button.aim_dir * dist
			draw_circle(p, splash_radius, Color(1, 1, 1, 0.12))
			draw_arc(p, splash_radius, 0, TAU, 40, Color(1, 1, 1, 0.7), 4.0)
		else:
			var width = 24.0 * projectile_scale
			draw_line(Vector2.ZERO, aim_button.aim_dir * projectile_range, Color(1, 1, 1, 0.3), width)
	var total_width = 64.0
	var gap = 4.0
	var bar_w = (total_width - gap * (max_ammo - 1)) / max_ammo
	for i in max_ammo:
		var x = -total_width / 2.0 + i * (bar_w + gap)
		draw_rect(Rect2(x, 42, bar_w, 6), Color(0.15, 0.15, 0.15))
		if i < ammo:
			draw_rect(Rect2(x, 42, bar_w, 6), Color.WHITE)
		elif i == ammo:
			var fill = clampf(reload_progress / reload_time, 0.0, 1.0)
			draw_rect(Rect2(x, 42, bar_w * fill, 6), Color.GRAY)

func _die():
	dead = true
	remove_from_group("player")
	remove_from_group("rogue")
	remove_from_group("fighter")
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	set_physics_process(false)
	died.emit()

func take_damage(amount: float, multiplier: float = 1.0):
	if dead:
		return
	health -= amount
	bar.value = health
	label.text = "-%d  x%.2f" % [int(round(amount)), multiplier]
	if multiplier > 1.0:
		label.modulate = Color.ORANGE_RED
	elif multiplier < 1.0:
		label.modulate = Color.LIME_GREEN
	else:
		label.modulate = Color.WHITE
	if health <= 0:
		_die()
