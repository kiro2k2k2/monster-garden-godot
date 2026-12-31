extends SceneTree
## Quick check of the garden rules. Run from the project folder:
##   godot --headless --fixed-fps 20 -s tests/smoke_test.gd
## Exit code 0 means everything passed. It uses its own save file.

const SAVE := "user://test_save.json"

const NOWHERE := Vector2i(-99, -99)
var _failed := 0
var _garden: Node
var _game: Node
var _rules: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_rules = root.get_node("Rules")
	_game = root.get_node("Game")
	_game.save_path = SAVE
	_game.show_intro = false
	_delete_saves()
	_open_garden()
	await process_frame

	await _check_first_start()
	_check_same_as_browser_game()
	_check_looks()
	_check_shop()
	await _check_feeding()
	await _check_alignment()
	_check_animals()
	await _check_mystery_chest()
	await _check_love_and_punishment()
	await _check_hatching()
	await _check_choosing()
	await _check_menus()
	await _check_cheats()
	await _check_restart()
	_check_damaged_saves()
	_check_treasure_colors()
	await _check_walking()
	await _check_animations()
	await _check_camera()
	_check_sound()
	_check_random_maps()
	await _check_land()
	await _check_intro()
	_check_tracks()
	_check_race_rules()
	_check_start_boost()
	_check_achievements()
	_check_shop_rules()
	_check_boss_rules()
	_check_volcano_rules()
	_check_canyon_rules()
	_check_moon_rules()
	await _check_world_map()
	await _check_surroundings()
	await _check_start_over()

	_delete_saves()
	print("FAILED: %d" % _failed if _failed else "ALL PASSED")
	quit(1 if _failed else 0)


# --- the four colors of the staff and the Rock Orb ---

func _check_treasure_colors() -> void:
	for id: String in ["monkeystaff", "rockorb"]:
		var amount: int = 5 if id == "monkeystaff" else 10
		var seen := {}
		for i in 400:
			seen[_rules.pick_treasure(id)] = true
		var good: bool = seen.size() == 4 and _rules.treasure_colors(id).size() == 4
		for stat: String in ["run", "climb", "swim", "fly"]:
			var color := "%s_%s" % [id, stat]
			good = good and seen.has(color) and _rules.treasures[color].stats == {stat: float(amount)} and _rules.treasures[color].color == _rules.data.stats.colors[stat] and ResourceLoader.exists("res://assets/icons/%s.png" % color)
			_game.fruits[color] = 1
			var before: Dictionary = _game.selected.stats.duplicate()
			_game.take_fruit(color)
			_game.give_fruit(_game.selected, color)
			before[stat] += amount
			good = good and _game.selected.stats == before
			before[stat] -= amount
			_game.selected.stats = before
		_check("%s has four colors, each gives %d in its own stat, the boss gives any of them" % [id, amount], good)
	_check("treasures without colors stay as they are", _rules.pick_treasure("moonorb") == "moonorb" and _rules.treasure_colors("fireorb").is_empty())
	_game.fruits = {"monkeystaff": 2, "monkeystaff_run": 1, "rockorb": 3, "moonorb": 1}
	_game.save()
	_rebuild_garden()
	_check("staffs and orbs from old saves keep their stat", _game.fruits == {"monkeystaff_run": 3, "rockorb_climb": 3, "moonorb": 1} and _game.worlds_open == 4)
	_game.fruits = {}
	_game.worlds_open = 1  # the old orb opened Moon Island


# --- first start ---

func _check_first_start() -> void:
	var hud: Node = _garden.hud
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	hud._unhandled_key_input(escape)
	_check("a new game asks for the language, and Escape can't skip it", hud.is_window_open() and hud._tutorial == null)
	hud._choose_language("de")
	_check("German is used at once", _rules.language == "de" and hud._bar_buttons.shop.text == "Shop" and hud._bar_buttons.world_map.text == "Weltkarte")
	await _check_first_egg()
	hud = _garden.hud  # the garden was built again
	await _check_first_race()
	hud = _garden.hud
	_check("then the tutorial starts and gives 1 Rabbit DNA", hud._tutorial != null and _game.dna.rabbit.light == 1 and not _garden.rig.keys_enabled)
	var visible := true
	var screen := Rect2(Vector2.ZERO, hud._root.size).grow(1.0)
	for i in load("res://scripts/tutorial.gd").STEPS.size():
		for frame in 3:
			await process_frame
		var hole: Rect2 = hud._tutorial.hole()
		visible = visible and hole.size.x > 40.0 and hole.size.y > 30.0 and screen.encloses(hole.grow(-8.0))
		hud._tutorial.next()
	_check("all 9 steps point at something on the screen", visible)
	_check("the tutorial ends and is not shown again", hud._tutorial == null and _garden.rig.keys_enabled and _game.settings.tutorial_done)
	hud.start_tutorial()
	hud._tutorial.finish()
	_check("showing it again gives nothing", _game.dna.rabbit.light == 1)
	_rebuild_garden()
	await process_frame
	_check("after a restart it is still German, without questions", _rules.language == "de" and not _garden.hud.is_window_open()
		and _garden.hud._bar_buttons.world_map.text == "Weltkarte" and _garden.hud._stat_rows.run[0].text == "Laufen")
	_garden.hud._choose_language("en")
	_check("and back to English", _rules.language == "en" and _garden.hud._bar_buttons.world_map.text == "World Map" and not _garden.hud.is_window_open())
	_game.dna.rabbit.light = 0


## Clicks into the middle of the first egg, like a player.
func _click_egg() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = root.get_camera_3d().unproject_position(_garden.first_egg.to_global(Vector3(0, 0.55, 0)))
	for pressed: bool in [true, false]:
		click.pressed = pressed
		_garden._unhandled_input(click)


func _check_first_egg() -> void:
	var hud: Node = _garden.hud
	await process_frame
	_check("a new player has an egg and no monster in the garden, no menus and no tutorial yet", _garden.first_egg != null and _garden._nodes.is_empty()
		and get_nodes_in_group("monsters").is_empty() and hud._tutorial == null and not hud._list_box.visible and not hud._corner.visible and hud._egg_hint.visible)
	_garden.open_map()
	_garden.hatch("basic")
	_garden.feed("fruit", "apple")
	hud.show_menus(false)
	_check("nothing else can be done before", _garden.world == null and _game.eggs.basic == 2 and _game.fruits.apple == 3 and hud._root.visible)
	var inside: String = _game.selected.name
	_click_egg()
	for i in 40:
		await process_frame
	_check("one click only cracks it", _garden.first_egg != null and _garden.first_egg.clicks == 1 and _garden._nodes.is_empty())
	_rebuild_garden()
	hud = _garden.hud
	await process_frame
	_check("closing the game before it is open brings the egg back, with the same monster", _garden.first_egg != null and _game.selected.name == inside and hud._tutorial == null)
	_click_egg()
	_click_egg()
	while _garden.race == null:
		await process_frame
	_check("after two clicks the monster is out, and the menus come", _garden.first_egg == null and _garden._nodes.size() == 1 and _garden.selected_monster().selected
		and _game.monsters.size() == 1 and _game.selected.name == inside and hud._list_box.visible and hud._corner.visible and _game.eggs.basic == 2)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check("it is saved that the egg is open", saved.first_egg == false)
	saved.erase("first_egg")
	_check("the first race is still to come, and that is saved", saved.first_race == true)
	saved.erase("first_race")
	_check("a save from before this has no egg and no first race", _game._use(saved) and not _game.first_egg and not _game.first_race)
	_game.start()


# --- rules ---

func _check_same_as_browser_game() -> void:
	# tests/browser_values.json was written by the browser game's own functions.
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/browser_values.json"))
	_check("random numbers match", is_equal_approx(MonsterLook.Dice.new(12345).roll(), expected.dice_12345))
	_check("names match", MonsterLook.name_from_seed(12345) == expected.name_12345)
	var wrong := 0
	for entry: Dictionary in expected.align:
		for egg: String in ["basic", "light", "dark"]:
			if not is_equal_approx(_rules.alignment_gain(entry.align, egg), entry[egg]):
				wrong += 1
		if _rules.text("align_" + _rules.alignment_label(entry.align).id) != entry.label:
			print("      %s is %s, not %s" % [entry.align, _rules.alignment_label(entry.align).id, entry.label])
			wrong += 1
	_check("egg effects and alignment names match at %d values" % expected.align.size(), wrong == 0)
	wrong = 0
	for entry: Dictionary in expected.dash:
		wrong += int(not is_equal_approx(_rules.dash_cooldown(entry.love), entry.seconds))
	_check("dash cooldown matches at %d values" % expected.dash.size(), wrong == 0)


func _check_looks() -> void:
	var seen := {}
	for i in 300:
		var look := MonsterLook.from_seed(i * 7919)
		seen["%s %s %s %s %s" % [look.eyes, look.top, look.mouth, look.nose, look.pattern]] = true
	_check("300 seeds give %d different part mixes" % seen.size(), seen.size() > 250)


func _check_shop() -> void:
	_check("new game: 20 coins, 3 apples, 4 eggs, 1 monster", _game.coins == 20 and _game.fruits.apple == 3
		and _game.eggs.basic == 2 and _game.eggs.light == 1 and _game.eggs.dark == 1 and _game.monsters.size() == 1)
	var fair := true
	for i in 200:
		var stock: Dictionary = _rules.roll_stock()
		var fruits: Array = stock.keys().filter(func(id: String) -> bool: return _rules.fruits.has(id))
		fair = fair and fruits.size() >= 3 and stock.has("egg_basic")
	_check("shop always has 3 or more kinds of fruit", fair)
	_game.stock = {"apple": 1, "egg_dark": 1}
	_game.coins = 1000
	var paid: int = _rules.price("apple") + _rules.price("egg_dark")
	_check("buying a fruit and an egg works", _game.buy("apple") and _game.buy("egg_dark"))
	_check("it costs the right price", _game.coins == 1000 - paid)
	_check("the things arrive", _game.fruits.apple == 4 and _game.eggs.dark == 2)
	_check("sold out things can't be bought", not _game.buy("apple") and not _game.buy("mango"))
	_check("brushes can't be bought", not _game.buy("brush3") and _game.brushes.is_empty())
	_garden.hud._open_shop()
	var pictures: Array = _garden.hud._shop_grid.find_children("*", "TextureRect", true, false).map(func(part: TextureRect) -> String: return part.texture.resource_path)
	_check("and the shop doesn't show them", pictures.size() > 10 and not pictures.any(func(path: String) -> bool: return "brush" in path))
	_garden.hud.close_window()
	_game.coins = 5
	_game.stock = {"apple": 1}
	_check("too few coins can't buy", not _game.buy("apple") and _game.coins == 5)
	_game.brushes.brush3 = 1


# --- raising ---

func _check_feeding() -> void:
	var data: Object = _game.selected
	_garden.feed("fruit", "apple")
	_garden.feed("fruit", "apple")  # must be ignored, it comes too early
	await _until_free()
	_check("one apple gives 2 love", is_equal_approx(data.love, 2.0))
	_check("only one apple is used at a time", _game.fruits.apple == 3)
	await _check_fast_feeding(data)
	data.love = 99.0
	_garden.feed("fruit", "apple")
	await _until_free()
	_check("love stops at 100", is_equal_approx(data.love, 100.0))
	var hue: float = data.look().hue
	_garden.feed("brush", "brush3")
	await _until_free()
	_check("a brush changes the colour", data.look().hue == _rules.brushes.brush3.hue and data.look().hue != hue)

	_game.gift_dna()
	for animal: String in _rules.animals:
		_garden.feed("dna", animal, "light" if animal == "injector" else "heavy")
		await _until_free()
	var stats: Dictionary = data.stats
	_check("heavy DNA gives 3 points, the injector 1", stats.run == 4.0 and stats.climb == 4.0 and stats.swim == 4.0 and stats.fly == 4.0 and stats.stamina == 2.0)
	_check("DNA is used up", _game.dna.rabbit.heavy == 2 and _game.dna.injector.light == 2)
	stats.stamina = _rules.data.stats.stamina_max
	_garden.feed("dna", "injector", "light")
	await _until_free()
	_check("a full stamina bar wastes no injector", _game.dna.injector.light == 2)


## One food every second, while the monster is still eating the last one.
func _check_fast_feeding(data: Object) -> void:
	_game.fruits.apple = 5
	data.love = 0.0
	data.align = 0.0
	_game.gift_dna()
	var rabbit: int = _game.dna.rabbit.heavy
	var light: int = _game.eggs.light
	var run: float = data.stats.run
	var thrown := 0
	var overlap := false
	var saved := true
	for food: Array in [["fruit", "apple", ""], ["dna", "rabbit", "heavy"], ["fruit", "apple", ""], ["egg", "light", ""], ["fruit", "apple", ""], ["dna", "rabbit", "heavy"]]:
		overlap = overlap or _garden._meals > 0
		_garden.feed(food[0], food[1], food[2])
		thrown += 1
		# A save in this moment has every food either still in the bag or already eaten.
		_game.save()
		var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_game.save_path))
		var me: Dictionary = now.monsters[now.selected]
		saved = saved and (5 - now.fruits.apple) * 2 == me.love and (rabbit - now.dna.rabbit.heavy) * 3 == me.stats.run - run
		for i in 21:
			await process_frame
	_check("a new food can be given every second while it still eats", overlap and _garden._last_meal >= thrown)
	await _until_free()
	_check("fast feeding loses nothing and doubles nothing", _game.fruits.apple == 2 and is_equal_approx(data.love, 6.0) and _game.dna.rabbit.heavy == rabbit - 2
		and is_equal_approx(data.stats.run, run + 6.0) and _game.eggs.light == light - 1 and is_equal_approx(data.align, 8.0) and _game._thrown.is_empty())
	_check("food in the air is not lost if the game closes", saved)
	data.stats.stamina = _rules.data.stats.stamina_max - 1
	_game.dna.injector.light = 3
	for i in 2:
		_garden.feed("dna", "injector", "light")
		for k in 21:
			await process_frame
	await _until_free()
	_check("fast feeding wastes no injector", _game.dna.injector.light == 2)
	_game.fruits.monkeystaff_run = 1
	_garden.feed("fruit", "monkeystaff_run")
	await _until_free()
	_check("the orange Monkey King Staff gives 5 run and no love", is_equal_approx(data.stats.run, run + 11.0) and is_equal_approx(data.love, 6.0) and _game.fruits.monkeystaff_run == 0)
	data.stats.stamina = 1.0
	data.stats.run = run
	data.align = 0.0
	_game.dna.rabbit.heavy = 0
	_game.dna.injector.light = 0
	for animal: String in _rules.animals:
		for quality: String in _game.dna[animal]:
			_game.dna[animal][quality] = 0
	_game.fruits.apple = 3


func _check_alignment() -> void:
	var data: Object = _game.selected
	data.align = 0.0
	_game.eggs = {"basic": 20, "light": 20, "dark": 20}
	_garden.feed("egg", "light")
	await _until_free()
	_check("a light egg makes it brighter by 8", data.align == 8.0)
	data.align = 0.0
	for i in 4:
		_garden.feed("egg", "basic")
		await _until_free()
	_check("4 basic eggs make a calm monster a Beast", data.beast_level == 1 and _rules.alignment_of(data).id == "beast")
	for i in 4:
		_garden.feed("egg", "basic")
		await _until_free()
	_check("8 make it a King", data.beast_level == 2 and _rules.alignment_of(data).id == "king")
	_game.give_egg(data, "light")
	_check("a King that is still neutral stays King", data.beast_level == 2)
	_game.give_egg(data, "light")
	_check("leaving neutral ends King (%s)" % data.align, data.beast_level == 0 and _rules.alignment_of(data).id == "cheerful")
	for i in 4:
		_game.give_egg(data, "basic")
	_check("back in neutral it is not King again", data.align == 0.0 and data.beast_level == 0 and _rules.alignment_of(data).id == "neutral")
	for i in 4:
		_game.give_egg(data, "basic")
	_check("Beast can be earned again", data.beast_level == 1)
	for i in 15:
		_game.give_egg(data, "dark")
	_garden.selected_monster().refresh_look()
	_check("many dark eggs make it devilish (%s)" % data.align, data.align < -60.0 and data.align >= -100.0)


func _check_animals() -> void:
	var data: Object = _game.selected
	_game.test_reset_stats()
	_check("stats can be reset", data.stats.run == 1.0 and data.stats.stamina == 1.0)
	_check("without points no animal part can be worn", not _game.wear(data, "ears", "rabbit") and data.equip.is_empty())
	data.stats.run = 9.0
	_check("10 points unlock the first part", "1/5" in _game.give_dna(data, "rabbit", "light") and data.souls("rabbit") == 1)
	_check("one part can be worn, a second one not", _game.wear(data, "ears", "rabbit") and not _game.wear(data, "feet", "rabbit"))
	data.stats.climb = 9.0
	data.stats.swim = 12.0
	_check("one stat can unlock several animals", "Gorilla 1/5, Mountain Goat 1/5, Frog 1/5, Bear 1/5" in _game.give_dna(data, "gorilla", "light"))
	_check("wearing it again takes it off", _game.wear(data, "ears", "rabbit") and data.equip.is_empty())
	_check("a rabbit has no wings", not _game.wear(data, "wings", "rabbit"))
	_game.test_max_stats()
	_check("the test button gives 50 points", data.stats.fly == 50.0 and data.stats.stamina == 7.0)
	_check("50 points are enough for 2 dragon parts", data.souls("dragon") == 2 and data.souls("bear") == 5)
	_game.test_max_stats(true)
	var built := true
	for animal: String in _rules.hidden_animals:
		_game.hidden_souls[animal] = 5
	for animal: String in _rules.animals_to_wear:
		_game.wear_all(data, animal)
		built = built and data.worn(animal) == _rules.animals_to_wear[animal].parts.size()
	_check("all parts of every animal can be worn, 6 with wings", built)
	_game.hidden_souls.clear()
	_game.wear_all(data, "dragon")
	_check("there are 15 animals and 6 hidden ones, and All includes the wings", _rules.common_animals.size() == 15 and _rules.hidden_animals.size() == 6 and data.equip.get("wings") == "dragon")
	var colors: Dictionary = _garden.selected_monster().body._parts.animal._colors
	_check("the parts have the colour of the monster", colors.skin == _garden.selected_monster().body._parts._skin)
	_game.wear_all(data, "eagle")
	_game.test_max_stats(true)
	_game.auto_dress(data)
	_check("auto-dress fills all 6 places with a mix", data.equip.size() == 6 and data.equip.values().any(func(animal: String) -> bool: return animal != data.equip.ears))
	_game.wear_all(data, "eagle")
	_check("the model shows it", _garden.selected_monster().body._parts.animal.ears.size() == 2)
	data.stats.fly = 50.0
	_check("50 points give 5 eagle parts, 60 give 6", data.souls("eagle") == 5)
	data.stats.fly = 60.0
	_check("a full eagle wears 6 parts", data.souls("eagle") == 6 and data.worn("eagle") == 6)
	_check("eagle wings go on instead of another part", _game.wear(data, "wings", "eagle") and _game.wear(data, "arms", "gorilla") and _game.wear(data, "wings", "eagle") and _garden.selected_monster().body._parts.animal.wings.size() == 2)
	_check("the parts are saved", load("res://scripts/monster_data.gd").from_save(JSON.parse_string(JSON.stringify(data.to_save()))).equip == data.equip)
	_game.test_reset_stats()
	_check("resetting the stats takes the parts off", data.equip.is_empty())


func _check_love_and_punishment() -> void:
	var data: Object = _game.selected
	var node: Node = _garden.selected_monster()
	data.love = 2.0
	var coins: int = _game.coins
	_garden.punish()
	_garden.punish()  # must be ignored
	var fell := false
	for i in 40:
		await process_frame
		fell = fell or node.body.playing() == "slapped"
	await _until_free()
	_check("the magic glove costs 5 love and gives 5 coins", data.love == -3.0 and _game.coins == coins + 5 and fell)
	data.love = -98.0
	_game.punish(data)
	_check("love stops at -100", data.love == -100.0)
	var shown := []
	for love: float in [39.0, 40.0, 80.0, -39.0, -40.0, -80.0]:
		data.love = love
		for i in 50:
			await process_frame
		shown.append([node._sign.shows(false), node._sign.shows(true), snappedf(maxf(node._sign._loved, node._sign._hated), 0.1)])
	_check("hearts show from 40 and 80, broken ones from -40 and -80", shown == [[false, false, 0.0], [true, false, 0.5], [true, false, 1.0], [false, false, 0.0], [false, true, 0.5], [false, true, 1.0]])
	_check("the purple aura shows from -50", node._hate_aura.visible)
	data.love = -49.0
	for i in 50:
		await process_frame
	_check("and not before", not node._hate_aura.visible)
	data.love = 0.0


func _check_hatching() -> void:
	var before: Object = _game.selected
	_game.eggs = {"basic": 0, "light": 1, "dark": 1}
	_garden.hatch("basic")
	_check("no egg, no monster", _game.monsters.size() == 1 and not _garden.busy)
	_garden.hatch("light")
	_garden.hatch("dark")  # must be ignored
	await _until_free()
	var light: Object = _game.selected
	_check("a light egg hatches a positive monster", _game.monsters.size() == 2 and light != before and light.align >= 25.0 and light.born == "light")
	_check("only one egg is used", _game.eggs.light == 0 and _game.eggs.dark == 1)
	_check("the new one is in the middle", _garden.selected_monster().selected and not _garden._nodes[before].selected)
	_garden.hatch("dark")
	await _until_free()
	_check("a dark egg hatches a negative monster", _game.selected.align <= -25.0)
	_game.eggs.basic = 20
	while not _game.is_full():
		_garden._add_node(_game.add_monster("basic"))
		_garden._nodes[_game.monsters[-2]].selected = false
	_garden.hatch("basic")
	await process_frame
	_check("6 monsters are the limit, and no egg is used up", _game.monsters.size() == 6 and not _garden.busy and _game.eggs.basic == 17)
	# A garden from the time when 12 were allowed.
	for i in 2:
		_game.monsters.append(load("res://scripts/monster_data.gd").hatch("basic"))
	_game.save()
	_rebuild_garden()
	await process_frame
	_garden.hatch("basic")
	await process_frame
	_check("an older garden keeps its 8 monsters, but gets no new one", _game.monsters.size() == 8 and _garden._nodes.size() == 8 and _game.eggs.basic == 17)
	for i in 3:
		_garden.release(_game.monsters[0])
		await _until_free()
	_garden.hatch("basic")
	await _until_free()
	_check("with 5 left there is room again", _game.monsters.size() == 6 and _game.eggs.basic == 16)
	_rebuild_garden()
	await process_frame


func _check_choosing() -> void:
	var first: Object = _game.monsters[0]
	_garden.select(first)
	await _until_free()
	_check("choosing puts it in the middle", _game.selected == first and _garden._nodes[first].selected
		and _garden._nodes.values().filter(func(node: Node) -> bool: return node.selected).size() == 1)
	_check("renaming works, 14 letters at most", _game.rename(first, "  <Sir> Longname The First ") and first.name == "Sir Longname T")
	_check("an empty name is refused", not _game.rename(first, "   "))
	_garden.release(first)
	await _until_free()
	_check("releasing removes it and chooses another", _game.monsters.size() == 5 and first not in _game.monsters and _garden.selected_monster().selected)
	_check("one model per monster", get_nodes_in_group("monsters").size() == 5)


func _check_menus() -> void:
	var hud: Node = _garden.hud
	for language: String in ["de", "ja", "en"]:
		_rules.language = language
		for tab: String in ["eggs", "fruit", "dna"]:
			hud._open_tab(tab)
		hud._open_shop()
		await process_frame
		hud._open_test()
		hud._open_souls()
		await process_frame
		_check("the names of the slots stand above their boxes (%s)" % language, _souls_in_line(hud))
		hud._open_options()
		hud._open_language()
		hud._ask_punish()
		hud._open_codex()
		for page: String in load("res://scripts/codex.gd").PAGES:
			hud._window.find_children("*", "Codex", true, false)[0].open(page)
			await process_frame
		_game.changed.emit()
		hud._open_help()
		hud._ask_rename()
		_check("windows stop the camera keys (%s)" % language, hud.is_window_open() and not _garden.rig.keys_enabled)
		hud.close_window()
	_check("closing gives them back", _garden.rig.keys_enabled)
	var missing := 0
	for key: String in _rules.texts:
		missing += int(not _rules.texts[key].has_all(_rules.LANGUAGES.keys()))
	_check("all %d texts exist in %s" % [_rules.texts.size(), ", ".join(_rules.LANGUAGES.values())], missing == 0)
	_check_words()


## Every {"en": ...} in data/ has all languages with the same {values}, and the font has all letters.
func _check_words() -> void:
	var font: Font = load("res://scenes/ui_theme.tres").default_font
	var value := RegEx.create_from_string("\\{\\w+\\}")
	var bad := PackedStringArray()
	var unknown := {}
	var open: Array = [_rules.texts, _rules.fruits, _rules.brushes, _rules.worlds, _rules.treasures, _rules.animals_to_wear, _rules.songs, _rules.relics, _rules.achievements]
	while not open.is_empty():
		var item: Variant = open.pop_back()
		if item is Array:
			open.append_array(item)
		elif item is Dictionary and not item.has("en"):
			open.append_array(item.values())
		elif item is Dictionary:
			var values := {}
			for language: String in _rules.LANGUAGES:
				var words: String = item.get(language, "")
				var found := {}
				for one in value.search_all(words):
					found[one.get_string()] = true
				var sorted := found.keys()
				sorted.sort()
				values[sorted] = true
				for letter in words:
					if letter != "\n" and not font.has_char(letter.unicode_at(0)):
						unknown[letter] = true
				if words == "":
					bad.append("%s of %s" % [language, item.en])
			if values.size() > 1:
				bad.append("values of " + item.en)
	_check("every text has all languages with the same values %s" % ", ".join(bad), bad.is_empty())
	_check("the fonts have every letter %s" % "".join(unknown.keys()), unknown.is_empty())
	_rules.language = "ja"
	_check("Japanese lines can break where a phrase starts", _rules.with_breaks("次のワールドへ、お店") == "次の\u200bワールドへ、\u200bお店" and _rules.with_breaks("勝った！」") == "勝った！」")
	_rules.language = "en"


func _souls_in_line(hud: Node) -> bool:
	var good: bool = hud._soul_heads.get_child_count() == 6
	for i in 6:
		var head: Rect2 = hud._soul_heads.get_child(i).get_global_rect()
		var cell: Rect2 = hud._souls.get_child(i + 1).get_global_rect()
		good = good and absf(head.get_center().x - cell.get_center().x) <= 1.0
	for button: Node in hud._souls.find_children("unlock_*", "Button", true, false):
		good = good and is_equal_approx(button.global_position.x, hud._souls.get_child(1).global_position.x)
	return good


func _check_cheats() -> void:
	var hud: Node = _garden.hud
	_check("testing cheats are off at the start", not _game.cheats and not hud._bar_buttons.test.visible)
	# The real password stays secret, so this check uses its own.
	var lock: Dictionary = _rules.data.cheat_lock
	_rules.data.cheat_lock = {"salt": "salt", "rounds": 2.0, "hash": ("salt" + "saltopen".sha256_text()).sha256_text()}
	for password: String in ["", "wrong", "Open"]:
		_type_cheat_password(password)
		_check("the password '%s' is refused and asked again" % password, not _game.cheats and not hud._bar_buttons.test.visible
			and hud._window.find_children("*", "LineEdit", true, false).size() == 1)
	_type_cheat_password("open")
	_check("the right password shows the Test button", _game.cheats and hud._bar_buttons.test.visible)
	hud._open_options()
	hud._switch_cheats()
	_check("turning them off needs no password", not _game.cheats and not hud._bar_buttons.test.visible)
	_type_cheat_password("open")
	hud._open_test()
	var worlds: int = _game.worlds_open
	for button: Button in hud._window.find_children("*", "Button", true, false):
		if button.text == _rules.text("test_worlds"):
			button.pressed.emit()
	_check("opening all islands says where to choose them", _game.worlds_open == _rules.worlds.size() and hud._toast_label.text == _rules.text("test_worlds_done"))
	_game.worlds_open = worlds
	hud.close_window()
	# Saves from before the password still have the old option.
	_game.settings.cheats = true
	_game.save()
	_rebuild_garden()
	await process_frame
	_check("after a restart they are off, also with an old save", not _game.cheats and not _game.settings.has("cheats") and not _garden.hud._bar_buttons.test.visible)
	_rules.data.cheat_lock = lock
	_check("the game holds a hash, not a password", lock.hash.length() == 64 and lock.hash.is_valid_hex_number())


func _type_cheat_password(password: String) -> void:
	_garden.hud._ask_cheat_password()
	var field: LineEdit = _garden.hud._window.find_children("*", "LineEdit", true, false)[0]
	field.text = password
	field.text_submitted.emit(password)


# --- saving ---

func _check_restart() -> void:
	_game.selected.love = -12.5
	_game.save()
	var before := FileAccess.get_file_as_string(SAVE)
	var names: Array = _game.monsters.map(func(data: Object) -> String: return data.name)
	_rebuild_garden()
	await process_frame
	_check("after a restart everything is still there", _game.monsters.map(func(data: Object) -> String: return data.name) == names and _game.selected.love == -12.5)
	_game.save()
	_check("saving again writes exactly the same", FileAccess.get_file_as_string(SAVE) == before)


func _check_damaged_saves() -> void:
	var count: int = _game.monsters.size()
	_game.save()
	# Saves from before the next island was built.
	var whole := FileAccess.get_file_as_string(SAVE)
	var older: Dictionary = JSON.parse_string(whole)
	older.merge({"worlds_open": 2, "first_wins": ["noob"]}, true)
	_write(SAVE, JSON.stringify(older))
	_game.start()
	var still_closed: bool = _game.worlds_open == 2
	older.first_wins = ["noob", "volcano"]
	_write(SAVE, JSON.stringify(older))
	_game.start()
	_check("whoever beat the volcano before finds Canyon Island open", still_closed and _game.worlds_open == 3)
	older.first_wins = ["noob", "volcano", "canyon"]
	_write(SAVE, JSON.stringify(older))
	_game.start()
	_check("and whoever beat the canyon finds Moon Island open", _game.worlds_open == 4)
	_write(SAVE, whole)
	_game.start()
	_game.save()
	_write(SAVE, "{ broken")
	_game.start()
	_check("a damaged save is replaced by the backup", _game.monsters.size() == count and _game.load_message == "save_restored")
	_write(SAVE, "{ broken")
	_write(SAVE + ".backup", "also broken")
	_game.start()
	_check("without a backup a new game starts, and the old file is kept", _game.monsters.size() == 1
		and _game.load_message == "save_broken" and FileAccess.get_file_as_string(SAVE + ".broken") == "{ broken")
	for option: String in ["tutorial_done", "tutorial_gift"]:
		_game.set_option(option, true)
	_game.choose_language("en")
	_game.open_first_egg()
	_game.first_race = false
	_game.save()


# --- garden ---

func _check_mystery_chest() -> void:
	var data: Object = _game.selected
	var hud: Node = _garden.hud
	_game.test_reset_stats()
	_game.hidden_souls.clear()
	_game.coins = 249
	_check("a chest costs 250 coins", _game.open_mystery_chest().is_empty() and _game.coins == 249)
	_game.coins = 250
	_check("with 250 coins it opens", not _game.open_mystery_chest().is_empty() and _game.coins == 0)

	var sums := {}
	for id: String in _rules.hidden_animals:
		var rarity: String = _rules.animals_to_wear[id].hidden
		sums[rarity] = sums.get(rarity, 0.0) + _rules.soul_chance(id)
	_check("the chances in the list are 100 % rare, 27 % epic and 7 % legendary", is_equal_approx(sums.rare, 100.0) and is_equal_approx(sums.epic, 27.0) and is_equal_approx(sums.legendary, 7.0) and _rules.soul_chance("fox") > _rules.soul_chance("panda") and _rules.soul_chance("panda") > _rules.soul_chance("lion"))
	var count := {}
	var good := true
	for i in 3000:
		_game.hidden_souls.clear()
		_game.coins = 250
		var before: int = _game.brushes.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		var found: Dictionary = _game.open_mystery_chest()
		var after: int = _game.brushes.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		var parts := {}
		for soul: Dictionary in found.souls:
			count[soul.soul] = count.get(soul.soul, 0) + 1
			parts[soul.soul] = 1
		good = good and _rules.animals_to_wear[found.souls[0].soul].hidden == "rare" and parts.size() == found.souls.size()
		good = good and found.brushes.size() == 2 and found.brushes[0] != found.brushes[1] and after - before == 2 and _game.coins == 0
		good = good and _game.hidden_souls == parts
	for what: String in count:
		good = good and absf(count[what] / 30.0 - _rules.soul_chance(what)) < 3.5
	_check("a chest always holds 2 brushes and a rare part, and more parts as often as the list says", good and count.size() == 6)

	_game.hidden_souls = {"lion": 4}
	_game.coins = 0
	_check("the fifth part completes a soul", _game._find_soul("lion") == {"soul": "lion", "count": 5} and _game.coins == 0)
	_game.shards = 0
	_check("a sixth one gives 8 shards and no coins", _game._find_soul("lion").get("shards") == 8 and _game.shards == 8 and _game.coins == 0 and _game.hidden_souls.lion == 5)
	_game.hidden_souls.merge({"fox": 5, "panda": 5})
	_check("epic ones give 5 shards, rare ones 3", _game._find_soul("panda").get("shards") == 5 and _game._find_soul("fox").get("shards") == 3 and _game.shards == 16)
	await _check_shards(hud)

	var own: Dictionary = data.stats
	data.stats = {"run": 1.0, "climb": 20.0, "swim": 100.0, "fly": 250.0, "stamina": 5.0}
	var stats: Dictionary = data.stats.duplicate()
	var none: Array[String] = []
	var track: Array[String] = ["run", "climb", "swim", "fly"]
	var sim: RefCounted = load("res://scripts/race_sim.gd").new(track, data, none, "run", 0)
	var plain: Array = track.map(sim.stat_value)
	_check("a found soul can be worn without any points", _game.wear(data, "ears", "lion") and is_equal_approx(data.hidden_bonus("swim"), 1.0) and is_equal_approx(data.hidden_bonus("run"), 0.01))
	_check("a soul that was not found can't", not _game.wear(data, "arms", "fox"))
	_game.wear_all(data, "lion")
	var worn: Array = track.map(sim.stat_value)
	_check("five worn parts give 5% of its own value to every stat but stamina in a race", data.hidden_bonus("stamina") == 0.0 and range(4).all(func(i: int) -> bool: return is_equal_approx(worn[i], plain[i] + stats[track[i]] * 0.05)))
	var climber: RefCounted = load("res://scripts/race_sim.gd").new(track, data, ["shadow"] as Array[String], "climb", 0)
	_check("with the Shadow Scroll climbing gets the bonus of the run stat", is_equal_approx(climber.stat_value("climb"), climber.stat_value("run")))
	_check("small bonuses are shown too", [0.0, 0.01, 0.02, 0.05, 1.0, 12.5].map(_rules.bonus) == ["", "+0.01", "+0.02", "+0.1", "+1", "+12.5"])
	_check("the own stats don't change", data.stats == stats)
	var other: Object = load("res://scripts/monster_data.gd").from_save(JSON.parse_string(JSON.stringify(data.to_save())))
	_check("worn hidden parts are saved", other.equip == data.equip)
	_game.save()
	_check("found souls are in the save file", JSON.parse_string(FileAccess.get_file_as_string(SAVE)).get("hidden_souls", {}).get("lion") == 5.0)
	data.equip.clear()
	_check("without the parts the bonus is gone", data.hidden_bonus("run") == 0.0 and track.map(sim.stat_value) == plain and data.stats == stats)
	data.stats = own
	var rivals := true
	for i in 40:
		for racer: RefCounted in load("res://scripts/race_sim.gd").new(track, data, none, "main", 3).racers.slice(1):
			rivals = rivals and racer.data.equip.values().all(func(id: String) -> bool: return id not in _rules.hidden_animals)
	_check("rivals never wear hidden souls", rivals)

	for language: String in ["de", "ja", "en"]:
		_rules.language = language
		hud.open_chest()
		hud._open_chest_list()
		await process_frame
		hud._open_souls()
		await process_frame
	hud.close_window()
	_game.coins = 450
	_garden.open_chest()
	_check("opening the chest costs the coins at once", _game.coins == 200 and _garden.busy)
	await _until_free()
	_check("then the window shows what was inside", hud.is_window_open())
	hud.close_window()
	_game.hidden_souls.clear()
	await _check_free_chest(hud)


## Shards buy all missing parts of one hidden soul in the Soul Link menu.
func _check_shards(hud: Node) -> void:
	for entry: Array in [["wolf", 10], ["elephant", 15], ["lion", 25]]:
		_game.hidden_souls = {entry[0]: 2}
		_game.shards = entry[1] - 1
		var too_few: bool = not _game.unlock_soul(entry[0]) and _game.shards == entry[1] - 1 and _game.hidden_souls[entry[0]] == 2
		_game.shards = entry[1] + 1
		_check("one part of %s costs %d shards" % entry, too_few and _game.unlock_soul(entry[0]) and _game.shards == 1 and _game.hidden_souls[entry[0]] == 3)
		_game.shards = 999
		_check("two more buys complete it", _game.unlock_soul(entry[0]) and _game.unlock_soul(entry[0]) and _game.hidden_souls[entry[0]] == 5 and _game.shards == 999 - 2 * entry[1])
		_game.shards = 99
		_check("a complete soul can't be bought again", not _game.unlock_soul(entry[0]) and _game.shards == 99)
	_game.hidden_souls = {"lion": 5}
	_game.shards = 12
	_game.save()
	_check("shards are in the save file", JSON.parse_string(FileAccess.get_file_as_string(SAVE)).get("shards") == 12.0)
	_game.changed.emit()
	hud._open_souls()
	var price := func(id: String) -> Array:
		return hud._souls.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.name == "unlock_" + id)
	_check("the menu has a button for every missing soul, off without enough shards", price.call("fox").size() == 1 and not price.call("fox")[0].disabled and price.call("panda")[0].disabled and price.call("lion").is_empty())
	_check("the shards are shown at the top beside the coins", hud._shards_label.text == "12")
	for i in 3:
		await process_frame
	hud._souls_scroll.ensure_control_visible(price.call("fox")[0])
	for i in 2:
		await process_frame
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = price.call("fox")[0].get_global_rect().get_center()
		root.push_input(click, true)
	_check("a click on the button asks first", _game.shards == 12 and hud.is_window_open() and not hud._souls_open)
	hud._window.find_children("*", "Button", true, false)[-1].pressed.emit()
	_check("then there is one part more, and the menu is open again", _game.shards == 2 and _game.hidden_souls.fox == 1 and hud._souls_open and price.call("fox")[0].disabled)
	_game.hidden_souls.fox = 4
	_game.shards = 10
	hud._ask_unlock("fox")
	hud._window.find_children("*", "Button", true, false)[-1].pressed.emit()
	_check("after the last part the button is gone", _game.shards == 0 and _game.hidden_souls.fox == 5 and price.call("fox").is_empty())
	hud.close_window()
	_game.hidden_souls = {"lion": 5}


## The gift for the first won race: congratulations, a hand at the chest, free once.
func _check_free_chest(hud: Node) -> void:
	_game.settings.free_chest = ""
	hud.offer_free_chest()
	_check("without a won race there is no gift", not hud.is_window_open() and not _game.has_free_chest())
	_game.new_map()
	_game.win_race(Vector2i(0, 0), 3)
	_game.save()
	_game.start()
	_check("the first won race gives a free chest, and it is saved", _game.settings.free_chest == "won" and _game.has_free_chest())
	_rebuild_garden()
	await process_frame
	hud = _garden.hud
	_check("the garden congratulates, also after closing the game", hud._window != null and hud._tutorial == null)
	hud._window.find_children("*", "Button", true, false)[0].pressed.emit()
	for i in 60:
		await process_frame
	var hole: Rect2 = hud._tutorial.hole()
	var chest: Vector2 = root.get_camera_3d().unproject_position(_garden.chest.to_global(_garden.chest.MIDDLE))
	_check("then the hand points at the chest, and the words don't cover it", hole.has_point(chest) and Rect2(Vector2.ZERO, hud._root.size).encloses(hole)
		and not hud._tutorial._card.get_global_rect().intersects(hole))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = hole.position - Vector2(30, 30)
	hud._tutorial._gui_input(click)
	_check("a click beside the chest does nothing", hud._tutorial != null)
	click.position = hole.get_center()
	hud._tutorial._gui_input(click)
	_check("a click on it opens its menu", hud._tutorial == null and hud._window != null)
	hud.close_window()
	_rebuild_garden()
	await process_frame
	hud = _garden.hud
	_check("the message comes only once, but the chest stays free", not hud.is_window_open() and _game.has_free_chest())
	_game.coins = 0
	_garden.open_chest()
	_check("the free chest costs nothing", _garden.busy and _game.coins == 0 and _game.settings.free_chest == "used")
	await _until_free()
	hud.close_window()
	_game.coins = 0
	_game.win_race(Vector2i(0, 1), 1)
	_game.finish_special(true, "dark")
	_game.coins = 249
	_check("later wins give no other one", _game.settings.free_chest == "used" and not _game.can_open_mystery_chest())
	_game.hidden_souls.clear()
	_game.run = null
	_game.save()


func _check_sound() -> void:
	var sound: Node = root.get_node("Sound")
	var body: Node = _garden.selected_monster().body
	var complete := true
	for emote: String in body.IDLES + body.EMOTES:
		complete = complete and sound.move(emote) != null and absf(sound.move(emote).get_length() - body.LENGTH[emote]) < 0.05
	_check("every animation has a sound of the same length", complete)
	var played: Array[String] = []
	for i in 4:
		played.append(sound.song)
		_garden.next_song()
	_check("the jukebox plays 4 songs in turn", played == _rules.songs.keys() and sound.song == played[0])
	_game.set_volume("music", 0.0)
	_check("the music can be turned off", AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	_game.choose_song("lull")
	_game.start()
	_check("volume and song are saved", _game.settings == {"music": 0.0, "sounds": 0.8, "song": "lull", "key_nitro": KEY_SHIFT, "key_dash": KEY_SPACE,
		"language": "en", "tutorial_done": true, "tutorial_gift": true, "free_chest": ""})
	_game.set_volume("music", 0.5)


func _check_random_maps() -> void:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	var saved := true
	var relic_events := true
	var longer := true
	for i in 300:
		var run: Object = maps.create()
		relic_events = relic_events and _has_good_relic_events(run)
		good = good and run.stops[0].all(func(kind: String) -> bool: return kind in maps.RACE_KINDS) and run.stops.size() == 8 and run.stops[7] == ["rest", "rest", "rest"]
		for row: Array in run.stops.slice(0, 7):
			for stat: String in maps.RACE_KINDS:
				good = good and row.count(stat) < 2
		for row in 8:
			for lane in 3:
				good = good and run.ways.any(func(way: Array) -> bool: return way[0] == Vector2i(lane, row)) and run.ways.any(func(way: Array) -> bool: return way[1] == Vector2i(lane, row))
		var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
		saved = saved and again != null and JSON.stringify(again.to_save()) == JSON.stringify(run.to_save())
	_check("300 random maps follow the rules, every stop can be reached and left", good)
	_check("every path has 1 relic event, not all in the same row", relic_events)
	_check("a map is saved and loaded without changes", saved)
	# Short maps from an old version: with 5 rows.
	for i in 60:
		var rules: Dictionary = _rules.data.map
		rules.rows = 5
		var short: Object = maps.create()
		rules.rows = 8
		for k in i % 6:
			short.complete(short.open_stops().pick_random())
		var old: Dictionary = JSON.parse_string(JSON.stringify(short.to_save()))
		var run: Object = maps.from_save(old)
		longer = longer and run != null and run.place == short.place and run.cleared == short.cleared and run.lives == short.lives
		if i % 6 == 5:
			longer = longer and run.rows == 5 and run.open_stops() == [run.boss()]
			continue
		longer = longer and run.has_changed and run.rows == 8 and run.stops.slice(0, 4) == short.stops.slice(0, 4) and run.stops[7] == ["rest", "rest", "rest"] and run.stops.slice(4, 7).all(func(row: Array) -> bool: return "rest" not in row)
		for row in range(1, 8):
			for lane in 3:
				longer = longer and run.ways.any(func(way: Array) -> bool: return way[1] == Vector2i(lane, row)) and run.ways.any(func(way: Array) -> bool: return way[0] == Vector2i(lane, row))
				longer = longer and (not run.is_race(Vector2i(lane, row)) or run.track(Vector2i(lane, row)).size() == 6)
		for step in 9 - run.cleared.size():
			run.complete(run.open_stops().pick_random())
		longer = longer and run.place == run.boss()
	_check("a short map from before gets 3 more rows and keeps everything done", longer)
	_check("a long map from before loses 1 row that was not reached, and nothing else", _shrinks_long_maps(maps))
	var bad := true
	var whole: Dictionary = maps.create().to_save()
	for broken: Variant in [null, 5, {}, {"stops": 1}, whole.merged({"stops": [["run"]]}, true), whole.merged({"ways": [[1, 2]]}, true), whole.merged({"ways": []}, true),
			whole.merged({"place": [7, 7]}, true), whole.merged({"shifts": [1, 2, 3, 4, 5]}, true)]:
		bad = bad and maps.from_save(broken) == null
	_check("a damaged map is replaced by a new one", bad and maps.from_save(whole.merged({"relics": ["nothing", "swift", "swift"]}, true)).relics == ["swift"])


## Maps from the last version: with 9 rows.
func _shrinks_long_maps(maps: GDScript) -> bool:
	var good := true
	for i in 200:
		var rules: Dictionary = _rules.data.map
		rules.rows = 9
		var long: Object = maps.create(null, 1 + i % 4)
		rules.rows = 8
		for k in i % 10:
			long.complete(long.open_stops().pick_random())
		var run: Object = maps.from_save(JSON.parse_string(JSON.stringify(long.to_save())))
		if run == null:
			return false
		var done: int = long.place.y + 1
		good = good and run.place == long.place and run.cleared == long.cleared and run.stops.slice(0, done) == long.stops.slice(0, done) and run.special_track == long.special_track
		var can_shrink := range(maxi(1, done), 8).any(func(row: int) -> bool: return "relic" not in long.stops[row])
		good = good and run.has_changed == can_shrink and run.rows == (8 if can_shrink else 9) and run.stops[-1] == ["rest", "rest", "rest"]
		if not can_shrink:
			good = good and run.stops == long.stops and run.ways == long.ways
		for lane in 3:
			good = good and run.stops.filter(func(row: Array) -> bool: return row[lane] == "relic").size() == 1
			for row in run.rows:
				var stop := Vector2i(lane, row)
				good = good and run.ways.any(func(way: Array) -> bool: return way[1] == stop) and run.ways.any(func(way: Array) -> bool: return way[0] == stop)
				# The track still belongs to its stop.
				good = good and run.is_race(stop) == run.tracks.has(stop) and (not run.is_race(stop) or run.tracks[stop] in long.tracks.values())
		good = good and run.ways.all(func(way: Array) -> bool: return way[1].y == way[0].y + 1)
		var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
		good = good and again != null and JSON.stringify(again.to_save()) == JSON.stringify(run.to_save())
		while not run.is_over():
			run.complete(run.open_stops().pick_random())
		good = good and run.place == run.boss() and run.cleared.size() == run.rows + 1
	return good


func _has_good_relic_events(run: Object) -> bool:
	var rows := []
	for lane in 3:
		var found := range(8).filter(func(row: int) -> bool: return run.stops[row][lane] == "relic")
		if found.size() != 1:
			return false
		rows.append(found[0])
	return rows.min() != rows.max() and rows.min() > 0 and rows.max() < 7


func _check_land() -> void:
	var ways_seen := 0
	var smooth := true
	var fits := true
	for i in 6:
		var land: Node = load("res://scripts/map_land.gd").new(load("res://scripts/map_run.gd").create(null, 1 + ways_seen % 4))
		ways_seen += 1
		root.add_child(land)
		for way: Object in land.ways:
			var last: Vector3 = way.feet(0.0)
			var at := 0.0
			while at < way.length:
				at += 0.1
				var now: Vector3 = way.feet(at)
				smooth = smooth and now.distance_to(last) < 0.45
				last = now
			for part: Object in way.sections:
				var middle: Vector2 = way.spot((part.begin + part.end) / 2.0)
				var ground: float = land.height_at(middle.x, middle.y)
				match part.kind:
					"swim":
						fits = fits and ground < way.WATER - 0.4
					"fly":
						fits = fits and ground < -2.0
					_:
						fits = fits and absf(ground - way.LEVEL) < 0.15
				# The shortest possible parts of a mixed way are 2.3 long.
				fits = fits and part.end - part.begin > 2.2 and land.shore_distance(middle.x, middle.y) > 3.0
			for part in way.sections.size() - 1:
				var bridge: Vector2 = way.spot(way.bridge(part))
				fits = fits and absf(land.height_at(bridge.x, bridge.y) - way.LEVEL) < 0.3
		land.free()
		await process_frame
	_check("the monster moves along every way without jumps", smooth)
	_check("rivers have water, gaps have no floor and paths are flat", fits)


func _check_intro() -> void:
	_game.show_intro = true
	_rebuild_garden()
	await process_frame
	var intro: Node = _garden.intro
	_check("the intro runs first, without a menu", intro != null and intro.time >= 0.0 and not _garden.hud.visible and not intro._start.visible)
	intro.skip()
	for i in 40:
		await process_frame
	_check("three eggs with different colours hatch, then Start appears", intro._monsters.size() == 3 and intro._start.visible)
	intro._start.pressed.emit()
	for i in 12:
		await process_frame
	_check("Start leads into the garden", _garden.intro == null and _garden.hud.visible and root.get_camera_3d() == _garden.rig.camera and not _game.show_intro)


func _check_tracks() -> void:
	var fits := true
	for i in 30:
		var run = load("res://scripts/map_run.gd").create()
		for row in run.rows:
			for lane in run.lanes:
				var stop := Vector2i(lane, row)
				if run.is_race(stop):
					var parts: Array = run.track(stop)
					fits = fits and parts.size() == 6 and parts[0] == run.kind(stop) and parts.count(run.kind(stop)) == 4
		fits = fits and run.track(run.boss()).size() == 8 and run.special_track.size() == 8
		var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_save()))
		var loaded = load("res://scripts/map_run.gd").from_save(saved)
		fits = fits and loaded != null and loaded.tracks == run.tracks and loaded.special_track == run.special_track
		saved.erase("tracks")
		saved.erase("special_track")
		loaded = load("res://scripts/map_run.gd").from_save(saved)
		fits = fits and loaded != null and loaded.tracks.size() == run.tracks.size() and loaded.special_track.size() == 8
	_check("races have 4 parts of their stat and 2 others, saved with the map, also for older saves", fits)
	_check("saved maps with the long tracks from before get short ones and keep everything else", _shortens_old_tracks())


## Until Phase 4f every race had 10 parts, on every island.
func _shortens_old_tracks() -> bool:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	for i in 40:
		var world := 1 + i % 4
		var run: Object = maps.create(null, world)
		for k in i % 9:
			run.complete(run.open_stops().pick_random())
		var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_save()))
		var old: Dictionary = saved.duplicate(true)
		for entry: Array in old.tracks:
			while entry[2].size() < 10:
				entry[2].append("run")
		var loaded: Object = maps.from_save(old)
		good = good and loaded != null and loaded.has_changed and loaded.tracks.size() == run.tracks.size()
		good = good and loaded.tracks.values().all(func(parts: Array) -> bool: return parts.size() == [6, 7, 8, 9][world - 1])
		good = good and loaded.track(loaded.boss()).size() == 8 and loaded.special_track == run.special_track
		var now: Dictionary = JSON.parse_string(JSON.stringify(loaded.to_save()))
		good = good and not maps.from_save(now).has_changed
		now.erase("tracks")
		saved.erase("tracks")
		good = good and now == saved
	return good


func _new_race(relics: Array[String], stats: float, main := "run", parts: Array[String] = []) -> RefCounted:
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	for stat in ["run", "climb", "swim", "fly"]:
		monster.stats[stat] = stats
	if parts.is_empty():
		for i in 10:
			parts.append(main)
	return load("res://scripts/race_sim.gd").new(parts, monster, relics, main, 0)


## Runs a race without pictures. Returns the place of the player.
func _finish_race(sim: RefCounted, plays: bool) -> int:
	for i in 40000:
		if sim.is_over():
			break
		if plays:
			sim.dash()
		sim.step(0.02, plays)
	return sim.rank(sim.player)


func _check_relic_percent() -> void:
	var good := true
	# [own stat, green: +3 or 10%, blue: +6 or 15%, crest: +6 or 10%]
	for row: Array in [[1.0, 3.0, 6.0, 6.0], [30.0, 3.0, 6.0, 6.0], [50.0, 5.0, 7.5, 6.0], [100.0, 10.0, 15.0, 10.0]]:
		for pair: Array in [["swift", "wind", "run"], ["grapple", "pick", "climb"], ["flipper", "trident", "swim"], ["feather", "hawk", "fly"]]:
			for i in 2:
				var one: Array[String] = [pair[i]]
				var sim := _new_race(one, row[0])
				for stat: String in ["run", "climb", "swim", "fly"]:
					good = good and is_equal_approx(sim.stat_value(stat) - _new_race([] as Array[String], row[0]).stat_value(stat), row[1 + i] if stat == pair[2] else 0.0)
		var crest: Array[String] = ["crest", "flipper"]
		var both := _new_race(crest, row[0])
		good = good and is_equal_approx(both.effects.fly, row[3]) and is_equal_approx(both.effects.swim, row[1] + row[3])
	_check("stat relics give their fixed amount or their percentage, whichever is higher", good)
	# The map shows the same bonus as the race uses.
	var before: Object = _game.run
	var swim: float = _game.selected.stats.swim
	_game.run = load("res://scripts/map_run.gd").create()
	_game.run.relics.assign(["trident", "lungs"])
	_game.selected.stats.swim = 80.0
	_check("the map shows the percentage too", is_equal_approx(_game.relic_bonus("swim"), 12.0) and _game.relic_bonus("run") == 0.0 and _game.relic_bonus("stamina") == 0.0)
	_game.selected.stats.swim = swim
	_game.run = before


## Only the monster that started a run owns it, also in saves from before.
func _check_run_owner() -> void:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var data: GDScript = load("res://scripts/monster_data.gd")
	var monster = data.hatch("basic")
	var other = data.hatch("basic")
	var run: Object = maps.create()
	var good: bool = run.take(monster) and not run.take(monster) and not run.take(other)
	run = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
	_check("a run belongs to the monster that started it, also after a restart", good and run.belongs_to(monster) and not run.belongs_to(other) and not run.to_save().has("rival_stats"))
	var saved: Dictionary = run.to_save()
	saved.erase("racers")
	var stats := {"run": 50.0, "climb": 50.0, "swim": 50.0, "fly": 50.0}
	saved.rival_stats = {str(monster.seed_number): stats}
	var old: Object = maps.from_save(JSON.parse_string(JSON.stringify(saved)))
	good = old.racers == run.racers and not old.take(other)
	saved.rival_stats[str(other.seed_number)] = stats
	old = maps.from_save(JSON.parse_string(JSON.stringify(saved)))
	_check("a run of Phase 3t to 3z keeps its monster, with several the one that opens it takes it", good and old.belongs_to(monster) and old.take(other) and not old.belongs_to(monster))
	_check("a new map belongs to nobody, damaged or missing owners are ignored", maps.create(run, 2).racers.is_empty()
		and maps.from_save(run.to_save().merged({"racers": [5, null, "x"]}, true)).racers.is_empty()
		and maps.from_save(run.to_save().merged({"racers": null}, true)).racers.is_empty())


## The rivals fit the permanent stats of the monster right before the race.
func _check_rival_strength() -> void:
	var sims: GDScript = load("res://scripts/race_sim.gd")
	var worlds: Array = _rules.worlds
	var even := func(value: float) -> Dictionary: return {"run": value, "climb": value, "swim": value, "fly": value, "stamina": 7.0}
	var all: Array[String] = ["run", "climb", "swim", "fly"]
	var good := true
	# Even stats, World 1: [stat, reference], with 0.15 * (stat - 1) / (stat + 19) off.
	for row: Array in [[1.0, 1.0], [21.0, 19.425], [100.0, 87.521]]:
		good = good and absf(sims.reference_dna(even.call(row[0]), all, worlds[0]) - row[1]) < 0.001
	_check("strong monsters get a small advantage, never more than 15%", good and sims.reference_dna(even.call(1e6), all, worlds[0]) >= 850000.0)
	# Average 25. Three parts run and one swim: 0.75 * 31 + 0.25 * 23 = 29, so 0.6 * 25 + 0.4 * 29 = 26.6.
	var uneven := {"run": 31.0, "climb": 23.0, "swim": 23.0, "fly": 23.0, "stamina": 7.0}
	var mix: Array[String] = ["run", "swim", "run", "run"]
	_check("the stats of the track count 40%, by their number of parts", is_equal_approx(sims.reference_dna(uneven, mix, worlds[0]), 26.6 * (1.0 - 0.15 * 24.0 / 44.0)))
	# The other three have 25 on average, so 80 counts as 37.5. That makes an average of 28.125.
	var special := {"run": 80.0, "climb": 20.0, "swim": 25.0, "fly": 30.0, "stamina": 7.0}
	_check("one strong stat counts only up to 1.5 times the other three", is_equal_approx(sims.reference_dna(special, all, worlds[0]), 28.125 * (1.0 - 0.15 * 27.125 / 47.125))
		and is_equal_approx(sims.reference_dna(special.merged({"run": 200.0}, true), mix, worlds[0]), sims.reference_dna(special, mix, worlds[0])) and special.run == 80.0)
	good = true
	for i in 4:
		good = good and sims.reference_dna(even.call(1.0), all, worlds[i]) == [1.0, 5.0, 12.0, 25.0][i] and sims.reference_dna(even.call(100.0), all, worlds[i]) > 87.0
	_check("every world has its minimum, and it changes nothing for stronger monsters", good)

	# Whole races: average strength of all rivals, compared with reference x world x race.
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	monster.stats = even.call(30.0)
	var none: Array[String] = []
	var strength := func(relics: Array[String], main: String, row: int, world: int) -> float:
		var sum := 0.0
		for i in 60:
			for racer: RefCounted in sims.new(all, monster, relics, main, row, "normal", world).racers.slice(1):
				for stat in all:
					sum += pow((racer.base[stat] - 2.0) / 1.1, 2.0) / 1200.0
		return sum
	good = true
	for world in [1, 2, 3, 4]:
		var base: float = sims.reference_dna(monster.stats, all, worlds[world - 1]) * [1.0, 1.1, 1.22, 1.35][world - 1]
		good = good and absf(strength.call(none, "boss", 8, world) / (base * (1.0 if world == 4 else 1.08)) - 1.0) < 0.02
		good = good and absf(strength.call(none, "run+climb+swim+fly", 5, world) / (base * 1.08 * (0.84 + 0.017 * 5)) - 1.0) < 0.02
	_check("races and bosses use reference x world x race, the last boss is a bit weaker", good)
	var before: float = strength.call(none, "boss", 8, 1)
	var bonuses: Array[String] = ["crest", "wind", "trident"]
	monster.align = 100.0
	monster.equip = {"ears": _rules.hidden_animals[0]}
	# With 30 everywhere: relics 12 run, 6 climb, 12 swim, 6 fly, the soul 0.3 each, angelic 3 swim and fly.
	var added := {"run": 12.3, "climb": 6.3, "swim": 15.3, "fly": 9.3}
	var bonus_race: RefCounted = sims.new(all, monster, bonuses, "boss", 8)
	_check("rivals get half of what relics, worn parts and alignment add, in the same stat", all.all(func(stat: String) -> bool:
		return is_equal_approx(bonus_race.stat_value(stat), 30.0 + added[stat]) and is_equal_approx(bonus_race.rival_bonus(stat), added[stat] / 2.0)))
	good = true
	for stat in all:
		var sum := 0.0
		for i in 80:
			for racer: RefCounted in sims.new(all, monster, bonuses, "boss", 8).racers.slice(1):
				sum += pow((racer.base[stat] - 2.0) / 1.1, 2.0) / 400.0
		good = good and absf(sum / ((sims.reference_dna(monster.stats, all, worlds[0]) + added[stat] / 2.0) * 1.08) - 1.0) < 0.03
	_check("the rivals of a race are that much stronger", good)
	var with_bonus: RefCounted = sims.new(all, monster, bonuses, "special", 0).racers[1]
	_check("the Special Boss gets half of the bonuses too", all.filter(func(stat: String) -> bool: return is_equal_approx(with_bonus.data.stats[stat], 27.0 + added[stat] / 2.0)).size() == 3)
	var scroll: Array[String] = ["shadow", "wind"]
	var scroll_race: RefCounted = sims.new(all, monster, scroll, "boss", 8)
	_check("with the Shadow Scroll the climb bonus of the rivals follows the run bonus", is_equal_approx(scroll_race.rival_bonus("climb"), 3.15) and is_equal_approx(scroll_race.rival_bonus("run"), 3.15))
	_check("the minimum of a world holds a small bonus in it", sims.reference_dna(even.call(1.0), all, worlds[3], 5.0) == 25.0 and sims.reference_dna(even.call(1.0), all, worlds[0], 5.0) == 6.0)
	monster.align = 0.0
	monster.equip = {}
	monster.stats = even.call(60.0)
	var expected: float = sims.reference_dna(even.call(60.0), all, worlds[0]) / sims.reference_dna(even.call(30.0), all, worlds[0])
	_check("training makes the next rivals stronger at once", absf(strength.call(none, "boss", 8, 1) / before / expected - 1.0) < 0.03)
	var champion: RefCounted = sims.new(all, monster, none, "special", 0).racers[1]
	_check("the Special Boss copies the stats of now, without a minimum", all.filter(func(stat: String) -> bool: return is_equal_approx(champion.data.stats[stat], 54.0)).size() == 3)


func _check_boss_rules() -> void:
	var none: Array[String] = []
	var parts: Array[String] = ["run", "run", "climb", "climb", "swim", "swim", "fly", "fly"]
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	for stat: String in ["run", "climb", "swim", "fly"]:
		monster.stats[stat] = 40.0
	monster.stats.climb = 20.0
	var last := 0.0
	var harder := true
	for difficulty: String in ["normal", "hard", "vhard", "extreme"]:
		var speed := 0.0
		for i in 30:
			var sim = load("res://scripts/race_sim.gd").new(parts, monster, none, "boss", 9, difficulty)
			var animals := {}
			for racer: RefCounted in sim.racers.slice(1):
				animals[racer.data.equip.values()[0]] = true
				harder = harder and racer.data.equip.values().all(func(animal: String) -> bool: return animal == racer.data.equip.values()[0])
				for stat: String in racer.base:
					speed += racer.base[stat]
			harder = harder and animals.size() == 5 and sim.racers.size() == 6 and sim.racers[1].data.name == "Rex"
		harder = harder and speed > last
		last = speed
	_check("boss rivals wear 5 different full costumes and get faster with every difficulty", harder)
	var fair := true
	var sides := {}
	for i in 40:
		var sim = load("res://scripts/race_sim.gd").new(parts, monster, none, "special", 0)
		var champion: RefCounted = sim.racers[1]
		sides[signf(champion.data.align)] = true
		fair = fair and sim.racers.size() == 2 and is_equal_approx(champion.data.stats.run, 36.0) and is_equal_approx(champion.data.stats.climb, 28.0) and champion.data.equip.size() >= 5 and absf(champion.data.align) == 96.0
		fair = fair and is_equal_approx(champion.base.climb, 2.0 + 1.1 * sqrt(28.0))
	var sim = load("res://scripts/race_sim.gd").new(parts, monster, none, "boss", 9, "normal")
	var used := {}
	for i in 1500:
		sim.step(0.02, false)
		for racer: RefCounted in sim.racers.slice(1):
			used[racer] = used.get(racer, 0.0) + (0.02 if racer.is_using_nitro else 0.0)
	_check("Rex and the other boss rivals have 3 seconds of nitro", absf(used[sim.racers[1]] - 3.0) < 0.1 and absf(used[sim.racers[2]] - 3.0) < 0.1)
	sim = load("res://scripts/race_sim.gd").new(parts, monster, none, "run", 0)
	var rival: RefCounted = sim.racers[1]
	var chases: Array[bool] = []
	for gap: float in [0.09, 0.11, 0.08, 0.06, 0.04, 0.08, -0.4]:
		rival.nitro_from = 99.0
		sim.player.distance = sim.track.length * 0.5
		rival.distance = sim.player.distance - gap * sim.track.length
		sim.step(0.001, false)
		chases.append(rival.is_using_nitro)
	_check("a rival 10% behind gets nitro until it is 5% behind", chases == [false, true, true, true, false, false, false])
	sim = load("res://scripts/race_sim.gd").new(parts, monster, none, "run", 0, "normal", 4)
	rival = sim.racers[1]
	chases.clear()
	for gap: float in [0.11, 0.19, 0.21, 0.15, 0.11, 0.09, 0.15]:
		rival.nitro_from = 99.0
		sim.player.distance = sim.track.length * 0.5
		rival.distance = sim.player.distance - gap * sim.track.length
		sim.step(0.001, false)
		chases.append(rival.is_using_nitro)
	_check("on Moon Island only from 20% until 10%", chases == [false, false, true, true, true, false, false])
	var short := true
	for world in [1, 2, 3, 4]:
		for kind: String in ["run", "boss", "special"]:
			for racer: RefCounted in load("res://scripts/race_sim.gd").new(parts, monster, none, kind, 0, "normal", world).racers.slice(1):
				short = short and racer.nitro_seconds == 3
	_check("every rival on every island has 3 seconds of nitro", short)
	_check("the Special Boss is alone, has 90% of the stats and 10 more in the weakest", fair and sides.size() == 2)


func _check_volcano_rules() -> void:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	var fair := true
	for i in 200:
		var run: Object = maps.create(null, 2)
		good = good and _has_good_relic_events(run) and run.stops[7] == ["rest", "rest", "rest"]
		for row in 7:
			var pairs: Array = run.stops[row].filter(func(kind: String) -> bool: return kind in maps.PAIRS)
			for lane in 3:
				var kind: String = run.stops[row][lane]
				if kind in ["chest", "relic"]:
					continue
				good = good and pairs.count(kind) == 1 and (row == 0 or run.stops[row - 1][lane] != kind)
				var parts: Array = run.track(Vector2i(lane, row))
				var both: Array = maps.stats_of(kind)
				fair = fair and parts.size() == 7 and parts[0] in both and parts.count(both[0]) + parts.count(both[1]) >= 6 and parts.count(both[0]) >= 3 and parts.count(both[1]) >= 3
		var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
		good = good and again != null and again.world == 2 and JSON.stringify(again.to_save()) == JSON.stringify(run.to_save())
	_check("Volcano Island has races for two stats, never the same twice in a row or line", good)
	_check("a mixed race has 6 parts of its two stats and 1 random part", fair)

	var none: Array[String] = []
	var track: Array[String] = ["run", "run", "climb", "climb", "swim", "swim", "fly", "fly"]
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	for stat: String in ["run", "climb", "swim", "fly"]:
		monster.stats[stat] = 40.0
	monster.stats.climb = 20.0
	monster.stats.fly = 30.0
	var speeds := [0.0, 0.0]
	var dressed := true
	for i in 60:
		for world in [1, 2]:
			var sim = load("res://scripts/race_sim.gd").new(track, monster, none, "boss", 9, "normal", world)
			for racer: RefCounted in sim.racers.slice(1):
				speeds[world - 1] += (racer.base.run - 2.0) * (racer.base.run - 2.0)
			var needs: Array = sim.racers.slice(1).map(func(racer: RefCounted) -> int: return _rules.animals_to_wear[racer.data.equip.values()[0]].needs.size())
			needs.sort()
			dressed = dressed and needs == ([1, 1, 1, 1, 2] if world == 1 else [2, 2, 2, 2, 3])
	_check("Volcano Island rivals are 10% stronger and have other costumes", dressed and absf(speeds[1] / speeds[0] - 1.1) < 0.04)
	var eggs := {}
	var copied := true
	for i in 80:
		var sim = load("res://scripts/race_sim.gd").new(track, monster, none, "special", 0, "normal", 2)
		var champion: RefCounted = sim.racers[1]
		eggs[champion.egg] = true
		copied = copied and is_equal_approx(champion.data.stats.run, 38.0) and is_equal_approx(champion.data.stats.climb, 29.0) and is_equal_approx(champion.data.stats.fly, 38.5) and (champion.data.beast_level > 0) == (champion.egg == "basic")
	_check("its Special Boss has 95% of the stats and 10 more in the two weakest, or is a Beast or King", copied and eggs.size() == 3)


func _check_canyon_rules() -> void:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	var fair := true
	var seen := {}
	for i in 200:
		var run: Object = maps.create(null, 3)
		good = good and _has_good_relic_events(run)
		for row in 7:
			for lane in 3:
				var kind: String = run.stops[row][lane]
				if kind in ["chest", "relic"]:
					continue
				seen[kind] = true
				good = good and kind in maps.TRIPLES and run.stops[row].count(kind) == 1 and (row == 0 or run.stops[row - 1][lane] != kind)
				var parts: Array = run.track(Vector2i(lane, row))
				fair = fair and parts.size() == 8 and parts[0] in maps.stats_of(kind) and maps.stats_of(kind).all(func(stat: String) -> bool: return parts.count(stat) in [2, 3])
		var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
		good = good and again != null and again.world == 3 and JSON.stringify(again.to_save()) == JSON.stringify(run.to_save())
	_check("Canyon Island has races for three stats, never the same twice in a row or line", good and seen.size() == 4)
	_check("such a race has 2 or 3 parts of every stat and 1 random part", fair)
	var none: Array[String] = []
	var track: Array[String] = ["run", "run", "climb", "climb", "swim", "swim", "fly", "fly"]
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	for stat: String in ["run", "climb", "swim", "fly"]:
		monster.stats[stat] = 40.0
	monster.stats.climb = 50.0
	var dressed := true
	for i in 30:
		var sim = load("res://scripts/race_sim.gd").new(track, monster, none, "boss", 9, "normal", 3)
		var needs: Array = sim.racers.slice(1).map(func(racer: RefCounted) -> int: return _rules.animals_to_wear[racer.data.equip.values()[0]].needs.size())
		needs.sort()
		dressed = dressed and needs == [2, 3, 3, 3, 3]
	_check("Canyon Island rivals have the big costumes", dressed)
	var champion: RefCounted = load("res://scripts/race_sim.gd").new(track, monster, none, "special", 0, "normal", 3).racers[1]
	_check("its Special Boss is a neutral dragon with all stats and 10 more in the three weakest", champion.egg == "basic" and champion.data.align == 0.0 and champion.data.equip.values().all(func(id: String) -> bool: return id == "dragon")
		and champion.data.equip.size() >= 5 and is_equal_approx(champion.data.stats.climb, 50.0) and is_equal_approx(champion.data.stats.run, 50.0) and is_equal_approx(champion.data.stats.fly, 50.0))


## Canyon Island: a race, a way with three kinds of ground, the boss and the Rock Orb.
func _check_canyon(world: Node) -> void:
	_check("Canyon Island is open now", _game.worlds_open == 3 and world.land.world == 3)
	await _open_race(world, Vector2i(1, 0), "")
	_check("its races need three skills", world.race.sim.track.parts == _game.run.track(Vector2i(1, 0)) and world.race.land.world == 3 and world.land.ways[1].sections.size() == 3)
	world.race.hud.back_wanted.emit()
	await _until_map_free()
	world.finish_race(Vector2i(1, 0), true, "normal")
	await _until_map_free()
	_check("the monster walks a way with three kinds of ground", _at_stop(world, Vector2i(1, 0)))
	while _game.run.place.y < _game.run.rows - 1:
		_game.run.complete(_game.run.open_stops()[0])
	world._build()
	await _until_map_free()
	world.finish_race(_game.run.boss(), true, "normal")
	await _until_map_free()
	_check("its boss gives the Rock Orb and the portal leads to Moon Island", _count_treasure("rockorb") == 1 and _game.run.world == 4 and _game.worlds_open == 4 and "canyon" in _game.first_wins)
	var before: Dictionary = _game.selected.stats.duplicate()
	_game.fruits.rockorb_climb = 1
	_game.take_fruit("rockorb_climb")
	_game.give_fruit(_game.selected, "rockorb_climb")
	_check("the brown Rock Orb gives 10 climbing and nothing else", is_equal_approx(_game.selected.stats.climb, before.climb + 10.0) and _game.selected.stats.run == before.run and _game.selected.stats.fly == before.fly and _game.fruits.rockorb_climb == 0)


func _check_moon_rules() -> void:
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	for i in 100:
		var run: Object = maps.create(null, 4)
		good = good and _has_good_relic_events(run)
		for row in 7:
			for lane in 3:
				var kind: String = run.stops[row][lane]
				if kind in ["chest", "relic"]:
					continue
				var parts: Array = run.track(Vector2i(lane, row))
				good = good and kind == "run+climb+swim+fly" and parts.size() == 9 and ["run", "climb", "swim", "fly"].all(func(stat: String) -> bool: return parts.count(stat) in [2, 3])
		var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(run.to_save())))
		good = good and again != null and again.world == 4 and JSON.stringify(again.to_save()) == JSON.stringify(run.to_save())
	_check("every race on Moon Island has 2 or 3 parts of all four stats", good)
	var none: Array[String] = []
	var track: Array[String] = ["run", "run", "climb", "climb", "swim", "swim", "fly", "fly"]
	var monster = load("res://scripts/monster_data.gd").hatch("basic")
	var dressed := true
	for i in 30:
		var sim = load("res://scripts/race_sim.gd").new(track, monster, none, "boss", 9, "normal", 4)
		var worn: Array = sim.racers.slice(1).map(func(racer: RefCounted) -> String: return racer.data.equip.values()[0])
		dressed = dressed and worn[0] == "dragon" and worn.count("dragon") == 1 and worn.slice(1).all(func(id: String) -> bool: return _rules.animals_to_wear[id].needs.size() == 3)
	_check("on Moon Island Rex is the dragon", dressed)
	var champion: RefCounted = load("res://scripts/race_sim.gd").new(track, monster, none, "special", 0, "normal", 4).racers[1]
	_check("its Special Boss is a Beast or a King with 10 more in all four", champion.data.beast_level > 0 and ["run", "climb", "swim", "fly"].all(func(stat: String) -> bool: return is_equal_approx(champion.data.stats[stat], monster.stats[stat] + 10.0)))


## Moon Island: a race, the boss, the Moon Orb and the ending on the dragon.
func _check_moon(world: Node) -> void:
	await _open_race(world, Vector2i(1, 0), "")
	_check("Moon Island races need all four skills", world.land.world == 4 and world.race.land.world == 4 and world.land.ways[1].sections.size() == 4)
	world.race.hud.back_wanted.emit()
	await _until_map_free()
	world.finish_race(Vector2i(1, 0), true, "normal")
	await _until_map_free()
	_check("the monster walks a way with four kinds of ground", _at_stop(world, Vector2i(1, 0)))
	while _game.run.place.y < _game.run.rows - 1:
		_game.run.complete(_game.run.open_stops()[0])
	world._build()
	await _until_map_free()
	world.finish_race(_game.run.boss(), true, "normal")
	await _watch_ending("the last boss")
	_check("its boss gives the Moon Orb, and the map begins again at Noob Island", _game.fruits.get("moonorb", 0) == 1 and "moon" in _game.first_wins
		and _game.run.world == 1 and _game.run.lives == 3 and _game.run.relics.is_empty() and _game.worlds_open == 4)
	var before: Dictionary = _game.selected.stats.duplicate()
	_game.take_fruit("moonorb")
	_game.give_fruit(_game.selected, "moonorb")
	_check("the Moon Orb gives 10 in all four stats", ["run", "climb", "swim", "fly"].all(func(stat: String) -> bool: return is_equal_approx(_game.selected.stats[stat], before[stat] + 10.0)))
	var own: Object = _game.run
	_garden.watch_ending()
	await _watch_ending("the Test window")
	_check("watching the ending there changes nothing", _game.run == own and _game.fruits.moonorb == 0)
	# Whoever closes the game during the ending starts at Noob Island too.
	_game.run = load("res://scripts/map_run.gd").create(null, 4)
	_game.run.complete(_game.run.boss())
	_game.open_map()
	_check("a won last map starts over at Noob Island", _game.run.world == 1 and not _game.run.is_over())
	_garden.open_map()
	await _until_map_free()


## Presses every button until the monster is home again.
func _watch_ending(from: String) -> void:
	var seen := false
	var title := false
	for i in 1200:
		await process_frame
		if not _garden.world:
			break
		var world: Node = _garden.world
		if world.ending:
			seen = true
			world.ending.skip()
			title = title or world.ending._title != null
			if world.ending._end.visible:
				world.ending.leave()
		elif world.hud._window:
			for button: Button in world.hud._window.find_children("*", "Button", true, false):
				button.pressed.emit()
				break
	_check("after %s the dragon flies the monster home to the garden" % from, seen and title and _garden.world == null and _garden.island.visible and _garden.hud.visible)


## Volcano Island from the choice of the island to the Fire Orb.
func _check_volcano(world: Node) -> void:
	# Without the cheats there is no choice, only a fresh start.
	_game.run.relics.assign(["swift"])
	_game.run.world = 2
	world.hud._ask_restart()
	var all: Array = world.hud._window.find_children("*", "Button", true, false)
	var is_simple := all.size() == 2
	all[1].pressed.emit()
	await _until_map_free()
	_check("Restart world always starts fresh at Noob Island", is_simple and _game.run.world == 1 and world.land.world == 1 and _game.run.lives == 3 and _game.run.relics.is_empty() and _game.run.cleared.is_empty())
	_game.cheats = true
	world.hud._ask_restart()
	_game.cheats = false
	var buttons: Array = world.hud._window.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return "Vol" in button.text or "Vulkan" in button.text)
	_check("with the testing cheats Restart world offers Volcano Island after the first boss", buttons.size() == 1 and not buttons[0].disabled)
	buttons[0].pressed.emit()
	await _until_map_free()
	_check("Volcano Island is there", _game.run.world == 2 and _game.run.place == Vector2i(1, -1) and world.land.world == 2 and _game.run.lives == 3)
	await _open_race(world, Vector2i(1, 0), "")
	_check("its races are mixed", world.race.sim.track.parts == _game.run.track(Vector2i(1, 0)) and world.race.land.world == 2)
	world.race.hud.back_wanted.emit()
	await _until_map_free()
	world.finish_race(Vector2i(1, 0), true, "normal")
	await _until_map_free()
	_check("the monster walks a way with two kinds of ground", _at_stop(world, Vector2i(1, 0)))
	while _game.run.place.y < _game.run.rows - 1:
		_game.run.complete(_game.run.open_stops()[0])
	world._build()
	await _until_map_free()
	var run_stat: float = _game.selected.stats.run
	world.finish_race(_game.run.boss(), true, "normal")
	await _until_map_free()
	_check("its boss gives the Fire Orb and the portal leads to Canyon Island", _game.fruits.get("fireorb", 0) == 1 and _game.run.world == 3 and "volcano" in _game.first_wins)
	var fly: float = _game.selected.stats.fly
	_game.take_fruit("fireorb")
	_game.give_fruit(_game.selected, "fireorb")
	_check("the Fire Orb gives 5 in all four stats", is_equal_approx(_game.selected.stats.run, run_stat + 5.0) and is_equal_approx(_game.selected.stats.fly, fly + 5.0) and _game.fruits.fireorb == 0)


func _check_race_rules() -> void:
	var none: Array[String] = []
	var sim := _new_race(none, 9.0)
	_check("a race has 5 rivals and 3 seconds of nitro at 1 stamina", sim.racers.size() == 6 and is_equal_approx(sim.nitro, 3.0) and is_equal_approx(sim.dash_cooldown, 6.0))
	_check("everybody starts on the start line", sim.racers.all(func(racer: RefCounted) -> bool: return racer.distance == 0.0))
	sim.step(0.02, false)
	_check("speed is 2 + 1.1 × the root of the stat", is_equal_approx(sim.player.speed, 5.3))
	sim.dash()
	sim.step(0.02, true)
	_check("nitro gives 30% and dash 10%, together 40%", is_equal_approx(sim.player.speed, 5.3 * 1.4) and not sim.can_dash())
	for i in 200:
		sim.step(0.02, true)
	_check("the nitro tank gets empty and stays empty", sim.nitro == 0.0 and is_equal_approx(sim.player.speed, 5.3))
	for i in 100:
		sim.step(0.02, true)
	_check("dash is ready again after 6 seconds", sim.can_dash())

	var good := 0
	var idle := 0
	var over := true
	for i in 60:
		var kind: String = ["run", "climb", "swim", "fly"][i % 4]
		var race := _new_race(none, 12.0, kind)
		good += int(_finish_race(race, true) <= 3)
		over = over and race.is_over() and race.racers.all(func(racer: RefCounted) -> bool: return racer.time > 10.0)
		idle += int(_finish_race(_new_race(none, 12.0, kind), false) <= 3)
	print("   top 3 in %d of 60 races with nitro and dash, %d of 60 without" % [good, idle])
	_check("nitro and dash help to win, and every race ends", over and good > idle and good >= 30)

	var worn: Array[String] = ["lungs", "quick", "crest", "cloud", "shadow"]
	sim = _new_race(worn, 9.0, "climb")
	sim.player.data.stats.run = 19.0
	sim.step(0.02, false)
	_check("relics: nitro +3 s, dash 1 s sooner, +6 stats, climbing with the run stat", is_equal_approx(sim.nitro_max, 6.0) and is_equal_approx(sim.dash_cooldown, 5.0) and is_equal_approx(sim.player.speed, 7.5))
	_check_relic_percent()
	_check_run_owner()
	_check_rival_strength()
	worn = ["cloud", "gust", "thunder"]
	sim = _new_race(worn, 16.0, "fly")
	sim.nitro = 1.0
	sim.dash()
	sim.step(1.0, false)
	_check("relics: faster dash and nitro back while flying, thunder at the start", is_equal_approx(sim.nitro, 1.5) and is_equal_approx(sim.player.speed, (2.0 + 1.1 * sqrt(16.0 * 1.15)) * 1.2))
	worn = ["storm", "beans", "robo"]
	var parts: Array[String] = ["run", "climb"]
	sim = _new_race(worn, 16.0, "run", parts)
	sim.dash()
	_check("relics: every dash slows all rivals", sim.racers.slice(1).all(func(racer: RefCounted) -> bool: return is_equal_approx(racer.slow_until, 2.0)))
	sim.player.distance = 29.9
	for i in 4:
		sim.step(0.02, false)
	_check("relics: dash is ready again at a climbing part", sim.player.part == 1 and sim.can_dash())
	sim.player.distance = 20.0
	for racer in sim.racers.slice(1):
		racer.distance = 0.0
	for i in 250:
		sim.step(0.02, false)
	_check("relics: a gas cloud slows the rivals behind every 5 seconds", sim.racers.slice(1).any(func(racer: RefCounted) -> bool: return racer.slow_until > 5.0))

	var track = load("res://scripts/race_track.gd").new(parts)
	_check("a wall goes straight up", is_equal_approx(track.place(47.0).y, 10.0) and track.is_on_wall(47.0) and is_equal_approx(track.levels[2], 16.0) and is_equal_approx(track.place(60.0).x, 44.0))


## Straight after the first egg: one rival, four parts, and a part of an animal as the prize.
func _check_first_race() -> void:
	# As if the garden was opened with the race still to come.
	_game.first_race = true
	_game.selected.equip.clear()
	_game.save()
	_rebuild_garden()
	while _garden.race == null or _garden.race.hud == null:
		await process_frame
	var race: Node = _garden.race
	var stats: Dictionary = _game.selected.stats.duplicate()
	_check("the first race: 4 parts, one rival with 1 in every stat, no way back", race.sim.track.parts == ["run", "climb", "swim", "fly"] and race.sim.racers.size() == 2
		and race.sim.racers[1].data.stats.run == 1.0 and race.hud._window.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == _rules.text("back")).is_empty()
		and not _garden.hud.visible and _garden.hud._tutorial == null)
	race.hud.close_window()
	race.finished.emit({"rank": 2, "order": race.sim.order()})
	for i in 4:
		await process_frame
	_check("whoever loses it can try again", _game.first_race and _garden.race != null and _garden.race != race and _garden.race.hud.is_window_open())
	race = _garden.race
	race.hud.close_window()
	race.start()
	while race._countdown > 0.5:
		await process_frame
	race.dash()
	race.hud.start_meter.level = 0.1
	_check("a press in the red part is remembered, but nobody runs before GO", race._start_press == "perfect" and race.state == 1 and race.sim.time == 0.0 and race.hud.start_meter.level > 0.8 and race.hud._popup.text == _rules.text("start_perfect"))
	while race.state != 2:
		await process_frame
	await process_frame
	_check("at GO it is a dash of 30%, and dash has to load again", race.sim.player.is_dashing and is_equal_approx(race.sim.player.speed, 3.1 * 1.3) and not race.sim.can_dash() and not race.hud.start_meter.visible)
	while _garden.race != null:
		await process_frame
	while not _garden.hud.is_window_open():
		await process_frame
	var id: String = _game.selected.equip.get("ears", "")
	_check("the winner wears the ears of a hidden animal, the stats stay", not _game.first_race and _rules.hidden_of("rare").has(id) and _game.hidden_souls[id] == 1 and _game.selected.stats == stats and _game.settings.free_chest == "")
	_game.selected.equip.clear()  # the next checks begin without parts
	_game.hidden_souls.clear()
	_check("first victory and perfect start are achieved", _game.can_claim("wins") and _game.can_claim("perfect") and _garden.hud._trophy_count.text == "2")
	_garden.hud._window.find_children("*", "Button", true, false).back().pressed.emit()
	await process_frame
	await process_frame


func _check_start_boost() -> void:
	var sims: GDScript = load("res://scripts/race_sim.gd")
	var presses := [3.2, 2.5, 2.01, 2.0, 1.5, 1.01, 1.0, 0.5, 0.01].map(func(left: float) -> String: return sims.start_press(left))
	_check("start: nothing at 3, a dash at 2, perfect at 1", presses == ["", "", "", "dash", "dash", "dash", "perfect", "perfect", "perfect"])
	var good := is_equal_approx(sims.start_level(3.2), 0.0) and is_equal_approx(sims.start_level(1.0), 0.8) and is_equal_approx(sims.start_level(0.0), 1.0)
	for i in 31:
		good = good and sims.start_level(3.2 - i * 0.1) < sims.start_level(3.1 - i * 0.1)
	_check("start: the bar always goes up, the red part is the top 20%", good)
	var none: Array[String] = []
	for boost: float in [0.0, 0.3]:
		var sim := _new_race(none, 9.0)
		sim.dash(boost)
		sim.step(0.034, false)
		var speed: float = sim.player.speed
		for i in 70:
			sim.step(0.034, false)
		good = good and is_equal_approx(speed, 5.3 * (1.0 + maxf(boost, 0.1))) and is_equal_approx(sim.player.speed, 5.3) and not sim.can_dash()
		while not sim.can_dash():
			sim.step(0.034, false)
		sim.dash()
		sim.step(0.034, false)
		good = good and is_equal_approx(sim.player.speed, 5.3 * 1.1)
	_check("start: 30% or 10% for 2 seconds, later dashes give 10% again", good)
	# The first race can be won without pressing anything.
	var parts: Array[String] = ["run", "climb", "swim", "fly"]
	var monster: Object = load("res://scripts/monster_data.gd").hatch("basic")
	var wins := 0
	var closest := INF
	for i in 200:
		var sim: RefCounted = sims.new(parts, monster, none, "first", 0)
		while not sim.is_over():
			sim.step(0.034, false)
		wins += int(sim.rank(sim.player) == 1)
		closest = minf(closest, sim.racers[1].time - sim.player.time)
	print("      first race without any key: %d of 200 won, closest by %.2f s" % [wins, closest])
	_check("the first race is always won, even without nitro and dash", wins == 200)


func _check_achievements() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var list: Dictionary = _rules.achievements
	var good := list.size() == 15
	for id: String in list:
		good = good and list[id].level in ["easy", "middle", "hard"] and list[id].name.has_all(_rules.LANGUAGES.keys()) and list[id].text.has_all(_rules.LANGUAGES.keys()) and ResourceLoader.exists("res://assets/icons/%s.png" % list[id].icon)
	_check("15 achievements with a picture and texts in all languages", good)
	_game.progress = {}
	_game.claimed.clear()
	var news := []
	var listen := func(id: String) -> void: news.append(id)
	_game.achieved.connect(listen)
	var monster: Object = _game.selected
	monster.love = 39.0
	monster.equip.clear()
	_game._done()
	_check("39 love is not enough", not _game.is_achieved("friends") and _game.achievement_count("friends") >= 0)
	monster.love = 40.0
	_game._done()
	monster.love = 0.0
	_game._done()
	_check("40 love finishes it, once and for good", news.count("friends") == 1 and _game.is_achieved("friends"))
	var coins: int = _game.coins
	good = _game.claim("friends") == 10 and _game.claim("friends") == 0 and _game.claim("moon") == 0 and _game.coins == coins + 10
	_check("pressing it gives 10 coins, only once, and nothing for unfinished ones", good)
	for i in 10:
		_game.count_perfect_start()
	_check("10 perfect starts give a medium one with 25 coins", _game.claim("starter") == 25 and news.count("perfect") == 1)
	var run: Object = _game.run
	_game.run = load("res://scripts/map_run.gd").create()
	_game.run.take(monster)
	for stat: String in ["run", "climb", "swim", "fly"]:
		_game.run.stops[0][0] = stat
		_game.win_race(Vector2i(0, 0), 1 if stat != "fly" else 2)
	good = _game.achievement_count("allround") == 3
	_game.win_race(Vector2i(0, 0), 1)
	good = good and _game.is_achieved("allround") and not _game.is_achieved("noob")
	_game.win_race(_game.run.boss(), 3, "extreme")
	good = good and ["noob", "extreme", "untouched"].all(_game.is_achieved) and _game.claim("extreme") == 50
	_check("races and bosses count", good)
	_game.achieved.disconnect(listen)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var progress := JSON.stringify(_game.progress)
	var claimed: Array = _game.claimed.duplicate()
	_game.start()
	_check("they are saved", JSON.stringify(_game.progress) == progress and _game.claimed == claimed)
	saved.erase("achievements")
	saved.settings.free_chest = "used"
	saved.first_wins = ["noob"]
	_game._empty()
	_game._use(saved)
	_check("an older save gets those it can prove, ready to collect", _game.can_claim("wins") and _game.can_claim("noob") and not _game.is_achieved("special") and _game._just_achieved.is_empty())
	saved.achievements = {"progress": {"love": "x", "skills": [1, "run", "bad"], "perfect": -4}, "claimed": ["moon", 3]}
	_game._empty()
	_check("damaged achievements do no harm", _game._use(saved) and _game.progress.skills == ["run"] and _game.claimed.is_empty())
	_write(SAVE, before)
	_game.start()
	_rebuild_garden()
	# The window, pressed like a player does.
	_game.progress.perfect = 1
	_game.claimed.clear()
	coins = _game.coins
	_garden.hud._open_achievements()
	_garden.hud._window.find_child("collect_perfect", true, false).pressed.emit()
	_check("a press on the golden card in the window pays", _game.coins == coins + 10 and "perfect" in _game.claimed)
	_garden.hud.close_window()


func _check_shop_rules() -> void:
	var before := FileAccess.get_file_as_string(SAVE)
	var maps: GDScript = load("res://scripts/map_run.gd")
	var good := true
	var saves := true
	for turn in 300:
		_game.run = maps.create()
		var ids: Array = _rules.relics.keys()
		ids.shuffle()
		_game.run.relics.assign(ids.slice(0, turn % 19))
		var stop := Vector2i(turn % 3, 7)
		_game.run.shop = {}
		good = good and not _game.can_visit_shop()
		_game.run.complete(stop)
		_game.run.shop = _game._roll_shop()
		var shop: Dictionary = _game.run.shop
		var new: Array = shop.swaps.map(func(swap: Dictionary) -> String: return swap["get"])
		good = good and shop.swaps.size() <= mini(4, turn % 19) and (turn % 19 > 4 or turn % 19 == 0 or shop.swaps.size() == turn % 19 or turn % 19 > 2)
		for swap: Dictionary in shop.swaps:
			good = good and swap["get"] not in _game.run.relics and _rules.relics[swap["get"]].rarity == _rules.relics[swap.give].rarity and new.count(swap["get"]) == 1
		if turn % 30 == 0:
			var again: Object = maps.from_save(JSON.parse_string(JSON.stringify(_game.run.to_save())))
			saves = saves and JSON.stringify(again.to_save()) == JSON.stringify(_game.run.to_save())
		if turn % 5 == 0:
			_game.coins = 49
			good = good and _game.buy_relic() == ""
			_game.coins = 120
			var count: int = _game.run.relics.size()
			var bought: String = _game.buy_relic()
			good = good and (bought == "" or (_game.coins == 70 and _game.run.relics.size() == count + 1 and bought not in new and _game.buy_relic() == ""))
			good = good and (bought != "" or count + new.size() >= 18)
			for i in shop.swaps.size():
				good = good and _game.swap_relic(i) and not _game.swap_relic(i)
			var different := {}
			for id: String in _game.run.relics:
				different[id] = true
			good = good and different.size() == _game.run.relics.size()
	_check("shop: up to 4 swaps in the same rarity, never the same relic, each once, and one secret relic for 50 coins", good)
	_check("shop: the offers are saved", saves)
	_write(SAVE, before)
	_game.start()
	_rebuild_garden()


## One real race with the monsters on the track, against slow rivals.
func _check_race(world: Node) -> void:
	world.go(Vector2i(1, 0), "")
	for i in 10:
		await process_frame
	var race: Node = world.race
	_check("Start opens the race and hides the map", race != null and race.hud.is_window_open() and not world.land.visible and race.sim.track.parts == _game.run.track(Vector2i(1, 0)))
	race.hud._asks_key = "dash"
	race.hud._take_key(KEY_D)
	_check("the keys can be changed", int(_game.settings.key_dash) == KEY_D and race.hud._dash[3].text.contains("D"))
	_game.set_key("dash", KEY_SPACE)
	var before := JSON.stringify(_game.run.to_save())
	race.hud.back_wanted.emit()
	for i in 4:
		await process_frame
	_check("Back returns to the map and costs nothing", world.race == null and not world.busy and world.land.visible and JSON.stringify(_game.run.to_save()) == before and _game.selected.races == 0)

	world.hud.close_window()
	world.go(Vector2i(1, 0), "")
	for i in 10:
		await process_frame
	race = world.race
	for racer in race.sim.racers.slice(1):
		for stat in racer.base:
			racer.base[stat] = 2.5
	race.hud.start_wanted.emit()
	race.hud.close_window()
	_game.selected.stats.stamina = 3.0
	_game.selected.races = 9
	while race.state != 2:
		await process_frame
	for code: Key in [KEY_SHIFT, KEY_SPACE]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		root.push_input(event)
	for i in 3:
		await process_frame
	_check("Shift and Space start nitro and dash", race.sim.player.is_using_nitro and race.sim.player.is_dashing)
	var centered := true
	for yaw: float in [PI / 2.0, -PI / 2.0]:
		race.rig.yaw = yaw
		for i in 25:
			await process_frame
		var camera := root.get_camera_3d()
		var me: Node3D = race._runners[0].monster
		var middle: Vector2 = camera.unproject_position(me.global_position + Vector3(0, race.MIDDLE, 0)) - race.hud._root.size / 2.0
		centered = centered and absf(middle.x) < 8.0 and absf(middle.y) < 16.0
	race.rig.yaw = 0.0
	_check("from both sides the monster is exactly in the middle", centered)
	var styles := {}
	var close := true
	for i in 9000:
		await process_frame
		if world.race == null:
			break
		race.dash()
		race.sim.player.distance += 0.12 if race.state == 2 and not race.sim.player.is_finished else 0.0
		styles[race._runners[0].style] = true
		close = close and race._runners[0].monster.position.distance_to(race._target(race._runners[0])) < 6.0
	_check("the race ends, the monster stays on the track and shows every movement", world.race == null and close and styles.size() >= 2)
	await _until_map_free()
	_check("the winner gets coins and goes to the stop", _game.run.place == Vector2i(1, 0) and _at_stop(world, Vector2i(1, 0)) and _game.run.lives == 3)
	_check("the 10th race takes 1 stamina", _game.selected.races == 10 and is_equal_approx(_game.selected.stats.stamina, 2.0))
	# Back to the start for the next checks.
	_game.run.place = Vector2i(1, -1)
	_game.run.cleared.clear()
	world._build()
	await _until_map_free()


func _open_race(world: Node, stop: Vector2i, difficulty: String) -> void:
	world.go(stop, difficulty)
	while world.race == null or world.race.hud == null:
		await process_frame


func _check_islet(world: Node) -> void:
	var islet: Node3D = world.land.islet
	var home: Vector3 = world.monster.position
	var good := true
	for place: Vector2i in [Vector2i(0, 2), Vector2i(1, 5), Vector2i(2, 7), Vector2i(1, 8)]:
		var at: Vector2 = world.land.place_of(place)
		world.monster.position = Vector3(at.x, home.y, at.y)
		for i in 160:
			await process_frame
		var from_monster: float = at.y - islet.position.z
		good = good and islet.visible and signf(islet.position.x) == (-1.0 if place.x == 0 else 1.0) and world.land.shore_distance(islet.position.x, islet.position.z) < -2.0
		good = good and (absf(from_monster - islet.AHEAD) < 0.5 if place.y <= 7 else from_monster < 0.0)
	_check("the islet of the Special Boss swims along beside the monster, but not to the boss", good)
	world.monster.position = home
	islet.jump_to_target()


func _check_special_race(world: Node) -> void:
	await _check_islet(world)
	await _open_race(world, world.land.SPECIAL, "")
	_check("the Special Boss race has 2 racers and 8 parts", world.race.sim.racers.size() == 2 and world.race.sim.track.parts == _game.run.special_track)
	world.race.hud.back_wanted.emit()
	await _until_map_free()
	_check("Back keeps the only try", not _game.run.special_used)
	var lives: int = _game.run.lives
	var before := [_game.coins, _game.eggs.duplicate(), _game.selected.love]
	await _open_race(world, world.land.SPECIAL, "")
	world.race.hud.close_window()
	world.race.finished.emit({"rank": 2, "order": world.race.sim.order()})
	await _until_map_free()
	_check("losing against the Special Boss costs nothing, but the try is used", _game.run.special_used and _game.run.lives == lives and before == [_game.coins, _game.eggs, _game.selected.love])


func _check_boss_race(world: Node) -> void:
	var stop: Vector2i = _game.run.boss()
	var lives: int = _game.run.lives
	await _open_race(world, stop, "extreme")
	_check("the boss is a real race", world.race.sim.racers.size() == 6 and world.race.sim.track.parts.size() == 8)
	world.race.hud.close_window()
	world.race.finished.emit({"rank": 5, "order": world.race.sim.order()})
	await _until_map_free()
	_check("losing against the boss costs 1 life, it can be tried again", _game.run.lives == lives - 1 and stop in _game.run.open_stops() and _at_stop(world, _game.run.place))
	_game.run.lives = lives


## Pointing at a relic on the map tells what it does.
func _check_relic_words(hud: Node) -> void:
	var good := true
	for i in _game.run.relics.size():
		await _point(hud._relics.get_child(i).get_global_rect().get_center())
		var words: Array = hud._relic_info.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
		good = good and hud._relic_info.visible and _rules.in_language(_rules.relics[_game.run.relics[i]].text) in words
	_check("map: the mouse over a relic tells what it does", good)
	await _point(hud._root.size * Vector2(0.5, 0.45))
	_check("map: the words go away with the mouse", not hud._relic_info.visible)


func _point(place: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * place
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame
	await process_frame


## The rest comes by itself, then the little dragon opens its shop.
func _check_shop_visit(world: Node) -> void:
	_game.run.relics.assign(["swift", "wind", "crest", "cloud", "pick"])
	_game.coins += 100
	var stop: Vector2i = _game.run.open_stops()[0]
	var lives: int = _game.run.lives
	world._refresh()
	await process_frame
	await _check_relic_words(world.hud)
	_check("a little dragon waits at every resting spot", range(3).all(func(lane: int) -> bool: return world.land.stops[Vector2i(lane, 7)].keeper != null))
	world.go(stop, "")
	while not world.hud.is_window_open():
		await process_frame
	_check("the monster rests by itself, then the shop offers 4 swaps and a secret relic", _game.run.lives == mini(3, lives + 1) and _at_stop(world, stop) and world.hud.is_shop_open()
		and _game.run.shop.swaps.size() == 4 and world.hud._window.find_children("*", "Button", true, false).size() == 6)
	var swap: Dictionary = _game.run.shop.swaps[0]
	world.hud._window.find_children("*", "Button", true, false)[0].pressed.emit()
	await process_frame
	_check("the button swaps the relic", swap["get"] in _game.run.relics and swap.give not in _game.run.relics and _game.run.relics.size() == 5)
	var before := JSON.stringify(_game.run.to_save())
	await _until_map_free()
	_check("leaving the shop changes nothing", JSON.stringify(_game.run.to_save()) == before and not world.hud.is_shop_open())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	world.rig.jump_to_target()
	await process_frame
	click.position = root.get_camera_3d().unproject_position(world.land.stops[stop].keeper.to_global(Vector3(0, 0.7, 0)))
	for pressed: bool in [true, false]:
		click.pressed = pressed
		world._unhandled_input(click)
	await process_frame
	var buttons: Array = world.hud._window.find_children("*", "Button", true, false) if world.hud._window else []
	_check("a click on the dragon opens the shop again, with the same offers", world.hud.is_shop_open() and buttons[0].disabled and not buttons[1].disabled and JSON.stringify(_game.run.to_save()) == before)
	await _until_map_free()


func _check_world_map() -> void:
	var hidden: Array = [_garden.island, _garden.hud] + _garden._nodes.values()
	_garden.hud._bar_buttons.world_map.pressed.emit()
	var world: Node = _garden.world
	await _until_map_free()
	_check("the World Map button opens the map, the garden rests", world != null and hidden.all(func(node: Node) -> bool: return not node.visible and node.process_mode == Node.PROCESS_MODE_DISABLED)
		and root.get_camera_3d() == world.rig.camera and _game.run.lives == 3 and _game.run.open_stops().size() == 3)

	# A long way around, always with known stops.
	_game.run.stops = [["run", "climb", "swim"], ["fly", "chest", "run"], ["relic", "swim", "climb"], ["swim", "fly", "run"],
		["run", "climb", "swim"], ["fly", "swim", "run"], ["swim", "fly", "run"], ["rest", "rest", "rest"]]
	_game.run.tracks = {}
	_game.run._roll_tracks()
	_game.run.ways.append([Vector2i(1, 0), Vector2i(1, 1)])
	_game.run.ways.append([Vector2i(1, 1), Vector2i(0, 2)])
	world._build()
	await _until_map_free()
	var coins: int = _game.coins
	_check("nothing is chosen at first, the box only gives the hint", world.hud.chosen() == NOWHERE)
	world.hud.show_stop(Vector2i(1, 0))
	_check("opening the map gives the run to the monster", _game.run.belongs_to(_game.selected) and _game.run.racers.size() == 1)
	_check("a race can be chosen on the map", world.hud.chosen() == Vector2i(1, 0))
	world.hud.show_stop(NOWHERE)
	_check("and given up again", world.hud.chosen() == NOWHERE)
	world.go(Vector2i(2, 3), "")
	_check("a stop that is too far away can't be started", not world.hud.is_window_open() and not world.busy)
	await _check_race(world)
	coins = _game.coins
	world.finish_race(Vector2i(1, 0), true, "normal")
	await _until_map_free()
	_check("a won race gives coins and the monster goes to the stop", _game.coins >= coins + 12 and _game.run.place == Vector2i(1, 0) and _at_stop(world, Vector2i(1, 0)))
	coins = _game.coins
	world.go(Vector2i(1, 1), "")
	await _until_map_free()
	_check("the chest gives 5 to 15 coins", _game.coins >= coins + 5 and _game.coins <= coins + 15 and _at_stop(world, Vector2i(1, 1)))
	var relics: int = _game.run.relics.size()
	world.go(Vector2i(0, 2), "")
	await _until_map_free()
	_check("the relic event gives the chosen relic", _game.run.relics.size() == relics + 1 and _at_stop(world, Vector2i(0, 2)))
	var love: float = _game.selected.love
	var next: Vector2i = _game.run.open_stops()[0]
	world.finish_race(next, false, "normal")
	await _until_map_free()
	_check("losing costs 1 life and 1 love, the monster stays", _game.run.lives == 2 and is_equal_approx(_game.selected.love, maxf(love - 1.0, -100.0)) and _game.run.place == Vector2i(0, 2) and _at_stop(world, Vector2i(0, 2)))
	await _check_special_race(world)
	var coins_now: int = _game.coins
	var dark: int = _game.eggs.dark
	world.finish_special(true, "dark", [])
	await _until_map_free()
	_check("a beaten dark champion leaves a dark egg and 20 to 25 coins", _game.eggs.dark == dark + 1 and _game.coins >= coins_now + 20 and _game.coins <= coins_now + 25)
	world.go(world.land.SPECIAL, "")
	_check("the Special Boss can be tried once", _game.run.special_used and not world.hud.is_window_open())

	# Closing and starting the game keeps the place on the map.
	var before := JSON.stringify(_game.run.to_save())
	_rebuild_garden()
	await process_frame
	_check("the map, relics and lives are saved", JSON.stringify(_game.run.to_save()) == before)
	_garden.open_map()
	world = _garden.world
	await _until_map_free()
	_check("the monster stands at its stop again", _at_stop(world, Vector2i(0, 2)))
	_check("the run still belongs to the monster", _game.run.belongs_to(_game.selected))
	world = await _check_swapping(world)
	for i in 4:
		world.finish_race(_game.run.open_stops()[0], true, "normal")
		await _until_map_free()
	await _check_shop_visit(world)
	_check("the rest gives 1 life back", _game.run.lives == 3 and _game.run.open_stops() == [_game.run.boss()])
	relics = _game.run.relics.size()
	var eggs: int = _game.eggs.light + _game.eggs.dark
	await _check_boss_race(world)
	var staffs: int = _count_treasure("monkeystaff")
	world.finish_race(_game.run.boss(), true, "normal")
	await _until_map_free()
	_check("the boss gives the Monkey King Staff and an injector", _count_treasure("monkeystaff") == staffs + 1 and _game.dna.injector.light >= 1)
	_check("after the portal the monster can be seen in full size", world.monster.visible and world.monster.scale.is_equal_approx(Vector3.ONE) and world.hud.visible and world.rig.target == world.monster and world.rig.keys_enabled)
	_check("the first won boss gives a light or dark egg", _game.eggs.light + _game.eggs.dark == eggs + 1 and "noob" in _game.first_wins and _game.worlds_open == 2)
	_check("the monster owns the run in the next world too", _game.run.belongs_to(_game.selected))
	_check("then a new map begins with the same relics", _game.run.cleared.is_empty() and _game.run.relics.size() >= relics and relics > 0 and _at_stop(world, Vector2i(1, -1)))
	for i in 3:
		world.finish_race(_game.run.open_stops()[0], false, "normal")
		await _until_map_free()
	_check("without lives a new map starts without relics", _game.run.lives == 3 and _game.run.relics.is_empty() and _game.run.cleared.is_empty())
	await _check_volcano(world)
	await _check_canyon(world)
	await _check_moon(world)
	world = _garden.world
	world.rig.yaw = 2.0
	world.rig.zoom(100.0)
	for i in 60:
		await process_frame
	var center: Vector2 = root.get_camera_3d().unproject_position(world.monster.global_position)
	_check("the camera stays with the monster when it spins and zooms", world.rig.distance == world.rig.max_distance and Rect2(Vector2.ZERO, world.hud._root.size).grow(-40.0).has_point(center))
	await _check_free_camera(world.rig, world.hud, world.monster, "map")
	world.closed.emit()
	await process_frame
	_check("back in the garden everything goes on", _garden.world == null and _garden.island.visible and _garden.hud.visible and root.get_camera_3d() == _garden.rig.camera
		and _garden.selected_monster().process_mode == Node.PROCESS_MODE_INHERIT)
	_check("and after the first wins the gift is waiting there", _game.settings.free_chest == "won" and _garden.hud._window != null)
	_garden.hud.close_window()
	_game.settings.free_chest = "used"


## Sky, sea and horizon of the garden follow the island of the map, the garden stays.
func _check_surroundings() -> void:
	var island: Node = _garden.island
	var sky: ShaderMaterial = root.find_world_3d().environment.sky.sky_material
	var sea: ShaderMaterial = island._sea.mesh.surface_get_material(0)
	var plants := island.get_child_count()
	var fits := true
	for number: int in [2, 3, 4, 1, 4]:
		_game.new_map(false, number)
		_garden.open_map()
		await _until_map_free()
		_garden.world.closed.emit()
		await process_frame
		await process_frame
		var own_colors: bool = sky.get_shader_parameter("top") != null and sea.get_shader_parameter("horizon") != null
		fits = fits and island.world_around() == number and own_colors == (number > 1) and island._home_view.visible == (number == 1)
		fits = fits and island.get_child_count() == plants + int(number > 1)
	_check("the garden shows the sky, the sea and the horizon of every island", fits)
	_rebuild_garden()
	await process_frame
	_check("also after closing and starting the game", _garden.island.world_around() == 4)
	_garden.watch_ending()
	await _watch_ending("the Moon garden")
	await process_frame
	_check("and after watching the ending", _garden.island.world_around() == 4)
	_game.run.lives = 0
	var lost: int = _game.garden_world()
	_game.run.lives = 3
	_game.run.complete(_game.run.boss())
	_check("a lost map or the won last one leads back to Noob Island", lost == 1 and _game.garden_world() == 1)


func _at_stop(world: Node, stop: Vector2i) -> bool:
	var place: Vector2 = world.land.place_of(stop)
	return place.distance_to(Vector2(world.monster.position.x, world.monster.position.z)) < 0.1


## Answers all windows on the map until the monster waits for a new stop.
## Only the monster that started the run can go on with it, however another one was swapped in.
func _check_swapping(world: Node) -> Node:
	var first: Object = _game.selected
	var before := JSON.stringify(_game.run.to_save())
	var good := true
	for way: String in ["select", "hatch"]:
		world = _garden.world
		if world:
			world.closed.emit()
			await process_frame
		if way == "hatch":
			_game.eggs.basic += 1
			_game.add_monster("basic")
			_rebuild_garden()  # also loads the save, so the monsters are new objects
			await process_frame
			first = _game.monsters.filter(func(monster: Object) -> bool: return monster.seed_number == first.seed_number)[0]
		else:
			_garden.select(_game.monsters.filter(func(monster: Object) -> bool: return monster != first)[0])
			await _until_free()
		_garden.open_map()
		var words: String = _window_words()
		good = good and _garden.world == null and _game.selected != first and first.name in words and _game.selected.name in words and _window_buttons().size() == 3
		_window_buttons()[0].pressed.emit()
		await process_frame
		good = good and _garden.world == null and not _garden.hud.is_window_open() and JSON.stringify(_game.run.to_save()) == before
	_check("a swapped in or hatched monster can't enter the map, Cancel changes nothing", good)
	_garden.open_map()
	_window_buttons()[2].pressed.emit()
	await _until_free()
	while _garden.world == null:
		await process_frame
	world = _garden.world
	await _until_map_free()
	_check("Switch back goes on with the run of the first monster", _game.selected == first and JSON.stringify(_game.run.to_save()) == before)

	# A new run with another monster, and one whose monster was released.
	var saved := FileAccess.get_file_as_string(SAVE)
	for way: String in ["new", "released"]:
		world.closed.emit()
		await process_frame
		# The run was already far away.
		_game.run = load("res://scripts/map_run.gd").create(null, 3)
		_game.run.take(_game.selected)
		_game.run.relics.assign(["swift"])
		_game.run.lives = 2
		if way == "new":
			_garden.select(_game.monsters.filter(func(monster: Object) -> bool: return monster != first)[0])
		else:
			_garden.hud._ask_release(_game.selected)
			good = _rules.world_name(_game.run.world) in _window_words()
			_garden.hud.close_window()
			_garden.release(_game.selected)
		await _until_free()
		_garden.open_map()
		good = good and _garden.world == null and _window_buttons().size() == (3 if way == "new" else 2)
		_window_buttons()[1].pressed.emit()
		world = _garden.world
		await _until_map_free()
		good = good and _game.run.belongs_to(_game.selected) and _game.run.racers.size() == 1
		good = good and _game.run.world == 1 and world.land.world == 1 and _game.run.lives == 3 and _game.run.relics.is_empty() and _game.run.cleared.is_empty() and _at_stop(world, Vector2i(1, -1))
	_check("New run starts over at Noob Island with the chosen monster, also if the first one was released", good)
	# Back to the run from before.
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(saved)
	file.close()
	_rebuild_garden()
	await process_frame
	_garden.open_map()
	world = _garden.world
	await _until_map_free()
	return world


func _window_buttons() -> Array:
	return _garden.hud._window.find_children("*", "Button", true, false)


func _window_words() -> String:
	return " ".join(_garden.hud._window.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))


func _until_map_free() -> void:
	for i in 900:
		await process_frame
		var world: Node = _garden.world
		if world.hud.is_shop_open() and world.hud._window:
			world.hud._window.find_children("*", "Button", true, false).back().pressed.emit()
		elif world.hud._window:
			for button: Button in world.hud._window.find_children("*", "Button", true, false):
				button.pressed.emit()
				break
		elif not world.busy:
			return
	_check("the map is free again after 45 seconds", false)


func _check_start_over() -> void:
	_garden.start_over()
	for i in 3:
		await process_frame
	_check("deleting all data starts with an egg again", _garden.first_egg != null and _garden._nodes.is_empty())
	_click_egg()
	_click_egg()
	while _garden.race == null:
		await process_frame
	_check("after it the first race comes again", _game.first_race)
	_check("deleting all data starts with one new monster", _game.monsters.size() == 1 and _garden._nodes.size() == 1 and _game.coins == 20
		and get_nodes_in_group("monsters").size() == 1 and _garden.selected_monster().selected)
	_check("the old save and its copies are gone, the options stay", not FileAccess.file_exists(SAVE + ".broken")
		and (not FileAccess.file_exists(SAVE + ".backup") or JSON.parse_string(FileAccess.get_file_as_string(SAVE + ".backup")).monsters.size() == 1)
		and _game.settings.song == "lull" and _game.run == null and not _garden.hud.is_window_open() and _garden.island.world_around() == 1)


func _check_animations() -> void:
	var node: Node = _garden.selected_monster()
	var data: Object = _game.selected
	var body: Node = node.body
	var known := true
	for label: Dictionary in _rules.data.alignment.labels + [_rules.data.alignment.beast, _rules.data.alignment.king]:
		for emote: String in label.idle:
			known = known and emote in body.IDLES
	for emote: String in body.IDLES + body.EMOTES:
		known = known and body.LENGTH.has(emote) and _rules.texts.has("move_" + emote)
		node.perform(emote)
		for i in 12:
			await process_frame
	_check("every alignment has idle animations, and all of them run", known)
	var align: float = data.align
	data.align = 0.0
	data.beast_level = 2
	body.stop()
	node._idle_label = ""
	var seen: Array[String] = []
	for i in 20 * 75:
		await process_frame
		var now: String = body.playing()
		if now in body.IDLES and (seen.is_empty() or seen[-1] != now):
			seen.append(now)
	_check("a King yawns, scratches, rides the cloud and swings the staff in turn", seen.slice(0, 5) == ["yawn", "scratch", "cloud", "staff", "yawn"])
	data.beast_level = 0
	data.align = align
	var other: Node = _garden._nodes.values().filter(func(entry: Node) -> bool: return not entry.selected)[0]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = root.get_camera_3d().unproject_position(other.position + Vector3(0, 0.6, 0))
	for pressed: bool in [true, false]:
		click.pressed = pressed
		_garden._unhandled_input(click)
	_check("a click on another monster plays a trick and doesn't choose it", _game.selected == data and not _garden.busy
		and _garden._nodes.values().any(func(entry: Node) -> bool: return entry.body.playing() in body.EMOTES))


func _check_walking() -> void:
	_game.eggs.basic = 5
	for i in 5:
		_game.add_monster("basic")
	_rebuild_garden()
	await process_frame
	var selected: Node = _garden.selected_monster()
	var others: Array = _garden._nodes.values().filter(func(node: Node) -> bool: return not node.selected)
	var home: Vector3 = selected.position
	var last: Array = others.map(func(node: Node) -> Vector3: return node.position)
	var travelled := 0.0
	var on_land := true
	var middle_free := true
	var stayed := true
	for i in 2400:  # two minutes
		await process_frame
		if i % 100 == 0:
			selected.greet()
		stayed = stayed and selected.position.distance_to(home) < 0.001
		for j in others.size():
			var now: Vector3 = others[j].position
			travelled += now.distance_to(last[j])
			last[j] = now
			on_land = on_land and _garden.island.is_walkable(now.x, now.z, 0.35)
			middle_free = middle_free and Vector2(now.x - home.x, now.z - home.z).length() > 0.8
	_check("selected monster stays in the middle", stayed)
	_check("the others walk around (%.0f m)" % travelled, travelled > 40.0)
	_check("they never walk into water or objects", on_land)
	_check("they never walk through the selected one", middle_free)


func _check_camera() -> void:
	var rig: Node = _garden.rig
	var inside := true
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.UP, Vector3.DOWN]:
		rig.rotate_view(Vector2(137, -900 if way.y >= 0 else 900))
		rig.look_at_place(_garden.island.ground_point(way.x * 6.0, way.z * 6.0) + Vector3.UP * 0.5, 6.0)
		for i in 120:
			rig.zoom(0.9 if i % 60 < 30 else 1.12)
			await process_frame
			var eye: Vector3 = rig.camera.global_position
			if eye.y < maxf(_garden.island.height_at(eye.x, eye.z), 0.0) + 0.3 or eye.length() > 60.0:
				inside = false
	_check("camera stays above ground and near the island", inside)
	rig.reset()
	await _check_free_camera(rig, _garden.hud, _garden.selected_monster(), "garden")


## The camera button: fly far away, look around, and come back to the monster.
func _check_free_camera(rig: Node, hud: Node, monster: Node3D, place: String) -> void:
	hud._camera_button.pressed.emit()
	var start: Vector3 = rig.camera.global_position
	var above := true
	var farthest := 0.0
	for way: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN, Vector3.UP, Vector3.BACK]:
		for i in 40:
			rig.flight.fly(way, 0.05, true)
			rig.flight.turn(Vector2(4, 0))
			await process_frame
			var eye: Vector3 = rig.camera.global_position
			farthest = maxf(farthest, eye.distance_to(start))
			above = above and eye.y > 0.45 and rig.flight.room.expand(start).grow(0.1).has_point(eye)
	_check("%s: the free camera flies away from the monster and stays above the ground" % place, above and rig.flight.is_on and hud._camera_button.button_pressed
		and farthest > 10.0)
	hud._camera_button.pressed.emit()
	for i in 80:
		await process_frame
	# Locked again: the keys must not move it.
	var locked: Vector3 = rig.camera.global_position
	for key: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_press(key, true)
		for i in 10:
			await process_frame
		_press(key, false)
	_check("%s: W A S D do nothing while the camera is locked" % place, rig.camera.global_position.distance_to(locked) < 0.3)
	# The eye button and H.
	hud._hide_button.pressed.emit()
	var hidden: bool = not hud._root.visible and hud._hide_button.is_visible_in_tree() and hud._hide_button.modulate.a < 1.0
	hud._hide_button.pressed.emit()
	var shown: bool = hud._root.visible and hud._hide_button.modulate.a == 1.0
	for i in 2:
		var h := InputEventKey.new()
		h.physical_keycode = KEY_H
		h.pressed = true
		hud._unhandled_key_input(h)
		shown = shown and hud._root.visible == (i == 1)
	_check("%s: the eye button and H hide the menus and bring them back" % place, hidden and shown)
	var seen: Vector2 = rig.camera.unproject_position(monster.global_position + Vector3(0, 0.8, 0))
	_check("%s: the camera button leads back to the monster" % place, not rig.flight.is_on and not hud._camera_button.button_pressed
		and not rig.camera.is_position_behind(monster.global_position) and Rect2(Vector2.ZERO, hud._root.size).grow(-100.0).has_point(seen))


# --- helpers ---

func _press(key: Key, on: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _count_treasure(id: String) -> int:
	var count := 0
	for color: String in _rules.treasure_colors(id):
		count += _game.fruits.get(color, 0)
	return count


func _open_garden() -> void:
	_garden = load("res://scenes/main.tscn").instantiate()
	root.add_child(_garden)


## Like closing and starting the game: everything comes from the save file.
func _rebuild_garden() -> void:
	_garden.free()
	_open_garden()


func _until_free() -> void:
	for i in 400:
		await process_frame
		if not _garden.busy:
			return
	_check("the garden is free again after 20 seconds", false)


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


func _delete_saves() -> void:
	for ending: String in ["", ".new", ".backup", ".broken"]:
		if FileAccess.file_exists(SAVE + ending):
			DirAccess.remove_absolute(SAVE + ending)


func _check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failed += 1
