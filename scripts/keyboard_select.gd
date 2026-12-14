extends Control

@onready var warning_label: Label = $WarningLabel
@onready var selection_container: VBoxContainer = $SelectionContainer
@onready var cards: Array[Control] = [
	$SelectionContainer/CardsRow/ABNT2Card,
	$SelectionContainer/CardsRow/ISOCard,
	$SelectionContainer/CardsRow/ANSICard,
]

enum Step { INTRO_TEXT, SELECTING, TRANSITIONING }
var current_step: Step = Step.INTRO_TEXT
var selected_index: int = 0
var intro_tween: Tween

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	selected_index = clamp(SaveManager.get_keyboard_layout(), 0, cards.size() - 1)

	warning_label.visible = true
	warning_label.modulate.a = 0.0

	selection_container.visible = false
	selection_container.modulate.a = 0.0

	_update_selection_visuals(true)
	_play_intro_sequence()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if current_step == Step.TRANSITIONING: return

	if current_step == Step.INTRO_TEXT:
		if event.is_action_pressed("ui_accept"):
			_skip_to_selection()
			get_viewport().set_input_as_handled()
		return

	if current_step == Step.SELECTING:
		var is_key_down = event is InputEventKey and event.pressed and not event.echo

		if event.is_action_pressed("ui_left") or (is_key_down and event.physical_keycode == KEY_A):
			selected_index -= 1
			if selected_index < 0: selected_index = cards.size() - 1
			AudioManager.play_sfx(AudioManager.sfx_ui_move)
			_update_selection_visuals()
		elif event.is_action_pressed("ui_right") or (is_key_down and event.physical_keycode == KEY_D):
			selected_index += 1
			if selected_index >= cards.size(): selected_index = 0
			AudioManager.play_sfx(AudioManager.sfx_ui_move)
			_update_selection_visuals()
		elif event.is_action_pressed("ui_accept"):
			_confirm_selection()

func _play_intro_sequence() -> void:
	intro_tween = create_tween()
	intro_tween.tween_interval(0.5)
	intro_tween.tween_property(warning_label, "modulate:a", 1.0, 0.8)
	intro_tween.tween_interval(2.6)
	intro_tween.tween_property(warning_label, "modulate:a", 0.0, 0.7)
	intro_tween.tween_callback(_show_selection)

func _skip_to_selection() -> void:
	if intro_tween: intro_tween.kill()
	warning_label.visible = false
	_show_selection()

func _show_selection() -> void:
	warning_label.visible = false
	selection_container.visible = true
	current_step = Step.SELECTING

	for card in cards:
		card.pivot_offset = card.size / 2.0

	var tween = create_tween()
	tween.tween_property(selection_container, "modulate:a", 1, 0.6)

func _update_selection_visuals(instant: bool = false) -> void:
	for i in range(cards.size()):
		var card = cards[i]
		var target_scale = Vector2(0.94, 0.94)
		var target_color = Color(0.4, 0.4, 0.4, 1)

		if i == selected_index:
			target_scale = Vector2(1.08, 1.08)
			target_color = Color.WHITE

		if instant:
			card.scale = target_scale
			card.modulate = target_color
		else:
			var tween = create_tween().set_parallel(true)
			tween.tween_property(card, "scale", target_scale, 0.14)
			tween.tween_property(card, "modulate", target_color, 0.14)

func _confirm_selection() -> void:
	current_step = Step.TRANSITIONING
	AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
	SaveManager.save_keyboard_layout(selected_index)

	var tween = create_tween()
	tween.tween_property(selection_container, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
