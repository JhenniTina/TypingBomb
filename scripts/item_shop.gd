class_name ItemShop
extends Resource

enum EffectType {
	SCREWDRIVER,
	AUTO_KEY,
	FREEZE_CLOCK,
	FIFTH_GEAR,
	AD_BLOCKER,
	TURBO_ENTER,
	OVERCLOCK,
	STEEL_KEYS
}
enum TargetType { NONE, KEY, CLOCK }

@export var item_name: String = "item"
@export var effect_type: EffectType
@export var target_type: TargetType
@export var item_icon: Texture2D
@export var item_price: int = 50
@export var item_quant: int = 1
@export_multiline var item_description = "description"
