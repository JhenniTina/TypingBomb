class_name Hazard
extends Node

signal finished(hazard: Hazard, success: bool)

var affected_keys: Array[Node2D] = []
var time_left: float = 5
var is_finished: bool = false

func setup(game: Node2D) -> bool:
	return true

func on_key_input(key: Node2D, pressed: bool) -> void:
	pass

func get_explosion_target() -> Key:
	if affected_keys.is_empty(): return null
	return affected_keys[0]

func finish(success: bool) -> void:
	if is_finished: return
	is_finished = true
	set_process(false)
	
	for key in affected_keys:
		key.is_affected = false
		key.is_locked = false
		key.change_color(Color.WHITE)
	
	finished.emit(self, success)
	queue_free()
