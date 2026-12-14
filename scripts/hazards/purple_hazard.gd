class_name PurpleHazard
extends Hazard

const COLOR_PURPLE: Color = Color(0.65, 0.15, 0.95)

var move_interval: float = 2
var move_timer: float = 2
var input_manager: Node2D

func setup(game: Node2D) -> bool:
	input_manager = game
	var start_key = game.get_random_key_for_purple()
	if start_key == null: return false

	start_key.is_affected = true
	affected_keys.append(start_key)
	move_timer = move_interval
	start_key.change_color(COLOR_PURPLE)
	return true

func _process(delta: float) -> void:
	if is_finished: return

	move_timer -= delta
	if move_timer <= 0:
		move_timer = move_interval
		_move_to_adjacent()

func _move_to_adjacent() -> void:
	var current_key = affected_keys[0]
	var neighbors = input_manager.get_four_adjacent_keys(current_key, false)
	if neighbors.is_empty(): return

	var next_key = neighbors.pick_random()

	current_key.is_affected = false
	current_key.change_color(Color.WHITE)

	next_key.is_affected = true
	affected_keys[0] = next_key

	if next_key.is_immune: next_key.set_auto_key(false)

	next_key.change_color(COLOR_PURPLE)

func on_key_input(key: Node2D, pressed: bool) -> void:
	if is_finished or not pressed: return
	if key == affected_keys[0]: finish(true)
