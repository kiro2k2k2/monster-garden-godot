class_name RaceHud
extends Menu
## What the player sees during a race: places, track map, nitro and dash, terrain, relics. Also
## the window before the start.

signal start_wanted
signal back_wanted
signal dash_wanted
signal nitro_held(on: bool)

const NITRO := Color("#ff8a2a")
const DASH := Color("#3fb8f0")

var _sim: RaceSim
var _names: VBoxContainer
var _place: Label
var _big: Label
var _big_tween: Tween
## Fills up while the countdown runs.
var start_meter := StartMeter.new()
var _popup: Label
var _terrain: Dictionary = {}  # icon, name, speed, stat, state
var _nitro: Array = []  # button, bar, value
var _dash: Array = []
var _only_racing: Array[Control] = []
var _wait := 0.0
var _shown_place := 0
var _ground := ""
## "nitro" or "dash" while the player chooses a new key.
var _asks_key := ""
var _nitro_finger := -1
var _key_buttons: Dictionary = {}
var _relic_icons: Dictionary = {}  # id -> icon
## Tells what the relic under the mouse or finger does.
var _relic_info: PanelContainer
var _relic_wait: Tween


func setup(sim: RaceSim) -> void:
	_sim = sim
	var bar := RaceBar.new(sim)
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -330
	bar.offset_right = 330
	if Phone.is_phone:
		# Between the panels at both sides.
		var fit := func() -> void:
			var half := minf(330.0, _root.size.x / 2.0 - 250.0)
			bar.offset_left = -half
			bar.offset_right = half
		_when_resized(bar, fit)
		fit.call()
	bar.offset_top = 10
	bar.offset_bottom = 72
	_build_places()
	_build_right()
	_build_meters()
	_big = _outlined("", 76)
	_root.add_child(_big)
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_big.offset_left = -500
	_big.offset_right = 500
	_big.offset_top = 120
	_big.offset_bottom = 230
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.modulate.a = 0.0
	_popup = _outlined("", 36 if Phone.is_phone else 44)
	_root.add_child(_popup)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_popup.offset_left = -400
	_popup.offset_right = 400
	_popup.offset_top = 78 if Phone.is_phone else 222
	_popup.offset_bottom = _popup.offset_top + 60
	_popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup.hide()
	_root.add_child(start_meter)
	start_meter.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var high := 190.0 if Phone.is_phone else 260.0
	start_meter.offset_left = 150 if Phone.is_phone else 200
	start_meter.offset_right = start_meter.offset_left + 46
	start_meter.offset_top = -high / 2.0 - 10.0
	start_meter.offset_bottom = high / 2.0 - 10.0
	start_meter.hide()
	_build_toast()
	refresh(1.0, false)
	for part in _only_racing:
		part.hide()


func _outlined(text: String, size: int) -> Label:
	var label := _label(text, "TitleLabel")
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#ffe04a"))
	label.add_theme_color_override("font_outline_color", AlignBar.LINE)
	label.add_theme_constant_override("outline_size", maxi(8, size / 4))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_places() -> void:
	var box := _panel(Control.PRESET_TOP_LEFT, Vector2(196, 0))
	_only_racing.append(box)
	_names = VBoxContainer.new()
	_names.add_theme_constant_override("separation", 1)
	box.add_child(_names)
	_place = _outlined("", 84)
	_only_racing.append(_place)
	_root.add_child(_place)
	_place.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_place.offset_left = 24
	_place.offset_top = -124
	_place.offset_right = 300
	_place.offset_bottom = -12
	if Phone.is_phone:
		# Below the names, because the nitro button is in the corner.
		_place.add_theme_font_size_override("font_size", 60)
		_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_place.offset_left = 24
		_place.offset_top = 190
		_place.offset_right = 300
		_place.offset_bottom = 270


func _build_right() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_build_terrain(column)
	if not _sim.relics.is_empty():
		_build_relics(column)


## The relics that count in this race.
func _build_relics(column: Control) -> void:
	var box := PanelContainer.new()
	column.add_child(box)
	var lines := VBoxContainer.new()
	box.add_child(lines)
	if not Phone.is_phone:
		lines.add_child(_label(Rules.text("relics"), "SmallLabel"))
	var grid := GridContainer.new()
	# Many relics are a bit smaller, so on a phone they stay above the dash button.
	var is_full := _sim.relics.size() > 8
	grid.columns = 6 if is_full else 4
	lines.add_child(grid)
	for id in _sim.relics:
		var icon := _icon("relic_" + id, 31 if is_full else 44)
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		if not Phone.is_touch:
			icon.mouse_entered.connect(show_relic.bind(id))
			icon.mouse_exited.connect(hide_relic)
		grid.add_child(icon)
		_relic_icons[id] = icon
	_relic_info = PanelContainer.new()
	_relic_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_relic_info)
	_relic_info.hide()


## Name, rarity and effect of a relic, at the left of its icon.
func show_relic(id: String) -> void:
	if _relic_wait:
		_relic_wait.kill()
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
	# Narrow, so the monster in the middle stays visible on a phone.
	text.custom_minimum_size.x = 205 if Phone.is_phone else 250
	lines.add_child(text)
	_relic_info.show()
	_relic_info.reset_size()
	var icon: Control = _relic_icons[id]
	var column: Control = icon.get_parent().get_parent().get_parent()
	_relic_info.position = Vector2(column.global_position.x - _relic_info.size.x - 8.0,
		minf(icon.global_position.y - 8.0, _root.size.y - _relic_info.size.y - 14.0))


func hide_relic() -> void:
	if _relic_wait:
		_relic_wait.kill()
	if _relic_info:
		_relic_info.hide()


## A finger can't stay over an icon, so the words stay for some seconds.
func _tap_relic(at: Vector2) -> void:
	for id: String in _relic_icons:
		if (_relic_icons[id] as Control).get_global_rect().grow(2.0).has_point(at):
			show_relic(id)
			_relic_wait = create_tween()
			_relic_wait.tween_interval(5.0)
			_relic_wait.tween_callback(hide_relic)
			return


func _build_terrain(column: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var box := PanelContainer.new()
	box.custom_minimum_size.x = 224
	column.add_child(box)
	box.add_child(row)
	_terrain.icon = _icon("stop_run", 56)
	_terrain.icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_terrain.icon)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	row.add_child(lines)
	for entry: Array in [["name", "TitleLabel"], ["speed", ""], ["stat", "SmallLabel"], ["state", "SmallLabel"]]:
		_terrain[entry[0]] = _label("", entry[1])
		lines.add_child(_terrain[entry[0]])


func _build_meters() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(row)
	_only_racing.append(row)
	_nitro = _meter(row, "race_nitro", NITRO, 330)
	_dash = _meter(row, "race_dash", DASH, 250)
	var hold: Button = _nitro[0]
	# Fingers are handled in _touch().
	hold.button_down.connect(func() -> void:
		if Phone.fingers.is_empty():
			nitro_held.emit(true))
	hold.button_up.connect(func() -> void:
		if _nitro_finger < 0:
			nitro_held.emit(false))
	(_dash[0] as Button).button_down.connect(func() -> void:
		if Phone.fingers.is_empty():
			dash_wanted.emit())
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if Phone.is_phone:
		# One for each thumb.
		var space := Control.new()
		space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(space)
		row.move_child(space, 1)
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 14)


## A big button with a bar. It also works with the mouse or a finger.
func _meter(parent: Control, key: String, color: Color, wide: float) -> Array:
	var button := Button.new()
	button.theme_type_variation = "Plain"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(230, 96) if Phone.is_phone else Vector2(wide, 70)
	parent.add_child(button)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 3)
	button.add_child(lines)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(top)
	var title := _label(Rules.text(key, {"key": key_name(key.trim_prefix("race_"))}), "")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var value := _label("", "")
	top.add_child(value)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.custom_minimum_size.y = 34 if Phone.is_phone else 20
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill: StyleBoxFlat = _root.theme.get_stylebox("fill", "ProgressBar").duplicate()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	lines.add_child(bar)
	return [button, bar, value, title]


# --- during the race ---

func refresh(delta: float, is_running: bool) -> void:
	var player := _sim.player
	_nitro[1].value = _sim.nitro / _sim.nitro_max
	_nitro[2].text = "%.1f s" % _sim.nitro
	_nitro[0].modulate = Color(1.0, 0.88, 0.7) if player.is_using_nitro else Color.WHITE
	var left := maxf(0.0, _sim.dash_ready - _sim.time) if is_running else 0.0
	_dash[1].value = 1.0 - left / _sim.dash_cooldown
	_dash[2].text = "%.1f s" % left if left > 0.0 else Rules.text("race_ready")
	_dash[0].modulate = Color(0.75, 0.93, 1.0) if player.is_dashing else Color.WHITE
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.1
	var order := _sim.order()
	_clear(_names)
	for i in order.size():
		_names.add_child(_name_row(i + 1, order[i]))
	var place := order.find(player) + 1
	if place != _shown_place:
		_shown_place = place
		_place.text = place_name(place)
	# In front of the start line the first part counts already.
	var kind := _sim.track.parts[_sim.track.part_at(player.distance)]
	if kind != _ground:
		_ground = kind
		_terrain.icon.texture = load("res://assets/icons/stop_%s.png" % kind)
		_terrain.name.text = Rules.text("stat_" + kind)
	_terrain.speed.text = Rules.text("race_speed", {"speed": "%.1f" % player.speed})
	_terrain.stat.text = Rules.text("race_your_stat", {"stat": Rules.text("stat_" + kind), "value": Rules.number(_sim.stat_value(kind))})
	var compared := player.speed / maxf(1.0, _sim.rival_speed(kind))
	var state := "race_waiting"
	if player.is_finished:
		state = "race_done"
	elif is_running:
		state = "race_hard" if compared < 0.82 else ("race_easy" if compared > 1.25 else "race_even")
	_terrain.state.text = Rules.text(state)
	_terrain.state.add_theme_color_override("font_color", Color("#c9304a") if state == "race_hard" else Color("#2f8f5b"))


func _name_row(place: int, racer: RaceSim.Racer) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var number := _label(str(place), "")
	number.custom_minimum_size.x = 14
	row.add_child(number)
	var dot := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = RaceBar.color_of(racer)
	style.border_color = AlignBar.LINE
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	dot.add_theme_stylebox_override("panel", style)
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var name_label := _label(racer.data.name, "")
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if racer.is_player:
		name_label.add_theme_color_override("font_color", Color("#d8501a"))
	row.add_child(name_label)
	return row


func big_text(text: String, seconds: float) -> void:
	_big.text = text
	_big.pivot_offset = _big.size / 2.0
	_big.scale = Vector2.ONE * 0.5
	_big.modulate.a = 1.0
	if _big_tween:
		_big_tween.kill()
	_big_tween = create_tween()
	_big_tween.tween_property(_big, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_big_tween.tween_interval(maxf(0.0, seconds - 0.45))
	_big_tween.tween_property(_big, "modulate:a", 0.0, 0.2)


## The answer to a press during the countdown: "dash" or "perfect".
func show_start_press(what: String) -> void:
	start_meter.hold()
	_popup.text = Rules.text("start_" + what)
	_popup.add_theme_color_override("font_color", Color("#ff6a4a") if what == "perfect" else Color("#8fe0ff"))
	_popup.pivot_offset = _popup.size / 2.0
	_popup.scale = Vector2.ONE * 0.4
	_popup.modulate.a = 1.0
	_popup.show()
	var tween := create_tween()
	tween.tween_property(_popup, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.5)
	tween.tween_property(_popup, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_popup.hide)


# --- keys ---

static func key_name(what: String) -> String:
	var code := int(Game.settings["key_" + what])
	if code == KEY_SPACE:
		return Rules.text("key_space")
	if code == KEY_SHIFT:
		return Rules.text("key_shift")
	return OS.get_keycode_string(code)


## Every finger counts, so nitro can be held while another finger taps dash or turns the
## camera. The buttons themselves only notice the first finger.
func _touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		if event.index == _nitro_finger:
			_nitro_finger = -1
			nitro_held.emit(false)
		return
	if is_window_open():
		return
	_tap_relic(event.position)
	for meter: Array in [_nitro, _dash]:
		var button: Button = meter[0]
		if button.is_visible_in_tree() and button.get_global_rect().grow(10.0).has_point(event.position):
			if meter == _dash:
				dash_wanted.emit()
			elif _nitro_finger < 0:
				_nitro_finger = event.index
				nitro_held.emit(true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
		return
	if event is not InputEventKey or event.is_echo():
		return
	if _asks_key != "":
		if event.pressed:
			_take_key(event.keycode)
			get_viewport().set_input_as_handled()
		return
	if event.keycode == int(Game.settings.key_nitro):
		nitro_held.emit(event.pressed)
	elif event.keycode == int(Game.settings.key_dash) and event.pressed:
		dash_wanted.emit()


func _notification(what: int) -> void:
	# The key can be let go while another window is in front.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_nitro_finger = -1
		nitro_held.emit(false)


func _take_key(code: Key) -> void:
	var other := "dash" if _asks_key == "nitro" else "nitro"
	if code != KEY_ESCAPE and code != KEY_NONE and code != int(Game.settings["key_" + other]):
		Game.set_key(_asks_key, code)
	_asks_key = ""
	_show_keys()


func _show_keys() -> void:
	for what: String in _key_buttons:
		_key_buttons[what].text = Rules.text("key_press" if _asks_key == what else "key_change_" + what, {"key": key_name(what)})
		var meter := _nitro if what == "nitro" else _dash
		meter[3].text = Rules.text("race_" + what, {"key": key_name(what)})


# --- before the start ---

func show_race() -> void:
	_asks_key = ""
	for part in _only_racing:
		part.show()
	start_meter.show()


## The first race of a new player can't be left.
func show_intro(title: String, is_first := false) -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	if is_first:
		var words := _paragraph(Rules.text("first_race_text", {"rival": _sim.racers[1].data.name, "name": _sim.player.data.name}))
		words.custom_minimum_size.x = 480
		lines.add_child(words)
	_track_row(lines, _sim.track.parts)
	var counts := GridContainer.new()
	counts.columns = 3
	counts.add_theme_constant_override("h_separation", 14)
	counts.add_theme_constant_override("v_separation", 0)
	lines.add_child(counts)
	for kind in MapRun.RACE_KINDS:
		var count := _sim.track.parts.count(kind)
		if count > 0:
			counts.add_child(_icon("stop_" + kind, 30))
			counts.add_child(_label("%d × %s" % [count, Rules.text("stat_" + kind)], ""))
			counts.add_child(_label(Rules.text("race_your_stat", {"stat": Rules.text("stat_" + kind), "value": Rules.number(_sim.stat_value(kind))}), "SmallLabel"))
	for racer in _sim.racers:
		if racer.is_champion:
			lines.add_child(_label(Rules.text("race_against", {"name": racer.data.name}), ""))
	var start_help := _paragraph(Rules.text("start_help"))
	start_help.custom_minimum_size.x = 480
	lines.add_child(start_help)
	var help := _paragraph(Rules.text("race_help", {"nitro": "%.0f" % _sim.nitro_max, "dash": "%.1f" % _sim.dash_cooldown}))
	help.theme_type_variation = "SmallLabel"
	help.custom_minimum_size.x = 480
	lines.add_child(help)
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 10)
	lines.add_child(keys)
	for what: String in ([] if Phone.is_touch else ["nitro", "dash"]):
		var button := _button("", func() -> void:
			_asks_key = what
			_show_keys(), "Plain")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keys.add_child(button)
		_key_buttons[what] = button
	_show_keys()
	var actions := [["start", start_wanted.emit]]
	if not is_first:
		actions.push_front(["back", back_wanted.emit])
	_open_window(title, lines, actions, true)
	_must_answer = true
