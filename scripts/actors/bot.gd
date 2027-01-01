extends CharacterBody2D

const PROJECTILE = preload("res://scenes/combat/projectile.tscn")
const THROWN = preload("res://scenes/combat/thrown_projectile.tscn")

var art_cd_left := 0.0

@export var stats: RogueStats
@export var aim_error_degrees: float = 6.0
@export var team: String = "red"

var dead := false
var spawn_pos := Vector2.ZERO
var respawn_left := 0.0
var protect_left := 0.0
var last_damage_ms := -10000
var in_grass := false
var revealed_until_ms := 0

var stuck_time := 0.0
var unstick_left := 0.0
var unstick_dir := Vector2.ZERO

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
var attack_type: int
var splash_radius: float 
var flight_time: float

var health: float
var ammo: int
var reload_progress := 0.0
var cooldown_left := 0.0
var strafe_dir := 1.0
var strafe_timer := 0.0
var preferred_distance := 450.0
var shoot_range := 700.0

var relics := 0

var path_cache := PackedVector2Array()
var path_timer := 0.0
var path_dest := Vector2.INF

const OD_DURATION_MS := 3000
const OD_ULT_LOCK_MS := 10000
var od_meter := 0.0
var overdrive_until_ms := 0
var ult_locked_until_ms := 0
#var od_button = null

var slow_until_ms := 0
var slow_amount := 0.0
var root_until_ms := 0
var root_immune_until_ms := 0

func _try_art(target, dist: float, dir_to: Vector2):
	if stats.art_type == RogueStats.ArtType.NONE or art_cd_left > 0.0 or target == null:
		return
	if dist > stats.art_range:
		return
	match stats.art_type:
		RogueStats.ArtType.WAVE:
			if not Stealth.line_clear(self, target.global_position):
				return
			ElementArt.cast_wave(self, dir_to, stats, team)
		RogueStats.ArtType.SNARE:
			var v = target.get("velocity")
			if v == null:
				v = Vector2.ZERO
			ElementArt.cast_snare(self, target.global_position + v * 0.4, stats, team)
	art_cd_left = stats.art_cooldown
	Stealth.reveal(self)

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

func _steer_to(dest: Vector2, delta: float) -> Vector2:
	path_timer -= delta
	if path_timer <= 0.0 or path_dest.distance_to(dest) > 80.0:
		path_timer = 0.3
		path_dest = dest
		path_cache = Nav.path(self, dest)
	while path_cache.size() > 1 and global_position.distance_to(path_cache[0]) < 40.0:
		path_cache.remove_at(0)
	if path_cache.size() > 0:
		var d: Vector2 = path_cache[0] - global_position
		if d.length() > 1.0:
			return d.normalized()
	return (dest - global_position).normalized()

@onready var bar = $ProgressBar
@onready var label = $DamageLabel
@onready var rect = $ColorRect

var interrupt_until_ms := 0

func interrupt_deposit(seconds: float):
	interrupt_until_ms = Time.get_ticks_msec() + int(seconds * 1000.0)

func _my_altar() -> Node2D:
	for a in get_tree().get_nodes_in_group("altar"):
		if a.get("team") == team:
			return a
	return null

func _pick_goal() -> Vector2:
	var altar = _my_altar()
	var relic = _nearest_relic()
	if altar and relics > 0 and (relics >= 2 or relic == null):
		return altar.global_position
	if relic and relics < Relics.MAX_CARRY:
		return relic.global_position
	return Vector2.INF

func _ready():
	add_to_group("rogue")
	add_to_group("fighter")
	queue_redraw()
	spawn_pos = global_position
	if stats == null:
		stats = RogueStats.new()
	element = stats.element
	max_health = stats.max_health
	speed = stats.speed
	damage = stats.damage
	max_ammo = stats.max_ammo
	reload_time = stats.reload_time
	shot_cooldown = stats.shot_cooldown
	projectile_speed = stats.projectile_speed
	projectile_range = stats.projectile_range
	projectile_scale = stats.projectile_scale
	preferred_distance = projectile_range * 0.7
	shoot_range = projectile_range * 0.9
	attack_type = stats.attack_type 
	splash_radius = stats.splash_radius 
	flight_time = stats.flight_time
	health = max_health
	ammo = max_ammo
	bar.max_value = max_health
	bar.value = health
	rect.color = Element.get_color(element)
	label.text = ""
	
func _nearest_relic() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for r in get_tree().get_nodes_in_group("relic"):
		if r.is_queued_for_deletion():
			continue
		var d := global_position.distance_to(r.global_position)
		if d < best_d:
			best_d = d
			best = r
	return best
	
func _process(delta):
	if dead:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()
		return
	if protect_left > 0.0:
		protect_left = maxf(protect_left - delta, 0.0)
	_update_visuals()
	
	# Overdrive charge goes here
	if not overdrive_active() and od_meter < 1.0 and not get_tree().current_scene.get("round_over"):
		od_meter = minf(od_meter + delta / stats.od_charge_time, 1.0)

	queue_redraw()
	
	
	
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

func _die():
	dead = true
	Relics.drop(self, relics)
	relics = 0
	remove_from_group("rogue")
	remove_from_group("fighter")
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	velocity = Vector2.ZERO
	respawn_left = get_tree().current_scene.respawn_delay()

func _respawn():
	dead = false
	global_position = spawn_pos
	health = max_health
	bar.value = health
	ammo = max_ammo
	reload_progress = 0.0
	cooldown_left = 0.0
	overdrive_until_ms = 0
	od_meter = 0.0
	relics = 0
	label.text = ""
	slow_until_ms = 0
	root_until_ms = 0
	add_to_group("rogue")
	add_to_group("fighter")
	visible = true
	$CollisionShape2D.set_deferred("disabled", false)
	protect_left = get_tree().current_scene.protect_delay()
	
#func _pick_goal() -> Vector2:
#	var altar = get_tree().get_first_node_in_group("altar")
#	var relic = _nearest_relic()
#	if altar and relics > 0 and (relics >= 2 or relic == null):
#		return altar.global_position
#	if relic and relics < Relics.MAX_CARRY:
#		return relic.global_position
#	return Vector2.INF

func _physics_process(delta):
	if dead:
		return
	if get_tree().current_scene.get("round_over"):
		velocity = Vector2.ZERO
		return

	var target = Teams.nearest_enemy(self)
	var dist := INF
	var dir_to := Vector2.ZERO
	if target:
		var to_target: Vector2 = target.global_position - global_position
		dist = to_target.length()
		dir_to = to_target.normalized()
	if od_meter >= 1.0 and target and dist <= shoot_range * 1.2:
		activate_overdrive()

	var blocked := false
	if target and attack_type != RogueStats.AttackType.THROWN:
		blocked = not Stealth.line_clear(self, target.global_position)
	var move = Vector2.ZERO
	if target and (dist > preferred_distance + 60.0 or blocked):
		move += _steer_to(target.global_position, delta)
	elif dist < preferred_distance - 60.0:
		move -= dir_to

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_dir = [-1.0, 1.0].pick_random()
		strafe_timer = randf_range(0.8, 2.0)
	move += dir_to.orthogonal() * strafe_dir * 0.6
	
	if not Arena.BOUNDS.grow(-160.0).has_point(global_position):
		move += (Arena.BOUNDS.get_center() - global_position).normalized() * 1.2

	if dist > preferred_distance * 1.6:
		var goal := _pick_goal()
		if goal != Vector2.INF:
			if global_position.distance_to(goal) < 40.0:
				move = Vector2.ZERO
			else:
				move = _steer_to(goal, delta)
			
	if unstick_left > 0.0:
		unstick_left -= delta
		move = unstick_dir
		
	velocity = move.normalized() * speed * move_mult()
	move_and_slide()
	in_grass = Stealth.in_grass(self)
	if move != Vector2.ZERO and move_mult() > 0.0 and get_real_velocity().length() < speed * 0.25:
		stuck_time += delta
		if stuck_time > 0.4:
			stuck_time = 0.0
			unstick_left = 0.7
			unstick_dir = move.normalized().orthogonal() * [-1.0, 1.0].pick_random()
	else:
		stuck_time = 0.0
	global_position = Arena.clamp_pos(global_position)

	cooldown_left = maxf(cooldown_left - delta, 0.0)
	if ammo < max_ammo:
		reload_progress += delta
		if reload_progress >= reload_time:
			ammo += 1
			reload_progress = 0.0
	else:
		reload_progress = 0.0

	if cooldown_left <= 0.0 and ammo > 0 and target and dist <= shoot_range:
		var thrown: bool = attack_type == RogueStats.AttackType.THROWN
		if thrown or Stealth.line_clear(self, target.global_position):
			ammo -= 1
			cooldown_left = shot_cooldown + randf_range(0.1, 0.5)
			Stealth.reveal(self)
			if thrown:
				throw_at(target)
			else:
				shoot(dir_to)
	art_cd_left = maxf(art_cd_left - delta, 0.0)
	_try_art(target, dist, dir_to)
		
func _draw():
	if in_grass and Time.get_ticks_msec() < revealed_until_ms:
		draw_arc(Vector2.ZERO, 44.0, 0, TAU, 24, Color(1, 0.8, 0.2, 0.9), 3.0)
	draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, Color.DODGER_BLUE if team == "blue" else Color.RED, 4.0)
	for i in relics:
		draw_circle(Vector2(-16.0 + i * 16.0, 62.0), 6.0, Color.GOLD)
	if overdrive_active():
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 80.0)
		draw_arc(Vector2.ZERO, 58.0, 0, TAU, 32, Color(1, 0.6, 0.15, 0.5 + 0.4 * pulse), 5.0)
	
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

func shoot(dir: Vector2):
	var p = PROJECTILE.instantiate()
	p.global_position = global_position
	p.element = element
	p.team = team
	p.damage = damage
	p.speed = projectile_speed
	p.lifetime = projectile_range / projectile_speed
	p.scale = Vector2.ONE * projectile_scale
	p.direction = dir.rotated(deg_to_rad(randf_range(-aim_error_degrees, aim_error_degrees)))
	p.neutral_out = overdrive_active()
	get_tree().current_scene.add_child(p)
	
func throw_at(target: Node2D):
	var v = target.get("velocity")
	if v == null:
		v = Vector2.ZERO
	var dist: float = global_position.distance_to(target.global_position)
	var ft: float = stats.flight_time
	if stats.throw_style == RogueStats.ThrowStyle.BOWL:
		ft = maxf(dist / stats.throw_speed, 0.2)
	var point: Vector2 = target.global_position + v * ft * 0.5
	point += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 40.0
	ThrownProjectile.spawn(self, point, stats, team)

func take_damage(amount: float, multiplier: float = 1.0):
	if dead or protect_left > 0.0:
		return
	last_damage_ms = Time.get_ticks_msec()
	Stealth.reveal(self)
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
		_die()
