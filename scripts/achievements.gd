class_name Achievements
extends ScrollContainer
## The list of achievements. Finished ones have a golden border and give their coins when
## they are pressed.

const GOLD := Color("#f5a51c")
const LEVELS: Array[String] = ["easy", "middle", "hard"]
const COLORS := {"easy": Color("#2f9f58"), "middle": Color("#2f78cc"), "hard": Color("#8a48d8")}

var _hud: Hud
var _lines := VBoxContainer.new()
var _golden: Array[StyleBoxFlat] = []
var _time := 0.0


func _init(hud: Hud) -> void:
	_hud = hud
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	custom_minimum_size = _hud._at_most(Vector2(800, 470))
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.add_theme_constant_override("separation", 8)
	add_child(_lines)
	fill()


func _process(delta: float) -> void:
	_time += delta
	for box in _golden:
		box.border_color = GOLD.lerp(Color("#ffe97a"), 0.5 + 0.5 * sin(_time * 5.0))


func fill() -> void:
	_hud._clear(_lines)
	_golden.clear()
	_lines.add_child(_wrapped(Rules.text("achievements_note"), ""))
	for level in LEVELS:
		var head := HBoxContainer.new()
		_lines.add_child(head)
		var title := _hud._label(Rules.text("achievements_" + level), "TitleLabel")
		title.add_theme_color_override("font_color", COLORS[level])
		head.add_child(title)
		head.add_child(_hud._icon("coin", 24))
		head.add_child(_hud._label("+%d" % int(Rules.data.achievements[level]), ""))
		var grid := GridContainer.new()
		grid.columns = 2
		_lines.add_child(grid)
		for id: String in Rules.achievements:
			if Rules.achievements[id].level == level:
				_add(grid, id)


func _add(grid: Control, id: String) -> void:
	var entry: Dictionary = Rules.achievements[id]
	var is_paid := id in Game.claimed
	var is_ready := Game.can_claim(id)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 84
	var box: StyleBoxFlat = _hud._root.theme.get_stylebox("panel", "ItemCard").duplicate()
	if is_ready:
		box.set_border_width_all(5)
		box.border_color = GOLD
		box.bg_color = Color("#fff3c4")
		_golden.append(box)
	elif is_paid:
		box.set_border_width_all(4)
		box.border_color = Color("#4fb878")
		box.bg_color = Color("#e4f7e6")
	card.add_theme_stylebox_override("panel", box)
	grid.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var icon := _hud._icon(entry.icon, 50)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate.a = 1.0 if is_ready or is_paid else 0.5
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(_wrapped(Rules.item_name(entry), ""))
	words.add_child(_wrapped(Rules.in_language(entry.text), "SmallLabel"))
	var state := VBoxContainer.new()
	state.alignment = BoxContainer.ALIGNMENT_CENTER
	state.custom_minimum_size.x = 78
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(state)
	if is_paid:
		state.add_child(_middle("✓", "TitleLabel", Color("#2f8f5b")))
	elif is_ready:
		state.add_child(_middle(Rules.text("achievement_collect"), "", Color("#b86a00")))
		state.add_child(_middle(Rules.text("achievement_paid", {"coins": Rules.achievement_reward(id)}), "SmallLabel", Color("#b86a00")))
		# The whole card can be pressed.
		var press := _hud._button("", _collect.bind(id, card))
		press.name = "collect_" + id
		for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			press.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		press.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_child(press)
	elif entry.goal > 1:
		state.add_child(_middle("%d / %d" % [Game.achievement_count(id), int(entry.goal)], "", Color("#6b5280")))


func _collect(id: String, card: Control) -> void:
	var middle := card.get_global_rect().get_center()
	var reward := Game.claim(id)
	if reward <= 0:
		return
	Sound.play("coin")
	_hud.float_text(Rules.text("achievement_paid", {"coins": reward}), middle, Color("#ffd93a"))
	fill.call_deferred()  # the pressed button goes away


func _middle(text: String, style: String, color: Color) -> Label:
	var label := _hud._label(text, style)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	return label


func _wrapped(text: String, style: String) -> Label:
	var label := _hud._label(text, style)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 100
	return label
