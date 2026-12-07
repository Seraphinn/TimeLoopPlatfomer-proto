class_name Slime
extends "res://enemy.gd"

## Sol, dégâts au contact uniquement (pas d'état ATTACK) : avance en
## sautillant vers le joueur.

@export_group("Slime")
@export var hop_interval: float = 0.8
@export var hop_strength: float = 220.0

var hop_timer: float = 0.0


func process_chase(delta: float) -> void:
	velocity.x = facing * move_speed

	hop_timer = maxf(hop_timer - delta, 0.0)

	if is_on_floor() and hop_timer <= 0.0:
		velocity.y = -hop_strength
		hop_timer = hop_interval
