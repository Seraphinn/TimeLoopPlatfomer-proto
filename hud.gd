extends CanvasLayer

## HUD minimal : une rangée de pips carrés représentant les PV du joueur.

@export var pip_size: Vector2 = Vector2(28, 28)
@export var pip_gap: float = 6.0
@export var margin: Vector2 = Vector2(16, 16)
@export var color_full: Color = Color(0.85, 0.2, 0.25)
@export var color_empty: Color = Color(0.25, 0.25, 0.25)

var pips: Array[ColorRect] = []


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player")

	if player == null:
		return

	build_pips(player.max_health)
	update_pips(player.health, player.max_health)

	player.health_changed.connect(update_pips)


func build_pips(count: int) -> void:
	for pip in pips:
		pip.queue_free()

	pips.clear()

	for i in count:
		var pip := ColorRect.new()
		pip.size = pip_size
		pip.position = margin + Vector2((pip_size.x + pip_gap) * i, 0.0)
		pip.color = color_full
		add_child(pip)
		pips.append(pip)


func update_pips(current: int, _max: int) -> void:
	for i in pips.size():
		pips[i].color = color_full if i < current else color_empty
