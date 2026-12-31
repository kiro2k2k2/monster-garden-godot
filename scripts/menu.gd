class_name Menu
extends CanvasLayer
## Windows, messages and small building blocks for all menus. The scene needs a
## Control named Root.

## True when a window opens, false when it closes.
signal window_opened(open: bool)
## The camera button was pressed.
signal free_camera_wanted(on: bool)

var _window: Control
## Some questions can't be skipped.
var _must_answer := false
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _flash: ColorRect
## Tells what a relic does, beside its icon.
var _relic_info: PanelContainer
var _relic_wait: Tween
## Stays when the menus are hidden, so that a tap brings them back.
var _corner: Control
var _hide_button: Button
var _camera_button: Button
var _is_camera_free := false
var _pad: FlyPad
## What was hidden to make room for the joystick.
var _away: Array[Control] = []
## Called when the size of the screen changes, each as [weak reference to its Control, what to do].
var _fitters: Array[Array] = []

@onready var _root: Control = $Root


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_on_size_changed)


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_on_size_changed)


func _on_size_changed() -> void:
	_fit_all.call_deferred()


func _fit_all() -> void:
	_fitters = _fitters.filter(func(entry: Array) -> bool: return entry[0].get_ref() != null)
	for entry in _fitters:
		entry[1].call()


func _when_resized(part: Control, fit: Callable) -> void:
	_fitters.append([weakref(part), fit])


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_ESCAPE and _window and not _must_answer:
		close_window()
	elif event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_H and _hide_button and not is_window_open():
		show_menus(not _root.visible)


func is_window_open() -> bool:
	return _window != null


func _clear_all() -> void:
	close_window()
	if _toast_tween:
		_toast_tween.kill()
	_away.clear()
	_clear(_root)


# --- messages ---

func toast(message: String) -> void:
	_toast_label.text = message
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(2.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func flash() -> void:
	_flash.color.a = 0.6
	create_tween().tween_property(_flash, "color:a", 0.0, 0.6)


## Words that float up and fade away.
func float_text(message: String, at: Vector2, color: Color) -> void:
	var label := _label(message, "TitleLabel")
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", AlignBar.LINE)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_font_size_override("font_size", 30)
	_root.add_child(label)
	label.reset_size()
	label.position = at - label.size / 2.0
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 60.0, 1.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5).set_delay(1.2)
	tween.tween_callback(label.queue_free)


# --- what a relic does ---

func _build_relic_info() -> void:
	_relic_info = PanelContainer.new()
	_relic_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_relic_info)
	_relic_info.hide()


## Name, rarity and effect of a relic, as high as its icon. The caller puts it to the left or right.
func _tell_relic(id: String, icon: Control, width: float) -> void:
	hide_relic()
	_clear(_relic_info)
	var relic: Dictionary = Rules.relics[id]
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	_relic_info.add_child(lines)
	lines.add_child(_label(Rules.item_name(relic), ""))
	var rarity := _label(Rules.text("rarity_" + relic.rarity), "SmallLabel")
	rarity.add_theme_color_override("font_color", MapHud.RARITY[relic.rarity])
	lines.add_child(rarity)
	var text := _paragraph(Rules.in_language(relic.text))
	text.custom_minimum_size.x = width
	lines.add_child(text)
	_relic_info.show()
	_relic_info.reset_size()
	_relic_info.position.y = minf(icon.global_position.y - 8.0, _root.size.y - _relic_info.size.y - 14.0)


func hide_relic() -> void:
	if _relic_wait:
		_relic_wait.kill()
		_relic_wait = null
	if _relic_info:
		_relic_info.hide()


## A finger can't stay over an icon, so the words stay for some seconds.
func _hide_relic_later() -> void:
	if _relic_wait:
		_relic_wait.kill()
	_relic_wait = create_tween()
	_relic_wait.tween_interval(5.0)
	_relic_wait.tween_callback(hide_relic)


# --- buttons in the corner ---

const CAMERA_BUTTON := 54.0


## Hides and shows the menus, above the camera button. It does the same as the H key.
func _build_hide_button() -> void:
	if _corner:
		_corner.free()
	_corner = Control.new()
	_corner.theme = _root.theme
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corner)
	move_child(_corner, 0)  # windows cover it
	_corner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hide_button = _button("", func() -> void: show_menus(not _root.visible), "Plain")
	_hide_button.custom_minimum_size = Vector2(CAMERA_BUTTON, CAMERA_BUTTON)
	_corner.add_child(_hide_button)
	_hide_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_hide_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hide_button.position.y -= CAMERA_BUTTON + 8.0
	var icon := _icon("eye", 0)
	_hide_button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	_pad = FlyPad.new()
	_pad.hide()
	_corner.add_child(_pad)
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_menus(_root.visible)


func show_menus(on: bool) -> void:
	_root.visible = on
	if _hide_button:
		_hide_button.modulate.a = 1.0 if on else 0.45
		_hide_button.tooltip_text = Rules.text("menus_hide" if on else "menus_show")


## In the corner at the bottom left. Pressed in while the camera is free.
func _build_camera_button() -> void:
	_camera_button = _button("", func() -> void: free_camera_wanted.emit(not _is_camera_free), "Plain")
	_camera_button.toggle_mode = true
	_camera_button.custom_minimum_size = Vector2(CAMERA_BUTTON, CAMERA_BUTTON)
	_root.add_child(_camera_button)
	_camera_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_camera_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var icon := _icon("camera", 0)
	_camera_button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	_show_camera_button()


func _show_camera_button() -> void:
	_camera_button.set_pressed_no_signal(_is_camera_free)
	_camera_button.tooltip_text = Rules.text("camera_lock" if _is_camera_free else "camera_free")


## Shows what the camera does now, and says how to fly.
func show_free_camera(on: bool) -> void:
	_is_camera_free = on
	_show_camera_button()
	_make_room_for_pad(on and Phone.has_touched)
	toast(Rules.text("camera_free_on" if on else "camera_free_off"))


## The joystick needs the lower part of the screen, so the other menus go away.
func _make_room_for_pad(on: bool) -> void:
	_pad.visible = on
	if on:
		for part: Control in _root.get_children():
			if part.visible and part != _camera_button and part != _flash and part != _toast.get_parent():
				part.hide()
				_away.append(part)
		return
	for part in _away:
		if is_instance_valid(part):
			part.show()
	_away.clear()


# --- phones ---

## Space for the content of a window, without its title and its buttons.
func _room() -> Vector2:
	return _root.size - Vector2(76, 148)


## The wanted size on a PC, and on a phone not more than there is room for.
func _at_most(wanted: Vector2) -> Vector2:
	return wanted.min(_room()) if Phone.is_phone else wanted


## Puts something into a list that scrolls as soon as it is bigger than "room" allows.
func _scrolling(content: Control, room: Callable) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.add_child(content)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fit := func() -> void:
		var needed := content.get_combined_minimum_size()
		var most: Vector2 = room.call()
		var bar := Vector2(12.0 if needed.y > most.y else 0.0, 12.0 if needed.x > most.x else 0.0)
		scroll.custom_minimum_size = (needed + bar).min(most)
	content.minimum_size_changed.connect(fit)
	_when_resized(scroll, fit)
	fit.call()
	return scroll


## On a phone a panel can be folded up. A tap on this button opens or closes it.
func _fold_button(content: Control, is_open: bool, changed: Callable) -> Button:
	var button := _button("", Callable(), "Plain")
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(44, 40)
	button.button_pressed = is_open
	content.visible = is_open
	button.toggled.connect(func(on: bool) -> void:
		content.visible = on
		button.queue_redraw()
		changed.call(on))
	button.draw.connect(func() -> void:
		var way := -1.0 if button.button_pressed else 1.0
		var middle := Vector2(button.size.x - 22.0, button.size.y / 2.0)
		button.draw_colored_polygon([middle + Vector2(-8, -4 * way), middle + Vector2(8, -4 * way), middle + Vector2(0, 6 * way)], AlignBar.LINE))
	return button


# --- windows ---

## Each action is [text key, what to do]. The window closes by itself.
func _open_window(title: String, content: Control, actions: Array, at_side := false) -> void:
	close_window()
	show_menus(true)  # nobody should miss a question
	var shade := ColorRect.new()
	shade.color = Color(0.15, 0.1, 0.25, 0.0 if at_side else 0.4)
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window = shade
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	center.add_child(box)
	# The mouse wheel at the end of a list must not zoom the camera.
	box.mouse_force_pass_scroll_events = false
	if at_side:
		# The garden stays usable, for example to turn the camera.
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	box.add_child(lines)
	lines.add_child(_label(title, "TitleLabel"))
	if Phone.is_phone and content is not ScrollContainer and content.find_children("*", "ScrollContainer", true, false).is_empty():
		lines.add_child(_scrolling(content, _room))
	else:
		lines.add_child(content)
	if Phone.is_phone and not content.find_children("*", "LineEdit", true, false).is_empty():
		# At the top, because the keyboard covers the lower half.
		center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	lines.add_child(row)
	for entry: Array in actions:
		var action: Callable = entry[1]
		row.add_child(_button(entry[0], func() -> void:
			close_window()
			if action.is_valid():
				action.call(), "" if entry == actions.back() else "Plain"))
	# The toast stays readable over the window.
	_root.move_child(_toast.get_parent(), -1)
	window_opened.emit(true)


func close_window() -> void:
	if _window:
		_window.queue_free()
		_window = null
		_must_answer = false
		window_opened.emit(false)


# --- small helpers ---

func _build_toast() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var place := CenterContainer.new()
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(place)
	place.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	place.offset_top = 66
	place.offset_bottom = 120
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	place.add_child(_toast)
	_toast_label = _label("", "")
	_toast.add_child(_toast_label)


func _panel(corner: Control.LayoutPreset, smallest: Vector2) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = smallest
	_root.add_child(box)
	box.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 14)
	return box


func _label(text: String, style: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	return label


func _paragraph(text: String) -> Label:
	var label := _label(text, "")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 440
	return label


func _button(key: String, action: Callable, style := "") -> Button:
	var button := Button.new()
	button.text = Rules.text(key) if key != "" else ""
	button.theme_type_variation = style
	button.focus_mode = Control.FOCUS_NONE
	if Phone.is_phone:
		button.custom_minimum_size.y = 36.0  # easier to hit
	button.pressed.connect(Sound.play.bind("click", -14.0))
	if action.is_valid():
		button.pressed.connect(action)
	return button


func _icon(id: String, size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/%s.png" % id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(size, size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Name, bar, value and bonus in one line.
func _stat_row(parent: Control, color: Color) -> Array:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := _label("", "")
	title.add_theme_font_size_override("font_size", 16)
	title.custom_minimum_size.x = 84
	row.add_child(title)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 15
	bar.step = 0.01
	var fill: StyleBoxFlat = _root.theme.get_stylebox("fill", "ProgressBar").duplicate()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var value := _label("", "")
	value.add_theme_font_size_override("font_size", 16)
	value.custom_minimum_size.x = 34
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	var boost := _label("", "SmallLabel")
	boost.add_theme_color_override("font_color", Color("#2f8f5b"))
	boost.custom_minimum_size.x = 30
	row.add_child(boost)
	return [title, bar, value, boost]


## The parts of a race track in order. An empty part is still a secret.
func _track_row(parent: Control, parts: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)
	for part: String in parts:
		var tile := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = MapStop.color_of(part).lightened(0.45) if part != "" else Color("#e4dcea")
		style.border_color = AlignBar.LINE
		style.set_border_width_all(2)
		style.set_corner_radius_all(7)
		tile.add_theme_stylebox_override("panel", style)
		tile.custom_minimum_size = Vector2(38, 32)
		row.add_child(tile)
		var sign: Control = _icon("stop_" + part, 26) if part != "" else _label("?", "")
		if sign is Label:
			sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tile.add_child(sign)
		sign.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)


## "1st", "1." or "1位"
func place_name(place: int) -> String:
	if Rules.language == "de":
		return "%d." % place
	if Rules.language == "ja":
		return "%d位" % place
	return str(place) + ["st", "nd", "rd"][place - 1] if place <= 3 else "%dth" % place
