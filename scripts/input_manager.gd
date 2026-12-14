extends Node2D

signal key_input(key: Key, pressed: bool)
signal key_util_input(key: Key, pressed: bool)

const LAYOUT_OVERRIDES = {
	KeyboardLayout.ABNT2: {
		KEY_QUOTELEFT: "'",
		KEY_MINUS: "-",
		KEY_EQUAL: "=",
		KEY_BRACKETLEFT: "´",
		KEY_BRACKETRIGHT: "[",
		KEY_SEMICOLON: "Ç",
		KEY_APOSTROPHE: "~",
		KEY_BACKSLASH: "]",
		KEY_SECTION: "\\",
		KEY_COMMA: ",",
		KEY_PERIOD: ".",
		KEY_SLASH: ";",
	},
	KeyboardLayout.ISO: {
		KEY_QUOTELEFT: "`",
		KEY_MINUS: "-",
		KEY_EQUAL: "=",
		KEY_BRACKETLEFT: "[",
		KEY_BRACKETRIGHT: "]",
		KEY_SEMICOLON: ";",
		KEY_APOSTROPHE: "'",
		KEY_BACKSLASH: "#",
		KEY_SECTION: "\\",
		KEY_COMMA: ",",
		KEY_PERIOD: ".",
		KEY_SLASH: "/",
	},
	KeyboardLayout.ANSI: {
		KEY_QUOTELEFT: "`",
		KEY_MINUS: "-",
		KEY_EQUAL: "=",
		KEY_BRACKETLEFT: "[",
		KEY_BRACKETRIGHT: "]",
		KEY_BACKSLASH: "\\",
		KEY_SEMICOLON: ";",
		KEY_APOSTROPHE: "'",
		KEY_COMMA: ",",
		KEY_PERIOD: ".",
		KEY_SLASH: "/",
	},
}

enum KeyboardLayout {
	ABNT2,
	ISO,
	ANSI
}

var keyboard_scenes: Dictionary = {
	KeyboardLayout.ABNT2: preload("res://scenes/keyboards/keyboard_abnt2.tscn"),
	KeyboardLayout.ANSI: preload("res://scenes/keyboards/keyboard_ansi.tscn"),
	KeyboardLayout.ISO: preload("res://scenes/keyboards/keyboard_iso.tscn")
}

var keyboard_root: Node2D
var keys_map: Dictionary = {}
var keys_util_map: Dictionary = {}
var current_layout = KeyboardLayout.ABNT2
var turbo_enter_charges: int = 0
var enter_tap_timer: float = 0

func _ready() -> void:
	current_layout = SaveManager.get_keyboard_layout()
	_load_keyboard_layout(current_layout)

	for key in $KeyboardUtils.get_children():
		keys_util_map[key.key_id] = key

func _load_keyboard_layout(layout: KeyboardLayout) -> void:
	if keyboard_root: keyboard_root.queue_free()

	keys_map.clear()
	var scene: PackedScene = keyboard_scenes[layout]
	keyboard_root = scene.instantiate()
	add_child(keyboard_root)

	for key_line in keyboard_root.get_children():
		for key in key_line.get_children():
			if key is Key: keys_map[key.key_id] = key

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key_id = get_key_id(event, current_layout)
		print(key_id) if key_id != "" else print("vazio")

		if keys_map.has(key_id):
			var key_target = keys_map[key_id]
			if key_target.is_locked and event.pressed:
				return
			if not key_target.is_broken:
				key_target.is_pressed = event.pressed
				if event.pressed:
					AudioManager.play_sfx(AudioManager.sfx_key_press, -4)
			key_input.emit(key_target, event.pressed)
		elif keys_util_map.has(key_id):
			var key_target = keys_util_map[key_id]
			if key_target.is_locked and event.pressed:
				return
			key_target.is_pressed = event.pressed
			if event.pressed:
				AudioManager.play_sfx(AudioManager.sfx_key_press, -4)
			key_util_input.emit(key_target, event.pressed)

			if event.pressed and key_id == "Enter" and turbo_enter_charges > 0:
				_handle_turbo_enter_tap()

func set_all_keys_locked(is_locked: bool, exclude_key: String = "") -> void:
	for key in keys_map.values():
		if key.key_id != exclude_key: key.is_locked = is_locked
	for key in keys_util_map.values():
		if key.key_id != exclude_key: key.is_locked = is_locked

func set_key_locked(key_id: String, is_locked: bool) -> void:
	if keys_map.has(key_id): keys_map[key_id].is_locked = is_locked
	elif keys_util_map.has(key_id): keys_util_map[key_id].is_locked = is_locked

func get_random_key(exclude_auto: bool = false) -> Node2D:
	var free_keys = keys_map.values().filter(func(k):
		return not k.is_affected and (not exclude_auto or not k.is_immune)
	)
	if free_keys.is_empty(): return null
	return free_keys.pick_random()

func get_random_key_for_ad(excluded_keys: Array[Key] = []) -> Key:
	var valid_keys = keys_map.values().filter(func(k):
		return not k.is_broken and not (k in excluded_keys)
	)
	if valid_keys.is_empty():
		return null
	return valid_keys.pick_random()

func get_random_key_for_purple() -> Node2D:
	var valid_keys: Array[Node2D] = []
	for key in keys_map.values():
		if key.is_affected or key.is_immune:
			continue

		var near_auto = false
		for neighbor in get_four_adjacent_keys(key, true):
			if neighbor.is_immune:
				near_auto = true
				break

		if not near_auto:
			valid_keys.append(key)

	if valid_keys.is_empty():
		return null
	return valid_keys.pick_random()

func get_key_id(event: InputEventKey, layout: KeyboardLayout) -> String:
	if event.physical_keycode == KEY_SHIFT:
		if event.location == KEY_LOCATION_LEFT: return "SHIFT_L"
		return "SHIFT_R"

	if layout == KeyboardLayout.ABNT2 and event.keycode == KEY_SLASH:
		return "/"
	if event.keycode == KEY_BACKSLASH:
		return "\\"

	var overrides = LAYOUT_OVERRIDES[layout]
	if overrides.has(event.physical_keycode):
		return overrides[event.physical_keycode]

	var code = event.physical_keycode if event.physical_keycode != KEY_NONE and event.physical_keycode != KEY_UNKNOWN else event.keycode
	return OS.get_keycode_string(code)

func get_adjacent_keys(origin_key: Node2D, max_distance: float = 105, exclude_auto: bool = false) -> Array[Node2D]:
	var adjacent_keys: Array[Node2D] = []
	for key in keys_map.values():
		if key == origin_key or key.is_affected:
			continue
		if exclude_auto and key.is_immune:
			continue

		var dist_x = abs(origin_key.global_position.x - key.global_position.x)
		var dist_y = abs(origin_key.global_position.y - key.global_position.y)
		if dist_x <= max_distance and dist_y <= 30:
			adjacent_keys.append(key)
	return adjacent_keys

func get_four_adjacent_keys(origin_key: Node2D, include_affected: bool = false, max_distance: float = 130) -> Array[Node2D]:
	var best_keys = {"left": null, "right": null, "up": null, "down": null}
	var best_dists = {"left": INF, "right": INF, "up": INF, "down": INF}

	for key in keys_map.values():
		if key == origin_key: continue
		if not include_affected and key.is_affected: continue

		var diff = key.global_position - origin_key.global_position
		var dist = diff.length()
		if dist > max_distance: continue

		var dir = ""
		if abs(diff.x) >= abs(diff.y):
			if diff.x < 0: dir = "left"
			else: dir = "right"
		else:
			if diff.y < 0: dir = "up"
			else: dir = "down"

		if dist < best_dists[dir]:
			best_dists[dir] = dist
			best_keys[dir] = key

	var result: Array[Node2D] = []
	for key in best_keys.values():
		if key != null: result.append(key)
	return result

func _handle_turbo_enter_tap() -> void:
	if enter_tap_timer > 0:
		enter_tap_timer = 0
		_trigger_turbo_enter()
	else: enter_tap_timer = 0.3

func _trigger_turbo_enter() -> void:
	turbo_enter_charges -= 1
	var lines = keyboard_root.get_children()

	var chosen_line = lines.pick_random()
	for key in chosen_line.get_children():
		if key is Key and not key.is_broken:
			key.pulse_auto_press()
			key_input.emit(key, true)
