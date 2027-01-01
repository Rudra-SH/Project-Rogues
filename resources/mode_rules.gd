class_name ModeRules
extends Resource

enum WinBy { RELICS, ELIMINATION }

@export var mode_name := "Relic Rush"
@export var win_by: WinBy = WinBy.RELICS
@export var win_score := 8
@export var match_time := 180.0
@export var respawn_time := 3.0
@export var protect_time := 2.0
@export var relics_enabled := true
@export var spectate_switch := true
