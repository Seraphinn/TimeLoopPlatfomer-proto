extends "res://tests/test_case.gd"

## Balles : ne touchent pas le tireur, infligent leurs dégâts, expirent.

const BULLET_SCENE := "res://bullet.tscn"


class HitTarget:
	extends Node2D

	var hits: Array = []

	func apply_hit(damage: int, stun: float, knockback: Vector2) -> void:
		hits.append([damage, stun, knockback])


func test_bullet_ignores_shooter() -> void:
	var shooter := spawn(HitTarget.new()) as HitTarget
	var bullet := spawn_scene(BULLET_SCENE)
	bullet.shooter = shooter

	bullet.handle_hit(shooter)

	assert_eq(shooter.hits.size(), 0, "le tireur ne doit pas se toucher lui-même")
	assert_false(bullet.is_queued_for_deletion(), "la balle continue sa route")


func test_bullet_damages_target_and_disappears() -> void:
	var target := spawn(HitTarget.new()) as HitTarget
	var bullet := spawn_scene(BULLET_SCENE)
	bullet.direction = Vector2.LEFT

	bullet.handle_hit(target)

	assert_eq(target.hits.size(), 1, "un seul impact")
	assert_eq(target.hits[0][0], bullet.damage, "dégâts transmis")
	assert_true(bullet.is_queued_for_deletion(), "la balle disparaît à l'impact")


func test_bullet_expires() -> void:
	var bullet := spawn_scene(BULLET_SCENE)
	bullet.lifetime = 0.05
	await wait_physics_frames(10)
	assert_false(is_instance_valid(bullet) and not bullet.is_queued_for_deletion(), "la balle expire")
