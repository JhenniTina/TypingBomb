extends Control

signal ad_spawned(ad_id: int, texture: Texture2D)
signal ad_closed(ad_id: int)

@export var ad_textures: Array[Texture2D] = []
@export var spawn_interval: float = 4.0
@export var spawn_chance: float = 0.45
@export var max_active_ads: int = 4
@export var relocate_interval: float = 4.0

var can_spawn_ad: bool = false
var input_manager: Node2D
var ads_blocked: bool = false
var is_spawning: bool = true
var spawn_timer: float = 0.0
var active_ad_nodes: Dictionary = {}
var next_ad_id: int = 1
var clearing_all: bool = false

func _ready() -> void:
	spawn_timer = spawn_interval

func _process(delta: float) -> void:
	if not is_spawning or ads_blocked or ad_textures.is_empty(): return

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval
		if _get_active_ads_count() < max_active_ads and randf() <= spawn_chance:
			spawn_ad()

func spawn_ad() -> void:
	if can_spawn_ad == false: return
	if input_manager == null or ad_textures.is_empty(): return

	var new_ad = Ad.new()
	var id = next_ad_id
	next_ad_id += 1

	if new_ad.setup(id, _pick_key_for_ad, relocate_interval):
		new_ad.closed.connect(_on_ad_closed)
		add_child(new_ad)
		var tex: Texture2D = ad_textures.pick_random()
		_create_ad_visual(id, tex)
		AudioManager.play_sfx(AudioManager.sfx_ad_spawn)
		ad_spawned.emit(id, tex)
	else: new_ad.free()

func _pick_key_for_ad(previous_key: Key) -> Key:
	var excluded: Array[Key] = []
	if previous_key != null:
		excluded.append(previous_key)
	for child in get_children():
		if child is Ad and not child.is_closed and child.target_key != null:
			excluded.append(child.target_key)
	return input_manager.get_random_key_for_ad(excluded)

func _on_ad_closed(ad: Ad) -> void:
	_remove_ad_visual(ad.ad_id)
	if not clearing_all:
		AudioManager.play_sfx(AudioManager.sfx_ad_close)
	ad_closed.emit(ad.ad_id)

func _create_ad_visual(ad_id: int, texture: Texture2D) -> void:
	var ad_rect = TextureRect.new()
	ad_rect.texture = texture
	ad_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ad_rect.size = texture.get_size()
	ad_rect.pivot_offset = ad_rect.size / 2

	var max_x = max(0, size.x - ad_rect.size.x)
	var max_y = max(0, size.y - ad_rect.size.y)
	ad_rect.position = Vector2(randf_range(0, max_x), randf_range(0, max_y))

	add_child(ad_rect)
	active_ad_nodes[ad_id] = ad_rect

	ad_rect.scale = Vector2(0.6, 0.6)
	var tween = create_tween()
	tween.tween_property(ad_rect, "scale", Vector2.ONE, 0.14)

func _remove_ad_visual(ad_id: int) -> void:
	if active_ad_nodes.has(ad_id):
		var node = active_ad_nodes[ad_id]
		active_ad_nodes.erase(ad_id)
		node.queue_free()

func on_key_input(key: Key, pressed: bool) -> void:
	for child in get_children():
		if child is Ad: child.on_key_input(key, pressed)

func set_ads_blocked(blocked: bool) -> void:
	ads_blocked = blocked
	if blocked:
		is_spawning = false
		clear_all_ads()

func start_spawning() -> void:
	if not ads_blocked:
		is_spawning = true
		spawn_timer = spawn_interval

func stop_spawning() -> void:
	is_spawning = false

func clear_all_ads() -> void:
	clearing_all = true
	for child in get_children():
		if child is Ad: child.close()
	clearing_all = false

func _get_active_ads_count() -> int:
	var count = 0
	for child in get_children():
		if child is Ad and not child.is_closed: count += 1
	return count
