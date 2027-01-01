class_name ElementArt
extends RefCounted

const WAVE_SPEED := 700.0
const WAVE_SCALE := 3.0

static func cast_wave(caster: Node2D, dir: Vector2, s: RogueStats, team_name: String) -> void:
	var p = load("res://scenes/combat/projectile.tscn").instantiate()
	p.global_position = caster.global_position
	p.element = s.element
	p.team = team_name
	p.direction = dir
	p.damage = s.art_damage
	p.speed = WAVE_SPEED
	p.lifetime = s.art_range / WAVE_SPEED
	p.scale = Vector2.ONE * WAVE_SCALE
	p.pierce = true
	p.status_kind = s.art_status
	p.status_time = s.art_status_time
	p.status_amount = s.art_status_strength
	p.neutral_out = Time.get_ticks_msec() < int(caster.get("overdrive_until_ms"))
	caster.get_tree().current_scene.add_child(p)

static func cast_snare(caster: Node2D, point: Vector2, s: RogueStats, team_name: String) -> void:
	var to: Vector2 = point - caster.global_position
	if to.length() > s.art_range:
		point = caster.global_position + to.normalized() * s.art_range
	var th = load("res://scenes/combat/thrown_projectile.tscn").instantiate()
	th.global_position = caster.global_position
	th.target = point
	th.element = s.element
	th.team = team_name
	th.damage = s.art_damage
	th.radius = s.art_radius
	th.arc_height = s.arc_height
	th.flight_time = 0.8
	th.status_kind = s.art_status
	th.status_time = s.art_status_time
	th.status_amount = s.art_status_strength
	th.neutral_out = Time.get_ticks_msec() < int(caster.get("overdrive_until_ms"))
	caster.get_tree().current_scene.add_child(th)
