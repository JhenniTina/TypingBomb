extends CanvasLayer

signal item_bought(item: ItemShop)

@export var slot_scene: PackedScene
@export var items_list: Array[ItemShop] = []

var focused_card: Button = null
var is_open: bool = false
var border_tween: Tween
var pending_card: Button = null

func _ready() -> void:
	visible = false
	$AnimationPlayer.animation_finished.connect(_on_animation_finished)
	_populate_shop()
	focus_first_item()

func _populate_shop() -> void:
	for card in $ShopContainer/ItemsGrid.get_children():
		card.queue_free()
	
	for item in items_list:
		var card = slot_scene.instantiate()
		$ShopContainer/ItemsGrid.add_child(card)
		card.setup(item)
		card.item_selected.connect(_on_slot_selected)
		card.item_focused.connect(_on_slot_focused)

func _on_slot_selected(item: ItemShop, card: Button) -> void:
	if item.target_type == ItemShop.TargetType.NONE:
		card.buy_item()
		_animate_border_buy()
	else: pending_card = card
	item_bought.emit(item)

func confirm_pending_purchase() -> void:
	if pending_card:
		pending_card.buy_item()
		_animate_border_buy()
		pending_card = null

func cancel_pending_purchase() -> void:
	pending_card = null

func _on_slot_focused(item: ItemShop, slot: Button) -> void:
	focused_card = slot
	$ShopContainer/DescriptionLabel.text = item.item_description
	$ShopContainer/CardBorder.global_position = slot.global_position
	_update_card_border(slot)

func focus_first_item() -> void:
	for card in $ShopContainer/ItemsGrid.get_children():
		if not card.disabled:
			card.grab_focus()
			return

func open_shop() -> void:
	if is_open: return
	is_open = true
	visible = true
	$AnimationPlayer.play("open")
	focus_first_item()

func close_shop() -> void:
	if not is_open: return
	is_open = false
	$AnimationPlayer.play("close")

func toggle_shop() -> void:
	if is_open: close_shop()
	else: open_shop()

func _on_animation_finished(_anim_name: StringName) -> void:
	if not is_open: visible = false

func _animate_border_buy() -> void:
	var border = $ShopContainer/CardBorder
	if border_tween: border_tween.kill()
	
	border.pivot_offset = border.size / 2
	
	border.scale = Vector2.ONE
	border.modulate = Color(1.5, 1.5, 1.5)
	border_tween = create_tween()
	border_tween.tween_property(border, "scale", Vector2(0.9, 0.9), 0.06)
	border_tween.parallel().tween_property(border, "modulate", Color.WHITE, 0.2)
	border_tween.tween_property(border, "scale", Vector2(1.06, 1.06), 0.08)
	border_tween.tween_property(border, "scale", Vector2.ONE, 0.08)

func update_player_points(points: int) -> void:
	for card in $ShopContainer/ItemsGrid.get_children():
		card.set_affordable(points >= card.item_data.item_price)
	if focused_card:
		_update_card_border(focused_card)

func _update_card_border(card: Button) -> void:
	var border = $ShopContainer/CardBorder
	var enter_bg = $ShopContainer/CardBorder/Panel/HBoxContainer/TextureRect
	var enter_label = $ShopContainer/CardBorder/Panel/HBoxContainer/TextureRect/Label
	var action_label = $ShopContainer/CardBorder/Panel/HBoxContainer/Label2

	var can_buy: bool = card.can_afford and card.remaining_quant > 0

	if can_buy:
		border.modulate = Color.WHITE
		enter_bg.visible = true
		enter_label.visible = true
		action_label.text = "to buy"
	else:
		border.modulate = Color(0.45, 0.45, 0.45, 0.9)
		enter_bg.visible = false
		enter_label.visible = false
		action_label.text = "Sold out" if card.remaining_quant <= 0 else "Can't buy"
