class_name SaveManager

const SAVE_PATH = "user://save_data.cfg"

static func get_keyboard_layout() -> int:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) != OK: return 0
	return config.get_value("settings", "keyboard_layout", 0)

static func save_keyboard_layout(layout_index: int) -> void:
	var config = ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("settings", "keyboard_layout", layout_index)
	config.save(SAVE_PATH)

static func get_best_phase() -> int:
	var config = ConfigFile.new()
	if config.load(SAVE_PATH) != OK: return 0
	return config.get_value("progress", "best_phase", 0)

static func save_best_phase(phase: int) -> bool:
	if phase <= get_best_phase(): return false

	var config = ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("progress", "best_phase", phase)
	config.save(SAVE_PATH)
	return true
