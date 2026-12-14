extends Sprite2D

@onready var screen_light: PointLight2D = $ScreenLight
@onready var points_label: Label = $TextAnchor/PointsLabel

var displayed_points: int = 0
var target_points: int = 0
var is_screen_on: bool = false
var points_tween: Tween

func _ready() -> void:
	set_screen_on(false)
	set_points(0)

func set_points(amount: int) -> void:
	target_points = amount
	if is_screen_on: _animate_to_target()

func set_screen_on(is_on: bool) -> void:
	is_screen_on = is_on
	screen_light.enabled = is_on
	points_label.visible = is_on

	if is_on:
		points_label.text = str(displayed_points)
		_animate_to_target()
	else:
		if points_tween: points_tween.kill()
		displayed_points = target_points
		points_label.text = str(displayed_points)

func _animate_to_target() -> void:
	if points_tween: points_tween.kill()

	if displayed_points == target_points:
		points_label.text = str(displayed_points)
		return

	var diff = abs(target_points - displayed_points)
	var duration = clamp(diff * 0.08, 0.15, 1.2)

	points_tween = create_tween()
	points_tween.tween_method(_set_displayed_points, displayed_points, target_points, duration)

func _set_displayed_points(value: int) -> void:
	displayed_points = value
	points_label.text = str(displayed_points)
