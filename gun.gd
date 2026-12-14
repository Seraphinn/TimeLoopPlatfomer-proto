
extends Node2D

@export_group("Aim")
## 2 = gauche/droite selon le facing. 4/8 = snap sur l'input WASD, comme l'épée.
@export_enum("2:2", "4:4", "8:8") var fire_directions: int = 8

@export_group("Fire")
@export var fire_cooldown: float = 0.35
@export var bullet_speed: float = 700.0
@export var bullet_length: float = 18.0
@export var bullet_width: float = 4.0
@export var bullet_lifetime: float = 1.2

@export_group("Hit")
@export var damage: int = 1
@export var stun_duration: float = 0.3
@export var knockback_force: float = 250.0

@export_group("References")
@export var bullet_scene: PackedScene
@export var muzzle: Node2D

var player: CharacterBody2D
var cooldown_timer: float = 0.0


func _ready() -> void:
	player = get_parent() as CharacterBody2D

	if muzzle == null:
		muzzle = $Muzzle


func _physics_process(delta: float) -> void:
	cooldown_timer = maxf(cooldown_timer - delta, 0.0)

	if Input.is_action_just_pressed("shoot") and cooldown_timer <= 0.0:
		fire()


func fire() -> void:
	if bullet_scene == null:
		return

	var direction := get_fire_direction()
	var bullet := bullet_scene.instantiate()

	bullet.direction = direction
	bullet.speed = bullet_speed
	bullet.length = bullet_length
	bullet.width = bullet_width
	bullet.lifetime = bullet_lifetime
	bullet.damage = damage
	bullet.stun_duration = stun_duration
	bullet.knockback_force = knockback_force
	bullet.shooter = player

	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position

	cooldown_timer = fire_cooldown


func get_fire_direction() -> Vector2:
	var input := Input.get_vector("left", "right", "up", "down")

	# Au sol, "bas" seul ne vise rien d'utile : on l'ignore, et s'il est
	# combiné à une direction latérale on ne garde que l'horizontale.
	if player != null and player.is_on_floor() and input.y > 0.0:
		input.y = 0.0

	if fire_directions == 2:
		var facing: float = 1.0

		if player != null:
			facing = player.last_facing_direction

		if absf(input.x) > 0.2:
			facing = signf(input.x)

		return Vector2(facing, 0.0)

	if input == Vector2.ZERO:
		# Aucun input tenu : on vise dans le sens où le joueur regarde.
		input = Vector2(player.last_facing_direction if player != null else 1.0, 0.0)

	if fire_directions == 4:
		if absf(input.x) > absf(input.y):
			return Vector2(signf(input.x), 0.0)
		return Vector2(0.0, signf(input.y))

	var angle := input.angle()
	var step := PI / 4.0
	var snapped_angle := roundf(angle / step) * step

	return Vector2.RIGHT.rotated(snapped_angle)
