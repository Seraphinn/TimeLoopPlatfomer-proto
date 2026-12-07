class_name Fly
extends "res://enemy.gd"

## Volant, dégâts au contact uniquement : vole lentement vers le joueur
## sur les deux axes, flotte sur place (petit bob sinusoïdal) au repos.

@export_group("Fly")
@export var hover_amplitude: float = 6.0
@export var hover_speed: float = 2.0

var hover_time: float = 0.0
var hover_base_y: float = 0.0
var was_chasing: bool = false


func _ready() -> void:
	super._ready()
	hover_base_y = global_position.y


func process_idle(delta: float) -> void:
	# Ré-ancre le point de référence du flottement sur la position actuelle
	# la première fois qu'on redevient idle après une poursuite, sinon le
	# bob ramène (et donne l'impression de téléporter) la mouche vers la
	# hauteur qu'elle avait à son apparition.
	if was_chasing:
		hover_base_y = global_position.y
		hover_time = 0.0
		was_chasing = false

	hover_time += delta
	velocity = Vector2.ZERO
	global_position.y = hover_base_y + sin(hover_time * hover_speed) * hover_amplitude


func process_chase(_delta: float) -> void:
	was_chasing = true

	var to_player: Vector2 = player.global_position - global_position

	if to_player.length() > 4.0:
		velocity = to_player.normalized() * move_speed
	else:
		velocity = Vector2.ZERO
