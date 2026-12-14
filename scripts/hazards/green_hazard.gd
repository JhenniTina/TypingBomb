class_name GreenHazard
extends Hazard

signal timer_updated(time_left: float, max_time: float)

var max_time: float = 10
var auto_trigger_delay: float = 0.35
var target_key_texture: Texture2D

func setup(game: Node2D) -> bool:
	var key = game.get_random_key()
	
	key.is_affected = true
	affected_keys.append(key)
	target_key_texture = key.key_sprite
	time_left = max_time
	return true

func _process(delta: float) -> void:
	if is_finished:
		return
	
	if affected_keys[0].is_immune and not affected_keys[0].is_broken:
		auto_trigger_delay -= delta
		if auto_trigger_delay <= 0:
			affected_keys[0].pulse_auto_press()
			finish(true)
			return
	
	time_left -= delta
	timer_updated.emit(maxf(0, time_left), max_time)
	
	if time_left <= 0: finish(false)

func on_key_input(key: Node2D, pressed: bool) -> void:
	if is_finished or not pressed:
		return
	
	if key == affected_keys[0]: finish(true)
