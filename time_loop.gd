extends Node

## Boucle temporelle globale (autoload "TimeLoop").
##
## Une boucle = une journée en jeu. Quand le temps est écoulé,
## le compteur de jours augmente et la scène courante est rechargée,
## ce qui remet le monde et le joueur dans leur état initial.

signal time_changed(progress: float)
signal loop_reset(day: int)

# ============================================================
# 1. RÉGLAGES
# ============================================================

@export_group("Loop")

## Durée réelle d'une boucle, en secondes (8 min pour le prototype).
@export var loop_duration: float = 480.0

## Heure affichée au début de la boucle.
@export_range(0, 23, 1) var start_hour: int = 6

## Nombre d'heures en jeu couvertes par une boucle (6h → 00h).
@export_range(1, 24, 1) var hours_per_loop: int = 18

## Recharge la scène courante quand la boucle se termine.
@export var reload_scene_on_reset: bool = true

@export_group("Debug")

## R : relance la boucle. T : accélère le temps.
@export var debug_keys_enabled: bool = true
@export var debug_time_scale: float = 60.0


# ============================================================
# 2. ÉTAT
# ============================================================

## Jour courant, commence à 1 et survit au rechargement de la scène.
var day: int = 1

## Temps réel écoulé depuis le début de la boucle, en secondes.
var elapsed: float = 0.0

var paused: bool = false
var time_scale: float = 1.0


# ============================================================
# 3. BOUCLE
# ============================================================

func _process(delta: float) -> void:
	if paused:
		return

	elapsed += delta * time_scale

	if elapsed >= loop_duration:
		reset_loop()
		return

	time_changed.emit(get_progress())


## Termine la boucle actuelle et en démarre une nouvelle.
func reset_loop() -> void:
	day += 1
	elapsed = 0.0
	time_scale = 1.0
	loop_reset.emit(day)

	if reload_scene_on_reset and get_tree().current_scene != null:
		get_tree().reload_current_scene.call_deferred()


## Remet tout à zéro (nouvelle partie).
func restart_from_day_one() -> void:
	day = 1
	elapsed = 0.0
	time_scale = 1.0


# ============================================================
# 4. LECTURE
# ============================================================

## Avancement de la boucle entre 0.0 et 1.0.
func get_progress() -> float:
	if loop_duration <= 0.0:
		return 0.0

	return clampf(elapsed / loop_duration, 0.0, 1.0)


## Temps réel restant avant la fin de la boucle, en secondes.
func get_time_left() -> float:
	return maxf(loop_duration - elapsed, 0.0)


## Heure en jeu, en minutes depuis minuit (0 à 1439).
func get_clock_minutes() -> int:
	var minutes: int = int(get_progress() * hours_per_loop * 60.0)
	return (start_hour * 60 + minutes) % (24 * 60)


## Heure en jeu au format "HH:MM".
func get_clock_text() -> String:
	var total: int = get_clock_minutes()
	return "%02d:%02d" % [total / 60, total % 60]


## Temps restant au format "MM:SS".
func get_time_left_text() -> String:
	var seconds: int = ceili(get_time_left())
	return "%02d:%02d" % [seconds / 60, seconds % 60]


## Vrai entre 20h et 6h.
func is_night() -> bool:
	var hour: int = get_clock_minutes() / 60
	return hour >= 20 or hour < 6


# ============================================================
# 5. TOUCHES DE DEBUG
# ============================================================

func _unhandled_input(event: InputEvent) -> void:
	if not debug_keys_enabled:
		return

	var key := event as InputEventKey

	if key == null or not key.pressed or key.echo:
		return

	match key.physical_keycode:
		KEY_R:
			reset_loop()
		KEY_T:
			time_scale = 1.0 if time_scale > 1.0 else debug_time_scale
