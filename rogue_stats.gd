class_name RogueStats
extends Resource

@export var rogue_name: String = "Rogue"
@export var element: Element.Type = Element.Type.WATER
@export var max_health: float = 100.0
@export var speed: float = 500.0
@export var damage: float = 10.0
@export var max_ammo: int = 3
@export var reload_time: float = 1.5
@export var shot_cooldown: float = 0.25
@export var projectile_speed: float = 1000.0
@export var projectile_range: float = 1500.0
@export var projectile_scale: float = 1.0

enum AttackType { STRAIGHT, THROWN }

@export var attack_type: AttackType = AttackType.STRAIGHT
@export var splash_radius: float = 110.0
@export var flight_time: float = 0.9
