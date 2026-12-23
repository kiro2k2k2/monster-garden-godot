class_name Tutorial
extends Control
## Explains the menus step by step: everything gets dark except one place, and a
## hand points at it.

signal finished

## Text key, the item tab to open first, and the places of Hud.spot() to show.
const STEPS: Array[Dictionary] = [
	{"text": "eggs", "tab": "eggs", "spots": ["hatch"]},
	{"text": "list", "spots": ["list"]},
	{"text": "align", "spots": ["align"]},
	{"text": "stats", "spots": ["stats"]},
	{"text": "fruit", "tab": "fruit", "spots": ["items"]},
	{"text": "feed", "tab": "eggs", "spots": ["feed"]},
	{"text": "dna", "tab": "dna", "spots": ["items"]},
	{"text": "souls", "spots": ["soul_link"]},
	{"text": "map", "spots": ["world_map"]},
]
## One place only. A click on it, or the button, ends the tour with "is_picked".
const FREE_CHEST: Array[Dictionary] = [{"text": "free_chest", "spots": ["mystery_chest"]}]
const HAND := 76.0
const GAP := 8.0

var step := 0
var is_picked := false

var _hud: Hud
var _steps: Array[Dictionary]
var _time := 0.0
var _hole := Rect2()
var _card := PanelContainer.new()
var _count := Label.new()
var _title := Label.new()
var _text := Label.new()
var _skip: Button
var _next: Button
var _hand := TextureRect.new()


func _init(hud: Hud, steps := STEPS) -> void:
	_hud = hud
	_steps = steps
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hand.texture = load("res://assets/icons/hand.png")
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.size = Vector2(HAND, HAND)
	_hand.pivot_offset = _hand.size / 2.0
	add_child(_card)
	_card.custom_minimum_size.x = 440
	var lines := VBoxContainer.new()
	_card.add_child(lines)
	_count.theme_type_variation = "SmallLabel"
	_title.theme_type_variation = "TitleLabel"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 408
	for label: Label in [_count, _title, _text]:
		lines.add_child(label)
	var row := HBoxContainer.new()
	lines.add_child(row)
	_skip = _hud._button("free_chest_later" if _is_gift() else "tutorial_skip", finish, "Plain")
	row.add_child(_skip)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(space)
	_next = _hud._button("tutorial_next", next)
	row.add_child(_next)
	add_child(_hand)
	_show_step()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			finish()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT:
			next()
	get_viewport().set_input_as_handled()


func _is_gift() -> bool:
	return _steps == FREE_CHEST


func _gui_input(event: InputEvent) -> void:
	if _is_gift() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hole().has_point(event.position):
		accept_event()
		next()


func next() -> void:
	if step >= _steps.size() - 1:
		is_picked = true
		finish()
	else:
		step += 1
		_show_step()


func finish() -> void:
	set_process(false)
	finished.emit()


## The bright place on the screen.
func hole() -> Rect2:
	var all := Rect2()
	for spot: String in _steps[step].spots:
		var place := _hud.spot(spot)
		if place.has_area():
			all = place if not all.has_area() else all.merge(place)
	return all.grow(GAP)


func _show_step() -> void:
	var entry := _steps[step]
	if entry.has("tab"):
		_hud._open_tab(entry.tab)
	_hud.prepare_spot(entry.spots[0])
	_count.text = "%d / %d" % [step + 1, _steps.size()]
	_count.visible = not _is_gift()
	_title.text = Rules.text("tutorial_%s_title" % entry.text)
	_text.text = Rules.text("tutorial_" + entry.text)
	var last := step == _steps.size() - 1
	_skip.visible = not last or _is_gift()
	_next.text = Rules.text("free_chest_go" if _is_gift() else "tutorial_go" if last else "tutorial_next")
	_card.reset_size()


func _process(delta: float) -> void:
	_time += delta
	var wanted := hole()
	var ease := 1.0 - exp(-14.0 * delta)
	_hole = wanted if not _hole.has_area() else Rect2(_hole.position.lerp(wanted.position, ease), _hole.size.lerp(wanted.size, ease))
	var middle := wanted.get_center()
	var card := _card.size
	var y := clampf(minf(wanted.position.y - card.y - 24.0, size.y * 0.12), 12.0, size.y)
	if middle.y < size.y / 2.0:
		y = minf(maxf(wanted.end.y + 24.0 + HAND, size.y * 0.5), size.y - card.y - 12.0)
	var place := Vector2((size.x - card.x) / 2.0, y)
	if Phone.is_phone and Rect2(place, card).intersects(wanted):
		# Beside it, with room for the hand.
		place.x = wanted.position.x - HAND - 24.0 - card.x if middle.x > size.x / 2.0 else wanted.end.x + HAND + 24.0
		place.x = clampf(place.x, 12.0, size.x - card.x - 12.0)
	_card.position = place if _time < 0.1 else _card.position.lerp(place, ease)
	# The hand comes from the left, from below at the top bar, or from the right.
	var push := absf(sin(_time * 4.5)) * 10.0
	if wanted.end.y < 110.0:
		_hand.rotation = -PI / 2.0
		_hand.flip_h = false
		_hand.position = Vector2(_hole.get_center().x - HAND / 2.0, _hole.end.y + 4.0 + push)
	elif wanted.position.x > HAND + 20.0:
		_hand.rotation = 0.0
		_hand.flip_h = false
		_hand.position = Vector2(_hole.position.x - HAND - 4.0 - push, _hole.get_center().y - HAND / 2.0)
	else:
		_hand.rotation = 0.0
		_hand.flip_h = true
		_hand.position = Vector2(_hole.end.x + 4.0 + push, _hole.get_center().y - HAND / 2.0)
	queue_redraw()


func _draw() -> void:
	var dark := Color(0.13, 0.08, 0.24, 0.55)
	draw_rect(Rect2(0, 0, size.x, _hole.position.y), dark)
	draw_rect(Rect2(0, _hole.end.y, size.x, size.y - _hole.end.y), dark)
	draw_rect(Rect2(0, _hole.position.y, _hole.position.x, _hole.size.y), dark)
	draw_rect(Rect2(_hole.end.x, _hole.position.y, size.x - _hole.end.x, _hole.size.y), dark)
	draw_rect(_hole, AlignBar.LINE, false, 7.0)
	draw_rect(_hole, Color("#ffe27a"), false, 3.5)
