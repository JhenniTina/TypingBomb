extends Node2D

@onready var bar: TextureProgressBar = $ProgressBar

@export var normal_color: Color = Color.WHITE
@export var low_color: Color = Color(1.0, 0.3, 0.3)
@export var low_threshold: float = 0.25

func update_energy(current: float, max_value: float) -> void:
	bar.max_value = max_value
	bar.value = clampf(current, 0.0, max_value)

	var ratio = bar.value / max_value
	if ratio <= low_threshold: bar.modulate = low_color
	else: bar.modulate = normal_color
