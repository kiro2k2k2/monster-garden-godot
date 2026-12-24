class_name AchievementNews
extends CanvasLayer
## Tells about finished achievements at the bottom right, in the garden and on the map.
## During a race, the intro and while a window is open they wait.

const SECONDS := 3.2

## Returns true while nothing shall be shown. Set by the garden.
var must_wait: Callable

var _waiting: Array[String] = []
var _box: PanelContainer


func _ready() -> void:
	layer = 5
	Game.achieved.connect(func(id: String) -> void: _waiting.append(id))


func _process(_delta: float) -> void:
	var is_quiet: bool = must_wait.call()
	if _box:
		_box.visible = not is_quiet
	if _box or _waiting.is_empty() or is_quiet:
		return
	_show(_waiting.pop_front())


func _show(id: String) -> void:
	_box = PanelContainer.new()
	_box.theme = preload("res://scenes/ui_theme.tres")
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/trophy.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(48, 48)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	for entry: Array in [["achievement_done", "SmallLabel"], ["", ""]]:
		var label := Label.new()
		label.text = Rules.text(entry[0]) if entry[0] != "" else Rules.item_name(Rules.achievements[id])
		label.theme_type_variation = entry[1]
		words.add_child(label)
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_box.position.y -= Menu.CAMERA_BUTTON + 10.0  # above the button
	_box.modulate.a = 0.0
	Sound.play("bright", -8.0)
	var tween := create_tween()
	tween.tween_property(_box, "modulate:a", 1.0, 0.25)
	tween.tween_interval(SECONDS)
	tween.tween_property(_box, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func() -> void:
		_box.queue_free()
		_box = null)
