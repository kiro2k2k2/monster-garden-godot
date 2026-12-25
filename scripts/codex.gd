class_name Codex
extends VBoxContainer
## The pages of the Codex. All numbers come from the rules, so they always fit the game.

const PAGES: Array[String] = ["fruit", "love", "eggs", "align", "dna", "souls", "relics"]
const ICON := 44.0

static var _last_page := "fruit"

var _tabs: Dictionary = {}
var _scroll := ScrollContainer.new()
var _page: VBoxContainer
var _hud: Hud


func _init(hud: Hud) -> void:
	_hud = hud
	add_theme_constant_override("separation", 10)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	for page in PAGES:
		var tab := _hud._button("codex_" + page, open.bind(page), "Plain")
		tab.toggle_mode = true
		row.add_child(tab)
		_tabs[page] = tab
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = _hud._at_most(Vector2(780, 440)) - Vector2(0, 50 if Phone.is_phone else 0)
	add_child(_scroll)
	open(_last_page)


func open(page: String) -> void:
	_last_page = page
	for id: String in _tabs:
		_tabs[id].button_pressed = id == page
	if _page:
		_page.queue_free()
		_scroll.remove_child(_page)
	_scroll.scroll_vertical = 0
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 8)
	_scroll.add_child(_page)
	match page:
		"fruit":
			_fruit()
		"love":
			_love()
		"eggs":
			_eggs()
		"align":
			_align()
		"dna":
			_dna()
		"souls":
			_souls()
		"relics":
			_relics()


func _fruit() -> void:
	_note("codex_fruit_note")
	var grid := _grid()
	for id: String in Rules.fruits:
		var fruit: Dictionary = Rules.fruits[id]
		_entry(grid, id, Rules.item_name(fruit), "%s · %s" % [Rules.text("fruit_love", {"love": int(fruit.love)}), Rules.text("coins", {"count": int(fruit.price)})])
	for id: String in Rules.treasures:
		if Rules.treasures[id].has("color_of"):
			continue
		var head := _entry(grid, id, Rules.item_name(Rules.treasures[id]), "%s · %s\n%s" % [Rules.text("legendary"), Rules.treasure_text(id), Rules.in_language(Rules.treasures[id].from)])
		_dots(head, Rules.treasure_colors(id).map(func(other: String) -> Color: return Color(Rules.treasures[other].color)))
	_entry(grid, "brush3", Rules.text("codex_brush"), Rules.text("codex_brush_text"))


func _love() -> void:
	var rule: Dictionary = Rules.data.love
	var values := {"small": int(rule.small_sign_from), "big": int(rule.big_sign_from), "float": int(rule.hearts_float_from), "aura": int(rule.hate_aura_from),
		"percent": roundi(Rules.data.dash_cooldown.change_per_10_love * 100.0), "slap": -int(Rules.data.punish.love), "coins": int(Rules.data.punish.coins),
		"base": Rules.number(Rules.dash_cooldown(0.0)), "best": Rules.number(Rules.dash_cooldown(100.0)), "worst": Rules.number(Rules.dash_cooldown(-100.0))}
	_note("codex_love_note")
	_entry(_page, "heart", Rules.text("love"), Rules.text("codex_love_text", values))
	_entry(_page, "heart_broken", Rules.text("hate"), Rules.text("codex_hate_text", values))
	_entry(_page, "glove", Rules.text("naughty"), Rules.text("codex_naughty_text", values))


func _eggs() -> void:
	_note("codex_eggs_note")
	for egg in Rules.EGGS:
		_entry(_page, "egg_" + egg, Rules.text("egg_" + egg), Rules.text("codex_egg_" + egg), Rules.text("coins", {"count": Rules.price("egg_" + egg)}))


func _align() -> void:
	var rule: Dictionary = Rules.data.alignment
	_note("codex_align_note")
	var good := PackedStringArray()
	var bad := PackedStringArray()
	var border := 0
	for label: Dictionary in rule.labels:
		if label.has("from"):
			good.insert(0, _step(label, "+%d" % int(label.from)))
		else:
			if label.id != "neutral":
				bad.append(_step(label, str(border)))
			border = int(label.above)
	_entry(_page, "halo", Rules.text("codex_holy"), "%s\n%s" % [", ".join(good), Rules.text("codex_holy_text")], _stats(rule.labels[0].stats))
	_entry(_page, "horns", Rules.text("codex_unholy"), "%s\n%s" % [", ".join(bad), Rules.text("codex_unholy_text")], _stats(rule.labels.back().stats))
	_entry(_page, "crown", Rules.text("codex_beast"), Rules.text("codex_beast_text", {"beast": int(rule.beast.basic_eggs), "king": int(rule.king.basic_eggs),
		"beast_boost": int(rule.beast.boost), "king_boost": int(rule.king.boost), "calm": int(rule.calm_within), "edge": int(-rule.labels[5].above)}), _stats(rule.king.stats))


func _step(label: Dictionary, from: String) -> String:
	return "%s %s (%d %%)" % [Rules.text("align_" + label.id), from, int(label.boost)]


func _dna() -> void:
	var quality: Dictionary = Rules.data.dna.quality
	_note("codex_dna_note", {"light": int(quality.light), "medium": int(quality.medium), "heavy": int(quality.heavy)})
	for animal in Rules.animals:
		var stat := Rules.text("stat_" + String(Rules.data.dna.animals[animal]))
		_entry(_page, "dna_" + animal, Rules.text("dna_" + animal), Rules.text("codex_dna_" + ("injector" if animal == "injector" else "text"), {"stat": stat, "max": int(Rules.data.stats.stamina_max)}))


func _souls() -> void:
	_note("soul_note")
	var grid := _grid()
	for id in Rules.common_animals + Rules.hidden_animals:
		var animal: Dictionary = Rules.animals_to_wear[id]
		if animal.has("hidden"):
			_entry(grid, "dna_" + id, Rules.item_name(animal), Rules.text("codex_hidden_text", {"count": int(Rules.data.mystery_chest.percent_per_part), "parts": animal.parts.size()}), Rules.text("rarity_" + animal.hidden), Hud.RARITY[animal.hidden])
			continue
		_entry(grid, "dna_" + id, Rules.item_name(animal), Rules.text("codex_soul_text", {"stats": _stats(animal.needs), "step": int(animal.step), "parts": animal.parts.size()}))


func _relics() -> void:
	_note("codex_relics_note")
	var grid := _grid()
	for id: String in Rules.relics:
		var relic: Dictionary = Rules.relics[id]
		_entry(grid, "relic_" + id, Rules.item_name(relic), Rules.in_language(relic.text), Rules.text("rarity_" + relic.rarity), MapHud.RARITY[relic.rarity])


func _stats(ids: Array) -> String:
	if ids.size() == 4:
		return Rules.text("soul_all_stats")
	return " + ".join(ids.map(func(stat: String) -> String: return Rules.text("stat_" + stat)))


# --- building blocks ---

func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(grid)
	return grid


func _note(key: String, values := {}) -> void:
	_page.add_child(_wrapped(Rules.text(key, values), ""))


## Small round dots behind a title: the thing also exists in these colors.
func _dots(head: Control, colors: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	head.add_child(row)
	for color: Color in colors:
		var look := StyleBoxFlat.new()
		look.bg_color = color
		look.border_color = Color("#2b1a3d")
		look.set_border_width_all(2)
		look.set_corner_radius_all(8)
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", look)
		dot.custom_minimum_size = Vector2(16, 16)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(dot)


## Returns the line with the title.
func _entry(parent: Control, icon: String, title: String, text: String, note := "", note_color := Color(0, 0, 0, 0)) -> HBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = "ItemCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var picture := _hud._icon(icon, ICON)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(lines)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	lines.add_child(head)
	head.add_child(_hud._label(title, ""))
	if note != "":
		var small := _hud._label(note, "SmallLabel")
		if note_color.a > 0.0:
			small.add_theme_color_override("font_color", note_color)
		head.add_child(small)
	lines.add_child(_wrapped(text, "SmallLabel"))
	return head


func _wrapped(text: String, style: String) -> Label:
	var label := _hud._label(text, style)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 100
	return label
