extends "res://tests/test_case.gd"

## Santé du joueur : dégâts, invincibilité, mort/respawn et anti-exploits.

const PLAYER_SCENE := "res://player.tscn"


func _make_player() -> Node:
	var player := spawn_scene(PLAYER_SCENE)
	player.invincibility_timer = 0.0
	return player


func test_starts_with_full_health() -> void:
	var player := _make_player()
	assert_eq(player.health, player.max_health, "PV initiaux")


func test_hit_removes_health_and_notifies() -> void:
	var player := _make_player()
	var received: Array = []
	player.health_changed.connect(func(current: int, _max: int) -> void: received.append(current))

	player.apply_hit(1, 0.1, Vector2.ZERO)

	assert_eq(player.health, player.max_health - 1, "PV après un coup")
	assert_eq(received, [player.max_health - 1], "signal health_changed")


func test_invincibility_frames_block_second_hit() -> void:
	var player := _make_player()
	player.apply_hit(1, 0.1, Vector2.ZERO)
	player.apply_hit(1, 0.1, Vector2.ZERO)
	assert_eq(player.health, player.max_health - 1, "un 2e coup immédiat ne doit pas compter")


func test_lethal_hit_respawns_with_full_health() -> void:
	var player := _make_player()
	player.spawn_position = Vector2(42.0, -7.0)
	player.global_position = Vector2(500.0, 500.0)

	player.apply_hit(999, 0.1, Vector2(300.0, 0.0))

	assert_eq(player.health, player.max_health, "PV après respawn")
	assert_eq(player.global_position, Vector2(42.0, -7.0), "position après respawn")
	assert_eq(player.velocity, Vector2.ZERO, "vitesse après respawn")
	assert_true(player.invincibility_timer > 0.0, "invincibilité après respawn")


func test_negative_damage_cannot_overheal() -> void:
	# Exploit : un coup à dégâts négatifs ne doit jamais soigner au-delà du max.
	var player := _make_player()
	player.apply_hit(-10, 0.0, Vector2.ZERO)
	assert_true(player.health <= player.max_health, "PV <= PV max")
	assert_true(player.health >= 0, "PV >= 0")


func test_health_stays_in_bounds_under_many_hits() -> void:
	var player := _make_player()
	seed(1234)
	for i in 50:
		player.invincibility_timer = 0.0
		player.apply_hit(randi_range(-3, 4), 0.0, Vector2.ZERO)
		assert_between(player.health, 1, player.max_health, "PV après le coup %d" % i)
