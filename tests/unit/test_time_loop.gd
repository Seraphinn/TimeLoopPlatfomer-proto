extends "res://tests/test_case.gd"

## Boucle temporelle et cadran jour/nuit.

const TIME_LOOP_SCRIPT := "res://time_loop.gd"
const DAY_CLOCK_SCRIPT := "res://day_clock.gd"


func _make_loop() -> Node:
	var loop: Node = load(TIME_LOOP_SCRIPT).new()
	loop.loop_duration = 10.0
	spawn(loop)
	loop.set_process(false) # on pilote _process à la main
	return loop


func test_loop_starts_full() -> void:
	var loop := _make_loop()
	assert_eq(loop.time_remaining, 10.0, "temps restant initial")
	assert_eq(loop.current_day, 1, "jour initial")


func test_loop_counts_down_and_notifies() -> void:
	var loop := _make_loop()
	var updates: Array = []
	loop.time_updated.connect(func(remaining: float, _d: float) -> void: updates.append(remaining))

	loop._process(2.5)

	assert_eq(loop.time_remaining, 7.5, "temps restant après 2,5 s")
	assert_eq(updates, [7.5], "signal time_updated")


func test_paused_loop_does_not_count_down() -> void:
	var loop := _make_loop()
	loop.running = false
	loop._process(5.0)
	assert_eq(loop.time_remaining, 10.0, "boucle en pause")


func test_loop_duration_is_positive() -> void:
	var loop: Node = load(TIME_LOOP_SCRIPT).new()
	assert_true(loop.loop_duration > 0.0, "durée de boucle > 0")
	loop.free()


func test_day_clock_progress_is_clamped() -> void:
	var clock: Control = spawn(load(DAY_CLOCK_SCRIPT).new())

	clock._on_time_updated(480.0, 480.0)
	assert_eq(clock.progress, 0.0, "début de boucle")

	clock._on_time_updated(240.0, 480.0)
	assert_eq(clock.progress, 0.5, "mi-boucle")

	clock._on_time_updated(-30.0, 480.0)
	assert_eq(clock.progress, 1.0, "temps négatif borné")

	clock._on_time_updated(9999.0, 480.0)
	assert_eq(clock.progress, 0.0, "temps excessif borné")
