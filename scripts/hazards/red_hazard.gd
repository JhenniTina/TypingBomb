class_name RedHazard
extends Hazard

var max_time: float = 5
var auto_trigger_delay: float = 0.35

func setup(game: Node2D) -> bool:
	var key = game.get_random_key()
	if key == null:
		return false
	
	key.is_affected = true
	affected_keys.append(key)
	time_left = max_time
	return true

func _process(delta: float) -> void:
	if is_finished:
		return
	
	if affected_keys[0].is_immune and not affected_keys[0].is_broken:
		auto_trigger_delay -= delta
		if auto_trigger_delay <= 0.0:
			affected_keys[0].pulse_auto_press()
			finish(true)
			return
	
	time_left -= delta
	if time_left <= 0:
		finish(false)
		return
	
	var progress = 1.0 - (time_left / max_time)
	affected_keys[0].change_color(Color.WHITE.lerp(Color.RED, progress))

func on_key_input(key: Node2D, pressed: bool) -> void:
	if pressed and key in affected_keys:
		finish(true)
