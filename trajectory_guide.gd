## Outil de level design : prévisualise dans l'éditeur 2D la trajectoire réelle
## du joueur (saut, dash, plané) en relisant les valeurs exportées du Player
## pointé par player_path, pour poser les plateformes à la bonne distance
## sans deviner. Hypothèses simplificatrices : direction horizontale tenue
## en continu vers "facing" pendant tout le vol, double saut déclenché au
## sommet du premier saut (scénario "distance maximale"). Ne dessine rien
## hors de l'éditeur (Engine.is_editor_hint()).

@tool
extends Node2D
class_name TrajectoryGuide

@export var player_path: NodePath

@export_group("Affichage")
@export var show_jump_min: bool = true
@export var show_jump_max: bool = true
@export var show_double_jump: bool = false
@export var show_dash: bool = false
@export var show_glide: bool = false

@export_group("Scénario")
@export_range(-1.0, 1.0, 2.0) var facing: float = 1.0
@export_range(0.0, 1.0, 0.05) var start_horizontal_speed_ratio: float = 1.0
@export var simulation_time: float = 1.2
@export var point_spacing_px: int = 50

const DT: float = 1.0 / 60.0


func _ready() -> void:
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	queue_redraw()


func _get_player() -> Node:
	if player_path.is_empty():
		return null
	return get_node_or_null(player_path)


func _val(prop: String, default_value):
	var p := _get_player()
	if p != null and prop in p:
		return p.get(prop)
	return default_value


func _draw() -> void:
	if not Engine.is_editor_hint():
		return

	if show_jump_min:
		_draw_path(_simulate_jump(false, false), Color(1.0, 0.9, 0.2))
	if show_jump_max:
		_draw_path(_simulate_jump(true, false), Color(1.0, 0.5, 0.1))
	if show_double_jump:
		_draw_path(_simulate_jump(true, true), Color(1.0, 0.2, 0.2))
	if show_dash:
		_draw_path(_simulate_dash(), Color(0.2, 0.9, 1.0))
	if show_glide:
		_draw_path(_simulate_glide(), Color(0.3, 1.0, 0.4))


func _draw_path(points: PackedVector2Array, color: Color) -> void:
	if points.size() < 2:
		return

	draw_polyline(points, color, 2.0)

	var last_marked_x: int = -1000000
	for p in points:
		if int(p.x) - last_marked_x >= point_spacing_px:
			draw_circle(p, 3.0, color)
			last_marked_x = int(p.x)

	var end: Vector2 = points[points.size() - 1]
	draw_string(
		ThemeDB.fallback_font,
		end + Vector2(6.0, 0.0),
		"%d, %d" % [int(end.x), int(end.y)],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		color
	)


# ============================================================
# SAUT (simple + double)
# ============================================================

func _simulate_jump(hold_button: bool, with_double_jump: bool) -> PackedVector2Array:
	var points := PackedVector2Array()

	var jump_height: float = _val("jump_height", 120.0)
	var jump_apex_time: float = _val("jump_apex_time", 0.35)
	var jump_descent_time: float = _val("jump_descent_time", 0.30)
	var jump_hold_gravity_multiplier: float = _val("jump_hold_gravity_multiplier", 0.5)
	var jump_hold_max_time: float = _val("jump_hold_max_time", 0.20)
	var jump_cut_multiplier: float = _val("jump_cut_multiplier", 0.5)
	var jump_min_hold_time: float = _val("jump_min_hold_time", 0.08)
	var use_apex_gravity: bool = _val("use_apex_gravity", true)
	var apex_gravity_multiplier: float = _val("apex_gravity_multiplier", 0.5)
	var apex_velocity_threshold: float = _val("apex_velocity_threshold", 50.0)
	var max_fall_speed: float = _val("max_fall_speed", 900.0)

	var double_jump_unlocked: bool = _val("double_jump_unlocked", false)
	var double_jump_height: float = _val("double_jump_height", 100.0)
	var double_jump_apex_time: float = _val("double_jump_apex_time", 0.30)
	var double_jump_hold_max_time: float = _val("double_jump_hold_max_time", 0.20)

	var max_speed: float = _val("max_speed", 300.0)
	var air_acceleration: float = _val("air_acceleration", 900.0)
	var air_control: float = _val("air_control", 1.0)

	var pos := Vector2.ZERO
	var vel := Vector2(
		max_speed * start_horizontal_speed_ratio * facing,
		-2.0 * jump_height / jump_apex_time
	)

	var hold_timer: float = jump_hold_max_time if hold_button else 0.0
	var min_hold_timer: float = jump_min_hold_time
	var cut_pending: bool = not hold_button
	var used_double: bool = false

	points.append(pos)
	var t: float = 0.0

	while t < simulation_time:
		if with_double_jump and double_jump_unlocked and not used_double and vel.y >= 0.0 and t > 0.05:
			vel.y = -2.0 * double_jump_height / double_jump_apex_time
			hold_timer = double_jump_hold_max_time if hold_button else 0.0
			min_hold_timer = jump_min_hold_time
			cut_pending = not hold_button
			used_double = true

		var rising_gravity: float = 2.0 * jump_height / pow(jump_apex_time, 2.0)
		var falling_gravity: float = 2.0 * jump_height / pow(jump_descent_time, 2.0)

		if used_double:
			rising_gravity = 2.0 * double_jump_height / pow(double_jump_apex_time, 2.0)
			falling_gravity = 2.0 * double_jump_height / pow(jump_descent_time, 2.0)

		var gravity: float = rising_gravity if vel.y < 0.0 else falling_gravity

		if hold_button and vel.y < 0.0 and hold_timer > 0.0:
			gravity *= jump_hold_gravity_multiplier
		elif use_apex_gravity and absf(vel.y) < apex_velocity_threshold:
			gravity *= apex_gravity_multiplier

		vel.y = minf(vel.y + gravity * DT, max_fall_speed)

		hold_timer = maxf(hold_timer - DT, 0.0)
		min_hold_timer = maxf(min_hold_timer - DT, 0.0)

		if cut_pending and min_hold_timer <= 0.0:
			if vel.y < 0.0:
				vel.y *= jump_cut_multiplier
			cut_pending = false

		var target_speed: float = max_speed * facing
		vel.x = move_toward(vel.x, target_speed, air_acceleration * air_control * DT)

		pos += vel * DT
		t += DT
		points.append(pos)

	return points


# ============================================================
# DASH
# ============================================================

func _simulate_dash() -> PackedVector2Array:
	var points := PackedVector2Array()

	var dash_speed: float = _val("dash_speed", 800.0)
	var dash_duration: float = _val("dash_duration", 0.2)
	var dash_curve_enabled: bool = _val("dash_curve_enabled", false)
	var dash_curve_height: float = _val("dash_curve_height", 100.0)
	var dash_curve_x_ease: float = _val("dash_curve_x_ease", 0.6)
	var base_gravity: float = _val("base_gravity", 980.0)
	var max_fall_speed: float = _val("max_fall_speed", 900.0)

	var direction := Vector2(facing, 0.0)
	var curve_active: bool = dash_curve_enabled and absf(direction.y) < 0.01

	var t: float = 0.0
	while t <= dash_duration:
		var progress: float = clampf(t / dash_duration, 0.0, 1.0)
		var x_progress: float = progress

		if curve_active:
			x_progress += dash_curve_x_ease * progress * (1.0 - progress)

		var p := Vector2(
			direction.x * dash_speed * dash_duration * x_progress,
			direction.y * dash_speed * dash_duration * progress
		)

		if curve_active:
			var curve_offset: float = -dash_curve_height * 4.0 * progress * pow(1.0 - progress, 2.0)
			p.y += curve_offset

		points.append(p)
		t += DT

	var pos: Vector2 = points[points.size() - 1]
	var vel := Vector2(direction.x * dash_speed, 0.0)
	var remaining: float = simulation_time - dash_duration
	var t2: float = 0.0

	while t2 < remaining:
		vel.y = minf(vel.y + base_gravity * DT, max_fall_speed)
		pos += vel * DT
		points.append(pos)
		t2 += DT

	return points


# ============================================================
# PLANÉ
# ============================================================

func _simulate_glide() -> PackedVector2Array:
	var points := PackedVector2Array()

	var glide_gravity: float = _val("glide_gravity", 120.0)
	var glide_max_fall_speed: float = _val("glide_max_fall_speed", 80.0)
	var glide_activation_time: float = _val("glide_activation_time", 0.15)
	var base_gravity: float = _val("base_gravity", 980.0)
	var max_speed: float = _val("max_speed", 300.0)
	var air_acceleration: float = _val("air_acceleration", 900.0)
	var air_control: float = _val("air_control", 1.0)

	var pos := Vector2.ZERO
	var vel := Vector2(max_speed * start_horizontal_speed_ratio * facing, 0.0)
	var transition: float = 0.0
	var t: float = 0.0

	points.append(pos)

	while t < simulation_time:
		transition = minf(transition + DT, glide_activation_time)
		var ratio: float = 1.0

		if glide_activation_time > 0.0:
			ratio = clampf(transition / glide_activation_time, 0.0, 1.0)

		var target_gravity: float = lerpf(base_gravity, glide_gravity, ratio)
		vel.y = minf(vel.y + target_gravity * DT, glide_max_fall_speed)

		var target_speed: float = max_speed * facing
		vel.x = move_toward(vel.x, target_speed, air_acceleration * air_control * DT)

		pos += vel * DT
		t += DT
		points.append(pos)

	return points
