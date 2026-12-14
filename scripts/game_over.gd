extends CanvasLayer

@export var explosion_anim_name: String = "explode"
@export var retry_anim_name: String = "spin"

@onready var explosion_anim: AnimatedSprite2D = $ExplosionAnim
@onready var retry_key: AnimatedSprite2D = $RetryKey
@onready var restart_label: Label = $RestartLabel

var can_retry: bool = false
var is_restarting: bool = false

func _ready() -> void:
	visible = false
	explosion_anim.visible = false
	retry_key.visible = false
	restart_label.visible = false
	restart_label.text = "Press SPACE to restart"

	explosion_anim.animation_finished.connect(_on_explosion_finished)
	retry_key.animation_finished.connect(_on_retry_anim_finished)

func play_game_over() -> void:
	visible = true
	can_retry = false
	is_restarting = false

	retry_key.visible = false
	restart_label.visible = false

	explosion_anim.visible = true
	explosion_anim.frame = 0
	explosion_anim.play(explosion_anim_name)
	AudioManager.play_sfx(AudioManager.sfx_key_explode, 2.0, 0.0)

func _on_explosion_finished() -> void:
	_show_retry_key()

func _show_retry_key() -> void:
	retry_key.visible = true
	retry_key.frame = 0
	retry_key.play(retry_anim_name)

func _on_retry_anim_finished() -> void:
	can_retry = true
	restart_label.visible = true
	restart_label.modulate.a = 0.0

	var tween := create_tween()
	tween.tween_property(restart_label, "modulate:a", 1.0, 0.25)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not can_retry or is_restarting:
		return

	var pressed_space = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE
	if pressed_space or event.is_action_pressed("ui_accept"):
		is_restarting = true
		AudioManager.play_sfx(AudioManager.sfx_ui_confirm)
		get_viewport().set_input_as_handled()
		SceneTransition.change_scene(get_tree().current_scene.scene_file_path)
