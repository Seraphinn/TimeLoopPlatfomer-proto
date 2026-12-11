extends CanvasLayer

## HUD de la boucle temporelle : barre jour/nuit, jour courant,
## heure en jeu et temps réel restant avant la fin de la boucle.

@onready var day_label: Label = %DayLabel
@onready var clock_label: Label = %ClockLabel
@onready var time_left_label: Label = %TimeLeftLabel
@onready var day_night_bar: TextureRect = %DayNightBar
@onready var marker: ColorRect = %Marker


func _ready() -> void:
	day_night_bar.texture = build_day_night_texture()
	TimeLoop.time_changed.connect(_on_time_changed)
	TimeLoop.loop_reset.connect(_on_loop_reset)
	refresh()


func _on_time_changed(_progress: float) -> void:
	refresh()


func _on_loop_reset(_day: int) -> void:
	refresh()


func refresh() -> void:
	day_label.text = "Jour %d" % TimeLoop.day
	clock_label.text = TimeLoop.get_clock_text()
	time_left_label.text = TimeLoop.get_time_left_text()

	var bar_width: float = day_night_bar.size.x
	marker.position.x = (
		day_night_bar.position.x
		+ TimeLoop.get_progress() * bar_width
		- marker.size.x * 0.5
	)
	marker.color = Color(0.85, 0.9, 1.0) if TimeLoop.is_night() \
		else Color(1.0, 0.9, 0.3)


## Construit le dégradé de la barre à partir des heures de la boucle,
## pour qu'il reste juste si start_hour ou hours_per_loop changent.
func build_day_night_texture() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array()
	gradient.colors = PackedColorArray()

	const STEPS: int = 48

	for i in STEPS + 1:
		var t: float = float(i) / STEPS
		var hour: float = fmod(
			TimeLoop.start_hour + t * TimeLoop.hours_per_loop,
			24.0
		)
		gradient.add_point(t, sky_color(hour))

	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 256
	return texture


func sky_color(hour: float) -> Color:
	var night := Color(0.05, 0.07, 0.2)
	var dawn := Color(0.95, 0.55, 0.3)
	var day := Color(0.45, 0.75, 1.0)
	var dusk := Color(0.85, 0.35, 0.35)

	if hour < 5.0:
		return night
	if hour < 6.5:
		return night.lerp(dawn, (hour - 5.0) / 1.5)
	if hour < 8.0:
		return dawn.lerp(day, (hour - 6.5) / 1.5)
	if hour < 17.5:
		return day
	if hour < 19.0:
		return day.lerp(dusk, (hour - 17.5) / 1.5)
	if hour < 20.5:
		return dusk.lerp(night, (hour - 19.0) / 1.5)
	return night
