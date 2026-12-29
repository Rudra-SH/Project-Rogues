extends Area2D

var speed: float = 1000.0
var direction = Vector2.RIGHT
var damage: float = 10.0
var element: Element.Type = Element.Type.WATER
var team: String = "player"
var lifetime: float = 1.5
var neutral_out := false

var pierce := false
var status_kind := ""
var status_time := 0.0
var status_amount := 0.0

func _ready():
	$ColorRect.color = Element.get_color(element)
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	if body.is_in_group("wall"):
		queue_free()
		return
	if get_tree().current_scene.get("round_over"):
		return
	if body.get("team") == team:
		return
	if body.has_method("take_damage"):
		var mult = Element.resolve(Element.get_multiplier(element, body.element), neutral_out, body)
		body.take_damage(damage * mult, mult)
		if status_kind != "" and body.has_method("apply_status"):
			body.apply_status(status_kind, status_time, status_amount)
		if not pierce:
			queue_free()
