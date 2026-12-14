class_name BlinkingRedHazard
extends Hazard

const COLOR_RED: Color = Color(1, 0.1, 0.1)

var max_time: float = 5
var max_blink_interval: float = 0.45
var min_blink_interval: float = 0.07
var blink_timer: float = 0
var is_lit: bool = true
var auto_trigger_delay: float = 0.35
var input_manager: Node2D

func setup(game: Node2D) -> bool:
	input_manager = game
	var key = game.get_random_key()
	if key == null: return false

	key.is_affected = true
	affected_keys.append(key)
	time_left = max_time
	is_lit = true
	blink_timer = max_blink_interval
	key.change_color(COLOR_RED)
	return true

func _process(delta: float) -> void:
	if is_finished: return

	if affected_keys[0].is_immune and not affected_keys[0].is_broken:
		auto_trigger_delay -= delta
		if auto_trigger_delay <= 0:
			affected_keys[0].pulse_auto_press()
			finish(true)
			return

	time_left -= delta
	if time_left <= 0:
		_explode()
		finish(false)
		return

	var progress = 1.0 - (time_left / max_time)
	var current_interval = lerp(max_blink_interval, min_blink_interval, progress)

	blink_timer -= delta
	if blink_timer <= 0:
		is_lit = not is_lit
		blink_timer = current_interval
		affected_keys[0].change_color(COLOR_RED if is_lit else Color.WHITE)

func _explode() -> void:
	var center_key = affected_keys[0]
	if not center_key.is_broken: center_key.break_key()

	var neighbors = input_manager.get_four_adjacent_keys(center_key, true)
	for key in neighbors:
		if not key.is_broken: key.break_key()

func get_explosion_target() -> Key:
	return null

func on_key_input(key: Node2D, pressed: bool) -> void:
	if is_finished or not pressed: return
	if key == affected_keys[0]: finish(true)
