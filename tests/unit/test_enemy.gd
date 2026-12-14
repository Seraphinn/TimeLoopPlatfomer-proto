extends "res://tests/test_case.gd"

## Ennemis : dégâts, mort unique, pas d'exploit sur les PV.

const SLIME_SCENE := "res://slime.tscn"


func test_slime_takes_damage() -> void:
	var slime := spawn_scene(SLIME_SCENE)
	var start: int = slime.health
	slime.apply_hit(1, 0.1, Vector2.ZERO)
	assert_eq(slime.health, start - 1, "PV du slime après un coup")


func test_slime_dies_once() -> void:
	var slime := spawn_scene(SLIME_SCENE)
	var deaths: Array = [0]
	slime.died.connect(func() -> void: deaths[0] += 1)

	slime.apply_hit(slime.max_health, 0.1, Vector2.ZERO)
	slime.apply_hit(5, 0.1, Vector2.ZERO)
	slime.die()

	assert_eq(deaths[0], 1, "le signal died ne doit être émis qu'une fois")
	assert_true(slime.is_queued_for_deletion(), "le slime mort est supprimé")


func test_negative_damage_cannot_overheal() -> void:
	var slime := spawn_scene(SLIME_SCENE)
	slime.apply_hit(-10, 0.0, Vector2.ZERO)
	assert_true(slime.health <= slime.max_health, "PV du slime <= PV max")
