class_name BlueHazard
extends Hazard

var max_time: float = 5
var max_delay_time: float = 1
var time_stop_left: float = 0
var time_stop: bool = false

var min_length: int = 4
var max_length: int = 7
const COLOR_HEAD: Color = Color(0.2, 0.85, 1)
const COLOR_BODY: Color = Color(0.1, 0.60, 0.9)

var current_index: int = 0

func setup(game: Node2D) -> bool:
	var start_key = game.get_random_key(true)
	if start_key == null:
		return false
	
	var length = randi_range(min_length, max_length)
	var path: Array[Node2D] = [start_key]
	
	while path.size() < length:
		var current_key = path.back()
		var adjacent_key = game.get_adjacent_keys(current_key, 105, true)
		
		adjacent_key = adjacent_key.filter(func(k): return not (k in path))
		
		if adjacent_key.is_empty():
			break
		
		path.append(adjacent_key.pick_random())
	
	if path.size() < min_length:
		return false
	
	for key in path:
		key.is_affected = true
		affected_keys.append(key)
	
	time_left = max_time
	time_stop_left = max_delay_time
	_update_visuals()
	return true

func _process(delta: float) -> void:
	if is_finished: return
	
	if time_stop:
		time_stop_left -= delta
		if time_stop_left <= 0: time_stop = false
	else:
		time_left -= delta
		if time_left <= 0:
			finish(false)
			return
	
	_update_visuals()

func _update_visuals() -> void:
	var progress = 1.0 - (time_left / max_time)
	
	for i in range(affected_keys.size()):
		if i < current_index:
			affected_keys[i].change_color(Color.WHITE.lerp(COLOR_HEAD, 0.2))
		elif i == current_index:
			affected_keys[i].change_color(Color.WHITE.lerp(COLOR_HEAD, progress))
		else:
			affected_keys[i].change_color(Color.WHITE.lerp(COLOR_BODY, progress))

func get_explosion_target() -> Key:
	if current_index < affected_keys.size():
		return affected_keys[current_index]
	return null

func on_key_input(key: Node2D, pressed: bool) -> void:
	if is_finished or not pressed:
		return
	
	if not (key in affected_keys):
		return
	
	if key == affected_keys[current_index]:
		key.is_locked = true
		time_stop = true
		time_stop_left = max_delay_time
		current_index += 1
		
		if current_index >= affected_keys.size(): finish(true)
		else: _update_visuals()
	else: finish(false)
