@tool
class_name Key
extends Node2D

@export var key_id: String = ""
@export var pressed_offset_y: float = 12
@export var key_sprite: Texture2D:
	set(new_sprite):
		key_sprite = new_sprite
		if is_node_ready():
			$Sprite.texture = key_sprite
@export var key_pressed_sprite: Texture2D
@export var max_light_energy: float = 1.5

var is_affected: bool = false
var is_pressed: bool = false:
	set(value):
		is_pressed = value
		_update_visual()
var is_locked: bool = false:
	set(value):
		if is_locked == value: return
		is_locked = value
		_update_visual()
		
		if is_node_ready() and has_node("LockAnim"):
			$Sprite.visible = false
			$LockAnim.visible = true
			if is_locked: 
				$LockAnim.play_backwards("unlock")
				glow(false)
			else: 
				$LockAnim.play("unlock")
				glow(true)
var is_broken: bool = false
var is_immune: bool = false
var ad_flash_tween: Tween

func _ready() -> void:
	$Sprite.texture = key_sprite
	
	if has_node("LockAnim"):
		$LockAnim.animation_finished.connect(_on_lock_anim_finished)
		$LockAnim.visible = is_locked
		$Sprite.visible = not is_locked
	
	if has_node("BrokenOverlay"): $BrokenOverlay.visible = is_broken

	
	_update_visual()

func _update_visual() -> void:
	if not is_node_ready():
		return
	if (is_pressed or is_locked) and key_pressed_sprite:
		$Sprite.texture = key_pressed_sprite
		$Sprite.offset.y = pressed_offset_y
	else:
		$Sprite.texture = key_sprite
		$Sprite.offset.y = 0
	
	$LightOccluder2D.visible = not (is_pressed or is_locked)

func _on_lock_anim_finished() -> void:
	if not is_locked:
		$LockAnim.visible = false
		$Sprite.visible = true

func change_color(color: Color) -> void:
	modulate = color
	
	if not has_node("KeyLight"): return
	
	var color_vec = Vector3(color.r, color.g, color.b)
	var color_distance = color_vec.distance_to(Vector3.ONE)
	var intensity = clamp(color_distance / 1.414, 0, 1)
	
	$KeyLight.enabled = intensity > 0.01
	$KeyLight.color = color
	$KeyLight.energy = intensity * max_light_energy
	
	$LightOccluder2D.occluder_light_mask = 2 if $KeyLight.enabled else 1

func set_preview_highlight(active: bool) -> void:
	if active: $Sprite.self_modulate = Color(1.6, 1.6, 1.2)
	else: $Sprite.self_modulate = Color(1.25, 1.1, 0.55) if is_immune else Color.WHITE

func glow(enabled: bool) -> void:
	$KeyLight.enabled = enabled
	$KeyLight.color = Color.WHITE
	$KeyLight.energy = 0.5

func break_key() -> void:
	is_broken = true
	if has_node("BrokenOverlay"): $BrokenOverlay.visible = true
	$Sprite.self_modulate = Color(0.4, 0.4, 0.4)
	AudioManager.play_sfx(AudioManager.sfx_key_explode)
	
func repair_key() -> void:
	is_broken = false
	if has_node("BrokenOverlay"): $BrokenOverlay.visible = false
	set_preview_highlight(false)

func set_auto_key(active: bool) -> void:
	is_immune = active
	set_preview_highlight(false)

func pulse_auto_press() -> void:
	is_pressed = true
	await get_tree().create_timer(0.12).timeout
	is_pressed = false

func flash_ad() -> void:
	if not is_node_ready(): return
	if ad_flash_tween: ad_flash_tween.kill()

	var restore_color = Color.WHITE
	if is_broken: restore_color = Color(0.4, 0.4, 0.4)
	elif is_immune: restore_color = Color(1.25, 1.1, 0.55)
	
	$Sprite.self_modulate = Color(2.4, 2.2, 0.5)

	ad_flash_tween = create_tween()
	ad_flash_tween.tween_interval(0.25)
	ad_flash_tween.tween_property($Sprite, "self_modulate", restore_color, 0.55)
