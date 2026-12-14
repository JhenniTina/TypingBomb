extends Node2D

signal hazard_failed
signal hazard_success
signal green_hazard_started(key_texture: Texture2D, max_time: float)
signal green_hazard_updated(time_left: float, max_time: float)
signal green_hazard_ended

@export var chance_increase_per_phase: float = 0.01
@export var max_spawn_chance: float = 0.9
@export var explosion_chance: float = 0.1
@export var phase_20_respawn_chance: float = 0.5

var current_phase: int = 1
var input_manager: Node2D
var hazards: Dictionary = {
	"red": {
		"script": preload("res://scripts/hazards/red_hazard.gd"),
		"base_chance": 0.5,
		"unlock_phase": 1,
		"unique": false
	},
	"blue": {
		"script": preload("res://scripts/hazards/blue_hazard.gd"),
		"base_chance": 0.3,
		"unlock_phase": 2,
		"unique": false
	},
	"blinking_red": {
		"script": preload("res://scripts/hazards/blinking_red_hazard.gd"),
		"base_chance": 0.025,
		"unlock_phase": 6,
		"unique": true
	},
	"green": {
		"script": preload("res://scripts/hazards/green_hazard.gd"),
		"base_chance": 0.025,
		"unlock_phase": 4,
		"unique": true
	},
	"purple": {
		"script": preload("res://scripts/hazards/purple_hazard.gd"),
		"base_chance": 0.01,
		"unlock_phase": 8,
		"unique": false
	},
}

func _on_spawn_timer_timeout() -> void:
	var phase_bonus = (current_phase - 1) * chance_increase_per_phase
	for hazard in hazards.values():
		if current_phase < hazard["unlock_phase"]:
			continue
		var chance = min(hazard["base_chance"] + phase_bonus, max_spawn_chance)
		if randf() <= chance:
			spawn_hazard(hazard["script"])

func _on_hazard_finished(hazard: Hazard, success: bool) -> void:
	if hazard is GreenHazard: green_hazard_ended.emit()

	if not success:
		if randf() <= explosion_chance:
			var target_key = hazard.get_explosion_target()
			if target_key and not target_key.is_broken:
				target_key.break_key()
		hazard_failed.emit()
	else:
		hazard_success.emit()
		if current_phase >= 20 and randf() <= phase_20_respawn_chance:
			spawn_hazard(hazard.get_script())

func spawn_hazard(script: GDScript) -> void:
	if input_manager == null: return
	if _is_unique_hazard(script) and _has_active_hazard(script): return

	var new_hazard: Hazard = script.new()

	if new_hazard.setup(input_manager):
		new_hazard.finished.connect(_on_hazard_finished)
		add_child(new_hazard)
		if new_hazard is GreenHazard:
			new_hazard.timer_updated.connect(func(t_left, t_max): green_hazard_updated.emit(t_left, t_max))
			green_hazard_started.emit(new_hazard.target_key_texture, new_hazard.max_time)
	else:
		new_hazard.free()

func _is_unique_hazard(script: GDScript) -> bool:
	for data in hazards.values():
		if data["script"] == script: return data["unique"]
	return false

func _has_active_hazard(script: GDScript) -> bool:
	for child in get_children():
		if child is Hazard and not child.is_finished and child.get_script() == script:
			return true
	return false

func clear_all_hazards() -> void:
	var had_green = _has_active_hazard(hazards["green"]["script"])
	for child in get_children():
		if child is Hazard:
			child.finished.disconnect(_on_hazard_finished)
			child.finish(true)
	if had_green:
		green_hazard_ended.emit()

func on_key_input(key: Node2D, pressed: bool) -> void:
	for child in get_children():
		if child is Hazard:
			child.on_key_input(key, pressed)
