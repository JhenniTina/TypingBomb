extends Sprite2D

@export var sprites: Array[Texture2D] = []

func update_visuals(radiation: float, max_radiation: float):
	var gap = max_radiation / sprites.size()
	var sprite_to_show = sprites[int(radiation/gap)]
	texture = sprite_to_show
