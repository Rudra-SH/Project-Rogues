extends Node2D

@onready var message: Label = $HUD/MessageLabel
@onready var restart_button: Button = $HUD/RestartButton

var round_over := false

func _ready():
	restart_button.visible = false
	restart_button.pressed.connect(_on_restart_pressed)
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.died.connect(_on_player_died)
	_start_round()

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
	if get_tree().get_nodes_in_group("bot").is_empty():
		_end_round("YOU WIN!")

func _on_player_died():
	if not round_over:
		_end_round("YOU LOSE")

func _end_round(text: String):
	round_over = true
	message.text = text
	restart_button.visible = true

func _on_restart_pressed():
	get_tree().reload_current_scene()
