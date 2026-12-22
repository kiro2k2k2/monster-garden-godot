extends SceneTree
## Quick check of the garden rules. Run from the project folder:
##   godot --headless --fixed-fps 20 -s tests/smoke_test.gd
## Exit code 0 means everything passed. It uses its own save file.

const SAVE := "user://test_save.json"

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
	await _check_love_and_punishment()
	await _check_hatching()
	await _check_choosing()
	await _check_menus()
	await _check_restart()
	_check_damaged_saves()
	await _check_walking()
	await _check_animations()
	await _check_camera()
	_check_sound()
	await _check_start_over()

	_delete_saves()
	print("FAILED: %d" % _failed if _failed else "ALL PASSED")
	quit(1 if _failed else 0)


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
	var paid: int = _rules.price("apple") + _rules.price("egg_dark") + _rules.price("brush3")
	_check("buying a fruit, an egg and a brush works", _game.buy("apple") and _game.buy("egg_dark") and _game.buy("brush3"))
	_check("it costs the right price", _game.coins == 1000 - paid)
	_check("the things arrive", _game.fruits.apple == 4 and _game.eggs.dark == 2 and _game.brushes.brush3 == 1)
	_check("sold out things can't be bought", not _game.buy("apple") and not _game.buy("mango"))
	_game.coins = 5
	_check("too few coins can't buy", not _game.buy("brush1") and _game.coins == 5)


# --- raising ---

func _check_feeding() -> void:
	var data: Object = _game.selected
	_garden.feed("fruit", "apple")
	_garden.feed("fruit", "apple")  # must be ignored, it is still eating
	await _until_free()
	_check("one apple gives 2 love", is_equal_approx(data.love, 2.0))
	_check("only one apple is used at a time", _game.fruits.apple == 3)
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
	for animal: String in _rules.animals_to_wear:
		_game.wear_all(data, animal)
		built = built and data.worn(animal) == _rules.animals_to_wear[animal].parts.size()
	_check("all parts of every animal can be worn, 6 with wings", built)
	_check("there are 15 animals, and All includes the wings", _rules.animals_to_wear.size() == 15 and data.equip.get("wings") == "dragon")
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
	_check("12 monsters are the limit", _game.monsters.size() == 12 and not _garden.busy)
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
	_check("releasing removes it and chooses another", _game.monsters.size() == 11 and first not in _game.monsters and _garden.selected_monster().selected)
	_check("one model per monster", get_nodes_in_group("monsters").size() == 11)


func _check_menus() -> void:
	var hud: Node = _garden.hud
	for language: String in ["de", "en"]:
		_rules.language = language
		for tab: String in ["eggs", "fruit", "dna"]:
			hud._open_tab(tab)
		hud._open_shop()
		await process_frame
		hud._open_test()
		hud._open_souls()
		await process_frame
		hud._open_options()
		hud._open_language()
		hud._open_map()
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
		missing += int(not (_rules.texts[key].has("en") and _rules.texts[key].has("de")))
	_check("all %d texts exist in English and German" % _rules.texts.size(), missing == 0)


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


# --- garden ---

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
	_check("volume and song are saved", _game.settings == {"music": 0.0, "sounds": 0.8, "song": "lull",
		"language": "en", "cheats": true, "tutorial_done": true, "tutorial_gift": true})
	_game.set_volume("music", 0.5)


func _check_start_over() -> void:
	_game.set_option("cheats", false)
	_garden.hud._show_cheats()
	_check("the Test button can be hidden", not _garden.hud._bar_buttons.test.visible)
	_garden.start_over()
	for i in 3:
		await process_frame
	_check("deleting all data starts with one new monster", _game.monsters.size() == 1 and _garden._nodes.size() == 1 and _game.coins == 20
		and get_nodes_in_group("monsters").size() == 1 and _garden.selected_monster().selected)
	_check("the old save and its copies are gone, the options stay", not FileAccess.file_exists(SAVE + ".broken")
		and (not FileAccess.file_exists(SAVE + ".backup") or JSON.parse_string(FileAccess.get_file_as_string(SAVE + ".backup")).monsters.size() == 1)
		and _game.settings.song == "lull" and not _game.settings.cheats and not _garden.hud.is_window_open())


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
		for i in 120:
			rig.fly(way, 0.05, true)
			rig.zoom(0.9 if i % 60 < 30 else 1.12)
			await process_frame
			var eye: Vector3 = rig.camera.global_position
			if eye.y < maxf(_garden.island.height_at(eye.x, eye.z), 0.0) + 0.3 or eye.length() > 60.0:
				inside = false
	_check("camera stays above ground and near the island", inside)


# --- helpers ---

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
