class_name Hud
extends CanvasLayer
## All menus over the garden. Shows what Game knows, and asks the garden to act.

signal hatch_wanted(egg: String)
signal feed_wanted(kind: String, id: String, quality: String)
signal select_wanted(monster: MonsterData)
signal release_wanted(monster: MonsterData)
signal animation_wanted(emote: String)
signal punish_wanted
signal start_over_wanted
## True when a window opens, false when it closes.
signal window_opened(open: bool)

const TABS: Array[String] = ["eggs", "fruit", "dna"]

const LIST_WIDTH := 206
const PANEL_WIDTH := 272
## Widths in the Soul Link menu.
const SOUL_NAME := 116
const SOUL_CELL := 42

var _busy := false
var _tab := "eggs"
var _toast_tween: Tween
var _window: Control
## The first question about the language can't be skipped.
var _must_answer := false
var _tutorial: Tutorial
var _shop_open := false
var _souls_open := false
var _souls: GridContainer
var _warned := false
var _listed: MonsterData

var _bar_buttons: Dictionary = {}
var _list_box: Control
var _naughty: Button
var _coins_label: Label
var _list_title: Label
var _list: VBoxContainer
var _name_label: Label
var _born_label: Label
var _align_label: Label
var _align_bar: AlignBar
var _stat_rows: Dictionary = {}  # stat -> [bar, value label, boost label]
var _love_name: Label
var _love_bar: ProgressBar
var _love_label: Label
var _dash_label: Label
var _items: HBoxContainer
var _items_box: PanelContainer
var _tab_buttons: Dictionary = {}
var _toast: PanelContainer
var _toast_label: Label
var _flash: ColorRect
var _shop_grid: Control

@onready var _root: Control = $Root


func _build() -> void:
	_build_top()
	_build_list()
	_build_monster_panel()
	_build_items()
	_build_toast()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_ESCAPE and is_window_open():
		if not _must_answer:
			close_window()
	elif event.physical_keycode == KEY_H and not is_window_open():
		_root.visible = not _root.visible


# --- used by the garden ---

## Asks for the language when the game runs for the first time, then explains the menus.
func welcome() -> void:
	if Game.settings.language == "":
		_open_language(true)
	elif not Game.settings.tutorial_done:
		start_tutorial()


func start_tutorial() -> void:
	if _tutorial:
		return
	close_window()
	Game.give_tutorial_gift()
	_tutorial = Tutorial.new(self)
	_tutorial.finished.connect(_end_tutorial)
	_root.add_child(_tutorial)
	window_opened.emit(true)


func _end_tutorial() -> void:
	_tutorial.queue_free()
	_tutorial = null
	Game.set_option("tutorial_done", true)
	_open_tab("eggs")
	window_opened.emit(false)


## Builds all menus: at the start, and again for another language.
func rebuild() -> void:
	close_window()
	if _toast_tween:
		_toast_tween.kill()
	_clear(_root)
	_bar_buttons.clear()
	_tab_buttons.clear()
	_stat_rows.clear()
	_listed = null
	_build()
	refresh(_busy)


## Where something is on the screen, for the tutorial and for effects.
func spot(place: String) -> Rect2:
	match place:
		"coins":
			return (_coins_label.get_parent() as Control).get_global_rect()
		"list":
			return _list_box.get_global_rect()
		"align":
			return _align_bar.get_global_rect().merge(_align_label.get_global_rect())
		"stats":
			var all: Rect2 = _stat_rows[Rules.stats[0]][0].get_parent().get_global_rect()
			return all.merge(_stat_rows[Rules.stats.back()][0].get_parent().get_global_rect())
		"items":
			return _items_box.get_global_rect()
		"hatch", "feed":
			var all := Rect2()
			for button: Button in _items.find_children("*", "Button", true, false):
				if button.text == Rules.text(place):
					all = button.get_global_rect() if not all.has_area() else all.merge(button.get_global_rect())
			return all
	return _bar_buttons[place].get_global_rect()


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

func refresh(busy: bool) -> void:
	_busy = busy
	_coins_label.text = Rules.text("coins", {"count": Game.coins})
	_fill_list()
	_fill_monster_panel()
	_fill_items()
	if _shop_open:
		_fill_shop()
	if _souls_open:
		_fill_souls()
	if not Game.save_works and not _warned:
		_warned = true
		toast(Rules.text("save_failed"))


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


## Thrown food starts here.
func throw_from() -> Vector2:
	return _items_box.get_global_rect().get_center()


func is_window_open() -> bool:
	return _window != null or _tutorial != null


# --- top bar ---

func _build_top() -> void:
	# Between the panels at both sides. It breaks into two lines if it is too narrow.
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 7)
	bar.add_theme_constant_override("v_separation", 6)
	bar.alignment = FlowContainer.ALIGNMENT_CENTER
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	bar.offset_left = LIST_WIDTH + 22
	bar.offset_right = -(PANEL_WIDTH + 22)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var purse := PanelContainer.new()
	purse.theme_type_variation = "ItemCard"
	bar.add_child(purse)
	var row := HBoxContainer.new()
	purse.add_child(row)
	row.add_child(_icon("coin", 26))
	_coins_label = _label("", "")
	row.add_child(_coins_label)
	for entry: Array in [["world_map", _open_map], ["shop", _open_shop], ["soul_link", _open_souls], ["codex", _open_codex], ["options", _open_options], ["help", _open_help], ["test", _open_test]]:
		var button := _button(entry[0], entry[1], "Plain" if entry[0] == "test" else "")
		bar.add_child(button)
		_bar_buttons[entry[0]] = button
	var language := _button("", _open_language, "Plain")
	language.tooltip_text = Rules.text("language")
	language.custom_minimum_size.x = 50
	bar.add_child(language)
	var flag := Flag.new(Rules.language, 30)
	language.add_child(flag)
	flag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_show_cheats()


func _show_cheats() -> void:
	_bar_buttons.test.visible = Game.settings.get("cheats", true)


# --- list of monsters ---

func _build_list() -> void:
	var box := _panel(Control.PRESET_TOP_LEFT, Vector2(LIST_WIDTH, 0))
	_list_box = box
	var lines := VBoxContainer.new()
	box.add_child(lines)
	_list_title = _label("", "")
	lines.add_child(_list_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lines.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)


func _fill_list() -> void:
	_list_title.text = "%s  %d/%d" % [Rules.text("your_monsters"), Game.monsters.size(), int(Rules.data.garden.max_monsters)]
	_clear(_list)
	for monster in Game.monsters:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_list.add_child(row)
		var choose := Button.new()
		choose.theme_type_variation = "Plain"
		choose.toggle_mode = true
		choose.button_pressed = monster == Game.selected
		choose.focus_mode = Control.FOCUS_NONE
		choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choose.custom_minimum_size.y = 44
		choose.pressed.connect(func() -> void:
			choose.button_pressed = monster == Game.selected
			select_wanted.emit(monster))
		row.add_child(choose)
		var inside := HBoxContainer.new()
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choose.add_child(inside)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		var dot := Panel.new()
		var style := StyleBoxFlat.new()
		var skin := monster.look().skin_hsl()
		style.bg_color = MonsterLook.from_hsl(skin.x, skin.y, skin.z)
		style.border_color = AlignBar.LINE
		style.set_border_width_all(2)
		style.set_corner_radius_all(12)
		dot.add_theme_stylebox_override("panel", style)
		dot.custom_minimum_size = Vector2(22, 22)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(dot)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -6)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inside.add_child(words)
		var title := _label(monster.name, "")
		title.clip_text = true
		title.add_theme_font_size_override("font_size", 16)
		words.add_child(title)
		words.add_child(_label(_align_name(monster), "SmallLabel"))
		if Game.monsters.size() > 1:
			var away := _button("", _ask_release.bind(monster), "Plain")
			away.text = "×"
			away.tooltip_text = Rules.text("release_title", {"name": monster.name})
			away.disabled = _busy
			row.add_child(away)
	var scroll := _list.get_parent() as ScrollContainer
	scroll.custom_minimum_size.y = minf(Game.monsters.size() * 48.0, 340.0)
	if Game.selected != _listed:
		_listed = Game.selected
		if not get_tree().process_frame.is_connected(_show_chosen_row):
			get_tree().process_frame.connect(_show_chosen_row, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


## Scrolls a long list to the selected monster.
func _show_chosen_row() -> void:
	var place := Game.monsters.find(Game.selected)
	if place >= 0 and place < _list.get_child_count():
		(_list.get_parent() as ScrollContainer).ensure_control_visible(_list.get_child(place))


# --- selected monster ---

func _build_monster_panel() -> void:
	# The panel, and below it the Naughty! button on its own.
	var place := VBoxContainer.new()
	place.add_theme_constant_override("separation", 12)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.custom_minimum_size.x = PANEL_WIDTH
	_root.add_child(place)
	place.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	place.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var box := PanelContainer.new()
	place.add_child(box)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 3)
	box.add_child(lines)
	var top := HBoxContainer.new()
	lines.add_child(top)
	_name_label = _label("", "TitleLabel")
	_name_label.clip_text = true
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name_label)
	top.add_child(_button("rename", _ask_rename, "Plain"))
	_born_label = _label("", "SmallLabel")
	_born_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_born_label)
	_align_bar = AlignBar.new()
	lines.add_child(_align_bar)
	_align_label = _label("", "SmallLabel")
	_align_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_align_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_align_label)
	for stat in Rules.stats:
		var row := _stat_row(lines, Color(Rules.data.stats.colors[stat]))
		row[0].text = Rules.text("stat_" + stat)
		_stat_rows[stat] = row
	var love := _stat_row(lines, Color("#ff6f9c"))
	_love_name = love[0]
	_love_bar = love[1]
	_love_label = love[2]
	_dash_label = _label("", "SmallLabel")
	lines.add_child(_dash_label)
	_naughty = _button("naughty", _ask_punish)
	_naughty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_naughty.custom_minimum_size = Vector2(150, 40)
	place.add_child(_naughty)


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


func _fill_monster_panel() -> void:
	var monster := Game.selected
	_naughty.disabled = _busy
	_name_label.text = monster.name
	_born_label.text = Rules.text("born_" + monster.born, {"align": _align_name(monster)})
	_align_bar.value = monster.align
	var label := Rules.alignment_of(monster)
	_align_label.text = "%s%s · %s" % ["+" if monster.align > 0.0 else "", Rules.number(monster.align), _align_name(monster)]
	if label.boost > 0:
		var names := PackedStringArray()
		for stat: String in label.stats:
			names.append(Rules.text("stat_" + stat))
		_align_label.text += "\n" + Rules.text("boost", {"percent": int(label.boost), "stats": " + ".join(names)})
	var most := 0.0
	for stat in Rules.stats:
		most = maxf(most, monster.stats[stat])
	for stat in Rules.stats:
		var row: Array = _stat_rows[stat]
		var value: float = monster.stats[stat]
		row[1].max_value = Rules.data.stats.stamina_max if stat == "stamina" else maxf(10.0, ceilf(most * 1.2 / 5.0) * 5.0)
		row[1].value = value
		row[2].text = Rules.number(value)
		var boost := Rules.shown_boost(Rules.alignment_boost(monster, stat))
		row[3].text = "+" + Rules.number(boost) if boost > 0.0 else ""
	_love_name.text = Rules.text("love" if monster.love >= 0.0 else "hate")
	_love_bar.value = absf(monster.love)
	_love_label.text = str(roundi(monster.love))
	_dash_label.text = Rules.text("dash_cooldown", {"seconds": "%.1f" % Rules.dash_cooldown(monster.love)})


func _align_name(monster: MonsterData) -> String:
	return Rules.text("align_" + Rules.alignment_of(monster).id)


# --- things to hatch and feed ---

func _build_items() -> void:
	var place := VBoxContainer.new()
	place.add_theme_constant_override("separation", 6)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(place)
	place.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	place.grow_horizontal = Control.GROW_DIRECTION_BOTH
	place.grow_vertical = Control.GROW_DIRECTION_BEGIN
	place.alignment = BoxContainer.ALIGNMENT_END
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(tabs)
	for tab in TABS:
		var button := _button(tab, _open_tab.bind(tab), "Plain")
		button.toggle_mode = true
		button.custom_minimum_size.x = 90
		tabs.add_child(button)
		_tab_buttons[tab] = button
	_items_box = PanelContainer.new()
	_items_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	place.add_child(_items_box)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_items_box.add_child(scroll)
	_items = HBoxContainer.new()
	_items.add_theme_constant_override("separation", 6)
	scroll.add_child(_items)


func _open_tab(tab: String) -> void:
	_tab = tab
	(_items.get_parent() as ScrollContainer).scroll_horizontal = 0
	_fill_items()


func _fill_items() -> void:
	for tab: String in _tab_buttons:
		_tab_buttons[tab].button_pressed = tab == _tab
	_clear(_items)
	match _tab:
		"eggs":
			for egg in Rules.EGGS:
				var count := int(Game.eggs[egg])
				var actions := _card(_items, "egg_" + egg, Rules.text("egg_" + egg), count)
				_card_button(actions, Rules.text("hatch"), _ask_hatch.bind(egg), count > 0)
				_card_button(actions, Rules.text("feed"), feed_wanted.emit.bind("egg", egg, ""), count > 0, "Plain")
		"fruit":
			for id: String in Rules.fruits:
				if Game.fruits.get(id, 0) > 0:
					var fruit: Dictionary = Rules.fruits[id]
					var actions := _card(_items, id, Rules.item_name(fruit), Game.fruits[id], Rules.text("fruit_love", {"love": int(fruit.love)}))
					_card_button(actions, Rules.text("feed"), feed_wanted.emit.bind("fruit", id, ""), true)
			for id: String in Rules.brushes:
				if Game.brushes.get(id, 0) > 0:
					var actions := _card(_items, id, Rules.item_name(Rules.brushes[id]), Game.brushes[id], " ")
					_card_button(actions, Rules.text("use"), feed_wanted.emit.bind("brush", id, ""), true)
			if _items.get_child_count() == 0:
				_items.add_child(_label(Rules.text("no_fruit"), ""))
		"dna":
			for animal in Rules.animals:
				var bag: Dictionary = Game.dna[animal]
				if bag.light + bag.medium + bag.heavy <= 0:
					continue
				var stat: String = Rules.data.dna.animals[animal]
				var actions := _card(_items, "dna_" + animal, Rules.text("dna_" + animal), 0, Rules.text("stat_" + stat))
				for quality in Rules.QUALITIES:
					if bag[quality] > 0:
						var title := Rules.text("use" if animal == "injector" else "quality_" + quality)
						_card_button(actions, "%s ×%d" % [title, bag[quality]], feed_wanted.emit.bind("dna", animal, quality), true)
			if _items.get_child_count() == 0:
				_items.add_child(_label(Rules.text("no_dna"), ""))
	_fit_items.call_deferred()


## As wide as the cards need, but never under the side panels.
func _fit_items() -> void:
	var scroll := _items.get_parent() as ScrollContainer
	var needed := _items.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(minf(needed.x, _root.size.x - 50.0), needed.y + (10.0 if needed.x > _root.size.x - 50.0 else 0.0))
	_items_box.reset_size()


## Picture, name and count. Returns the row for the buttons.
func _card(parent: Control, icon: String, title: String, count: int, note := "") -> HBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = "ItemCard"
	parent.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 1)
	card.add_child(lines)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(top)
	top.add_child(_icon(icon, 46))
	if count > 0 or note == "":
		top.add_child(_label("×%d" % count, ""))
	var name_label := _label(title, "")
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(name_label)
	if note != "":
		var small := _label(note, "SmallLabel")
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(small)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	lines.add_child(actions)
	return actions


func _card_button(parent: Control, title: String, action: Callable, possible: bool, style := "") -> Button:
	var button := _button("", action, style)
	button.text = title
	button.add_theme_font_size_override("font_size", 13)
	button.disabled = _busy or not possible
	parent.add_child(button)
	return button


# --- windows ---

func _ask_hatch(egg: String) -> void:
	if Game.is_full():
		toast(Rules.text("garden_full"))
		return
	_open_window(Rules.text("hatch_title", {"egg": Rules.text("egg_" + egg)}), _paragraph(Rules.text("hatch_ask_" + egg)),
		[["keep_egg", Callable()], ["hatch_it", hatch_wanted.emit.bind(egg)]])


func _ask_release(monster: MonsterData) -> void:
	_open_window(Rules.text("release_title", {"name": monster.name}), _paragraph(Rules.text("release_ask", {"name": monster.name})),
		[["release_yes", release_wanted.emit.bind(monster)], ["release_no", Callable()]])


func _ask_punish() -> void:
	var rule: Dictionary = Rules.data.punish
	_open_window(Rules.text("naughty"), _paragraph(Rules.text("punish_ask", {"name": Game.selected.name, "love": -int(rule.love), "coins": int(rule.coins)})),
		[["punish_yes", punish_wanted.emit], ["punish_no", Callable()]])


func _ask_rename() -> void:
	var monster := Game.selected
	var lines := VBoxContainer.new()
	lines.add_child(_paragraph(Rules.text("rename_ask")))
	var field := LineEdit.new()
	field.text = monster.name
	field.max_length = int(Rules.data.garden.name_length)
	lines.add_child(field)
	var rename := func() -> void:
		var old := monster.name
		if Game.rename(monster, field.text):
			toast(Rules.text("renamed", {"old": old, "name": monster.name}))
	field.text_submitted.connect(func(_text: String) -> void:
		rename.call()
		close_window())
	_open_window(Rules.text("rename_title", {"name": monster.name}), lines, [["cancel", Callable()], ["confirm", rename]])
	field.grab_focus()
	field.select_all()


## The map comes with the races.
func _open_map() -> void:
	_open_window(Rules.text("world_map"), _paragraph(Rules.text("world_map_soon")), [["close", Callable()]])


func _open_codex() -> void:
	_open_window(Rules.text("codex"), Codex.new(self), [["close", Callable()]])


func _open_language(first_time := false) -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 14)
	lines.add_child(_label("Choose your language · Wähle deine Sprache", ""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	lines.add_child(row)
	for entry: Array in [["en", "English"], ["de", "Deutsch"]]:
		var button := _button("", _choose_language.bind(entry[0]), "Plain")
		button.toggle_mode = true
		button.button_pressed = entry[0] == Game.settings.language
		button.custom_minimum_size = Vector2(180, 104)
		row.add_child(button)
		var inside := VBoxContainer.new()
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(inside)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.add_child(Flag.new(entry[0], 64))
		var title := _label(entry[1], "")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inside.add_child(title)
	_open_window("Language · Sprache", lines, [] if first_time else [["close", Callable()]])
	_must_answer = first_time


func _choose_language(language: String) -> void:
	Game.choose_language(language)
	rebuild()
	welcome()


## Volumes, songs, tester tools, tutorial and starting over.
func _open_options() -> void:
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 380
	for kind: String in ["music", "sounds"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		lines.add_child(row)
		var title := _label(Rules.text("volume_" + kind), "")
		title.custom_minimum_size.x = 90
		row.add_child(title)
		var slider := HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Game.settings[kind]
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.y = 34
		slider.focus_mode = Control.FOCUS_NONE
		row.add_child(slider)
		var percent := _label("%d %%" % roundi(slider.value * 100.0), "SmallLabel")
		percent.custom_minimum_size.x = 48
		row.add_child(percent)
		slider.value_changed.connect(func(value: float) -> void:
			Game.set_volume(kind, value)
			percent.text = "%d %%" % roundi(value * 100.0))
		slider.drag_ended.connect(func(_changed: bool) -> void:
			Game.save()
			if kind == "sounds":
				Sound.play("chime"))
	lines.add_child(_label(Rules.text("songs"), "SmallLabel"))
	var grid := GridContainer.new()
	grid.columns = 2
	lines.add_child(grid)
	var songs := ButtonGroup.new()
	for id: String in Rules.songs:
		var button := _button("", Game.choose_song.bind(id), "Plain")
		button.text = Rules.item_name(Rules.songs[id])
		button.toggle_mode = true
		button.button_group = songs
		button.button_pressed = id == Game.settings.song
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)
	lines.add_child(HSeparator.new())
	var cheats := _button("", Callable(), "Plain")
	cheats.toggle_mode = true
	cheats.button_pressed = Game.settings.cheats
	cheats.text = Rules.text("cheats_on" if Game.settings.cheats else "cheats_off")
	cheats.toggled.connect(func(on: bool) -> void:
		Game.set_option("cheats", on)
		cheats.text = Rules.text("cheats_on" if on else "cheats_off")
		_show_cheats())
	lines.add_child(cheats)
	lines.add_child(_button("tutorial_again", start_tutorial, "Plain"))
	var away := _button("delete_all", _ask_start_over, "Plain")
	away.add_theme_color_override("font_color", Color("#b3202e"))
	away.disabled = _busy
	lines.add_child(away)
	_open_window(Rules.text("options"), lines, [["close", Callable()]])


func _ask_start_over() -> void:
	_open_window(Rules.text("delete_title"), _paragraph(Rules.text("delete_ask")), [["delete_yes", start_over_wanted.emit], ["cancel", _open_options]])


func _open_help() -> void:
	_open_window(Rules.text("help"), _paragraph(Rules.text("help_text")), [["close", Callable()]])


func _open_test() -> void:
	var lines := VBoxContainer.new()
	lines.add_child(_paragraph(Rules.text("test_note")))
	for entry: Array in [["test_coins", Game.gift_coins], ["test_eggs", Game.gift_eggs], ["test_dna", Game.gift_dna], ["test_restock", Game.restock], ["test_max", Game.test_max_stats], ["test_all_parts", Game.test_max_stats.bind(true)], ["test_reset", Game.test_reset_stats]]:
		var action: Callable = entry[1]
		lines.add_child(_button(entry[0], func() -> void:
			action.call()
			toast(Rules.text("test_added"))))
	lines.add_child(_button("test_animations", _open_animations))
	_open_window(Rules.text("test_title"), lines, [["close", Callable()]])


## Every animation on a button, no matter which alignment it belongs to.
func _open_animations() -> void:
	var lines := VBoxContainer.new()
	for list: Array in [["animations_idle", MonsterBody.IDLES], ["animations_click", MonsterBody.EMOTES]]:
		lines.add_child(_label(Rules.text(list[0]), "SmallLabel"))
		var grid := GridContainer.new()
		grid.columns = 3
		lines.add_child(grid)
		for emote: String in list[1]:
			var button := _button("move_" + emote, animation_wanted.emit.bind(emote))
			button.custom_minimum_size.x = 128
			grid.add_child(button)
	_open_window(Rules.text("test_animations"), lines, [["close", Callable()]], true)


func _open_shop() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(840, 440)
	_shop_grid = VBoxContainer.new()
	_shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_shop_grid)
	_open_window(Rules.text("shop"), scroll, [["close", Callable()]])
	_shop_open = true
	_fill_shop()


func _fill_shop() -> void:
	_clear(_shop_grid)
	var money := HBoxContainer.new()
	_shop_grid.add_child(money)
	money.add_child(_icon("coin", 26))
	money.add_child(_label(Rules.text("coins", {"count": Game.coins}), ""))
	var grid := _shop_section()
	for id: String in Rules.fruits:
		var fruit: Dictionary = Rules.fruits[id]
		_shop_card(grid, id, id, Rules.item_name(fruit), Rules.text("fruit_love", {"love": int(fruit.love)}), int(Game.fruits.get(id, 0)))
	for egg in Rules.EGGS:
		_shop_card(grid, "egg_" + egg, "egg_" + egg, Rules.text("egg_" + egg), Rules.text("egg_note_" + egg), int(Game.eggs[egg]))
	_shop_grid.add_child(_label(Rules.text("brushes"), ""))
	grid = _shop_section()
	for id: String in Rules.brushes:
		_shop_card(grid, id, id, Rules.item_name(Rules.brushes[id]), "", int(Game.brushes.get(id, 0)))


func _shop_section() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_grid.add_child(grid)
	return grid


func _shop_card(grid: Control, id: String, icon: String, title: String, note: String, owned: int) -> void:
	var is_brush := Rules.brushes.has(id)
	var left := int(Game.stock.get(id, 0))
	var status := Rules.text("you_have", {"count": owned}) if is_brush else Rules.text("in_stock", {"count": owned, "stock": left})
	var actions := _card(grid, icon, title, 0, (note + "\n" if note != "" else "") + status)
	var card := actions.get_parent().get_parent() as Control
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for label: Node in actions.get_parent().get_children():
		if label is Label:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var in_stock := is_brush or left > 0
	var button := _card_button(actions, Rules.text("buy", {"price": Rules.price(id)}) if in_stock else Rules.text("not_in_stock"), func() -> void:
		if Game.buy(id):
			Sound.play("coin"), true)
	button.disabled = not Game.can_buy(id)


## Stands at the side, so the monster stays visible while it changes.
func _open_souls() -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	var note := _paragraph(Rules.text("soul_note"))
	note.theme_type_variation = "SmallLabel"
	note.custom_minimum_size.x = 420
	lines.add_child(note)
	# The names of the slots stay on top while the animals scroll.
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override("separation", 4)
	lines.add_child(heads)
	for slot: String in [""] + AnimalParts.SLOTS:
		var head := _label(Rules.text("slot_" + slot) if slot != "" else "", "SmallLabel")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.custom_minimum_size.x = SOUL_CELL if slot != "" else SOUL_NAME
		heads.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 376
	lines.add_child(scroll)
	_souls = GridContainer.new()
	_souls.columns = AnimalParts.SLOTS.size() + 2
	_souls.add_theme_constant_override("h_separation", 4)
	scroll.add_child(_souls)
	_open_window(Rules.text("soul_link"), lines, [["soul_auto", func() -> void:
		Game.auto_dress(Game.selected)
		_open_souls()], ["soul_clear", func() -> void:
		Game.take_all_off(Game.selected)
		_open_souls()], ["close", Callable()]], true)
	_souls_open = true
	_fill_souls()


## One row per animal, one column per body part.
func _fill_souls() -> void:
	_clear(_souls)
	var monster := Game.selected
	for id: String in Rules.animals_to_wear:
		var animal: Dictionary = Rules.animals_to_wear[id]
		var souls := monster.souls(id)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -4)
		words.custom_minimum_size.x = SOUL_NAME
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(_label(Rules.item_name(animal), ""))
		words.add_child(_label("%d/%d" % [monster.worn(id), souls] if souls > 0 else _soul_need(id), "SmallLabel"))
		_souls.add_child(words)
		for slot in AnimalParts.SLOTS:
			if slot not in animal.parts:
				_souls.add_child(Control.new())
				continue
			var cell := _button("", _wear.bind(slot, id), "Plain")
			cell.toggle_mode = true
			cell.button_pressed = monster.equip.get(slot, "") == id
			cell.custom_minimum_size = Vector2(SOUL_CELL, 42)
			var icon := _icon("dna_" + id, 32)
			icon.modulate.a = 1.0 if cell.button_pressed else (0.45 if souls > 0 else 0.15)
			cell.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
			_souls.add_child(cell)
		var all := _button("soul_all", Game.wear_all.bind(monster, id))
		all.disabled = souls == 0
		all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_souls.add_child(all)


func _wear(slot: String, id: String) -> void:
	var monster := Game.selected
	if not Game.wear(monster, slot, id):
		var values := {"animal": Rules.item_name(Rules.animals_to_wear[id]), "need": _soul_need(id), "count": monster.souls(id)}
		toast(Rules.text("soul_in_use" if monster.souls(id) > 0 else "soul_locked", values))
		_fill_souls()


func _soul_need(id: String) -> String:
	var animal: Dictionary = Rules.animals_to_wear[id]
	if animal.needs.size() == 4:
		return "%s %d" % [Rules.text("soul_all_stats"), int(animal.step)]
	var names := PackedStringArray()
	for stat: String in animal.needs:
		names.append(Rules.text("stat_" + stat))
	return "%s %d" % [" + ".join(names), int(animal.step)]


## Each action is [text key, what to do]. The window closes by itself.
func _open_window(title: String, content: Control, actions: Array, at_side := false) -> void:
	close_window()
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
	lines.add_child(content)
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
		_shop_open = false
		_souls_open = false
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
