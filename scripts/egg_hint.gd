class_name EggHint
extends Control
## Words above the first egg, and a hand that points at it. Clicks go through to the egg.

const HAND := 76.0

## Returns where the egg is on the screen.
var _area: Callable
var _time := 0.0
var _hand := TextureRect.new()
var _box := PanelContainer.new()


func _init(words: String, area: Callable) -> void:
	_area = area
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var label := Label.new()
	label.text = words
	label.theme_type_variation = "TitleLabel"
	_box.add_child(label)
	_hand.texture = load("res://assets/icons/hand.png")
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.size = Vector2(HAND, HAND)
	add_child(_hand)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	var egg: Rect2 = _area.call()
	var push := absf(sin(_time * 4.5)) * 10.0
	_hand.position = Vector2(egg.position.x - HAND - 4.0 - push, egg.get_center().y - HAND / 2.0)
	var place := Vector2(egg.get_center().x - _box.size.x / 2.0, egg.position.y - _box.size.y - 14.0)
	_box.position = place.clamp(Vector2(12, 12), (size - _box.size - Vector2(12, 12)).max(Vector2(12, 12)))
