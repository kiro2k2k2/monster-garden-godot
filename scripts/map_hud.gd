class_name MapHud
extends Menu
## Menus over the world map: lives, relics, symbols, stats and the chosen stop.

signal back_wanted
signal restart_wanted(world: int)
signal stop_chosen(stop: Vector2i)
signal go_wanted(stop: Vector2i, difficulty: String)
## The little dragon at the resting spot shall open its shop.
signal shop_wanted
signal _answered(answer: String)

const SKY := Color("#4db4e8")
const NOWHERE := Vector2i(-99, -99)
const LEFT_WIDTH := 206
const RIGHT_WIDTH := 246
const DIFFICULTIES: Array[String] = ["normal", "hard", "vhard", "extreme"]
const RARITY := {"green": Color("#2f9f58"), "blue": Color("#2f78cc"), "purple": Color("#8a48d8")}

var _busy := true
## The stop in the box at the bottom, or NOWHERE.
var _chosen := NOWHERE
var _hearts: HBoxContainer
var _coins: Label
var _relics: GridContainer
var _no_relics: Label
var _stats: Dictionary = {}  # stat -> [name, bar, value, bonus]
var _name_label: Label
var _love_label: Label
var _box: PanelContainer
var _special: Button
var _buttons: Array[Button] = []
var _cover: ColorRect
var _cover_sign: Control
var _world_names: Array[Label] = []
## Races for two, three and four skills in the list of symbols, only for islands that have them.
var _mixed_symbols: Array[Array] = []
var _cover_tween: Tween
var _help: Label
## The content of the shop window while it is open, and the secret relic that was bought in it.
var _shop: VBoxContainer
var _bought := ""
## On phones.
static var _left_open := false
static var _right_open := true  # the stats, like in the garden


func _ready() -> void:
	_build_top()
	_build_left()
	_build_right()
	_box = PanelContainer.new()
	_root.add_child(_box)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_relic_info()
	_build_hide_button()
	_build_camera_button()
	_build_toast()
	_build_cover()


func _build_top() -> void:
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	bar.offset_left = LEFT_WIDTH + 22
	bar.offset_right = -(RIGHT_WIDTH + 22)
	if Phone.is_phone:
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	bar.add_child(_top_button("map_back", back_wanted.emit))
	var sign := PanelContainer.new()
	bar.add_child(sign)
	_world_names.append(_label("", "TitleLabel"))
	sign.add_child(_world_names[-1])
	_special = _top_button("special_boss", show_stop.bind(MapLand.SPECIAL))
	bar.add_child(_special)


func _top_button(key: String, action: Callable) -> Button:
	var button := _button(key, action, "Plain")
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buttons.append(button)
	return button


func _build_left() -> void:
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 5)
	var box := _panel(Control.PRESET_TOP_LEFT, Vector2(LEFT_WIDTH, 0))
	box.add_child(lines)
	_hearts = HBoxContainer.new()
	_hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(_hearts)
	for i in int(Rules.data.map.lives):
		_hearts.add_child(_icon("heart", 30 if Phone.is_phone else 42))
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(purse)
	purse.add_child(_icon("coin", 24))
	_coins = _label("", "")
	purse.add_child(_coins)
	if Phone.is_phone:
		box.position.y = Hud.PHONE_TOP
		var more := VBoxContainer.new()
		# It ends above the corner buttons.
		var scroll := _scrolling(more, func() -> Vector2: return Vector2(LEFT_WIDTH, _root.size.y - Hud.PHONE_TOP - 2.0 * CAMERA_BUTTON - 116.0))
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lines.add_child(scroll)
		_hearts.add_child(_fold_button(scroll, _left_open, func(on: bool) -> void:
			_left_open = on
			hide_relic()
			box.reset_size()))
		lines = more
	else:
		lines.add_child(HSeparator.new())
	lines.add_child(_label(Rules.text("relics"), ""))
	_no_relics = _label(Rules.text("relics_none"), "SmallLabel")
	_no_relics.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(_no_relics)
	_relics = GridContainer.new()
	_relics.columns = 4
	lines.add_child(_relics)
	lines.add_child(HSeparator.new())
	lines.add_child(_label(Rules.text("symbols"), ""))
	var symbols := GridContainer.new()
	symbols.columns = 2
	symbols.add_theme_constant_override("v_separation", 0)
	lines.add_child(symbols)
	for kind: String in MapRun.RACE_KINDS + MapRun.OTHER_KINDS + ["special"]:
		symbols.add_child(_icon("stop_" + kind, 26))
		symbols.add_child(_label(_short_name(kind), "SmallLabel"))
		if kind == "fly":
			for mix: Array in [["stop_run+swim", "map_mixed"], ["stop_run+climb+swim", "map_triple"], ["stop_run+climb+swim+fly", "map_all"]]:
				var pair: Array[Control] = [_icon(mix[0], 26), _label(Rules.text(mix[1]), "SmallLabel")]
				_mixed_symbols.append(pair)
				for part in pair:
					symbols.add_child(part)


func _build_right() -> void:
	var place := VBoxContainer.new()
	place.add_theme_constant_override("separation", 12)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.custom_minimum_size.x = RIGHT_WIDTH
	_root.add_child(place)
	place.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	place.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var box := PanelContainer.new()
	place.add_child(box)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 3)
	box.add_child(lines)
	_name_label = _label("", "TitleLabel")
	_name_label.clip_text = true
	var top := HBoxContainer.new()
	lines.add_child(top)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name_label)
	if Phone.is_phone:
		place.position.y = Hud.PHONE_TOP
		var more := VBoxContainer.new()
		more.add_theme_constant_override("separation", 3)
		lines.add_child(more)
		lines = more
		top.add_child(_fold_button(more, _right_open, func(on: bool) -> void:
			_right_open = on
			place.reset_size()
			_place_box.call_deferred()))
		_when_resized(place, _place_box)
	for stat in Rules.stats:
		var row := _stat_row(lines, Color(Rules.data.stats.colors[stat]))
		row[0].text = Rules.text("stat_" + stat)
		_stats[stat] = row
	_love_label = _label("", "SmallLabel")
	lines.add_child(_love_label)
	var restart := _top_button("map_restart", _ask_restart)
	restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart.custom_minimum_size = Vector2(150, 40)
	(lines if Phone.is_phone else place).add_child(restart)
	var help := _label(Rules.text("map_help"), "SmallLabel")
	_help = help
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color.WHITE)
	help.add_theme_color_override("font_outline_color", AlignBar.LINE)
	help.add_theme_constant_override("outline_size", 7)
	# In the corner below, because the islet of the Special Boss swims in the middle.
	help.custom_minimum_size.x = RIGHT_WIDTH
	_root.add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN


# --- what Game knows ---

func refresh(busy: bool) -> void:
	_busy = busy
	var run := Game.run
	_show_world()
	for i in int(Rules.data.map.lives):
		(_hearts.get_child(i) as Control).modulate = Color.WHITE if i < run.lives else Color(0.25, 0.2, 0.35, 0.45)
	_coins.text = Rules.text("coins", {"count": Game.coins})
	hide_relic()
	_clear(_relics)
	_no_relics.visible = run.relics.is_empty()
	_relics.visible = not run.relics.is_empty()
	# Many relics are a bit smaller, so the panel stays above the camera button.
	var is_full := run.relics.size() > 8
	_relics.columns = 5 if is_full else 4
	for id in run.relics:
		var icon := _icon("relic_" + id, 31 if is_full else 40)
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.mouse_entered.connect(show_relic.bind(id, icon))
		icon.mouse_exited.connect(func() -> void:
			if not _relic_wait:  # after a tap the words stay
				hide_relic())
		icon.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				show_relic(id, icon)
				if Phone.is_from_finger(event):
					_hide_relic_later())
		_relics.add_child(icon)
	_fill_stats()
	for button in _buttons:
		button.disabled = busy
	_special.disabled = busy or run.special_used
	if _chosen != NOWHERE and _chosen != MapLand.SPECIAL and _chosen in run.cleared:
		_chosen = NOWHERE
	_fill_box()


## The words are at the right of the panel, so the other relics stay visible.
func show_relic(id: String, icon: Control) -> void:
	_tell_relic(id, icon, 250)
	_relic_info.position.x = 14.0 + LEFT_WIDTH + 10.0


func _show_world() -> void:
	for label in _world_names:
		label.text = Rules.world_name(Game.run.world)
	for i in _mixed_symbols.size():
		for part: Control in _mixed_symbols[i]:
			part.visible = Rules.world(Game.run.world).skills == i + 2


func _fill_stats() -> void:
	var monster := Game.selected
	_name_label.text = monster.name
	var most: float = Rules.stats.map(func(stat: String) -> float: return monster.stats[stat]).max()
	for stat in Rules.stats:
		var row: Array = _stats[stat]
		var value: float = monster.stats[stat]
		row[1].max_value = Rules.data.stats.stamina_max if stat == "stamina" else maxf(10.0, ceilf(most * 1.2 / 5.0) * 5.0)
		row[1].value = value
		row[2].text = Rules.number(value)
		var boost := Rules.shown_boost(Rules.alignment_boost(monster, stat)) + Game.relic_bonus(stat) + monster.hidden_bonus(stat)
		row[3].text = Rules.bonus(boost)
	_love_label.text = "%s %d" % [Rules.text("love" if monster.love >= 0.0 else "hate"), roundi(monster.love)]


# --- choosing a stop ---

func show_stop(stop: Vector2i) -> void:
	if _busy or stop == _chosen:
		return
	if stop != NOWHERE:
		Sound.play("click", -14.0)
		show_menus(true)  # the box tells what the stop is
	_chosen = stop
	_fill_box()
	stop_chosen.emit(stop)


## The stop in the box at the bottom, or NOWHERE.
func chosen() -> Vector2i:
	return _chosen


func _fill_box() -> void:
	_clear(_box)
	_help.visible = not Phone.is_phone or _chosen == NOWHERE
	_box.visible = not _busy
	if _busy:
		return
	var lines := VBoxContainer.new()
	_box.add_child(lines)
	if _chosen == NOWHERE:
		lines.add_child(_label(Rules.text("pick_path"), ""))
		if Game.can_visit_shop():
			var visit := _button("shop_visit", shop_wanted.emit)
			visit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			lines.add_child(visit)
	else:
		_fill_stop(lines)
	_place_box.call_deferred()


## In the middle, but on a small phone it makes room for the open stats.
func _place_box() -> void:
	_box.reset_size()
	var x := (_root.size.x - _box.size.x) / 2.0
	if Phone.is_phone:
		var stats := _name_label.get_parent().get_parent().get_parent() as Control
		if _box.get_global_rect().position.y < stats.get_global_rect().end.y + 8.0:
			x = minf(x, stats.get_global_rect().position.x - 8.0 - _box.size.x)
		x = maxf(x, 14.0 + CAMERA_BUTTON + 8.0)
	_box.position.x = x


func _fill_stop(lines: Control) -> void:
	var run := Game.run
	var is_special := _chosen == MapLand.SPECIAL
	var kind := "special" if is_special else run.kind(_chosen)
	var is_open := not run.special_used if is_special else _chosen in run.open_stops()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	lines.add_child(top)
	var icon := _icon("stop_" + kind, 72)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	top.add_child(words)
	words.add_child(_label(long_name(kind), "TitleLabel"))
	if is_special:
		_fill_track(words, run.special_track, "")
	elif kind == "boss" or run.is_race(_chosen):
		_fill_track(words, run.track(_chosen), kind)
	var text := _paragraph(_stop_text(kind))
	text.theme_type_variation = "SmallLabel"
	text.custom_minimum_size.x = 430
	words.add_child(text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	lines.add_child(row)
	if not is_open:
		var locked := _button("special_used" if is_special else "locked", Callable())
		locked.disabled = true
		row.add_child(locked)
	elif kind == "boss":
		for difficulty in DIFFICULTIES:
			row.add_child(_button("boss_" + difficulty, go_wanted.emit.bind(_chosen, difficulty)))
	else:
		var go := _button("start" if is_special or run.is_race(_chosen) else "go", go_wanted.emit.bind(_chosen, ""))
		go.custom_minimum_size.x = 130
		row.add_child(go)


func _stop_text(kind: String) -> String:
	var world := Rules.world(Game.run.world)
	var special: Dictionary = world.special
	var chest: Dictionary = Rules.data.map.chest
	match kind:
		"chest":
			return Rules.text("map_chest_text", {"min": int(chest.coins[0]), "max": int(chest.coins[1])})
		"boss":
			return Rules.text("map_boss_last_text" if Rules.is_last_world(Game.run.world) else "map_boss_text", {"treasure": "%s (%s)" % [Rules.item_name(Rules.treasures[world.treasure]), Rules.treasure_text(world.treasure)]})
		"special":
			var key := "map_special_wild_text" if special.wild_chance > 0.0 else "map_special_text"
			if special.wild_chance == 1.0:
				key = "map_special_king_text"
			elif special.get("is_dragon", false):
				key = "map_special_dragon_text"
			return Rules.text(key,
				{"stats": roundi(special.stats * 100), "weakest": int(special.weakest), "min": int(special.coins[0]), "max": int(special.coins[1])})
	if MapRun.is_mixed(kind):
		return Rules.text(["race_mixed_text", "race_triple_text", "race_all_text"][MapRun.stats_of(kind).size() - 2], {"world": Rules.world_name(Game.run.world)})
	return Rules.text("race_text" if kind in MapRun.RACE_KINDS else "map_%s_text" % kind)


## Says how many parts the track has of what, and shows them in order. Random parts
## stay a question mark. "main" is the kind of the race, "boss", or "" for all random.
func _fill_track(lines: Control, track: Array[String], main: String) -> void:
	var known := {}
	var random := 0
	var stats := MapRun.stats_of(main)
	for part in track:
		if main == "boss" or part in stats:
			known[part] = known.get(part, 0) + 1
		else:
			random += 1
	var names := PackedStringArray()
	for part: String in known:
		names.append(Rules.text("parts_known", {"count": known[part], "stat": Rules.text("stat_" + part)}))
	if random > 0:
		names.append(Rules.text("parts_random", {"count": random}))
	lines.add_child(_label(Rules.text("race_parts", {"count": track.size(), "parts": Rules.list_of(names)}), ""))
	_track_row(lines, track.map(func(part: String) -> String: return part if known.has(part) else ""))


func _short_name(kind: String) -> String:
	return Rules.text("stat_" + kind) if kind in MapRun.RACE_KINDS else Rules.text("map_" + kind)


func long_name(kind: String) -> String:
	if kind in MapRun.ALL_FOUR:
		return Rules.text("race_all_title")
	return Rules.text("map_" + kind) if MapRun.stats_of(kind).is_empty() else Rules.text("race_title", {"stat": Rules.skills_text(kind)})


# --- windows ---

## Always back to the first island. Only the testing cheats offer the others.
func _ask_restart() -> void:
	var words := _paragraph(Rules.text("map_restart_text", {"first": Rules.world_name(1)}))
	if not Game.cheats:
		_open_window(Rules.text("map_restart"), words, [["cancel", Callable()], ["map_start_over", restart_wanted.emit.bind(1)]])
		return
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 12)
	lines.add_child(words)
	lines.add_child(_label(Rules.text("map_restart_where"), ""))
	var row := GridContainer.new()
	row.columns = 2 if Phone.is_phone else Rules.worlds.size()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 8)
	lines.add_child(row)
	for number in range(1, Rules.worlds.size() + 1):
		var choose := _button("", func() -> void:
			close_window()
			restart_wanted.emit(number))
		var is_open := number <= Game.worlds_open
		choose.text = Rules.world_name(number) if is_open else Rules.text("world_locked", {"world": Rules.world_name(number)})
		choose.disabled = not is_open
		row.add_child(choose)
	_open_window(Rules.text("map_restart"), lines, [["cancel", Callable()]])


## A message that has to be answered. Waits for the button.
func tell(title: String, text: String, button: String, values := {}) -> void:
	_open_window(Rules.text(title, values), _paragraph(Rules.text(text, values)), [[button, _answered.emit.bind("")]])
	_must_answer = true
	await _answered


func result_title(rank: int) -> String:
	return Rules.text("race_result", {"place": place_name(rank)})


## Shows everything that Game gave, see Game._receive(). After a race also who came in
## when, and without a reward that it cost a life.
func show_found(title: String, found: Dictionary, order: Array = [], nothing := "race_outside") -> void:
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 340
	var all := HBoxContainer.new()
	all.add_theme_constant_override("separation", 24)
	if not order.is_empty():
		all.add_child(_order_table(order))
	all.add_child(list)
	if found.is_empty():
		var lost := _paragraph(Rules.text(nothing))
		lost.custom_minimum_size.x = 300
		list.add_child(lost)
	elif found.has("coins"):
		_found_row(list, "coin", Rules.text("coins", {"count": found.coins}))
	var counts := {}
	for item: Array in found.get("dna", []):
		counts[item] = counts.get(item, 0) + 1
	for item: Array in counts:
		var note := "" if item[0] == "injector" else " (%s)" % Rules.text("quality_" + item[1])
		_found_row(list, "dna_" + item[0], "%s%s  ×%d" % [Rules.text("dna_" + item[0]), note, counts[item]])
	if found.has("treasure"):
		var id: String = found.treasure
		_found_row(list, id, "%s (%s)" % [Rules.item_name(Rules.treasures[id]), Rules.treasure_text(id)])
	if found.has("egg"):
		_found_row(list, "egg_" + found.egg, Rules.text("egg_" + found.egg))
	if found.has("first_win"):
		list.add_child(_label(Rules.text("boss_first_win"), "SmallLabel"))
	if found.has("relic"):
		_relic_card(list, found.relic)
	if not found.is_empty():
		Sound.play("coin")
	_open_window(title, all, [["map_continue", _answered.emit.bind("")]])
	_must_answer = true
	await _answered


func _order_table(order: Array) -> Control:
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override("h_separation", 16)
	for i in order.size():
		var racer: RaceSim.Racer = order[i]
		var entries: Array[Label] = [_label("%d." % (i + 1), ""), _label(racer.data.name, ""), _label("%.1f s" % racer.time, "")]
		entries[1].custom_minimum_size.x = 110
		entries[2].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for label in entries:
			if racer.is_player:
				label.add_theme_color_override("font_color", Color("#d8501a"))
			table.add_child(label)
	return table


func _found_row(parent: Control, icon: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	row.add_child(_icon(icon, 44))
	row.add_child(_label(text, ""))


## Returns the id of the chosen relic.
func choose_relic(list: Array[String]) -> String:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for id in list:
		var lines := _relic_card(row, id)
		var choose := _button("choose", func() -> void:
			close_window()
			_answered.emit(id))
		choose.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		choose.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
		lines.add_child(choose)
	Sound.play("chime")
	var all := VBoxContainer.new()
	all.add_child(_label(Rules.text("relic_choose"), ""))
	all.add_child(row)
	_open_window(Rules.text("map_relic"), all, [])
	_must_answer = true
	return await _answered


## The shop of the little dragon. Waits until the player leaves it.
func show_shop() -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast.modulate.a = 0.0  # it would cover the words of the dragon
	_shop = VBoxContainer.new()
	_shop.add_theme_constant_override("separation", 12)
	_fill_shop()
	_open_window(Rules.text("shop_title"), _shop, [["shop_leave", _answered.emit.bind("")]])
	_must_answer = true
	await _answered
	_shop = null
	_bought = ""


func is_shop_open() -> bool:
	return _shop != null


func _fill_shop() -> void:
	_clear(_shop)
	var shop := Game.run.shop
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_shop.add_child(top)
	top.add_child(_icon("dragon_kid", 64 if Phone.is_phone else 104))
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	var hello := _paragraph(Rules.text("shop_no_relics" if shop.swaps.is_empty() else "shop_hello"))
	hello.custom_minimum_size.x = 520
	words.add_child(hello)
	var purse := HBoxContainer.new()
	words.add_child(purse)
	purse.add_child(_icon("coin", 26))
	purse.add_child(_label(Rules.text("coins", {"count": Game.coins}), ""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_shop.add_child(row)
	for i in shop.swaps.size():
		_swap_card(row, i)
	var lines := _shop_card(row)
	if _bought != "" and shop.sold:
		_shop_relic(lines, _bought, "shop_get")
	else:
		_shop_picture(lines, "stop_relic", 72)
		lines.add_child(_small(Rules.text("shop_secret"), ""))
		lines.add_child(_small(Rules.text("shop_secret_text")))
	var buy := _shop_button(lines, Rules.text("shop_sold") if shop.sold else Rules.text("buy", {"price": int(Rules.data.map.shop.relic_price)}), func() -> void:
		_bought = Game.buy_relic()
		if _bought != "":
			Sound.play("coin")
			Sound.play("bright", -6.0)
			_fill_shop())
	buy.disabled = not Game.can_buy_relic()


func _swap_card(row: Control, number: int) -> void:
	var swap: Dictionary = Game.run.shop.swaps[number]
	var lines := _shop_card(row)
	if not swap.done:
		_shop_relic(lines, swap.give, "shop_give")
		lines.add_child(HSeparator.new())
	_shop_relic(lines, swap["get"], "shop_get")
	var button := _shop_button(lines, Rules.text("shop_swapped" if swap.done else "shop_swap"), func() -> void:
		if Game.swap_relic(number):
			Sound.play("bright", -6.0)
			_fill_shop())
	button.disabled = swap.done


func _shop_card(row: Control) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = "ItemCard"
	row.add_child(card)
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 138 if Phone.is_phone else 188
	lines.add_theme_constant_override("separation", 2)
	card.add_child(lines)
	return lines


## Picture, name in the colour of its rarity, and what it does.
func _shop_relic(lines: Control, id: String, title: String) -> void:
	var relic: Dictionary = Rules.relics[id]
	lines.add_child(_small(Rules.text(title)))
	_shop_picture(lines, "relic_" + id, 56)
	var name_label := _small(Rules.item_name(relic), "")
	name_label.add_theme_color_override("font_color", RARITY[relic.rarity])
	lines.add_child(name_label)
	lines.add_child(_small(Rules.in_language(relic.text)))


func _shop_picture(lines: Control, icon: String, size: float) -> void:
	var picture := _icon(icon, size)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(picture)


func _shop_button(lines: Control, title: String, action: Callable) -> Button:
	var button := _button("", action)
	button.text = title
	button.add_theme_font_size_override("font_size", 15)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	lines.add_child(button)
	return button


func _small(text: String, style := "SmallLabel") -> Label:
	var label := _label(text, style)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _relic_card(parent: Control, id: String) -> VBoxContainer:
	var relic: Dictionary = Rules.relics[id]
	var card := PanelContainer.new()
	card.theme_type_variation = "ItemCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var lines := VBoxContainer.new()
	lines.custom_minimum_size.x = 200
	card.add_child(lines)
	var icon := _icon("relic_" + id, 84)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(icon)
	var rarity := _label(Rules.text("rarity_" + relic.rarity), "SmallLabel")
	rarity.add_theme_color_override("font_color", RARITY[relic.rarity])
	for label: Label in [_label(Rules.item_name(relic), ""), rarity, _label(Rules.in_language(relic.text), "SmallLabel")]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lines.add_child(label)
	return lines


# --- cover while a new map is built ---

func _build_cover() -> void:
	var sky := ColorRect.new()
	sky.color = SKY
	_root.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	sky.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sign := PanelContainer.new()
	center.add_child(sign)
	_world_names.append(_label("", "TitleLabel"))
	sign.add_child(_world_names[-1])
	_cover = sky
	_cover_sign = sign


## White and without a sign after a portal.
func cover(on: bool, is_white := false) -> void:
	show_menus(true)
	_show_world()
	if _cover_tween:
		_cover_tween.kill()
	_root.move_child(_cover, -1)
	_chosen = NOWHERE
	if on:
		_cover.color = Color.WHITE if is_white else LandTheme.of(Game.run.world).cover
		_cover_sign.visible = not is_white
		_cover.modulate.a = 1.0
		_cover.show()
	else:
		_cover_tween = create_tween()
		_cover_tween.tween_property(_cover, "modulate:a", 0.0, 0.5).set_delay(0.15)
		_cover_tween.tween_callback(_cover.hide)
