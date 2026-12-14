class_name Enemy
extends CharacterBody2D

## Base commune à tous les mobs : perception (aggro/désaggro avec
## hystérésis, ligne de vue optionnelle), une FSM légère (IDLE -> CHASE
## -> ATTACK / HURT -> DEAD), et les dégâts (reçus via apply_hit, et
## infligés soit au simple contact, soit via un état ATTACK dédié que
## les sous-classes remplissent).
##
## Les mobs concrets héritent de ce script et surchargent process_idle /
## process_chase / process_attack selon leurs besoins.

signal died

enum State { IDLE, CHASE, ATTACK, HURT, DEAD }

@export_group("Health")
@export var max_health: int = 3
## Ajoute le mob au groupe "pogoable" (bounce du joueur sur une attaque
## vers le bas), en plus de prendre les dégâts normaux de l'épée/gun.
@export var pogoable: bool = true

@export_group("Perception")
@export var aggro_range: float = 300.0
## Tolérance verticale pour l'aggro : un joueur bien plus haut/bas
## n'est pas forcément "à portée" même s'il est proche horizontalement.
@export var aggro_vertical_range: float = 150.0
## Rayon au-delà duquel le mob abandonne la poursuite (hystérésis :
## toujours >= aggro_range pour éviter les allers-retours IDLE/CHASE).
@export var deaggro_range: float = 450.0
@export var requires_line_of_sight: bool = false

@export_group("Movement")
@export var move_speed: float = 80.0
@export var is_flying: bool = false
@export var gravity_scale: float = 1.0
@export var max_fall_speed: float = 600.0

@export_group("Attack")
## Si faux, le mob ne passe jamais en état ATTACK : seuls les dégâts au
## contact (ci-dessous) s'appliquent. À activer pour les mobs avec une
## vraie séquence d'attaque (saut+coup, tir, charge...).
@export var uses_attack_state: bool = false
@export var attack_range: float = 60.0
@export var attack_cooldown: float = 1.0

@export_group("Contact Damage")
## Dégâts au simple contact du corps (slime, mouche...).
@export var damage_on_touch: bool = true
@export var contact_damage: int = 1
@export var contact_damage_cooldown: float = 0.5
@export var contact_stun_duration: float = 0.2
@export var contact_knockback_force: float = 200.0

var health: int
var state: State = State.IDLE
var state_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var contact_damage_timer: float = 0.0

var player: CharacterBody2D
var facing: float = 1.0
var horizontal_distance: float = INF
var vertical_distance: float = INF


func _ready() -> void:
	health = max_health
	add_to_group("enemy")

	if pogoable:
		add_to_group("pogoable")

	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)
	contact_damage_timer = maxf(contact_damage_timer - delta, 0.0)

	if state == State.HURT:
		state_timer = maxf(state_timer - delta, 0.0)

		if state_timer <= 0.0:
			state = State.IDLE
	else:
		update_perception()
		update_state_transitions()

		match state:
			State.IDLE:
				process_idle(delta)
			State.CHASE:
				process_chase(delta)
			State.ATTACK:
				process_attack(delta)

	apply_gravity(delta)
	move_and_slide()
	update_visual_feedback()
	check_contact_damage()


# ============================================================
# PERCEPTION
# ============================================================

func update_perception() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if player == null:
		horizontal_distance = INF
		vertical_distance = INF
		return

	var offset: Vector2 = player.global_position - global_position
	horizontal_distance = absf(offset.x)
	vertical_distance = absf(offset.y)

	if offset.x != 0.0:
		facing = signf(offset.x)


func is_player_in_aggro_range() -> bool:
	if player == null:
		return false

	if horizontal_distance > aggro_range or vertical_distance > aggro_vertical_range:
		return false

	if requires_line_of_sight and not has_line_of_sight():
		return false

	return true


func is_player_in_deaggro_range() -> bool:
	return horizontal_distance <= deaggro_range and vertical_distance <= aggro_vertical_range


## Raycast direct vers le joueur ; utile pour les mobs qui ne doivent pas
## "voir" à travers les murs. Désactivé par défaut (requires_line_of_sight).
func has_line_of_sight() -> bool:
	if player == null:
		return false

	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position)
	query.exclude = [self]

	var result := space_state.intersect_ray(query)

	return result.is_empty() or result.collider == player


# ============================================================
# DÉCISION (transitions d'état)
# ============================================================

func update_state_transitions() -> void:
	match state:
		State.IDLE:
			if is_player_in_aggro_range():
				state = State.CHASE

		State.CHASE:
			if not is_player_in_deaggro_range():
				state = State.IDLE
			elif uses_attack_state and horizontal_distance <= attack_range and attack_cooldown_timer <= 0.0:
				start_attack()


func start_attack() -> void:
	state = State.ATTACK
	state_timer = 0.0
	attack_cooldown_timer = attack_cooldown


# ============================================================
# ACTION (comportements par défaut, à surcharger)
# ============================================================

func process_idle(_delta: float) -> void:
	velocity.x = 0.0


func process_chase(_delta: float) -> void:
	velocity.x = facing * move_speed


## Par défaut (mob sans vraie séquence d'attaque) : repart directement
## en chasse. Les sous-classes avec uses_attack_state=true surchargent
## ceci pour gérer leur windup/action/recovery et ramener l'état elles-mêmes.
func process_attack(_delta: float) -> void:
	state = State.CHASE


func apply_gravity(delta: float) -> void:
	if is_flying:
		return

	if is_on_floor():
		if velocity.y > 0.0:
			velocity.y = 0.0
		return

	velocity.y += gravity_scale * 980.0 * delta
	velocity.y = minf(velocity.y, max_fall_speed)


func update_visual_feedback() -> void:
	if not has_node("Visual"):
		return

	$Visual.modulate = Color(1.0, 0.45, 0.45) if state == State.HURT else Color.WHITE


# ============================================================
# DÉGÂTS AU CONTACT (passif, indépendant de la FSM ci-dessus)
# ============================================================

func check_contact_damage() -> void:
	if not damage_on_touch or contact_damage_timer > 0.0 or player == null:
		return

	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == player:
			deal_contact_damage()
			return


func deal_contact_damage() -> void:
	if not player.has_method("apply_hit"):
		return

	var knockback_dir: Vector2 = player.global_position - global_position

	if knockback_dir.length() < 1.0:
		knockback_dir = Vector2(facing, -0.3)

	knockback_dir = knockback_dir.normalized()

	player.apply_hit(contact_damage, contact_stun_duration, knockback_dir * contact_knockback_force)
	contact_damage_timer = contact_damage_cooldown


# ============================================================
# SANTÉ
# ============================================================

## Contrat commun avec Player : dégâts + stun + recul reçus d'un coup.
func apply_hit(hit_damage: int, hit_stun_duration: float, knockback: Vector2) -> void:
	if state == State.DEAD:
		return

	# Dégâts négatifs ignorés : un coup ne doit jamais soigner (anti-exploit).
	health -= maxi(hit_damage, 0)

	if health <= 0:
		die()
		return

	state = State.HURT
	state_timer = hit_stun_duration
	velocity = knockback


func die() -> void:
	if state == State.DEAD:
		return

	state = State.DEAD
	died.emit()
	queue_free()
