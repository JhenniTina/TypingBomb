extends Node2D

@export var lights: Array[PointLight2D] = []

var bg_color_normal: Color = Color(0.478, 0.522, 0.502)
var bg_color_off: Color = Color(0.198, 0.223, 0.212)

func set_lights_off(is_off: bool) -> void:
	for light in lights:
		light.visible = not is_off
	$CanvasModulate.color = bg_color_off if is_off else bg_color_normal

func update_danger_light(delta: float, danger: float, max_danger: float) -> void:
	$TopLight.update_danger_light(delta, danger, max_danger)
