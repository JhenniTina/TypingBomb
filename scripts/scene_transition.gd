extends CanvasLayer

var fade_rect: ColorRect
var is_transitioning: bool = false

func _ready() -> void:
	layer = 100
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade_rect)

func change_scene(scene_path: String) -> void:
	if is_transitioning: return
	is_transitioning = true

	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "color:a", 1, 0.5)
	await tween_out.finished

	get_tree().change_scene_to_file(scene_path)

	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "color:a", 0, 0.6)
	await tween_in.finished

	is_transitioning = false
