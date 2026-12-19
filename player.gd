extends CharacterBody2D

const SPEED = 500.0
#@export var projectile_scene: PackedScene
@export var element: Element.Type = Element.Type.WATER
@export var max_health: float = 100.0
@export var max_ammo: int = 3
@export var reload_time: float = 1.5
@export var shot_cooldown: float = 0.25
@export var damage: float = 10.0
const PROJECTILE = preload("res://projectile.tscn")
var health: float
var ammo: int
var reload_progress: float = 0.0
var cooldown_left: float = 0.0

@onready var bar = $ProgressBar
@onready var label = $DamageLabel

func _ready():
	add_to_group("player")
	health = max_health
	bar.max_value = max_health
	bar.value = health
	label.text = ""
	$ColorRect.color = Element.get_color(element)
	ammo = max_ammo

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var idx = event.keycode - KEY_1
		if idx >= 0 and idx < 6:
			element = idx as Element.Type
			$ColorRect.color = Element.get_color(element)

func _physics_process(delta):
	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	cooldown_left = maxf(cooldown_left - delta, 0.0)

	if ammo < max_ammo:
		reload_progress += delta
		if reload_progress >= reload_time:
			ammo += 1
			reload_progress = 0.0
	else:
		reload_progress = 0.0

	if Input.is_action_just_pressed("shoot"):
		try_shoot()

	queue_redraw()

func try_shoot():
	if cooldown_left > 0.0 or ammo <= 0:
		return
	ammo -= 1
	cooldown_left = shot_cooldown
	shoot()

func shoot():
	var p = PROJECTILE.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = "player"
	p.direction = (get_global_mouse_position() - global_position).normalized()
	p.damage = damage
	get_tree().current_scene.add_child(p)

func _draw():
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

func take_damage(amount: float, multiplier: float = 1.0):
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
		get_tree().call_deferred("reload_current_scene")
