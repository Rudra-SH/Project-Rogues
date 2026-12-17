extends Area2D

const SPEED = 1000.0
var direction = Vector2.RIGHT
var damage: float = 10.0

func _ready():
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(1.5).timeout
	queue_free()

func _physics_process(delta):
	position += direction * SPEED * delta

func _on_body_entered(body):
	if body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
