extends Node2D

@onready var camera: Camera2D = $Camera2D
@onready var menu_container: Control = $UI/MenuContainer
@onready var title_node: Control = $UI/MenuContainer/Title
@onready var buttons_box: VBoxContainer = $UI/MenuContainer/ButtonsBox
@onready var play_button: Button = $UI/MenuContainer/ButtonsBox/PlayRow/PlayButton
@onready var quit_button: Button = $UI/MenuContainer/ButtonsBox/QuitButton
@onready var best_record_label: Label = $UI/MenuContainer/ButtonsBox/PlayRow/PanelContainer/Label

var intro_finished: bool = false
var intro_tween: Tween
var ui_base_positions: Dictionary = {}

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	AudioManager.play_bgm(AudioManager.bgm_menu)

	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	if OS.has_feature("web"):
		quit_button.visible = false

	_update_best_record()
	play_button.grab_focus()

	await get_tree().process_frame
	_prepare_intro()
	_play_intro()

func _unhandled_input(event: InputEvent) -> void:
	if not intro_finished and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		_skip_intro()
		get_viewport().set_input_as_handled()

func _prepare_intro() -> void:
	camera.position.y = -500
	menu_container.visible = true

	ui_base_positions[title_node] = title_node.position
	title_node.modulate.a = 0.0
	title_node.position.y += 30

	for btn in buttons_box.get_children():
		ui_base_positions[btn] = btn.position
		btn.modulate.a = 0.0
		btn.position.y += 30
		if btn is BaseButton: btn.disabled = true

func _play_intro() -> void:
	intro_tween = create_tween()

	intro_tween.tween_property(camera, "position:y", 0.0, 2.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	intro_tween.tween_property(title_node, "modulate:a", 1.0, 0.6)
	intro_tween.parallel().tween_property(title_node, "position:y", ui_base_positions[title_node].y, 0.6)

	for btn in buttons_box.get_children():
		intro_tween.tween_interval(0.12)
		intro_tween.tween_property(btn, "modulate:a", 1.0, 0.4)
		intro_tween.parallel().tween_property(btn, "position:y", ui_base_positions[btn].y, 0.4)

	intro_tween.finished.connect(_on_intro_finished)

func _skip_intro() -> void:
	if intro_tween: intro_tween.kill()

	camera.position.y = 0
	title_node.modulate.a = 1.0
	title_node.position = ui_base_positions[title_node]

	for btn in buttons_box.get_children():
		btn.modulate.a = 1.0
		btn.position = ui_base_positions[btn]

	_on_intro_finished()

func _on_intro_finished() -> void:
	intro_finished = true
	for btn in buttons_box.get_children():
		if btn is BaseButton: btn.disabled = false
	play_button.grab_focus()

func _update_best_record() -> void:
	var best_phase = SaveManager.get_best_phase()
	if best_phase > 1: best_record_label.text = "Record: Fase %d" % best_phase
	else: best_record_label.text = "Record: --"

func _on_play_pressed() -> void:
	AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
	SceneTransition.change_scene("res://scenes/Game.tscn")

func _on_quit_pressed() -> void:
	AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
	get_tree().quit()
