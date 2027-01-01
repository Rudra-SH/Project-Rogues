extends StaticBody2D

@export var element: Element.Type = Element.Type.FIRE
@export var max_health: float = 100.0
@export var shoots: bool = false
@export var fire_interval: float = 1.5
@export var team: String = "red"

const PROJECTILE = preload("res://scenes/combat/projectile.tscn")
var health: float

@onready var bar = $ProgressBar
@onready var label = $DamageLabel
@onready var rect = $ColorRect

func _ready():
	add_to_group("rogue")
	health = max_health
	bar.max_value = max_health
	bar.value = health
	rect.color = Element.get_color(element)
	label.text = ""
	if shoots:
		var t = Timer.new()
		t.wait_time = fire_interval
		t.autostart = true
		t.timeout.connect(shoot)
		add_child(t)

func shoot():
	if get_tree().current_scene.get("round_over"):
		return
	var target = Teams.nearest_enemy(self, "fighter")
	if target == null:
		return
	var p = PROJECTILE.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = team
	p.damage = 8.0
	p.speed = 500.0
	p.direction = (target.global_position - global_position).normalized()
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
