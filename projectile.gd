extends Area2D

const SPEED = 1000.0
var direction = Vector2.RIGHT

func _ready():
	await get_tree().create_timer(1.5).timeout
	queue_free()

func _physics_process(delta):
	position += direction * SPEED * delta
