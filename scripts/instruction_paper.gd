extends CanvasLayer

signal paper_finished

@export var page_scene: PackedScene
@export var space_normal: Texture2D
@export var space_pressed: Texture2D

var page_nodes: Array[Control] = []
var current_index: int = 0
var is_open: bool = false
var is_animating: bool = false

func _ready() -> void:
	visible = false
	$SpacePrompt.texture = space_normal

func show_paper(images: Array[Texture2D]) -> void:
	if images.is_empty():
		paper_finished.emit()
		return

	_clear_pages()
	current_index = 0
	is_open = true
	is_animating = true
	visible = true

	var screen_size = get_viewport().get_visible_rect().size
	$DimBG.modulate.a = 0
	$SpacePrompt.modulate.a = 0
	$SpacePrompt.texture = space_normal

	for i in range(images.size()):
		var page = page_scene.instantiate()
		$PagesContainer.add_child(page)
		page.get_node("Content").texture = images[i]
		page.z_index = images.size() - i
		page.position = Vector2(screen_size.x + 100, (screen_size.y - page.size.y) / 2)
		page_nodes.append(page)

	var tween = create_tween()
	tween.tween_property($DimBG, "modulate:a", 1.0, 0.2)
	tween.parallel().tween_property($SpacePrompt, "modulate:a", 1.0, 0.2)

	for i in range(page_nodes.size()):
		var target_x = _get_page_x(i, page_nodes[i].size.x, screen_size.x)
		tween.parallel().tween_property(page_nodes[i], "position:x", target_x, 0.35).set_delay(i * 0.06)

	await tween.finished
	is_animating = false

func _input(event: InputEvent) -> void:
	if not is_open: return

	if event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		get_viewport().set_input_as_handled()
		if event.pressed:
			$SpacePrompt.texture = space_pressed
			if not is_animating: _next_page()
		else: $SpacePrompt.texture = space_normal

func _next_page() -> void:
	is_animating = true
	var screen_size = get_viewport().get_visible_rect().size
	var current_page = page_nodes[current_index]

	var tween = create_tween()
	tween.tween_property(current_page, "position:x", -current_page.size.x - 100, 0.25)
	tween.parallel().tween_property(current_page, "modulate:a", 0.0, 0.25)

	current_index += 1

	if current_index >= page_nodes.size():
		tween.parallel().tween_property($DimBG, "modulate:a", 0.0, 0.25)
		tween.parallel().tween_property($SpacePrompt, "modulate:a", 0.0, 0.2)
		await tween.finished
		_close_paper()
		return

	for i in range(current_index, page_nodes.size()):
		var relative_index = i - current_index
		var target_x = _get_page_x(relative_index, page_nodes[i].size.x, screen_size.x)
		tween.parallel().tween_property(page_nodes[i], "position:x", target_x, 0.3)

	await tween.finished
	is_animating = false

func _get_page_x(relative_index: int, page_width: float, screen_width: float) -> float:
	if relative_index == 0:
		return (screen_width - page_width) / 2
	return screen_width - 75 + (relative_index - 1) * 20

func _close_paper() -> void:
	is_open = false
	is_animating = false
	visible = false
	_clear_pages()
	paper_finished.emit()

func _clear_pages() -> void:
	for page in page_nodes:
		page.queue_free()
	page_nodes.clear()
