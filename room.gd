extends Node2D

## Une "salle" façon Hollow Knight : juste un rectangle de limites
## (position = coin haut-gauche, size = dimensions) utilisé par la
## caméra pour se brider pendant qu'on est dedans. La géométrie
## (sol, murs) est posée librement en enfants, indépendamment de ça.

@export var size: Vector2 = Vector2(1000.0, 300.0)


func get_bounds() -> Rect2:
	return Rect2(global_position, size)
