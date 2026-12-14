class_name Ad
extends Node

signal closed(ad: Ad)

var ad_id: int = 0
var target_key: Key = null
var relocate_time: float = 4.0
var relocate_timer: float = 0.0
var auto_trigger_delay: float = 0.35
var is_closed: bool = false
var pick_key_fn: Callable

func setup(id: int, pick_fn: Callable, relocate_interval: float = 4.0) -> bool:
	ad_id = id
	pick_key_fn = pick_fn
	relocate_time = relocate_interval
	return _assign_new_key()

func _process(delta: float) -> void:
	if is_closed or target_key == null: return

	if target_key.is_immune and not target_key.is_broken:
		auto_trigger_delay -= delta
		if auto_trigger_delay <= 0:
			target_key.pulse_auto_press()
			close()
		return

	relocate_timer -= delta
	if relocate_timer <= 0: _assign_new_key()

func _assign_new_key() -> bool:
	var new_key: Key = pick_key_fn.call(target_key)
	if new_key == null: return false

	target_key = new_key
	relocate_timer = relocate_time
	auto_trigger_delay = 0.35
	target_key.flash_ad()
	return true

func on_key_input(key: Key, pressed: bool) -> void:
	if is_closed or not pressed: return
	if key == target_key: close()

func close() -> void:
	if is_closed: return
	is_closed = true
	closed.emit(self)
	queue_free()
