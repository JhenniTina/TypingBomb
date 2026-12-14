extends Node

@export_group("Música")
@export var bgm_menu: AudioStream
@export var bgm_game: AudioStream
@export var bgm_volume_db: float = -8.0


@export_group("SFX")
@export var sfx_key_press: AudioStream
@export var sfx_hazard_success: AudioStream
@export var sfx_hazard_fail: AudioStream
@export var sfx_key_explode: AudioStream
@export var sfx_ad_spawn: AudioStream
@export var sfx_ad_close: AudioStream
@export var sfx_shop_buy: AudioStream
@export var sfx_clock_special: AudioStream
@export var sfx_phase_change: AudioStream
@export var sfx_ui_move: AudioStream
@export var sfx_ui_confirm: AudioStream

var bgm_player: AudioStreamPlayer

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = bgm_volume_db
	bgm_player.finished.connect(bgm_player.play)
	add_child(bgm_player)

func play_bgm(stream: AudioStream) -> void:
	if stream == null:
		return
	if bgm_player.stream == stream and bgm_player.playing:
		return
	bgm_player.stream = stream
	bgm_player.play()

func stop_bgm() -> void:
	bgm_player.stop()

func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_variance: float = 0.06) -> void:
	if stream == null:
		return

	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	if pitch_variance > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)

	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
