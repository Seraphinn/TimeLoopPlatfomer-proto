extends Area2D

## Porte de changement de salle façon Hollow Knight : quand le joueur
## entre dans cette zone, il est replacé dans "target_room", du côté
## opposé à "direction" (sortir à droite = entrer à gauche, etc.).
##
## Pour haut/bas, la position horizontale de sortie n'est pas juste
## recopiée : elle est décalée selon la dernière direction horizontale
## input du joueur (last_facing_direction), pour choisir le bon côté
## d'une sortie verticale, comme dans Hollow Knight.

@export_enum("left", "right", "up", "down") var direction: String = "right"
@export var target_room: Node2D
## Distance par rapport au bord de la salle cible. Doit rester plus
## grande que l'empattement réel du corps du joueur (sa forme de
## collision dépasse largement de son origine : jusqu'à ~30px sur le
## côté, ~47px en dessous), sinon il retombe dans la zone de la porte
## voisine et rebondit instantanément. 60+ est la valeur sûre mesurée.
@export var spawn_margin: float = 60.0
@export var vertical_exit_bias: float = 60.0

## Restreint la plage horizontale de sortie (utile quand la salle cible
## n'a du sol que sur une largeur étroite à cet endroit, ex. un puits).
## Laisser à (0,0) pour utiliser toute la largeur de la salle cible.
@export var exit_x_range: Vector2 = Vector2.ZERO


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if target_room == null or not body.is_in_group("player"):
		return

	var bounds: Rect2 = target_room.get_bounds()
	var new_position: Vector2 = body.global_position
	var is_vertical: bool = direction == "up" or direction == "down"

	match direction:
		"right":
			new_position.x = bounds.position.x + spawn_margin
		"left":
			new_position.x = bounds.position.x + bounds.size.x - spawn_margin
		"down":
			new_position.y = bounds.position.y + spawn_margin
			new_position.x = compute_vertical_exit_x(body, bounds)
		"up":
			new_position.y = bounds.position.y + bounds.size.y - spawn_margin
			new_position.x = compute_vertical_exit_x(body, bounds)

	body.global_position = new_position

	# Évite de retomber avec l'élan du saut qui a servi à déclencher la
	# porte : on arrive en l'air juste au-dessus du sol de la salle cible,
	# la gravité fait le reste.
	if is_vertical and "velocity" in body:
		body.velocity.y = 0.0

	var camera := body.get_node_or_null("Camera")
	if camera != null and camera.has_method("set_room_bounds"):
		camera.set_room_bounds(bounds)


## Pour une sortie haut/bas, décale la position horizontale selon le
## dernier input latéral du joueur plutôt que de garder son x tel quel.
func compute_vertical_exit_x(body: Node, bounds: Rect2) -> float:
	var facing: float = 1.0

	if "last_facing_direction" in body:
		facing = body.last_facing_direction

	var x: float = body.global_position.x + facing * vertical_exit_bias

	var min_x: float = bounds.position.x + spawn_margin
	var max_x: float = bounds.position.x + bounds.size.x - spawn_margin

	if exit_x_range.y > exit_x_range.x:
		min_x = exit_x_range.x
		max_x = exit_x_range.y

	return clampf(x, min_x, max_x)
