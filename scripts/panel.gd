extends Node2D

@export var radiation_sprites: Array[Texture2D] = []
var ads_blocked: bool = false
var is_monitor_off: bool = false
var is_green_hazard_active: bool = false
var active_ad_nodes: Dictionary = {}

func _ready() -> void:
	$GreenHazardDisplay.visible = false

func update_radiation_visuals(radiation: float, max_radiation: float):
	var gap = max_radiation / radiation_sprites.size()
	var sprite_to_show = radiation_sprites[int(radiation/gap)]
	$Radiation.texture = sprite_to_show

func update_timer_visuals(current_time: float, max_time: float) -> void:
	var time_left = max(0, max_time - current_time)
	var progress = clamp(current_time / max_time, 0, 1)
	
	$TimerBar/TimerProgressBar.value = progress * 100

func set_monitor_off(is_off: bool) -> void:
	is_monitor_off = is_off
	
	if is_off: is_green_hazard_active = false
	
	for child in get_children():
		if child.name == "BGPanel": continue
		if child.name == "GreenHazardDisplay" or child.name == "PhaseLabel": child.visible = false
		elif child.name == "AdsContainer": child.visible = (not is_off) and (not ads_blocked)
		else: child.visible = not is_off

func show_green_hazard(key_texture: Texture2D, max_time: float) -> void:
	is_green_hazard_active = true
	for child in get_children():
		if child.name == "BGPanel": continue
		elif child.name == "AdsContainer": child.visible = not ads_blocked
		elif child.name == "GreenHazardDisplay": child.visible = true
		else: child.visible = false

	$GreenHazardDisplay/KeyTexture.texture = key_texture
	update_green_hazard_timer(max_time, max_time)

func update_green_hazard_timer(time_left: float, _max_time: float) -> void:
	if not is_green_hazard_active: return
	$GreenHazardDisplay/TimerLabel.text = "%.1fs" % time_left

func hide_green_hazard() -> void:
	is_green_hazard_active = false
	if not is_monitor_off: set_monitor_off(false)

func set_ads_blocked(blocked: bool) -> void:
	ads_blocked = blocked
	$AdsContainer.visible = not blocked

func show_phase_intro(phase: int) -> void:
	is_monitor_off = false
	is_green_hazard_active = false
	for child in get_children():
		if child.name == "BGPanel": continue
		elif child.name == "PhaseLabel": child.visible = true
		else: child.visible = false

	$PhaseLabel.text = "PHASE %d" % phase

func hide_phase_intro() -> void:
	$PhaseLabel.visible = false
	set_monitor_off(false)
