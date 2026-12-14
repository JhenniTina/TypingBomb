extends PointLight2D

var base_light_color: Color
var base_light_energy: float
var pulse_time: float = 6

func _ready() -> void:
	base_light_color = color
	base_light_energy = energy

func update_danger_light(delta: float, danger: float, max_danger: float) -> void:
	var danger_ratio = clamp(danger / max_danger, 0, 1)
	color = base_light_color.lerp(Color.RED, danger_ratio)
	
	if danger >= 75:
		pulse_time += delta * 6
		var wave = (sin(pulse_time) + 1) / 2
		energy = lerp(0.4, 1.6, wave)
	else:
		pulse_time = 0
		energy = base_light_energy

func turn_off_light(is_off: bool):
	if is_off:
		pass 
