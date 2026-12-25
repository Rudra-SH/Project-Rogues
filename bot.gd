extends CharacterBody2D

const PROJECTILE = preload("res://projectile.tscn")

@export var element: Element.Type = Element.Type.FIRE
@export var max_health: float = 100.0
@export var speed: float = 280.0
@export var preferred_distance: float = 450.0
@export var shoot_range: float = 700.0
@export var fire_interval: float = 1.2
@export var damage: float = 8.0
@export var projectile_speed: float = 600.0
@export var aim_error_degrees: float = 6.0

var health: float
var strafe_dir: float = 1.0
var strafe_timer: float = 0.0
var fire_timer: float = 0.0

@onready var bar = $ProgressBar
@onready var label = $DamageLabel
@onready var rect = $ColorRect

func _ready():
	add_to_group("enemy")
	add_to_group("bot")
	health = max_health
	bar.max_value = max_health
	bar.value = health
	rect.color = Element.get_color(element)
	label.text = ""
	fire_timer = fire_interval

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		velocity = Vector2.ZERO
		return
	var target = get_tree().get_first_node_in_group("player")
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

	velocity = move.normalized() * speed
	move_and_slide()

	fire_timer -= delta
	if fire_timer <= 0.0 and dist <= shoot_range:
		fire_timer = fire_interval
		shoot(dir_to)

func shoot(dir: Vector2):
	var p = PROJECTILE.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = "enemy"
	p.damage = damage
	p.speed = projectile_speed
	p.direction = dir.rotated(deg_to_rad(randf_range(-aim_error_degrees, aim_error_degrees)))
	get_tree().current_scene.add_child(p)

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
