extends CanvasLayer

signal selection_confirmed(effect: ItemShop.EffectType, target: Variant)
signal selection_cancelled
signal key_preview_changed(previous_key: Key, new_key: Key)
signal clock_preview_changed(clock_index: int)

const CLOCK_NAMES: Array[String] = ["thermometer", "reactor", "pressurizer", "condenser"]

@onready var banner: Control = $SelectionBanner
@onready var hint_panel: Control = $SelectionBanner/HintPanel
@onready var instructions_label: Label = $SelectionBanner/InstructionsLabel

var is_selecting: bool = false
var is_showing_hint: bool = false
var current_effect: ItemShop.EffectType
var selected_key: Key = null
var selected_clock_index: int = 0

var shown_y: float = 0.0
var hidden_y: float = 0.0
var active_tween: Tween = null

func _ready() -> void:
	await get_tree().process_frame
	shown_y = banner.position.y
	hidden_y = -banner.size.y - 40

	banner.position.y = hidden_y
	banner.modulate.a = 0
	hint_panel.visible = false
	visible = false

func show_interval_hint() -> void:
	if is_selecting: return
	is_showing_hint = true
	_set_hint_mode(true)
	_animate_in()

func hide_interval_hint() -> void:
	if is_selecting: return
	is_showing_hint = false
	_animate_out()

func start_selection(effect: ItemShop.EffectType) -> void:
	is_selecting = true
	is_showing_hint = false
	current_effect = effect
	selected_key = null
	selected_clock_index = 0

	_set_hint_mode(false)
	_update_selection_text()
	_animate_in()

	if effect == ItemShop.EffectType.FREEZE_CLOCK:
		clock_preview_changed.emit(selected_clock_index)

func can_select_enter_as_key() -> bool:
	return is_selecting and _is_key_effect(current_effect) and selected_key == null

func select_key(key: Key) -> void:
	if not is_selecting or not _is_key_effect(current_effect):
		return

	if current_effect == ItemShop.EffectType.SCREWDRIVER and not key.is_broken:
		return
	if current_effect == ItemShop.EffectType.AUTO_KEY and (key.is_broken or key.is_immune):
		return

	var prev = selected_key
	selected_key = key
	key_preview_changed.emit(prev, selected_key)
	_update_selection_text()

func handle_unhandled_input(event: InputEvent) -> void:
	if not is_selecting: return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel_selection()
		return

	if current_effect == ItemShop.EffectType.FREEZE_CLOCK:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
			selected_clock_index -= 1
			if selected_clock_index < 0:
				selected_clock_index = CLOCK_NAMES.size() - 1
			clock_preview_changed.emit(selected_clock_index)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
			selected_clock_index += 1
			if selected_clock_index >= CLOCK_NAMES.size():
				selected_clock_index = 0
			clock_preview_changed.emit(selected_clock_index)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_confirm_selection(CLOCK_NAMES[selected_clock_index])
	elif _is_key_effect(current_effect):
		if event.is_action_pressed("ui_accept") and selected_key != null:
			get_viewport().set_input_as_handled()
			var chosen = selected_key
			key_preview_changed.emit(selected_key, null)
			selected_key = null
			_confirm_selection(chosen)

func _confirm_selection(target: Variant) -> void:
	is_selecting = false
	_animate_out()
	selection_confirmed.emit(current_effect, target)

func _cancel_selection() -> void:
	is_selecting = false
	if selected_key != null:
		key_preview_changed.emit(selected_key, null)
		selected_key = null
	_animate_out()
	selection_cancelled.emit()

func _is_key_effect(effect: ItemShop.EffectType) -> bool:
	return effect == ItemShop.EffectType.SCREWDRIVER or effect == ItemShop.EffectType.AUTO_KEY

func _update_selection_text() -> void:
	match current_effect:
		ItemShop.EffectType.SCREWDRIVER:
			if selected_key == null:
				instructions_label.text = "Press a BROKEN key to repair"
			else:
				instructions_label.text = "Repair [%s]?" % selected_key.key_id
		ItemShop.EffectType.AUTO_KEY:
			if selected_key == null:
				instructions_label.text = "Press a key for AUTO-KEY"
			else:
				instructions_label.text = "Apply AUTO-KEY to [%s]?" % selected_key.key_id
		ItemShop.EffectType.FREEZE_CLOCK:
			instructions_label.text = "Use ARROWS to choose a gauge"

func _set_hint_mode(is_hint: bool) -> void:
	hint_panel.visible = is_hint
	$SelectionBanner/ConfirmPanel.visible = not is_hint
	$SelectionBanner/CancelPanel.visible = not is_hint
	instructions_label.visible = not is_hint

func _animate_in() -> void:
	if active_tween: active_tween.kill()

	visible = true
	active_tween = create_tween().set_parallel(true)
	active_tween.tween_property(banner, "position:y", shown_y, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	active_tween.tween_property(banner, "modulate:a", 1.0, 0.25)

func _animate_out() -> void:
	if not visible: return
	if active_tween: active_tween.kill()

	active_tween = create_tween().set_parallel(true)
	active_tween.tween_property(banner, "position:y", hidden_y, 0.25)
	active_tween.tween_property(banner, "modulate:a", 0.0, 0.25)
	active_tween.chain().tween_callback(func():
		visible = false
		hint_panel.visible = false
	)
