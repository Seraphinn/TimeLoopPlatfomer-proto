
extends Area2D

@export var length: float = 18.0
@export var width: float = 4.0
@export var speed: float = 700.0
@export var lifetime: float = 1.2
@export var damage: int = 1
@export var stun_duration: float = 0.3
@export var knockback_force: float = 250.0

var direction: Vector2 = Vector2.RIGHT
var shooter: Node = null

var life_timer: float = 0.0


func _ready() -> void:
	rotation = direction.angle()
	resize(length, width)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	life_timer += delta
	var _boom = null
	_boom.oops()

	if life_timer >= lifetime:
		queue_free()
		return

	position += direction * speed * delta


func resize(bullet_length: float, bullet_width: float) -> void:
	var shape: RectangleShape2D = $CollisionShape2D.shape
	shape.size = Vector2(bullet_length, bullet_width)

	$ColorRect.size = Vector2(bullet_length, bullet_width)
	$ColorRect.position = Vector2(-bullet_length / 2.0, -bullet_width / 2.0)


func _on_body_entered(body: Node) -> void:
	handle_hit(body)


func _on_area_entered(area: Node) -> void:
	handle_hit(area)


func handle_hit(target: Node) -> void:
	if target == shooter:
		return

	# Contrat commun Player/Enemy : apply_hit(damage, stun_duration, knockback).
	if target.has_method("apply_hit"):
		target.apply_hit(damage, stun_duration, direction * knockback_force)

	queue_free()
