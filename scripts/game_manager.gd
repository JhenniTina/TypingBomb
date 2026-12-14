extends Node2D

@onready var clocks_obj: Node2D = $Clocks
@onready var monitor_obj: Node2D = $Background/Panel
@onready var selection_banner_obj: CanvasLayer = $Selection
@onready var points_window_obj: Sprite2D = $PointsWindow
@onready var ads_manager_obj: Node = $Background/Panel/AdsContainer
@onready var energy_bar_obj: Node2D = $EnergyBar
@onready var instruction_paper_obj: CanvasLayer = $InstructionPaper

var max_energy: float = 100
var energy_gain_per_hazard: float = 18
var energy_drain_per_sec: float = 28
var energy: float = 100

const ARROW_TO_CLOCK = {
	"Up": "pressurizer",
	"Left": "reactor",
	"Down": "thermometer",
	"Right": "condenser"
}
enum GameState { PLAYING, INTERVAL, SELECTING, PHASE_INTRO, GAME_OVER }
var current_state: GameState = GameState.PLAYING

var failed_hazard_damage: int = 1
var radiation: float = 0
var max_radiation: float = 8

var game_phase: int = 1
var is_new_record: bool = false
var time_increase_per_phase: float = 3
var game_time: float = 30
var game_current_time: float = 0
var time_speed_multiplier: float = 1.0
var steel_keys_charges: int = 0
var is_timer_paused: bool = false

var points: int = 0
var pending_item: ItemShop = null
var interval_hint_visible: bool = false

var phase_papers: Dictionary = {
	1: [
		preload("res://sprites/papers/phase1_page1.png"),
		preload("res://sprites/papers/phase1_page2.png")
	],
	2: [preload("res://sprites/papers/phase2.png")],
	4: [
		preload("res://sprites/papers/phase4_page1.png"),
		preload("res://sprites/papers/phase4_page2.png")
	],
	6: [preload("res://sprites/papers/phase6.png")],
	8: [preload("res://sprites/papers/phase8.png")]
}

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.play_bgm(AudioManager.bgm_game)

	points_window_obj.set_points(points)
	$Shop.update_player_points(points)
	$Hazards.input_manager = $KeyboardManager
	$Hazards.current_phase = game_phase
	$KeyboardManager.key_util_input.connect(_on_key_util_input)
	$KeyboardManager.key_input.connect(_on_key_input)
	$KeyboardManager.set_key_locked("Space", true)
	$Shop.item_bought.connect(_on_item_bought)
	selection_banner_obj.selection_confirmed.connect(_on_selection_confirmed)
	selection_banner_obj.selection_cancelled.connect(_on_selection_cancelled)
	selection_banner_obj.key_preview_changed.connect(_on_key_preview_changed)
	selection_banner_obj.clock_preview_changed.connect(_on_clock_preview_changed)
	$Hazards.hazard_failed.connect(func():
		clocks_obj.add_danger_all(failed_hazard_damage)
		AudioManager.play_sfx(AudioManager.sfx_hazard_fail)
	)
	$Hazards.hazard_success.connect(_on_hazard_success)
	$Hazards.green_hazard_started.connect(_on_green_hazard_started)
	$Hazards.green_hazard_updated.connect(_on_green_hazard_updated)
	$Hazards.green_hazard_ended.connect(_on_green_hazard_ended)
	ads_manager_obj.input_manager = $KeyboardManager
	if SaveManager.save_best_phase(game_phase): is_new_record = true

	energy = max_energy
	energy_bar_obj.update_energy(energy, max_energy)
	start_phase_intro()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if current_state == GameState.PLAYING:
		if not is_timer_paused:
			game_current_time += delta * time_speed_multiplier
			if game_current_time >= game_time:
				interval_phase()

		var active_cooling: int = clocks_obj.get_active_cooling_count()
		if active_cooling > 0 and energy > 0:
			energy = max(0, energy - energy_drain_per_sec * active_cooling * delta)

		clocks_obj.has_energy = energy > 0
		clocks_obj.update_clocks(delta)
		energy_bar_obj.update_energy(energy, max_energy)

		if clocks_obj.danger >= clocks_obj.max_danger: trigger_game_over()

	var should_show_hint: bool = (current_state == GameState.INTERVAL and not $Shop.is_open)
	if should_show_hint != interval_hint_visible:
		interval_hint_visible = should_show_hint
		if should_show_hint: selection_banner_obj.show_interval_hint()
		else: selection_banner_obj.hide_interval_hint()

	failed_hazard_damage = max(1, int(radiation))
	monitor_obj.update_radiation_visuals(radiation, max_radiation)
	monitor_obj.update_timer_visuals(game_current_time, game_time)
	$Lights.update_danger_light(delta, clocks_obj.danger, clocks_obj.max_danger)

func _unhandled_input(event: InputEvent) -> void:
	if current_state == GameState.SELECTING:
		selection_banner_obj.handle_unhandled_input(event)
	elif current_state == GameState.INTERVAL and not $Shop.is_open:
		if event.is_action_pressed("ui_cancel"):
			if $Shop.is_open: $Shop.close_shop()
			next_phase()
			get_viewport().set_input_as_handled()

func _on_key_util_input(key: Node2D, pressed: bool) -> void:
	if not current_state == GameState.PLAYING and not current_state == GameState.INTERVAL:
		return

	if key.key_id == "Space" and pressed:
		$Shop.toggle_shop()
		return

	if ARROW_TO_CLOCK.has(key.key_id):
		var clock_name = ARROW_TO_CLOCK[key.key_id]
		clocks_obj.set_cooling(clock_name, pressed)

func _on_key_input(key: Node2D, pressed: bool) -> void:
	if current_state == GameState.SELECTING:
		if not pressed:
			return
		if key.key_id == "Enter":
			if selection_banner_obj.can_select_enter_as_key():
				selection_banner_obj.select_key(key)
				get_viewport().set_input_as_handled()
		else:
			selection_banner_obj.select_key(key)
		return

	if current_state != GameState.PLAYING or key.is_broken:
		return

	$Hazards.on_key_input(key, pressed)
	ads_manager_obj.on_key_input(key, pressed)


func interval_phase() -> void:
	current_state = GameState.INTERVAL
	game_current_time = 0
	AudioManager.play_sfx(AudioManager.sfx_phase_change, 0.0, 0.0)

	clocks_obj.reset_cooling()
	$Hazards.clear_all_hazards()
	$KeyboardManager.set_all_keys_locked(true, "Space")
	$KeyboardManager.set_key_locked("Space", false)
	$Hazards/SpawnTimer.stop()
	monitor_obj.set_monitor_off(true)
	$Lights.set_lights_off(true)
	points_window_obj.set_screen_on(true)
	ads_manager_obj.stop_spawning()
	ads_manager_obj.clear_all_ads()

func next_phase() -> void:
	game_phase += 1
	if SaveManager.save_best_phase(game_phase): is_new_record = true
	game_time += time_increase_per_phase
	radiation = min(max_radiation, radiation + 1)
	game_current_time = 0
	
	if game_phase >= 4: $Background/Panel/AdsContainer.can_spawn_ad = true

	$Hazards.current_phase = game_phase
	start_phase_intro()

func start_phase_intro() -> void:
	current_state = GameState.PHASE_INTRO
	AudioManager.play_sfx(AudioManager.sfx_phase_change, 0, 0)

	clocks_obj.reset_cooling()
	$Hazards/SpawnTimer.stop()
	ads_manager_obj.stop_spawning()
	$KeyboardManager.set_all_keys_locked(true)
	$Lights.set_lights_off(false)
	points_window_obj.set_screen_on(false)
	
	if phase_papers.has(game_phase):
		var pages: Array[Texture2D] = []
		pages.assign(phase_papers[game_phase])
		instruction_paper_obj.show_paper(pages)
		await instruction_paper_obj.paper_finished
	
	monitor_obj.show_phase_intro(game_phase)

	await get_tree().create_timer(2).timeout

	monitor_obj.hide_phase_intro()
	$KeyboardManager.set_all_keys_locked(false, "Space")
	$Hazards/SpawnTimer.start()
	ads_manager_obj.start_spawning()
	current_state = GameState.PLAYING

func trigger_game_over() -> void:
	if current_state == GameState.GAME_OVER:
		return
	current_state = GameState.GAME_OVER

	AudioManager.stop_bgm()
	if SaveManager.save_best_phase(game_phase): is_new_record = true
	clocks_obj.reset_cooling()
	$Hazards/SpawnTimer.stop()
	$Hazards.clear_all_hazards()
	ads_manager_obj.stop_spawning()
	ads_manager_obj.clear_all_ads()
	$KeyboardManager.set_all_keys_locked(true)
	$Lights.set_lights_off(true)
	$GameOver.play_game_over(game_phase, is_new_record)


func _on_hazard_success() -> void:
	radiation = max(0, radiation - 0.05)
	add_points(1)
	add_energy(energy_gain_per_hazard)
	AudioManager.play_sfx(AudioManager.sfx_hazard_success)

func _on_green_hazard_started(key_texture: Texture2D, max_time: float) -> void:
	is_timer_paused = true
	monitor_obj.show_green_hazard(key_texture, max_time)

func _on_green_hazard_updated(time_left: float, max_time: float) -> void:
	monitor_obj.update_green_hazard_timer(time_left, max_time)

func _on_green_hazard_ended() -> void:
	is_timer_paused = false
	monitor_obj.hide_green_hazard()


func _on_item_bought(item: ItemShop) -> void:
	if item.target_type == ItemShop.TargetType.NONE:
		add_points(-item.item_price)
		_apply_item_effect(item.effect_type, null)
		return

	pending_item = item
	current_state = GameState.SELECTING
	get_viewport().gui_release_focus()
	$Shop.close_shop()

	if item.target_type == ItemShop.TargetType.KEY:
		$KeyboardManager.set_all_keys_locked(false, "Space")

	selection_banner_obj.start_selection(item.effect_type)

func _on_key_preview_changed(previous_key: Key, new_key: Key) -> void:
	if previous_key: previous_key.set_preview_highlight(false)
	if new_key: new_key.set_preview_highlight(true)

func _on_selection_confirmed(effect: ItemShop.EffectType, target: Variant) -> void:
	if pending_item:
		add_points(-pending_item.item_price)
		pending_item = null
	$Shop.confirm_pending_purchase()
	_apply_item_effect(effect, target)
	_end_selection()

func _on_selection_cancelled() -> void:
	pending_item = null
	$Shop.cancel_pending_purchase()
	_end_selection()

func _end_selection() -> void:
	current_state = GameState.INTERVAL
	clocks_obj.clear_clock_highlight()
	$KeyboardManager.set_all_keys_locked(true, "Space")
	$KeyboardManager.set_key_locked("Space", false)
	$Shop.open_shop()

func _on_clock_preview_changed(clock_index: int) -> void:
	clocks_obj.highlight_clock(clock_index)

func _apply_item_effect(effect: ItemShop.EffectType, target: Variant) -> void:
	AudioManager.play_sfx(AudioManager.sfx_shop_buy)
	match effect:
		ItemShop.EffectType.SCREWDRIVER:
			target.repair_key()
		ItemShop.EffectType.AUTO_KEY:
			target.set_auto_key(true)
		ItemShop.EffectType.FREEZE_CLOCK:
			clocks_obj.freeze_clock(target)
		ItemShop.EffectType.FIFTH_GEAR:
			clocks_obj.has_fifth_gear = true
		ItemShop.EffectType.AD_BLOCKER:
			monitor_obj.set_ads_blocked(true)
			ads_manager_obj.set_ads_blocked(true)
		ItemShop.EffectType.TURBO_ENTER:
			$KeyboardManager.turbo_enter_charges += 3
		ItemShop.EffectType.OVERCLOCK:
			time_speed_multiplier += 0.25
		ItemShop.EffectType.STEEL_KEYS:
			steel_keys_charges += 1

func use_steel_shield() -> bool:
	if steel_keys_charges > 0:
		steel_keys_charges -= 1
		return true
	return false

func add_points(amount: int) -> void:
	points = max(0, points + amount)
	points_window_obj.set_points(points)
	$Shop.update_player_points(points)

func add_energy(amount: float) -> void:
	energy = clamp(energy + amount, 0, max_energy)
	energy_bar_obj.update_energy(energy, max_energy)
