extends Node2D

@onready var message: Label = $HUD/MessageLabel
@onready var restart_button: Button = $HUD/RestartButton

var round_over := false

func _ready():
	restart_button.visible = false
	restart_button.pressed.connect(_on_restart_pressed)
	_start_round()
	
func _draw():
	var b: Rect2 = Arena.BOUNDS
	draw_rect(b, Color(0.12, 0.13, 0.16))
	var step := 200.0
	var x := b.position.x
	while x <= b.end.x:
		draw_line(Vector2(x, b.position.y), Vector2(x, b.end.y), Color(1, 1, 1, 0.06), 2.0)
		x += step
	var y := b.position.y
	while y <= b.end.y:
		draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(1, 1, 1, 0.06), 2.0)
		y += step
	var zone_h := 360.0
	draw_rect(Rect2(b.position.x, b.end.y - zone_h, b.size.x, zone_h), Color(0.2, 0.5, 1.0, 0.10))
	draw_rect(Rect2(b.position.x, b.position.y, b.size.x, zone_h), Color(1.0, 0.3, 0.3, 0.10))
	draw_rect(b, Color(1, 1, 1, 0.3), false, 4.0)

func _start_round():
	get_tree().paused = true
	for text in ["3", "2", "1", "FIGHT!"]:
		message.text = text
		await get_tree().create_timer(0.8).timeout
	message.text = ""
	get_tree().paused = false

func _process(_delta):
	if Input.is_action_just_pressed("reset"):
		get_tree().reload_current_scene()
	if round_over:
		return
	if Teams.count_alive(get_tree(), "red") == 0:
		_end_round("YOU WIN!")
	elif Teams.count_alive(get_tree(), "blue") == 0:
		_end_round("YOU LOSE")

func _end_round(text: String):
	round_over = true
	message.text = text
	restart_button.visible = true

func _on_restart_pressed():
	get_tree().reload_current_scene()
