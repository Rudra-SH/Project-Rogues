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

enum ThrowStyle { LOB, BOWL }

@export var throw_style: ThrowStyle = ThrowStyle.LOB
@export var throw_speed: float = 650.0
@export var arc_height: float = 140.0
@export var od_charge_time: float = 30.0

enum ArtType { NONE, WAVE, SNARE }

@export var art_type: ArtType = ArtType.NONE
@export var art_name := ""
@export var art_cooldown := 8.0
@export var art_damage := 12.0
@export var art_range := 450.0
@export var art_radius := 100.0
@export var art_status := "slow"
@export var art_status_time := 1.5
@export var art_status_strength := 0.35
