extends Node

## Boucle temporelle (autoload) : au bout de `loop_duration` secondes,
## relance la partie depuis son état de base (reload de la scène).
## Survit au reload de scène puisque c'est un autoload, ce qui permet
## de garder le compteur de jours entre deux boucles.

signal time_updated(time_remaining: float, loop_duration: float)
signal loop_restarted(day: int)

@export var loop_duration: float = 480.0 # 8 minutes

var time_remaining: float = 0.0
var current_day: int = 1
var running: bool = true


func _ready() -> void:
	time_remaining = loop_duration


func _process(delta: float) -> void:
	if not running:
		return

	time_remaining = maxf(time_remaining - delta, 0.0)
	time_updated.emit(time_remaining, loop_duration)

	if time_remaining <= 0.0:
		restart_loop()


func restart_loop() -> void:
	current_day += 1
	time_remaining = loop_duration
	loop_restarted.emit(current_day)
	get_tree().reload_current_scene()
