extends CharacterBody2D

const PROJECTILE = preload("res://projectile.tscn")
const THROWN = preload("res://thrown_projectile.tscn")

@export var stats: RogueStats
@export var aim_error_degrees: float = 6.0
@export var team: String = "red"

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
var attack_type: int
var splash_radius: float 
var flight_time: float

var health: float
var ammo: int
var reload_progress := 0.0
var cooldown_left := 0.0
var strafe_dir := 1.0
var strafe_timer := 0.0
var preferred_distance := 450.0
var shoot_range := 700.0

@onready var bar = $ProgressBar
@onready var label = $DamageLabel
@onready var rect = $ColorRect

func _ready():
	add_to_group("rogue")
	add_to_group("fighter")
	queue_redraw()
	if stats == null:
		stats = RogueStats.new()
	element = stats.element
	max_health = stats.max_health
	speed = stats.speed
	damage = stats.damage
	max_ammo = stats.max_ammo
	reload_time = stats.reload_time
	shot_cooldown = stats.shot_cooldown
	projectile_speed = stats.projectile_speed
	projectile_range = stats.projectile_range
	projectile_scale = stats.projectile_scale
	preferred_distance = projectile_range * 0.7
	shoot_range = projectile_range * 0.9
	attack_type = stats.attack_type 
	splash_radius = stats.splash_radius 
	flight_time = stats.flight_time
	health = max_health
	ammo = max_ammo
	bar.max_value = max_health
	bar.value = health
	rect.color = Element.get_color(element)
	label.text = ""

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		velocity = Vector2.ZERO
		return

	var target = Teams.nearest_enemy(self)
	if target == null:
		velocity = Vector2.ZERO
		return

	var to_target = target.global_position - global_position
	var dist = to_target.length()
	var dir_to = to_target.normalized()

	var move = Vector2.ZERO
	if dist > preferred_distance + 60.0:
		move += dir_to
	elif dist < preferred_distance - 60.0:
		move -= dir_to

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_dir = [-1.0, 1.0].pick_random()
		strafe_timer = randf_range(0.8, 2.0)
	move += dir_to.orthogonal() * strafe_dir * 0.6
	
	if not Arena.BOUNDS.grow(-160.0).has_point(global_position):
		move += (Arena.BOUNDS.get_center() - global_position).normalized() * 1.2

	velocity = move.normalized() * speed
	move_and_slide()
	global_position = Arena.clamp_pos(global_position)

	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if ammo < max_ammo:
		reload_progress += delta
		if reload_progress >= reload_time:
			ammo += 1
			reload_progress = 0.0
	else:
		reload_progress = 0.0

	if cooldown_left <= 0.0 and ammo > 0 and dist <= shoot_range:
		ammo -= 1
		cooldown_left = shot_cooldown + randf_range(0.1, 0.5)
		if attack_type == RogueStats.AttackType.THROWN:
			throw_at(target)
		else:
			shoot(dir_to)
		
func _draw():
	draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, Color.DODGER_BLUE if team == "blue" else Color.RED, 4.0)

func shoot(dir: Vector2):
	var p = PROJECTILE.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = team
	p.damage = damage
	p.speed = projectile_speed
	p.lifetime = projectile_range / projectile_speed
	p.scale = Vector2.ONE * projectile_scale
	p.direction = dir.rotated(deg_to_rad(randf_range(-aim_error_degrees, aim_error_degrees)))
	get_tree().current_scene.add_child(p)
	
func throw_at(target: Node2D):
	var v = target.get("velocity")
	if v == null:
		v = Vector2.ZERO
	var point: Vector2 = target.global_position + v * flight_time * 0.5
	point += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 40.0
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

func take_damage(amount: float, multiplier: float = 1.0):
	health -= amount
	bar.value = health
	label.text = "-%d  x%.2f" % [int(round(amount)), multiplier]
	if multiplier > 1.0:
		label.modulate = Color.LIME_GREEN
	elif multiplier < 1.0:
		label.modulate = Color.ORANGE_RED
	else:
		label.modulate = Color.WHITE
	if health <= 0:
		queue_free()
