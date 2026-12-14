extends CanvasLayer

@export var explosion_anim_name: String = "explode"
@export var main_menu_scene: String = "res://scenes/MainMenu.tscn"

@onready var explosion_anim: AnimatedSprite2D = $ExplosionAnim
@onready var ui_nodes: Array[Control] = [$BlackBG, $GameOverBG, $PhaseBG, $TryAgainButton, $MainMenuButton]

var can_interact: bool = false
var is_changing: bool = false

func _ready() -> void:
	visible = false
	explosion_anim.visible = false
	_set_ui_visible(false)

	explosion_anim.animation_finished.connect(_on_explosion_finished)
	$TryAgainButton.pressed.connect(_try_again)
	$MainMenuButton.pressed.connect(_go_to_main_menu)

func play_game_over(phase: int = 1, is_new_record: bool = false) -> void:
	visible = true
	can_interact = false
	is_changing = false
	_set_ui_visible(false)

	$PhaseBG/PhaseLabel.text = "Phase: " + str(phase)
	$PhaseBG/RecordPanel.visible = is_new_record

	explosion_anim.visible = true
	explosion_anim.frame = 0
	explosion_anim.play(explosion_anim_name)
	AudioManager.play_sfx(AudioManager.sfx_key_explode, 2, 0)

func _on_explosion_finished() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	for node in ui_nodes:
		node.visible = true
		node.modulate.a = 0
		tween.tween_property(node, "modulate:a", 1, 0.25)

	await tween.finished
	can_interact = true

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not can_interact or is_changing: return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_try_again()
		elif event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_go_to_main_menu()

func _try_again() -> void:
	if not can_interact or is_changing: return
	is_changing = true
	AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
	SceneTransition.change_scene(get_tree().current_scene.scene_file_path)

func _go_to_main_menu() -> void:
	if not can_interact or is_changing: return
	is_changing = true
	AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
	SceneTransition.change_scene(main_menu_scene)

func _set_ui_visible(state: bool) -> void:
	for node in ui_nodes: node.visible = state
