extends StaticBody2D

@export var max_health: float = 100.0
var health: float

@onready var bar = $ProgressBar

func _ready():
	health = max_health
	bar.max_value = max_health
	bar.value = health

func take_damage(amount: float):
	health -= amount
	bar.value = health
	if health <= 0:
		queue_free()
