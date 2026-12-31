class_name Hud
extends Menu
## All menus over the garden. Shows what Game knows, and asks the garden to act.

signal hatch_wanted(egg: String)
signal feed_wanted(kind: String, id: String, quality: String)
signal select_wanted(monster: MonsterData)
signal release_wanted(monster: MonsterData)
signal animation_wanted(emote: String)
signal punish_wanted
signal start_over_wanted
signal map_wanted
## Answers to the question that comes when another monster started the run.
signal new_run_wanted
signal switch_back_wanted
signal ending_wanted
signal chest_wanted
## A new player goes to the first race before the tutorial.
signal first_race_wanted
## The camera shall show the chest, or go back.
signal chest_look_wanted(on: bool)

## Of the hidden souls.
const RARITY := {"rare": Color("#2f78cc"), "epic": Color("#8a48d8"), "legendary": Color("#c77700")}

const TABS: Array[String] = ["eggs", "fruit", "dna"]

const LIST_WIDTH := 206
const PANEL_WIDTH := 272
## On phones the panels hang below the top bar.
const PHONE_TOP := 58.0
## Widths in the Soul Link menu. Long lists of stats get a second line.
const SOUL_NAME := 150
const SOUL_CELL := 42
const SOUL_GAP := 8

## Returns where the mystery chest is on the screen. Set by the garden.
var chest_area: Callable
## The same for the first egg of a new player.
var egg_area: Callable

var _busy := false
## Food can be given even while the monster still eats.
var _can_feed := true
var _tab := "eggs"
var _tutorial: Tutorial
## Text key of the words above the first egg. While it waits, there are no other menus.
var _egg_words := ""
var _egg_hint: EggHint
var _shop_open := false
var _souls_open := false
var _souls: GridContainer
var _soul_heads: Control
var _souls_scroll: ScrollContainer
var _souls_money: HBoxContainer
var _warned := false
var _listed: MonsterData

var _bar_buttons: Dictionary = {}
var _list_box: Control
var _trophy: Button
var _trophy_count: Label
var _naughty: Button
var _coins_label: Label
var _shards_label: Label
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
var _items_place: Control
## On phones: what the player wants. Both are open until the arrow in the panel is tapped,
## also after the map, a race or another language.
static var _list_open := true
static var _stats_open := true
var _list_fold: Button
var _stats_fold: Button
var _tab_buttons: Dictionary = {}
var _shop_grid: Control

func _build() -> void:
	_build_top()
	_build_list()
	_build_monster_panel()
	_build_items()
	_build_hide_button()
	_build_camera_button()
	_build_trophy()
	_build_toast()


# --- used by the garden ---

## Asks for the language when the game runs for the first time, then explains the menus.
func welcome() -> void:
	if Game.settings.language == "":
		_open_language(true)
	elif Game.first_egg:
		pass  # the garden calls this again when the monster is out
	elif Game.first_race:
		first_race_wanted.emit()
	elif not Game.settings.tutorial_done:
		start_tutorial()
	else:
		offer_free_chest()


## A new player only sees the egg. The other menus come when it has opened.
func show_first_egg(words: String) -> void:
	_egg_words = words
	for part: Control in _root.get_children():
		if part != _window and part != _flash and part != _toast.get_parent():
			part.hide()
	_corner.hide()
	if _egg_hint:
		_egg_hint.queue_free()
	_egg_hint = EggHint.new(Rules.text(words), egg_area)
	_egg_hint.visible = Game.settings.language != ""  # that question comes first
	_root.add_child(_egg_hint)
	_root.move_child(_egg_hint, 0)  # windows cover it


func hide_egg_hint() -> void:
	if _egg_hint:
		_egg_hint.queue_free()
		_egg_hint = null


func end_first_egg() -> void:
	_egg_words = ""
	rebuild()


## Hiding the menus would hide the words above the egg.
func show_menus(on: bool) -> void:
	super(on or _egg_words != "")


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
	restore_panels()
	_open_tab("eggs")
	window_opened.emit(false)
	offer_free_chest()


## After the first won race of a player, once: congratulations, then a hand points at the
## chest. The chest stays free until it is opened.
func offer_free_chest() -> void:
	if Game.settings.free_chest != "won" or _tutorial:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_icon("mystery_chest", 120))
	var words := _paragraph(Rules.text("free_chest_text"))
	words.custom_minimum_size.x = 380
	row.add_child(words)
	_open_window(Rules.text("free_chest_title"), row, [["free_chest_show", _point_at_chest]])
	Sound.play("bright")


## After the first race. Waits until it is read.
func show_first_prize(id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_icon("dna_" + id, 110))
	var words := _paragraph(Rules.text("first_race_prize", {"name": Game.selected.name, "animal": Rules.item_name(Rules.animals_to_wear[id])}))
	words.custom_minimum_size.x = 380
	row.add_child(words)
	_open_window(Rules.text("first_race_won"), row, [["map_continue", Callable()]])
	Sound.play("bright")
	await window_opened  # it closes


func _point_at_chest() -> void:
	Game.free_chest_shown()
	prepare_spot("mystery_chest")
	_items_place.hide()  # it would cover the chest on small screens
	chest_look_wanted.emit(true)
	_tutorial = Tutorial.new(self, Tutorial.FREE_CHEST)
	_tutorial.finished.connect(func() -> void:
		var wants_chest := _tutorial.is_picked
		_tutorial.queue_free()
		_tutorial = null
		_items_place.show()
		restore_panels()
		chest_look_wanted.emit(false)
		window_opened.emit(false)
		if wants_chest:
			open_chest())
	_root.add_child(_tutorial)
	window_opened.emit(true)


## Builds all menus: at the start, and again for another language.
func rebuild() -> void:
	_clear_all()
	_bar_buttons.clear()
	_tab_buttons.clear()
	_stat_rows.clear()
	_listed = null
	_egg_hint = null
	_build()
	refresh(_busy, _can_feed)
	if _egg_words != "":
		show_first_egg(_egg_words)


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
		"mystery_chest":
			return chest_area.call()
		"hatch", "feed":
			var all := Rect2()
			for button: Button in _items.find_children("*", "Button", true, false):
				if button.text == Rules.text(place):
					all = button.get_global_rect() if not all.has_area() else all.merge(button.get_global_rect())
			return all
	return _bar_buttons[place].get_global_rect()


func refresh(busy: bool, can_feed: bool) -> void:
	_busy = busy
	_can_feed = can_feed
	_coins_label.text = Rules.text("coins", {"count": Game.coins})
	_shards_label.text = str(Game.shards)  # without a word, or the German bar needs two lines
	_fill_list()
	_fill_monster_panel()
	_fill_items()
	_fill_trophy()
	if _shop_open:
		_fill_shop()
	if _souls_open:
		_fill_souls()
	if not Game.save_works and not _warned:
		_warned = true
		toast(Rules.text("save_failed"))


## Thrown food starts here.
func throw_from() -> Vector2:
	return _items_box.get_global_rect().get_center()


## Opens or closes the panels on a phone for a moment, so that the tutorial can show the
## place. restore_panels() brings them back.
func prepare_spot(place: String) -> void:
	_show_panels(place == "list", place == "stats")


## The panels as the player wants them.
func restore_panels() -> void:
	_show_panels(_list_open, _stats_open)


func _show_panels(list: bool, stats: bool) -> void:
	if Phone.is_phone:
		var wanted := [_list_open, _stats_open]
		_list_fold.button_pressed = list
		_stats_fold.button_pressed = stats
		_list_open = wanted[0]
		_stats_open = wanted[1]


func is_window_open() -> bool:
	return _window != null or _tutorial != null


# --- top bar ---

func _build_top() -> void:
	# Between the panels at both sides. It breaks into two lines if it is too narrow.
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 4)
	bar.add_theme_constant_override("v_separation", 6)
	bar.alignment = FlowContainer.ALIGNMENT_CENTER
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	bar.offset_left = LIST_WIDTH + 14
	bar.offset_right = -(PANEL_WIDTH + 14)
	if Phone.is_phone:
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var purse := PanelContainer.new()
	purse.theme_type_variation = "ItemCard"
	bar.add_child(purse)
	var row := HBoxContainer.new()
	purse.add_child(row)
	row.add_child(_icon("coin", 26))
	_coins_label = _label("", "")
	row.add_child(_coins_label)
	row.add_child(_icon("shard", 26))
	_shards_label = _label("", "")
	row.add_child(_shards_label)
	for entry: Array in [["world_map", _ask_map], ["shop", _open_shop], ["soul_link", _open_souls], ["codex", _open_codex], ["options", _open_options], ["help", _open_help], ["test", _open_test]]:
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


## In the corner at the bottom right, on a phone at the bottom left. The red number says how many are ready to collect.
func _build_trophy() -> void:
	_trophy = _button("", _open_achievements, "Plain")
	_trophy.tooltip_text = Rules.text("achievements")
	_trophy.custom_minimum_size = Vector2(CAMERA_BUTTON, CAMERA_BUTTON)
	_root.add_child(_trophy)
	_trophy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	if Phone.is_phone:
		# The stats need that corner, so it is beside the camera button.
		_trophy.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
		_trophy.position.x += CAMERA_BUTTON + 8.0
	var icon := _icon("trophy", 0)
	_trophy.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	_trophy_count = _label("", "")
	_trophy_count.add_theme_color_override("font_color", Color.WHITE)
	_trophy_count.add_theme_font_size_override("font_size", 14)
	_trophy_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trophy_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := StyleBoxFlat.new()
	dot.bg_color = Color("#e0303e")
	dot.border_color = AlignBar.LINE
	dot.set_border_width_all(2)
	dot.set_corner_radius_all(12)
	_trophy_count.add_theme_stylebox_override("normal", dot)
	_trophy_count.custom_minimum_size = Vector2(24, 24)
	_trophy.add_child(_trophy_count)
	_trophy_count.position = Vector2(-9, -9)


func _fill_trophy() -> void:
	var count := Rules.achievements.keys().filter(Game.can_claim).size()
	_trophy_count.visible = count > 0
	_trophy_count.text = str(count)
	_trophy.visible = _egg_words == ""


func _open_achievements() -> void:
	_open_window(Rules.text("achievements"), Achievements.new(self), [["close", Callable()]])


func _show_cheats() -> void:
	_bar_buttons.test.visible = Game.cheats


# --- list of monsters ---

func _build_list() -> void:
	var box := _panel(Control.PRESET_TOP_LEFT, Vector2(LIST_WIDTH, 0))
	_list_box = box
	var lines := VBoxContainer.new()
	box.add_child(lines)
	_list_title = _label("", "")
	var top := HBoxContainer.new()
	lines.add_child(top)
	top.add_child(_list_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lines.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	if Phone.is_phone:
		box.position.y = PHONE_TOP
		_list_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list_fold = _fold_button(scroll, _list_open, func(on: bool) -> void:
			_list_open = on
			box.reset_size()
			_fit_items())
		top.add_child(_list_fold)
		_when_resized(_list_box, _fit_list)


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
	_fit_list()
	if Game.selected != _listed:
		_listed = Game.selected
		if not get_tree().process_frame.is_connected(_show_chosen_row):
			get_tree().process_frame.connect(_show_chosen_row, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _fit_list() -> void:
	# On a phone it ends above the corner buttons.
	var most := _root.size.y - PHONE_TOP - 2.0 * CAMERA_BUTTON - 110.0 if Phone.is_phone else 340.0
	(_list.get_parent() as Control).custom_minimum_size.y = minf(Game.monsters.size() * 48.0, most)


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
	var more := lines
	if Phone.is_phone:
		place.position.y = PHONE_TOP
		more = VBoxContainer.new()
		more.add_theme_constant_override("separation", 3)
		var scroll := _scrolling(more, func() -> Vector2: return Vector2(PANEL_WIDTH, _root.size.y - PHONE_TOP - 150.0))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lines.add_child(scroll)
		_stats_fold = _fold_button(scroll, _stats_open, func(on: bool) -> void:
			_stats_open = on
			place.reset_size()
			_fit_items())
		top.add_child(_stats_fold)
	for stat in Rules.stats:
		var row := _stat_row(more, Color(Rules.data.stats.colors[stat]))
		row[0].text = Rules.text("stat_" + stat)
		_stat_rows[stat] = row
	var love := _stat_row(more, Color("#ff6f9c"))
	_love_name = love[0]
	_love_bar = love[1]
	_love_label = love[2]
	_dash_label = _label("", "SmallLabel")
	more.add_child(_dash_label)
	_naughty = _button("naughty", _ask_punish)
	_naughty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_naughty.custom_minimum_size = Vector2(150, 40)
	(more if Phone.is_phone else place).add_child(_naughty)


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
		var boost := Rules.shown_boost(Rules.alignment_boost(monster, stat)) + monster.hidden_bonus(stat)
		row[3].text = Rules.bonus(boost)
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
	_items_place = place
	place.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	if Phone.is_phone:
		place.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	_when_resized(place, _fit_items)
	place.grow_horizontal = Control.GROW_DIRECTION_BOTH
	place.grow_vertical = Control.GROW_DIRECTION_BEGIN
	place.alignment = BoxContainer.ALIGNMENT_END
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(tabs)
	for tab in TABS:
		var button := _button(tab, _press_tab.bind(tab), "Plain")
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


## On a phone another tap on the open tab folds the cards away, for a better view.
func _press_tab(tab: String) -> void:
	if Phone.is_phone and tab == _tab and _items_box.visible:
		_items_box.hide()
		_tab_buttons[tab].button_pressed = false
	else:
		_open_tab(tab)


func _open_tab(tab: String) -> void:
	_tab = tab
	_items_box.show()
	(_items.get_parent() as ScrollContainer).scroll_horizontal = 0
	_fill_items()


func _fill_items() -> void:
	for tab: String in _tab_buttons:
		_tab_buttons[tab].button_pressed = tab == _tab and _items_box.visible
	_clear(_items)
	match _tab:
		"eggs":
			for egg in Rules.EGGS:
				var count := int(Game.eggs[egg])
				var actions := _card(_items, "egg_" + egg, Rules.text("egg_" + egg), count)
				_card_button(actions, Rules.text("hatch"), _ask_hatch.bind(egg), count > 0)
				_feed_button(actions, Rules.text("feed"), "egg", egg, "", count > 0, "Plain")
		"fruit":
			for id: String in Rules.fruits:
				if Game.fruits.get(id, 0) > 0:
					var fruit: Dictionary = Rules.fruits[id]
					var actions := _card(_items, id, Rules.item_name(fruit), Game.fruits[id], Rules.text("fruit_love", {"love": int(fruit.love)}))
					_feed_button(actions, Rules.text("feed"), "fruit", id)
			for id: String in Rules.treasures:
				if Game.fruits.get(id, 0) > 0:
					var actions := _card(_items, id, Rules.item_name(Rules.treasures[id]), Game.fruits[id], "%s · %s" % [Rules.text("legendary"), Rules.treasure_text(id)])
					_feed_button(actions, Rules.text("feed"), "fruit", id)
			for id: String in Rules.brushes:
				if Game.brushes.get(id, 0) > 0:
					var actions := _card(_items, id, Rules.item_name(Rules.brushes[id]), Game.brushes[id], " ")
					_feed_button(actions, Rules.text("use"), "brush", id)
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
						_feed_button(actions, "%s ×%d" % [title, bag[quality]], "dna", animal, quality)
			if _items.get_child_count() == 0:
				_items.add_child(_label(Rules.text("no_dna"), ""))
	_fit_items.call_deferred()


## As wide as the cards need, but never over the camera button.
func _fit_items() -> void:
	var scroll := _items.get_parent() as ScrollContainer
	var needed := _items.get_combined_minimum_size()
	var most := _root.size.x - 50.0 - 2.0 * (CAMERA_BUTTON + 14.0)
	if Phone.is_phone:
		# Between the open panels.
		var list := maxf(LIST_WIDTH, _list_box.get_combined_minimum_size().x)  # the title can be wider
		var left: float = 22.0 + (list if _list_fold.button_pressed else 2.0 * CAMERA_BUTTON + 8.0)
		var right: float = 22.0 + (PANEL_WIDTH if _stats_fold.button_pressed else 0)
		_items_place.offset_left = left
		_items_place.offset_right = -right
		most = _root.size.x - left - right - 40.0
	scroll.custom_minimum_size = Vector2(minf(needed.x, most), needed.y + (10.0 if needed.x > most else 0.0))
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


## It reacts when it is pressed, not when it is let go: with fast feeding the cards may
## be made new in between.
func _feed_button(parent: Control, title: String, kind: String, id: String, quality := "", possible := true, style := "") -> void:
	var button := _card_button(parent, title, feed_wanted.emit.bind(kind, id, quality), possible, style)
	if not Phone.is_touch:  # a finger may only want to move the cards
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.disabled = not possible or not _can_feed


func _card_button(parent: Control, title: String, action: Callable, possible: bool, style := "") -> Button:
	var button := _button("", action, style)
	button.text = title
	button.add_theme_font_size_override("font_size", 15 if Phone.is_phone else 13)
	button.disabled = _busy or not possible
	parent.add_child(button)
	return button


# --- windows ---

func _ask_hatch(egg: String) -> void:
	if Game.is_full():
		toast(Rules.text("garden_full", {"count": int(Rules.data.garden.max_monsters)}))
		return
	_open_window(Rules.text("hatch_title", {"egg": Rules.text("egg_" + egg)}), _paragraph(Rules.text("hatch_ask_" + egg)),
		[["keep_egg", Callable()], ["hatch_it", hatch_wanted.emit.bind(egg)]])


func _ask_release(monster: MonsterData) -> void:
	var words := Rules.text("release_ask", {"name": monster.name})
	if monster == Game.racer():
		words += "\n\n" + Rules.text("release_racer", {"name": monster.name, "world": Rules.world_name(Game.run.world)})
	_open_window(Rules.text("release_title", {"name": monster.name}), _paragraph(words),
		[["release_yes", release_wanted.emit.bind(monster)], ["release_no", Callable()]])


## The selected monster can't go on with the run of another one.
func ask_new_run() -> void:
	var racer := Game.racer()
	var names := {"selected": Game.selected.name, "world": Rules.world_name(Game.run.world), "first": Rules.world_name(1)}
	if racer == null:  # it was released
		_open_window(Rules.text("run_left"), _paragraph(Rules.text("run_left_text", names)), [["cancel", Callable()], ["run_new", new_run_wanted.emit]])
		return
	names.name = racer.name
	_open_window(Rules.text("run_taken", names), _paragraph(Rules.text("run_taken_text", names)),
		[["cancel", Callable()], ["run_new", new_run_wanted.emit], ["run_switch_back", switch_back_wanted.emit]])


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
	field.select_all()  # first, so that the keyboard of a phone knows it too
	field.grab_focus()
	field.select_all()


func _open_codex() -> void:
	_open_window(Rules.text("codex"), Codex.new(self), [["close", Callable()]])


func _open_language(first_time := false) -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 14)
	lines.add_child(_label("Choose your language · Wähle deine Sprache · 言語を選んでね", ""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	lines.add_child(row)
	for id: String in Rules.LANGUAGES:
		var button := _button("", _choose_language.bind(id), "Plain")
		button.toggle_mode = true
		button.button_pressed = id == Game.settings.language
		button.custom_minimum_size = Vector2(180, 104)
		row.add_child(button)
		var inside := VBoxContainer.new()
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(inside)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.add_child(Flag.new(id, 64))
		var title := _label(Rules.LANGUAGES[id], "")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inside.add_child(title)
	_open_window("Language · Sprache · 言語", lines, [] if first_time else [["close", Callable()]])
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
	if Phone.can_fill_screen():
		lines.add_child(_button("full_screen", Phone.switch_full_screen, "Plain"))
	lines.add_child(_button("cheats_on" if Game.cheats else "cheats_off", _switch_cheats, "Plain"))
	lines.add_child(_button("tutorial_again", start_tutorial, "Plain"))
	var away := _button("delete_all", _ask_start_over, "Plain")
	away.add_theme_color_override("font_color", Color("#b3202e"))
	away.disabled = _busy
	lines.add_child(away)
	_open_window(Rules.text("options"), lines, [["close", Callable()]])


## Turning the tester tools on needs the password, turning them off doesn't.
func _switch_cheats() -> void:
	if not Game.cheats:
		_ask_cheat_password()
		return
	Game.cheats = false
	_show_cheats()
	_open_options()


func _ask_cheat_password() -> void:
	var lines := VBoxContainer.new()
	lines.add_child(_paragraph(Rules.text("cheats_ask")))
	var field := LineEdit.new()
	field.secret = true
	lines.add_child(field)
	var unlock := func() -> void:
		if Game.unlock_cheats(field.text):
			toast(Rules.text("cheats_on"))
			_show_cheats()
			_open_options()
		else:
			toast(Rules.text("cheats_wrong"))
			_ask_cheat_password()
	field.text_submitted.connect(func(_text: String) -> void: unlock.call())
	_open_window(Rules.text("cheats_title"), lines, [["cancel", _open_options], ["confirm", unlock]])
	field.grab_focus()


func _ask_start_over() -> void:
	_open_window(Rules.text("delete_title"), _paragraph(Rules.text("delete_ask")), [["delete_yes", start_over_wanted.emit], ["cancel", _open_options]])


func _open_help() -> void:
	_open_window(Rules.text("help"), _paragraph(Rules.text("help_text")), [["close", Callable()]])


func _open_test() -> void:
	var lines := VBoxContainer.new()
	lines.add_child(_paragraph(Rules.text("test_note")))
	for entry: Array in [["test_coins", Game.gift_coins], ["test_chest_coins", Game.test_chest_coins], ["test_shards", Game.test_shards], ["test_hidden", Game.test_hidden_souls], ["test_eggs", Game.gift_eggs], ["test_dna", Game.gift_dna], ["test_restock", Game.restock], ["test_worlds", Game.test_open_worlds], ["test_max", Game.test_max_stats], ["test_all_parts", Game.test_max_stats.bind(true)], ["test_reset", Game.test_reset_stats]]:
		var action: Callable = entry[1]
		lines.add_child(_button(entry[0], func() -> void:
			action.call()
			toast(Rules.text("test_worlds_done" if entry[0] == "test_worlds" else "test_added"))))
	lines.add_child(_button("test_ending", func() -> void:
		close_window()
		ending_wanted.emit()))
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
	scroll.custom_minimum_size = _at_most(Vector2(840, 440))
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


func _shop_section() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4 if Phone.is_phone else 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_grid.add_child(grid)
	return grid


func _shop_card(grid: Control, id: String, icon: String, title: String, note: String, owned: int) -> void:
	var left := int(Game.stock.get(id, 0))
	var status := Rules.text("in_stock", {"count": owned, "stock": left})
	var actions := _card(grid, icon, title, 0, (note + "\n" if note != "" else "") + status)
	var card := actions.get_parent().get_parent() as Control
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for label: Node in actions.get_parent().get_children():
		if label is Label:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var in_stock := left > 0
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
	_souls_money = HBoxContainer.new()
	lines.add_child(_souls_money)
	lines.add_child(note)
	# The names of the slots stay on top while the animals scroll.
	_soul_heads = Control.new()
	lines.add_child(_soul_heads)
	for slot in AnimalParts.SLOTS:
		var head := _label(Rules.text("slot_" + slot), "SmallLabel")
		_soul_heads.add_child(head)
		_soul_heads.custom_minimum_size.y = head.get_minimum_size().y
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(376.0, _room().y - 110.0) if Phone.is_phone else 344.0
	lines.add_child(scroll)
	_souls_scroll = scroll
	_souls = GridContainer.new()
	_souls.columns = AnimalParts.SLOTS.size() + 2
	_souls.add_theme_constant_override("h_separation", SOUL_GAP)
	_souls.sort_children.connect(_line_up_souls)
	scroll.add_child(_souls)
	_open_window(Rules.text("soul_link"), lines, [["soul_auto", func() -> void:
		Game.auto_dress(Game.selected)
		_open_souls()], ["soul_clear", func() -> void:
		Game.take_all_off(Game.selected)
		_open_souls()], ["close", Callable()]], true)
	_souls_open = true
	_fill_souls()


## The first column can grow with a long text, which depends on the language. So the
## names of the slots and the unlock buttons take their places from the boxes of the first animal.
func _line_up_souls() -> void:
	if _souls.get_child_count() <= AnimalParts.SLOTS.size():
		return
	for i in _soul_heads.get_child_count():
		var head := _soul_heads.get_child(i) as Label
		var cell := _souls.get_child(i + 1) as Control
		head.reset_size()
		head.position.x = roundf(cell.position.x + (cell.size.x - head.size.x) / 2.0)
	for button: Node in _souls.find_children("unlock_*", "Button", true, false):
		button.position.x = (_souls.get_child(1) as Control).position.x


## One row per animal, one column per body part.
func _fill_souls() -> void:
	_clear(_souls_money)
	for entry: Array in [["coin", "coins", Game.coins], ["shard", "shards", Game.shards]]:
		_souls_money.add_child(_icon(entry[0], 26))
		_souls_money.add_child(_label(Rules.text(entry[1], {"count": entry[2]}), ""))
	_clear(_souls)
	var monster := Game.selected
	for id: String in Rules.animals_to_wear:
		var animal: Dictionary = Rules.animals_to_wear[id]
		if id == Rules.hidden_animals[0]:
			_add_hidden_title()
		var souls := monster.souls(id)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -4)
		words.custom_minimum_size.x = SOUL_NAME
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(_label(Rules.item_name(animal), ""))
		var state := _label("%d/%d" % [monster.worn(id), souls] if souls > 0 else _soul_need(id), "SmallLabel")
		if animal.has("hidden"):
			state.text = Rules.text("rarity_" + animal.hidden) + (" · " + state.text if souls > 0 else "")
			state.add_theme_color_override("font_color", RARITY[animal.hidden])
		state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(state)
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
		if animal.has("hidden") and not Game.is_soul_complete(id):
			_add_unlock_button(id)


## A line of its own below a hidden soul that still misses parts.
func _add_unlock_button(id: String) -> void:
	var place := _wide_line(44.0)
	var button := _button("", _ask_unlock.bind(id))
	button.name = "unlock_" + id
	button.text = Rules.text("shard_unlock", {"part": int(Game.hidden_souls.get(id, 0)) + 1, "all": Rules.animals_to_wear[id].parts.size(), "count": Rules.shard_price(id)})
	button.icon = load("res://assets/icons/shard.png")
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_constant_override("icon_max_width", 24)
	button.disabled = not Game.can_unlock_soul(id)
	button.custom_minimum_size = Vector2(AnimalParts.SLOTS.size() * (SOUL_CELL + SOUL_GAP) - SOUL_GAP, 36)
	place.add_child(button)


## Shards are rare, so a wrong tap must not spend them.
func _ask_unlock(id: String) -> void:
	var animal: Dictionary = Rules.animals_to_wear[id]
	var values := {"animal": Rules.item_name(animal), "price": Rules.shard_price(id), "count": Game.shards, "part": int(Game.hidden_souls.get(id, 0)) + 1, "all": animal.parts.size()}
	var scrolled := _souls_scroll.scroll_vertical
	var back := func() -> void:
		_open_souls()
		await get_tree().process_frame
		if _souls_open:
			_souls_scroll.scroll_vertical = scrolled
	_open_window(Rules.text("shard_unlock_title", values), _paragraph(Rules.text("shard_unlock_ask", values)), [["cancel", back], ["shard_unlock_yes", func() -> void:
		if Game.unlock_soul(id):
			Sound.play("bright")
			toast(Rules.text("shard_complete" if Game.is_soul_complete(id) else "shard_unlocked", values))
		back.call()]])


func _wear(slot: String, id: String) -> void:
	var monster := Game.selected
	if not Game.wear(monster, slot, id):
		var values := {"animal": Rules.item_name(Rules.animals_to_wear[id]), "need": _soul_need(id), "count": monster.souls(id)}
		if id in Rules.hidden_animals:
			toast(Rules.text("hidden_in_use" if monster.souls(id) > 0 else "hidden_locked", values))
		else:
			toast(Rules.text("soul_in_use" if monster.souls(id) > 0 else "soul_locked", values))
		_fill_souls()


## A line of its own above the hidden souls, in all columns of the list.
func _add_hidden_title() -> void:
	var place := _wide_line(100.0)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	place.add_child(words)
	words.position.y = 6
	var title := _label(Rules.text("hidden_souls"), "TitleLabel")
	title.add_theme_font_size_override("font_size", 20)
	words.add_child(title)
	var note := _label(Rules.text("hidden_note", {"count": int(Rules.data.mystery_chest.percent_per_part)}), "SmallLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 430
	words.add_child(note)


## A row of the list for something that is wider than one column.
func _wide_line(height: float) -> Control:
	var first := Control.new()
	first.custom_minimum_size.y = height
	_souls.add_child(first)
	for i in _souls.columns - 1:
		var empty := Control.new()
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE  # it lies over the wide thing
		_souls.add_child(empty)
	return first


func _soul_need(id: String) -> String:
	var animal: Dictionary = Rules.animals_to_wear[id]
	if animal.has("hidden"):
		return ""
	if animal.needs.size() == 4:
		return "%s %d" % [Rules.text("soul_all_stats"), int(animal.step)]
	var names := PackedStringArray()
	for stat: String in animal.needs:
		names.append(Rules.text("stat_" + stat))
	return "%s %d" % [" + ".join(names), int(animal.step)]


# --- mystery chest ---

func open_chest() -> void:
	var rule: Dictionary = Rules.data.mystery_chest
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_icon("mystery_chest", 120))
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(lines)
	var words := _paragraph(Rules.text("chest_text_free" if Game.has_free_chest() else "chest_text", {"price": int(rule.price), "brushes": int(rule.brushes)}))
	words.custom_minimum_size.x = 380
	lines.add_child(words)
	var money := HBoxContainer.new()
	lines.add_child(money)
	money.add_child(_icon("coin", 26))
	money.add_child(_label(Rules.text("coins", {"count": Game.coins}), ""))
	if not Game.can_open_mystery_chest():
		var missing := _label(Rules.text("chest_missing", {"count": int(rule.price) - Game.coins}), "SmallLabel")
		missing.add_theme_color_override("font_color", Color("#b3202e"))
		money.add_child(missing)
	_open_window(Rules.text("chest_title"), row, [["close", Callable()], ["chest_inside", _open_chest_list], ["chest_open", chest_wanted.emit]])
	_label_open_button()


## The last button shows the price, and is off without enough coins.
func _label_open_button(key := "chest_open") -> void:
	for button: Button in _window.find_children("*", "Button", true, false):
		if button.text == Rules.text(key):
			button.text = Rules.text(key) + " · " + (Rules.text("chest_free") if Game.has_free_chest() else str(int(Rules.data.mystery_chest.price)))
			button.icon = load("res://assets/icons/coin.png")
			button.add_theme_constant_override("icon_max_width", 22)
			button.disabled = _busy or not Game.can_open_mystery_chest()


## Everything that can be inside, with the chances and how much is found already.
func _open_chest_list() -> void:
	var rule: Dictionary = Rules.data.mystery_chest
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	var note := _paragraph(Rules.text("chest_list_note", {"count": int(rule.percent_per_part), "brushes": int(rule.brushes)}))
	note.theme_type_variation = "SmallLabel"
	note.custom_minimum_size.x = 640
	lines.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	lines.add_child(grid)
	_chest_card(grid, "brush0", Rules.text("chest_brushes", {"count": int(rule.brushes)}), "", 100.0, "")
	for id in Rules.hidden_animals:
		var animal: Dictionary = Rules.animals_to_wear[id]
		_chest_card(grid, "dna_" + id, Rules.item_name(animal), animal.hidden, Rules.soul_chance(id), "%d/%d" % [Game.hidden_souls.get(id, 0), animal.parts.size()])
	_open_window(Rules.text("chest_inside"), lines, [["back", open_chest]])


func _chest_card(parent: Control, icon: String, title: String, rarity: String, chance: float, found: String) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = "ItemCard"
	card.custom_minimum_size = Vector2(156, 0)
	parent.add_child(card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	card.add_child(lines)
	var picture := _icon(icon, 64)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(picture)
	var texts: Array[Label] = [_label(title, "")]
	if rarity != "":
		var kind := _label(Rules.text("rarity_" + rarity), "SmallLabel")
		kind.add_theme_color_override("font_color", RARITY[rarity])
		texts.append(kind)
	texts.append(_label(Rules.text("chest_chance", {"percent": Rules.number(chance).replace(".", "," if Rules.language == "de" else ".")}), "SmallLabel"))
	if found != "":
		texts.append(_label(Rules.text("chest_found", {"count": found}), "SmallLabel"))
	for label in texts:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lines.add_child(label)


## "found" comes from Game.open_mystery_chest().
func show_chest_find(found: Dictionary) -> void:
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 420
	lines.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	lines.add_child(row)
	var title := Rules.text("chest_got_brushes", {"count": found.brushes.size()})
	if found.souls.size() == 1:
		title = Rules.text("chest_got_soul", {"animal": Rules.item_name(Rules.animals_to_wear[found.souls[0].soul])})
	elif found.souls.size() > 1:
		title = Rules.text("chest_got_souls", {"count": found.souls.size()})
	var hints := PackedStringArray()
	for soul: Dictionary in found.souls:
		var animal: Dictionary = Rules.animals_to_wear[soul.soul]
		var card := _find_card(row, "dna_" + soul.soul, 110, Rules.item_name(animal), "")
		var kind := _label(Rules.text("rarity_" + animal.hidden), "SmallLabel")
		kind.add_theme_color_override("font_color", RARITY[animal.hidden])
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(kind)
		if soul.has("shards"):
			var gift := HBoxContainer.new()
			gift.alignment = BoxContainer.ALIGNMENT_CENTER
			gift.add_theme_constant_override("separation", 2)
			card.add_child(gift)
			gift.add_child(_label("+%d" % soul.shards, ""))
			gift.add_child(_icon("shard", 26))
		else:
			var part := _label(Rules.text("chest_part", {"count": soul.count, "all": animal.parts.size()}), "")
			part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(part)
	for id: String in found.brushes:
		_find_card(row, id, 84, Rules.item_name(Rules.brushes[id]), "SmallLabel")
	if found.souls.any(func(soul: Dictionary) -> bool: return not soul.has("shards")):
		hints.append(Rules.text("chest_new_part"))
	if found.souls.any(func(soul: Dictionary) -> bool: return soul.has("shards")):
		hints.append(Rules.text("chest_shards", {"count": Game.shards}))
	hints.append(Rules.text("chest_brush_hint"))
	for hint in hints:
		var label := _paragraph(hint)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(label)
	var actions := [["close", Callable()], ["chest_again", chest_wanted.emit]]
	if not found.souls.is_empty():
		actions.insert(1, ["soul_link", _open_souls])
	_open_window(title, lines, actions)
	_label_open_button("chest_again")


## A picture with its name below.
func _find_card(parent: Control, icon: String, size: float, title: String, style: String) -> VBoxContainer:
	var card := VBoxContainer.new()
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override("separation", 0)
	parent.add_child(card)
	var picture := _icon(icon, size)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(picture)
	var label := _label(title, style)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(label)
	return card


func _ask_map() -> void:
	if not _busy:
		map_wanted.emit()


func close_window() -> void:
	super()
	_shop_open = false
	_souls_open = false
