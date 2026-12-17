extends CharacterBody2D

const SPEED = 500.0
@export var projectile_scene: PackedScene

func _physics_process(_delta):
	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()

	if Input.is_action_just_pressed("shoot"):
		shoot()

func shoot():
	var p = projectile_scene.instantiate()
	p.global_position = global_position
	p.direction = (get_global_mouse_position() - global_position).normalized()
	get_tree().current_scene.add_child(p)
