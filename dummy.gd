extends StaticBody2D

@export var element: Element.Type = Element.Type.FIRE
@export var max_health: float = 100.0
var health: float

@onready var bar = $ProgressBar
@onready var label = $DamageLabel
@onready var rect = $ColorRect

func _ready():
	health = max_health
	bar.max_value = max_health
	bar.value = health
	rect.color = Element.get_color(element)
	label.text = ""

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
