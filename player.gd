extends CharacterBody2D

const SPEED = 500.0
@export var projectile_scene: PackedScene
@export var element: Element.Type = Element.Type.WATER
@export var max_health: float = 100.0
var health: float

@onready var bar = $ProgressBar
@onready var label = $DamageLabel

func _ready():
	add_to_group("player")
	health = max_health
	bar.max_value = max_health
	bar.value = health
	label.text = ""
	$ColorRect.color = Element.get_color(element)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var idx = event.keycode - KEY_1
		if idx >= 0 and idx < 6:
			element = idx as Element.Type
			$ColorRect.color = Element.get_color(element)

func _physics_process(_delta):
	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	if Input.is_action_just_pressed("shoot"):
		shoot()

func shoot():
	var p = projectile_scene.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = "player"
	p.direction = (get_global_mouse_position() - global_position).normalized()
	get_tree().current_scene.add_child(p)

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
