extends Control

## Cadran "cycle du jour" façon Majora's Mask : une barre qui passe du
## jour à la nuit au fil de la boucle temporelle, avec une icône
## soleil/lune qui avance dessus, le numéro du jour et le minuteur.

@export var bar_size: Vector2 = Vector2(260.0, 16.0)
@export var margin_top: float = 12.0

@export var color_day: Color = Color(1.0, 0.85, 0.4)
@export var color_dusk: Color = Color(0.85, 0.35, 0.3)
@export var color_night: Color = Color(0.07, 0.07, 0.22)

var progress: float = 0.0 # 0 = début de la boucle, 1 = relance imminente
var day: int = 1


func _ready() -> void:
	custom_minimum_size = bar_size
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -bar_size.x / 2.0
	offset_right = bar_size.x / 2.0
	offset_top = margin_top
	offset_bottom = margin_top + bar_size.y + 24.0

	TimeLoop.time_updated.connect(_on_time_updated)
	TimeLoop.loop_restarted.connect(_on_loop_restarted)

	day = TimeLoop.current_day
	_on_time_updated(TimeLoop.time_remaining, TimeLoop.loop_duration)


func _on_time_updated(time_remaining: float, loop_duration: float) -> void:
	progress = 1.0 - clampf(time_remaining / loop_duration, 0.0, 1.0)
	queue_redraw()


func _on_loop_restarted(new_day: int) -> void:
	day = new_day
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, bar_size), Color(0.0, 0.0, 0.0, 0.5), true)

	var steps: int = 32

	for i in steps:
		var t0: float = float(i) / steps
		var t1: float = float(i + 1) / steps

		draw_rect(
			Rect2(
				Vector2(bar_size.x * t0, 0.0),
				Vector2(bar_size.x * (t1 - t0) + 1.0, bar_size.y)
			),
			_sky_color(t0),
			true
		)

	draw_rect(Rect2(Vector2.ZERO, bar_size), Color(1.0, 1.0, 1.0, 0.6), false, 2.0)

	var icon_x: float = bar_size.x * progress
	var icon_color: Color = Color.WHITE if progress < 0.5 else Color(0.85, 0.85, 1.0)
	draw_circle(Vector2(icon_x, bar_size.y / 2.0), bar_size.y * 0.6, icon_color)

	var remaining: float = maxf(TimeLoop.time_remaining, 0.0)
	var minutes: int = int(remaining) / 60
	var seconds: int = int(remaining) % 60
	var time_text: String = "%02d:%02d" % [minutes, seconds]

	var font: Font = ThemeDB.fallback_font
	var font_size: int = 16

	draw_string(
		font,
		Vector2(0.0, bar_size.y + 20.0),
		"Jour %d" % day,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size
	)

	draw_string(
		font,
		Vector2(bar_size.x - 50.0, bar_size.y + 20.0),
		time_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size
	)


func _sky_color(t: float) -> Color:
	if t < 0.5:
		return color_day.lerp(color_dusk, t / 0.5)

	return color_dusk.lerp(color_night, (t - 0.5) / 0.5)
