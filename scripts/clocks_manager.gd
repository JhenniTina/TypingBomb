extends Node2D

signal clock_special_triggered(clock_name: String)

@export var reactor_pointer: Node2D
@export var pressurizer_pointer: Node2D
@export var condenser_pointer: Node2D
@export var thermometer_pointer: Sprite2D
@export var cool_speed: float = 8.0
@export var max_danger: float = 100.0

const CLOCK_NAMES: Array[String] = ["reactor", "pressurizer", "condenser", "thermometer"]

var danger: float = 0.0
var clocks_danger: Dictionary = {
	"reactor": 0.0,
	"pressurizer": 0.0,
	"condenser": 0.0,
	"thermometer": 0.0
}
var cooling_clocks: Dictionary = {
	"reactor": false,
	"pressurizer": false,
	"condenser": false,
	"thermometer": false
}
var frozen_clocks: Dictionary = {
	"reactor": false,
	"pressurizer": false,
	"condenser": false,
	"thermometer": false
}
var special_triggered: Dictionary = {
	"reactor": false,
	"pressurizer": false,
	"condenser": false,
	"thermometer": false
}
var tap_timers: Dictionary = {
	"reactor": 0.0,
	"pressurizer": 0.0,
	"condenser": 0.0,
	"thermometer": 0.0
}
var pointers: Dictionary = {}
var has_fifth_gear: bool = false
var has_energy: bool = true

func _ready() -> void:
	pointers = {
		"reactor": reactor_pointer,
		"pressurizer": pressurizer_pointer,
		"condenser": condenser_pointer,
		"thermometer": thermometer_pointer
	}

func update_clocks(delta: float) -> void:
	danger = 0.0
	for clock_name in clocks_danger:
		if tap_timers[clock_name] > 0.0:
			tap_timers[clock_name] -= delta
		
		if frozen_clocks[clock_name]:
			continue

		if cooling_clocks[clock_name] and has_energy:
			clocks_danger[clock_name] = max(-25.0, clocks_danger[clock_name] - delta * cool_speed)
		else:
			clocks_danger[clock_name] = min(25.0, clocks_danger[clock_name] + delta / 2.0)
		
		if clocks_danger[clock_name] <= -25.0:
			if not special_triggered[clock_name]:
				special_triggered[clock_name] = true
				clock_special_triggered.emit(clock_name)
		elif clocks_danger[clock_name] > -20.0:
			special_triggered[clock_name] = false

		danger += abs(clocks_danger[clock_name])

	_update_visuals()

func set_cooling(clock_name: String, is_cooling: bool) -> void:
	if not clocks_danger.has(clock_name) or frozen_clocks[clock_name]: return

	cooling_clocks[clock_name] = is_cooling

	if is_cooling and has_fifth_gear and has_energy:
		if tap_timers[clock_name] > 0.0:
			clocks_danger[clock_name] = 0.0 if clocks_danger[clock_name] > 0.0 else -25.0
			_update_visuals()
			tap_timers[clock_name] = 0.0
		else:
			tap_timers[clock_name] = 0.3

func reset_cooling() -> void:
	for clock_name in cooling_clocks: cooling_clocks[clock_name] = false

func add_danger_all(value: float) -> void:
	for clock_name in clocks_danger:
		if frozen_clocks[clock_name]:
			continue
		if not (cooling_clocks[clock_name] and has_energy):
			clocks_danger[clock_name] = clampf(clocks_danger[clock_name] + value, -25.0, 25.0)

func freeze_clock(clock_name: String) -> void:
	max_danger = 75.0
	frozen_clocks[clock_name] = true
	cooling_clocks[clock_name] = false
	clocks_danger[clock_name] = 0.0
	pointers[clock_name].modulate = Color(0.55, 0.85, 1.0)
	_update_visuals()

func is_clock_frozen(clock_name: String) -> bool:
	return frozen_clocks[clock_name]

func highlight_clock(index: int) -> void:
	for i in range(CLOCK_NAMES.size()):
		var clock_name = CLOCK_NAMES[i]
		if i == index: pointers[clock_name].modulate = Color(1.6, 1.6, 1.2)
		elif frozen_clocks[clock_name]: pointers[clock_name].modulate = Color(0.55, 0.85, 1.0)
		else: pointers[clock_name].modulate = Color.WHITE

func clear_clock_highlight() -> void:
	for clock_name in CLOCK_NAMES:
		if frozen_clocks[clock_name]: pointers[clock_name].modulate = Color(0.55, 0.85, 1.0)
		else: pointers[clock_name].modulate = Color.WHITE

func _update_visuals() -> void:
	reactor_pointer.rotation_degrees = clocks_danger["reactor"] * -6.5
	pressurizer_pointer.rotation_degrees = clocks_danger["pressurizer"] * -6.5
	condenser_pointer.rotation_degrees = clocks_danger["condenser"] * -6.5
	thermometer_pointer.position.x = -20 + clocks_danger["thermometer"] * 40

func get_active_cooling_count() -> int:
	var count = 0
	for clock_name in cooling_clocks:
		if cooling_clocks[clock_name] and not frozen_clocks[clock_name]:
			count += 1
	return count
