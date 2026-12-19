extends CharacterBody2D

const SPEED = 500.0
@export var projectile_scene: PackedScene
@export var element: Element.Type = Element.Type.WATER
@export var max_health: float = 100.0
@export var max_ammo: int = 3
@export var reload_time: float = 1.5
@export var shot_cooldown: float = 0.25
@export var damage: float = 10.0
var health: float
var slots: Array[float] = []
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
	for i in max_ammo:
		slots.append(0.0)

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
	for i in slots.size():
		if slots[i] > 0.0:
			slots[i] = maxf(slots[i] - delta, 0.0)

	if Input.is_action_just_pressed("shoot"):
		try_shoot()

	queue_redraw()


func try_shoot():
	if cooldown_left > 0.0:
		return
	for i in range(slots.size() - 1, -1, -1):
		if slots[i] <= 0.0:
			slots[i] = reload_time
			cooldown_left = shot_cooldown
			shoot()
			return

func shoot():
	var p = projectile_scene.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = "player"
	p.direction = (get_global_mouse_position() - global_position).normalized()
	p.damage = damage
	get_tree().current_scene.add_child(p)

func _draw():
	var total_width = 64.0
	var gap = 4.0
	var count = slots.size()
	var bar_w = (total_width - gap * (count - 1)) / count
	for i in count:
		var x = -total_width / 2.0 + i * (bar_w + gap)
		draw_rect(Rect2(x, 42, bar_w, 6), Color(0.15, 0.15, 0.15))
		var fill = 1.0 - clampf(slots[i] / reload_time, 0.0, 1.0)
		var c = Color.WHITE if fill >= 1.0 else Color.GRAY
		draw_rect(Rect2(x, 42, bar_w * fill, 6), c)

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
