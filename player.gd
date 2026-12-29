extends CharacterBody2D

signal died

@export var projectile_scene: PackedScene
@export var stats: RogueStats
@export var roster: Array[RogueStats] = []

var art_button = null
var art_cd_left := 0.0

var spawn_pos := Vector2.ZERO
var respawn_left := 0.0
var protect_left := 0.0
var last_damage_ms := -10000
var in_grass := false
var revealed_until_ms := 0

const MIN_THROW_RANGE := 120.0

var attack_type: int
var splash_radius: float
var flight_time: float
var element: Element.Type
var max_health: float
var speed: float
var damage: float
var max_ammo: int
var reload_time: float
var shot_cooldown: float
var projectile_speed: float
var projectile_range: float
var projectile_scale: float

var health: float
var ammo: int
var reload_progress := 0.0
var cooldown_left := 0.0
var dead := false
var facing := Vector2.UP
var joystick = null
var aim_button = null
var spectate_target: Node2D = null

const OD_DURATION_MS := 3000
const OD_ULT_LOCK_MS := 10000
var od_meter := 0.0
var overdrive_until_ms := 0
var ult_locked_until_ms := 0
var od_button = null

var team := "blue"

var relics := 0

@onready var bar = $ProgressBar
@onready var label = $DamageLabel

var interrupt_until_ms := 0

var slow_until_ms := 0
var slow_amount := 0.0
var root_until_ms := 0
var root_immune_until_ms := 0

func apply_status(kind: String, seconds: float, amount: float):
	if dead or protect_left > 0.0:
		return
	var now := Time.get_ticks_msec()
	var until := now + int(seconds * 1000.0)
	if kind == "slow":
		slow_until_ms = until
		slow_amount = amount
	elif kind == "root":
		if now < root_immune_until_ms:
			return
		root_until_ms = until
		root_immune_until_ms = until + 1500

func move_mult() -> float:
	var now := Time.get_ticks_msec()
	if now < root_until_ms:
		return 0.0
	if now < slow_until_ms:
		return 1.0 - slow_amount
	return 1.0
	
func _on_art_fired(dir: Vector2, strength: float):
	if dead or art_cd_left > 0.0 or stats.art_type == RogueStats.ArtType.NONE:
		return
	if get_tree().current_scene.get("round_over"):
		return
	match stats.art_type:
		RogueStats.ArtType.WAVE:
			if dir == Vector2.ZERO:
				dir = auto_aim_direction()
			ElementArt.cast_wave(self, dir, stats, team)
		RogueStats.ArtType.SNARE:
			var point: Vector2
			if dir == Vector2.ZERO:
				point = auto_aim_point()
			else:
				point = global_position + dir * lerpf(MIN_THROW_RANGE, stats.art_range, strength)
			ElementArt.cast_snare(self, point, stats, team)
	art_cd_left = stats.art_cooldown
	Stealth.reveal(self)

func interrupt_deposit(seconds: float):
	interrupt_until_ms = Time.get_ticks_msec() + int(seconds * 1000.0)

func cycle_spectate():
	var allies: Array = []
	for n in get_tree().get_nodes_in_group("fighter"):
		if n != self and n.get("team") == team and not n.is_queued_for_deletion():
			allies.append(n)
	if allies.is_empty():
		return
	var i := allies.find(spectate_target)
	spectate_target = allies[(i + 1) % allies.size()]
	
func overdrive_active() -> bool:
	return Time.get_ticks_msec() < overdrive_until_ms

func activate_overdrive():
	if dead or od_meter < 1.0 or overdrive_active():
		return
	if get_tree().current_scene.get("round_over"):
		return
	od_meter = 0.0
	overdrive_until_ms = Time.get_ticks_msec() + OD_DURATION_MS
	ult_locked_until_ms = overdrive_until_ms + OD_ULT_LOCK_MS

func _ready():
	add_to_group("player")
	add_to_group("rogue")
	add_to_group("fighter")
	spawn_pos = global_position
	if stats == null:
		stats = RogueStats.new()
	apply_stats(stats)
	label.text = ""
	_find_ui.call_deferred()

func apply_stats(s: RogueStats):
	stats = s
	element = s.element
	max_health = s.max_health
	speed = s.speed
	damage = s.damage
	max_ammo = s.max_ammo
	reload_time = s.reload_time
	shot_cooldown = s.shot_cooldown
	projectile_speed = s.projectile_speed
	projectile_range = s.projectile_range
	projectile_scale = s.projectile_scale
	health = max_health
	bar.max_value = max_health
	bar.value = health
	ammo = max_ammo
	reload_progress = 0.0
	$ColorRect.color = Element.get_color(element)
	attack_type = s.attack_type
	splash_radius = s.splash_radius
	flight_time = s.flight_time
	art_cd_left = 0.0
	if art_button:
		art_button.visible = s.art_type != RogueStats.ArtType.NONE
		art_button.tint = Element.get_color(element)

func _find_ui():
	joystick = get_tree().get_first_node_in_group("joystick")
	aim_button = get_tree().get_first_node_in_group("aim_button")
	if aim_button:
		aim_button.fired.connect(_on_aim_fired)
	od_button = get_tree().get_first_node_in_group("overdrive_button")
	if od_button:
		od_button.pressed.connect(activate_overdrive)
	art_button = get_tree().get_first_node_in_group("element_art_button")
	if art_button:
		art_button.fired.connect(_on_art_fired)
		art_button.visible = stats.art_type != RogueStats.ArtType.NONE
		art_button.tint = Element.get_color(element)
		
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var idx = event.keycode - KEY_1
		if idx >= 0 and idx < roster.size():
			apply_stats(roster[idx])
	
		if event.keycode == KEY_O:
			activate_overdrive()
		if event.keycode == KEY_P:
			od_meter = 1.0
		if event.keycode == KEY_E:
			var d := get_global_mouse_position() - global_position
			_on_art_fired(d.normalized(), clampf(d.length() / maxf(stats.art_range, 1.0), 0.0, 1.0))

func _physics_process(delta):
	if get_tree().current_scene.get("round_over"):
		velocity = Vector2.ZERO
		queue_redraw()
		return

	var dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if joystick and joystick.output != Vector2.ZERO:
		dir = joystick.output.normalized()
	velocity = dir * speed * move_mult()
	move_and_slide()
	in_grass = Stealth.in_grass(self)
	global_position = Arena.clamp_pos(global_position)
	if dir != Vector2.ZERO:
		facing = dir.normalized()

	cooldown_left = maxf(cooldown_left - delta, 0.0)

	if ammo < max_ammo:
		reload_progress += delta
		if reload_progress >= reload_time:
			ammo += 1
			reload_progress = 0.0
	else:
		reload_progress = 0.0

	if Input.is_action_just_pressed("shoot"):
		if attack_type == RogueStats.AttackType.THROWN:
			try_throw(get_global_mouse_position())
		else:
			try_shoot((get_global_mouse_position() - global_position).normalized())

	queue_redraw()

func _on_aim_fired(dir: Vector2, strength: float):
	if attack_type == RogueStats.AttackType.THROWN:
		var point: Vector2
		if dir == Vector2.ZERO:
			point = auto_aim_point()
		else:
			point = global_position + dir * lerpf(MIN_THROW_RANGE, projectile_range, strength)
		try_throw(point)
	else:
		if dir == Vector2.ZERO:
			dir = auto_aim_direction()
		try_shoot(dir)

func find_target(needs_los: bool) -> Node2D:
	var view: Rect2 = get_viewport_transform().affine_inverse() * get_viewport_rect()
	var best: Node2D = null
	var best_dist := projectile_range
	for n in get_tree().get_nodes_in_group("rogue"):
		if n == self or n.is_queued_for_deletion() or n.get("team") == team:
			continue
		if not view.has_point(n.global_position):
			continue
		if Stealth.is_hidden_from(n, team):
			continue
		if needs_los and not Stealth.line_clear(self, n.global_position):
			continue
		var d := global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	return best

func auto_aim_direction() -> Vector2:
	var t = find_target(true)
	if t:
		return (t.global_position - global_position).normalized()
	return facing

func auto_aim_point() -> Vector2:
	var t = find_target(false)
	if t:
		return t.global_position
	return global_position + facing * projectile_range * 0.7
		
func try_throw(point: Vector2):
	if dead or get_tree().current_scene.get("round_over") or cooldown_left > 0.0 or ammo <= 0:
		return
	ammo -= 1
	Stealth.reveal(self)
	cooldown_left = shot_cooldown
	ThrownProjectile.spawn(self, point, stats, team)

func try_shoot(direction: Vector2):
	if dead or get_tree().current_scene.get("round_over") or cooldown_left > 0.0 or ammo <= 0:
		return
	ammo -= 1
	Stealth.reveal(self)
	cooldown_left = shot_cooldown
	shoot(direction)

func shoot(direction: Vector2):
	var p = projectile_scene.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = team
	p.direction = direction
	p.damage = damage
	p.speed = projectile_speed
	p.lifetime = projectile_range / projectile_speed
	p.scale = Vector2.ONE * projectile_scale
	p.neutral_out = overdrive_active()
	get_tree().current_scene.add_child(p)

func _draw():
	draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, Color.DODGER_BLUE if team == "blue" else Color.RED, 4.0)
	if in_grass and Time.get_ticks_msec() < revealed_until_ms:
		draw_arc(Vector2.ZERO, 44.0, 0, TAU, 24, Color(1, 0.8, 0.2, 0.9), 3.0)
	if aim_button and aim_button.aiming:
		if attack_type == RogueStats.AttackType.THROWN:
			var dist = lerpf(MIN_THROW_RANGE, projectile_range, aim_button.aim_strength)
			var p: Vector2 = aim_button.aim_dir * dist
			draw_line(Vector2.ZERO, p, Color(1, 1, 1, 0.15), 2.0)
			var pts := PackedVector2Array()
			for i in 25:
				var k := i / 24.0
				pts.append(p * k + Vector2(0, -sin(PI * k) * stats.arc_height))
			draw_polyline(pts, Color(1, 1, 1, 0.6), 3.0)
			draw_circle(p, splash_radius, Color(1, 1, 1, 0.12))
			draw_arc(p, splash_radius, 0, TAU, 40, Color(1, 1, 1, 0.7), 4.0)
		else:
			var width = 24.0 * projectile_scale
			draw_line(Vector2.ZERO, aim_button.aim_dir * projectile_range, Color(1, 1, 1, 0.3), width)
	var total_width = 64.0
	var gap = 4.0
	var bar_w = (total_width - gap * (max_ammo - 1)) / max_ammo
	for i in max_ammo:
		var x = -total_width / 2.0 + i * (bar_w + gap)
		draw_rect(Rect2(x, 42, bar_w, 6), Color(0.15, 0.15, 0.15))
		if i < ammo:
			draw_rect(Rect2(x, 42, bar_w, 6), Color.WHITE)
		elif i == ammo:
			var fill = clampf(reload_progress / reload_time, 0.0, 1.0)
			draw_rect(Rect2(x, 42, bar_w * fill, 6), Color.GRAY)
	for i in relics:
		draw_circle(Vector2(-16.0 + i * 16.0, 62.0), 6.0, Color.GOLD)
		
	if overdrive_active():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 80.0)
		draw_arc(Vector2.ZERO, 58.0, 0, TAU, 32, Color(1, 0.6, 0.15, 0.5 + 0.4 * pulse), 5.0)
	if art_button and art_button.aiming and art_cd_left <= 0.0:
		var col := Color(Element.get_color(element), 0.35)
		if stats.art_type == RogueStats.ArtType.WAVE:
			draw_line(Vector2.ZERO, art_button.aim_dir * stats.art_range, col, 72.0)
		elif stats.art_type == RogueStats.ArtType.SNARE:
			var dist = lerpf(MIN_THROW_RANGE, stats.art_range, art_button.aim_strength)
			var p: Vector2 = art_button.aim_dir * dist
			var pts := PackedVector2Array()
			for i in 25:
				var k := i / 24.0
				pts.append(p * k + Vector2(0, -sin(PI * k) * stats.arc_height))
			draw_polyline(pts, Color(col, 0.8), 3.0)
			draw_circle(p, stats.art_radius, col)
			draw_arc(p, stats.art_radius, 0, TAU, 40, Color(1, 1, 1, 0.7), 4.0)

	_draw_status_icons()
	
func _draw_status_icons():
	var now := Time.get_ticks_msec()
	var x := 42.0
	var y := -51.0
	if now < root_until_ms:
		draw_circle(Vector2(x, y), 7.0, Color(0.4, 0.8, 0.3))
		draw_arc(Vector2(x, y), 7.0, 0, TAU, 6, Color.WHITE, 2.0)
		x += 18.0
	if now < slow_until_ms:
		draw_circle(Vector2(x, y), 7.0, Color(0.4, 0.7, 1.0))
		draw_line(Vector2(x - 4.0, y - 2.0), Vector2(x, y + 3.0), Color.WHITE, 2.0)
		draw_line(Vector2(x, y + 3.0), Vector2(x + 4.0, y - 2.0), Color.WHITE, 2.0)
		x += 18.0
		
	
func _die():
	dead = true
	Relics.drop(self, relics)
	relics = 0
	remove_from_group("player")
	remove_from_group("rogue")
	remove_from_group("fighter")
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	set_physics_process(false)
	$Camera2D.top_level = true
	$Camera2D.global_position = global_position
	respawn_left = get_tree().current_scene.respawn_delay()
	died.emit()

func _respawn():
	dead = false
	global_position = spawn_pos
	velocity = Vector2.ZERO
	apply_stats(stats)
	relics = 0
	cooldown_left = 0.0
	od_meter = 0.0
	overdrive_until_ms = 0
	slow_until_ms = 0
	root_until_ms = 0
	add_to_group("player")
	add_to_group("rogue")
	add_to_group("fighter")
	visible = true
	$CollisionShape2D.set_deferred("disabled", false)
	set_physics_process(true)
	$Camera2D.top_level = false
	$Camera2D.position = Vector2.ZERO
	protect_left = get_tree().current_scene.protect_delay()
	spectate_target = null
		
func _process(delta):
	if dead:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()
			return
		if not is_instance_valid(spectate_target) or spectate_target.is_queued_for_deletion():
			spectate_target = _find_ally()
		if spectate_target:
			$Camera2D.global_position = spectate_target.global_position
		return
	if protect_left > 0.0:
		protect_left = maxf(protect_left - delta, 0.0)
	_update_visuals()
	
	if not overdrive_active() and od_meter < 1.0 and not get_tree().current_scene.get("round_over"):
		od_meter = minf(od_meter + delta / stats.od_charge_time, 1.0)
	if od_button:
		od_button.meter = od_meter
		od_button.active = overdrive_active()
		od_button.queue_redraw()
		
	art_cd_left = maxf(art_cd_left - delta, 0.0)
	if art_button:
		art_button.cooldown_frac = art_cd_left / maxf(stats.art_cooldown, 0.01)
		art_button.cooldown_secs = art_cd_left
		art_button.queue_redraw()
			
func _find_ally() -> Node2D:
	for n in get_tree().get_nodes_in_group("fighter"):
		if n != self and n.get("team") == team and not n.is_queued_for_deletion():
			return n
	return null
	
func _update_visuals():
	var hidden := false
	if in_grass:
		if team == "blue":
			hidden = Time.get_ticks_msec() >= revealed_until_ms
		else:
			hidden = Stealth.is_hidden_from(self, "blue")
	var a := 1.0
	if hidden:
		a = 0.55 if team == "blue" else 0.0
	var flicker := 1.0
	if protect_left > 0.0:
		flicker = 0.35 if int(protect_left * 8.0) % 2 == 0 else 1.0
	modulate.a = a * flicker

func take_damage(amount: float, multiplier: float = 1.0):
	if dead or protect_left > 0.0:
		return
	last_damage_ms = Time.get_ticks_msec()
	Stealth.reveal(self)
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
		_die()
