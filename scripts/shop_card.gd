extends Button

signal item_selected(item: ItemShop, slot: Button)
signal item_focused(item: ItemShop, slot: Button)

@onready var item_icon_obj: TextureRect = $MarginContainer/VBoxContainer/IconFrame/Icon
@onready var item_name_obj: Label = $MarginContainer/VBoxContainer/NameLabel
@onready var item_price_obj: Label = $MarginContainer/VBoxContainer/PriceBar/PriceLabel
@onready var item_quant_obj: Label = $PanelContainer/QuantLabel

var item_data: ItemShop
var remaining_quant: int = 0
var can_afford: bool = true

func _ready() -> void:
	pressed.connect(_on_pressed)
	focus_entered.connect(_on_focus_entered)

func setup(item: ItemShop) -> void:
	item_data = item
	remaining_quant = item.item_quant
	item_icon_obj.texture = item.item_icon
	item_name_obj.text = item.item_name
	_update_visuals()

func _on_pressed() -> void:
	if remaining_quant > 0 and can_afford: item_selected.emit(item_data, self)
	_update_visuals()

func _on_focus_entered() -> void:
	item_focused.emit(item_data, self)

func set_affordable(affordable: bool) -> void:
	can_afford = affordable
	_update_visuals()

func _update_visuals() -> void:
	if remaining_quant <= 0:
		item_quant_obj.text = "SOLD OUT"
		disabled = true
	else: item_quant_obj.text = "x%d" % remaining_quant
	
	item_price_obj.text = str(item_data.item_price)
	item_price_obj.modulate = Color.WHITE if can_afford else Color(1.0, 0.35, 0.35)

func buy_item() -> void:
	remaining_quant -= 1
	_update_visuals()
	_play_buy_animation()

func _play_buy_animation() -> void:
	pivot_offset = size / 2
	scale = Vector2.ONE
	modulate = Color(1.5, 1.5, 1.5)
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.06)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.2)
	tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08)
	tween.tween_property(self, "scale", Vector2.ONE, 0.08)
