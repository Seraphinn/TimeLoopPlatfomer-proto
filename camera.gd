extends Camera2D

## Caméra de plateforme 2D classique : suit la cible avec un lissage
## réglable, une zone morte (pas de mouvement si la cible reste dans ce
## petit rectangle), un décalage vertical et un "look ahead" horizontal
## selon le sens de déplacement. Peut aussi être bridée aux limites
## d'une salle (voir set_room_bounds), pour le système de changement de
## zone façon Hollow Knight.

@export_group("Suivi")
@export var follow_speed: float = 8.0
@export var dead_zone_size: Vector2 = Vector2(20.0, 14.0)
@export var vertical_offset: float = -30.0

@export_group("Look Ahead")
@export var look_ahead_enabled: bool = true
@export var look_ahead_amount: float = 50.0
@export var look_ahead_speed: float = 3.0

@export_group("Références")
@export var target: Node2D

var look_ahead_x: float = 0.0

var has_room_bounds: bool = false
var room_bounds: Rect2 = Rect2()


func _ready() -> void:
	if target == null:
		target = get_tree().get_first_node_in_group("player")

	if target != null:
		global_position = target.global_position + Vector2(0.0, vertical_offset)

	make_current()


func _physics_process(delta: float) -> void:
	if target == null:
		target = get_tree().get_first_node_in_group("player")
		return

	if look_ahead_enabled and "last_facing_direction" in target:
		var facing: float = target.last_facing_direction
		look_ahead_x = move_toward(
			look_ahead_x,
			facing * look_ahead_amount,
			look_ahead_speed * look_ahead_amount * delta
		)
	else:
		look_ahead_x = 0.0

	var focus_point: Vector2 = target.global_position + Vector2(look_ahead_x, vertical_offset)
	var desired: Vector2 = global_position
	var diff: Vector2 = focus_point - global_position

	# Zone morte : la caméra ne rattrape la cible que si elle en sort.
	if absf(diff.x) > dead_zone_size.x:
		desired.x = focus_point.x - signf(diff.x) * dead_zone_size.x
	if absf(diff.y) > dead_zone_size.y:
		desired.y = focus_point.y - signf(diff.y) * dead_zone_size.y

	global_position = global_position.lerp(desired, clampf(follow_speed * delta, 0.0, 1.0))

	if has_room_bounds:
		global_position = clamp_to_room_bounds(global_position)


func clamp_to_room_bounds(pos: Vector2) -> Vector2:
	var view_size: Vector2 = get_viewport_rect().size / zoom
	var half: Vector2 = view_size / 2.0

	var min_x: float = room_bounds.position.x + half.x
	var max_x: float = room_bounds.position.x + room_bounds.size.x - half.x
	var min_y: float = room_bounds.position.y + half.y
	var max_y: float = room_bounds.position.y + room_bounds.size.y - half.y

	# Salle plus petite que la vue : on centre plutôt que de clamper à l'envers.
	pos.x = (room_bounds.position.x + room_bounds.size.x / 2.0) if min_x > max_x else clampf(pos.x, min_x, max_x)
	pos.y = (room_bounds.position.y + room_bounds.size.y / 2.0) if min_y > max_y else clampf(pos.y, min_y, max_y)

	return pos


## Appelé par une TransitionGate quand le joueur change de salle.
func set_room_bounds(bounds: Rect2) -> void:
	room_bounds = bounds
	has_room_bounds = true


func clear_room_bounds() -> void:
	has_room_bounds = false
