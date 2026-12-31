extends Node
## The player's progress: monsters, items, coins and the shop. Saves itself after
## every change. Scenes ask this node to do things and listen to its signals.

## Something changed that menus show.
signal changed
## The selected monster is another one now.
signal selection_changed
## An achievement is finished. Its coins still have to be collected.
signal achieved(id: String)

## Raise this when the save format changes, and convert old saves in _use().
const SAVE_VERSION := 1

## Tests point this somewhere else, so they never touch a real save.
var save_path := "user://garden_save.json"
var monsters: Array[MonsterData] = []
var selected: MonsterData
var coins := 0
var eggs: Dictionary = {}
var fruits: Dictionary = {}
var brushes: Dictionary = {}
## "rabbit" -> {"light": 2, "medium": 0, "heavy": 1}. The injector only uses "light".
var dna: Dictionary = {}
var stock: Dictionary = {}
## Volumes from 0 to 1, the chosen song, the language ("" = not chosen yet), and if
## the tutorial was seen and its gift was given. "free_chest" is the gift for the first
## won race: "" (no win yet), "won", "shown" or "used".
var settings: Dictionary = {}
## If the tester tools are shown. Off at every start and never saved.
var cheats := false
## Parts found in the mystery chest: "fox" -> 0 to 5. All monsters can wear them.
var hidden_souls: Dictionary = {}
## Earned with parts of complete hidden souls, and spent on missing ones.
var shards := 0
## The try at the world map, or null before the first visit.
var run: MapRun
## The highest world that can be chosen.
var worlds_open := 1
## Worlds whose boss was beaten on Normal once, for the first egg.
var first_wins: Array[String] = []
## The first monster of a new player is still in its egg. Saves from before this
## existed don't have it, so their monsters are never put back into an egg.
var first_egg := false
## The first egg is open, but the first race is not won yet. Also only for new players.
var first_race := false
## What the achievements count: "wins" -> 3, or a list of different things: "skills" -> ["run"].
var progress: Dictionary = {}
## Achievements whose coins were collected.
var claimed: Array[String] = []
var _just_achieved: Array[String] = []

## Food on its way to the mouth, as [bag, id]. A save still counts it as not eaten, so
## nothing is lost if the game closes now.
var _thrown: Array[Array] = []
## The intro runs once when the program starts.
var show_intro := true
## Text key of a message about loading, or empty.
var load_message := ""
var save_works := true


# --- saving ---

func start() -> void:
	cheats = false
	load_message = ""
	_empty()
	if _use(_parse(_read_browser_save())) or _use(_read_save(save_path)):
		return
	var had_save := FileAccess.file_exists(save_path)
	if had_save:
		# Never throw away a save that can't be read.
		DirAccess.copy_absolute(save_path, save_path + ".broken")
	if _use(_read_save(save_path + ".backup")):
		load_message = "save_restored"
		return
	if had_save:
		load_message = "save_broken"
	new_game()


func new_game() -> void:
	_empty()
	var first: Dictionary = Rules.data.start
	coins = int(first.coins)
	for egg: String in first.eggs:
		eggs[egg] = int(first.eggs[egg])
	for fruit: String in first.fruits:
		fruits[fruit] = int(first.fruits[fruit])
	stock = Rules.roll_stock()
	monsters.append(MonsterData.hatch(first.monster))
	selected = monsters[0]
	first_egg = true
	save()


## Deletes everything except the settings, also the backups.
func start_over() -> void:
	var keep := settings
	for ending: String in ["", ".backup", ".broken"]:
		if FileAccess.file_exists(save_path + ending):
			DirAccess.remove_absolute(save_path + ending)
	new_game()
	settings = keep
	Rules.language = keep.language if keep.language != "" else "en"
	save()
	load_message = ""


func save() -> void:
	var list := []
	for monster in monsters:
		list.append(monster.to_save())
	var text := JSON.stringify({"version": SAVE_VERSION, "monsters": list, "selected": monsters.find(selected),
		"coins": coins, "eggs": _with_thrown(eggs), "fruits": _with_thrown(fruits), "brushes": _with_thrown(brushes), "dna": _dna_with_thrown(), "stock": stock, "hidden_souls": hidden_souls, "shards": shards, "settings": settings,
		"run": run.to_save() if run else null, "worlds_open": worlds_open, "first_wins": first_wins, "first_egg": first_egg, "first_race": first_race,
		"achievements": {"progress": progress, "claimed": claimed}}, "\t")
	# Write a new file first. The old save stays as a backup.
	var file := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	save_works = file != null and file.store_string(text)
	if file:
		file.close()
	if save_works:
		if _read_save(save_path) != null:
			DirAccess.rename_absolute(save_path, save_path + ".backup")
		save_works = DirAccess.rename_absolute(save_path + ".new", save_path) == OK
	if _write_browser_save(text):
		save_works = true


func _with_thrown(bag: Dictionary) -> Dictionary:
	var all := bag.duplicate()
	for entry in _thrown:
		if is_same(entry[0], bag):
			all[entry[1]] += 1
	return all


func _dna_with_thrown() -> Dictionary:
	var all := {}
	for animal: String in dna:
		all[animal] = _with_thrown(dna[animal])
	return all


func _read_save(path: String) -> Variant:
	return _parse(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


## Returns null if this isn't a save this version can read.
func _parse(text: String) -> Variant:
	var json := JSON.new()
	if text == "" or json.parse(text) != OK:
		return null
	var saved: Variant = json.data
	if saved is Dictionary and saved.get("version") is float and saved.version <= SAVE_VERSION and saved.get("monsters") is Array:
		return saved
	return null


# In a browser, files reach the disk some moments later, and closing the page too
# early loses them. So the web version also keeps the save in localStorage, which
# is instant. The key is only used by this game, never by the first Monster Garden.

func _write_browser_save(text: String) -> bool:
	if not OS.has_feature("web"):
		return false
	return JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,%s);return true}catch(e){return false}})()"
		% [_browser_key(), JSON.stringify(text)], true) == true


func _read_browser_save() -> String:
	if not OS.has_feature("web"):
		return ""
	var text: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % _browser_key(), true)
	return text if text is String else ""


func _browser_key() -> String:
	return JSON.stringify("monster-garden-godot/" + save_path.get_file())


func _use(saved: Variant) -> bool:
	if saved == null:
		return false
	# First, because the monsters may wear them.
	hidden_souls = {}
	_take_counts(saved.get("hidden_souls"), hidden_souls, Rules.hidden_animals)
	var list: Array[MonsterData] = []
	for entry: Variant in saved.monsters:
		var monster := MonsterData.from_save(entry)
		if monster == null:
			return false
		list.append(monster)
	if list.is_empty():
		return false
	monsters = list
	selected = monsters[clampi(int(saved.get("selected", 0)), 0, monsters.size() - 1)]
	coins = maxi(0, int(saved.get("coins", 0)))
	shards = maxi(0, int(saved.get("shards", 0)))
	_take_counts(saved.get("eggs"), eggs, Rules.EGGS)
	_take_counts(saved.get("fruits"), fruits, Rules.fruits.keys() + Rules.treasures.keys())
	_take_counts(saved.get("brushes"), brushes, Rules.brushes.keys())
	var saved_dna: Variant = saved.get("dna")
	for animal in Rules.animals:
		if saved_dna is Dictionary:
			_take_counts(saved_dna.get(animal), dna[animal], Rules.QUALITIES)
	if saved.get("stock") is Dictionary:
		stock = saved.stock
	else:
		stock = Rules.roll_stock()
	run = MapRun.from_save(saved.get("run"))
	first_egg = saved.get("first_egg") == true
	first_race = saved.get("first_race") == true
	if saved.get("first_wins") is Array:
		for id: String in Rules.worlds.map(func(world: Dictionary) -> String: return world.id):
			if id in saved.first_wins:
				first_wins.append(id)
		worlds_open = clampi(int(saved.get("worlds_open", 1)), 1, Rules.worlds.size())
	else:  # from before the second island
		if saved.get("boss_beaten") == true:
			first_wins.append("noob")
		if saved.get("boss_beaten") == true or fruits.get("monkeystaff", 0) > 0:
			worlds_open = 2
	# The game was saved before the next island was built.
	for i in Rules.worlds.size() - 1:
		if Rules.worlds[i].id in first_wins or fruits.get(Rules.worlds[i].treasure, 0) > 0:
			worlds_open = maxi(worlds_open, i + 2)
	# From before the staff and the Rock Orb had four colors. They keep their stat.
	for id: String in Rules.treasures:
		if Rules.treasures[id].has("one_stat") and fruits.has(id):
			var colored := "%s_%s" % [id, Rules.treasures[id].old_stat]
			fruits[colored] = fruits.get(colored, 0) + fruits[id]
			fruits.erase(id)
	var saved_settings: Variant = saved.get("settings")
	if saved_settings is Dictionary:
		for volume: String in ["music", "sounds"]:
			if saved_settings.get(volume) is float:
				settings[volume] = clampf(saved_settings[volume], 0.0, 1.0)
		if Rules.songs.has(saved_settings.get("song")):
			settings.song = saved_settings.song
		if saved_settings.get("language") in Rules.LANGUAGES:
			settings.language = saved_settings.language
			Rules.language = settings.language
		for key: String in ["key_nitro", "key_dash"]:
			if saved_settings.get(key) is float:
				settings[key] = int(saved_settings[key])
		for option: String in ["tutorial_done", "tutorial_gift"]:
			if saved_settings.get(option) is bool:
				settings[option] = saved_settings[option]
		if saved_settings.get("free_chest") in ["won", "shown", "used"]:
			settings.free_chest = saved_settings.free_chest
	_use_achievements(saved.get("achievements"))
	return true


func _empty() -> void:
	_thrown.clear()
	monsters = []
	selected = null
	coins = 0
	eggs = {"basic": 0, "light": 0, "dark": 0}
	fruits = {}
	brushes = {}
	stock = {}
	hidden_souls = {}
	shards = 0
	run = null
	worlds_open = 1
	first_wins = []
	first_egg = false
	first_race = false
	progress = {}
	claimed = []
	_just_achieved = []
	settings = {"music": 0.5, "sounds": 0.8, "song": Rules.songs.keys()[0],
		"language": "", "tutorial_done": false, "tutorial_gift": false, "free_chest": "",
		"key_nitro": KEY_SHIFT, "key_dash": KEY_SPACE}
	Rules.language = "en"
	dna = {}
	for animal in Rules.animals:
		dna[animal] = {"light": 0, "medium": 0, "heavy": 0}


func _take_counts(from: Variant, into: Dictionary, allowed: Array) -> void:
	if from is Dictionary:
		for key: Variant in from:
			if key in allowed and from[key] is float:
				into[key] = maxi(0, int(from[key]))


func _done() -> void:
	_look_for_achievements()
	save()
	changed.emit()
	var news := _just_achieved
	_just_achieved = []
	for id in news:
		achieved.emit(id)


# --- monsters ---

## The first monster is out. Saved at once, so the egg never comes back.
func open_first_egg() -> void:
	first_egg = false
	first_race = true
	_done()


## The first race is won: a part of a hidden soul, which the monster wears at once.
func win_first_race() -> String:
	first_race = false
	_count("wins")
	var id: String = Rules.hidden_of(Rules.data.race.first.prize).pick_random()
	_find_soul(id)
	if selected.can_wear("ears", id):
		selected.equip.ears = id
	_done()
	return id


func is_full() -> bool:
	return monsters.size() >= int(Rules.data.garden.max_monsters)


func select(monster: MonsterData) -> void:
	if monster == selected or monster not in monsters:
		return
	selected = monster
	_done()
	selection_changed.emit()


## Uses up an egg. The new monster belongs to the player at once, so nothing gets
## lost if the game closes while the egg is still hatching.
func add_monster(egg: String) -> MonsterData:
	if is_full() or not _take(eggs, egg):
		return null
	var monster := MonsterData.hatch(egg)
	monsters.append(monster)
	selected = monster
	_done()
	return monster


func release(monster: MonsterData) -> bool:
	var place := monsters.find(monster)
	if place < 0 or monsters.size() < 2:
		return false
	monsters.remove_at(place)
	var was_selected := monster == selected
	if was_selected:
		selected = monsters[mini(place, monsters.size() - 1)]
	_done()
	if was_selected:
		selection_changed.emit()
	return true


func rename(monster: MonsterData, wanted: String) -> bool:
	var clean := wanted.replace("<", "").replace(">", "").strip_edges().left(int(Rules.data.garden.name_length))
	if clean == "" or clean == monster.name:
		return false
	monster.name = clean
	_done()
	return true


# --- feeding: "take" when the food is thrown, "give" when it is eaten ---

func take_fruit(id: String) -> bool:
	return _throw(brushes if Rules.brushes.has(id) else fruits, id)


func take_egg(egg: String) -> bool:
	return _throw(eggs, egg)


func take_dna(animal: String, quality: String) -> bool:
	if animal == "injector":
		var coming := _thrown.filter(func(entry: Array) -> bool: return is_same(entry[0], dna.injector)).size()
		if selected.stats.stamina + coming >= Rules.data.stats.stamina_max:
			return false
	return _throw(dna[animal], quality)


func _throw(bag: Dictionary, id: String) -> bool:
	if int(bag.get(id, 0)) <= 0:
		return false
	_thrown.append([bag, id])
	return _take(bag, id)


func _eaten(bag: Dictionary, id: String) -> void:
	for i in _thrown.size():
		if is_same(_thrown[i][0], bag) and _thrown[i][1] == id:
			_thrown.remove_at(i)
			return


## Returns the message to show. The same goes for the next functions.
func give_fruit(monster: MonsterData, id: String) -> String:
	_eaten(fruits, id)
	if Rules.treasures.has(id):
		return _give_treasure(monster, id)
	var old := monster.love
	monster.love = Rules.add_love(old, Rules.fruits[id].love)
	_done()
	var message := Rules.text("loved_fruit", {"name": monster.name, "fruit": Rules.item_name(Rules.fruits[id]), "love": roundi(monster.love)})
	if floorf(monster.love / 10.0) > floorf(old / 10.0):
		message += Rules.text("dash_now", {"seconds": "%.1f" % Rules.dash_cooldown(monster.love)})
	var happy: float = Rules.data.love.hearts_float_from
	if old < happy and monster.love >= happy:
		message = Rules.text("so_happy", {"name": monster.name})
	return message


func _give_treasure(monster: MonsterData, id: String) -> String:
	var gifts: Dictionary = Rules.treasures[id].stats
	var souls := _souls_of(monster)
	for stat: String in gifts:
		monster.stats[stat] = Rules.one_digit(monster.stats[stat] + gifts[stat])
	_done()
	var unlocked := _new_souls(monster, souls)
	return unlocked if unlocked != "" else Rules.text("ate_treasure", {"name": monster.name, "item": Rules.item_name(Rules.treasures[id]), "gifts": Rules.treasure_text(id)})


func give_brush(monster: MonsterData, id: String) -> String:
	_eaten(brushes, id)
	monster.brush = id
	_done()
	return Rules.text("new_color", {"name": monster.name, "color": Rules.brushes[id].color[Rules.language]})


func give_egg(monster: MonsterData, egg: String) -> String:
	_eaten(eggs, egg)
	var rule: Dictionary = Rules.data.alignment
	var old := monster.align
	monster.align = Rules.one_digit(clampf(old + Rules.alignment_gain(old, egg), -100.0, 100.0))
	var label := Rules.alignment_label(monster.align)
	var values := {"name": monster.name, "align": Rules.text("align_" + label.id)}
	var message := Rules.text("feels_" + egg, values)
	if label.id != Rules.alignment_label(old).id and absf(monster.align) >= 60.0:
		values.align = values.align.to_upper()
		message = Rules.text("became", values)
	# Leaving neutral ends Beast and King. They have to be earned again.
	if monster.beast_level > 0 and label.id != "neutral":
		values.form = Rules.text("align_king" if monster.beast_level >= 2 else "align_beast")
		message = Rules.text("lost_form", values)
		monster.lose_form()
	# Calm monsters that eat many basic eggs become Beast, then King.
	if egg == "basic" and absf(old) <= rule.calm_within and monster.beast_level < 2:
		monster.calm_eggs += 1
		var count := monster.calm_eggs
		if count >= rule.king.basic_eggs:
			monster.beast_level = 2
			message = Rules.text("became_king", values)
		elif count >= rule.beast.basic_eggs and monster.beast_level < 1:
			monster.beast_level = 1
			message = Rules.text("became_beast", values)
		elif monster.beast_level < 1:
			message = Rules.text("likes_it", {"name": monster.name, "count": count})
		else:
			message = Rules.text("wants_more", {"name": monster.name, "count": count - int(rule.beast.basic_eggs)})
	_done()
	return message


func give_dna(monster: MonsterData, animal: String, quality: String) -> String:
	var stat: String = Rules.data.dna.animals[animal]
	var souls := _souls_of(monster)
	_eaten(dna[animal], quality)
	var amount: float = 1.0 if animal == "injector" else Rules.data.dna.quality[quality]
	monster.stats[stat] = Rules.one_digit(monster.stats[stat] + amount)
	if stat == "stamina":
		monster.stats[stat] = minf(monster.stats[stat], Rules.data.stats.stamina_max)
	_done()
	var unlocked := _new_souls(monster, souls)
	return unlocked if unlocked != "" else Rules.text("ate_dna", {"name": monster.name, "dna": Rules.text("dna_" + animal), "amount": Rules.number(amount), "stat": Rules.text("stat_" + stat)})


func _souls_of(monster: MonsterData) -> Dictionary:
	var souls := {}
	for id: String in Rules.animals_to_wear:
		souls[id] = monster.souls(id)
	return souls


## The message about new animal parts, or "". One stat can unlock parts of several
## animals at once.
func _new_souls(monster: MonsterData, before: Dictionary) -> String:
	var unlocked := PackedStringArray()
	for id: String in before:
		if monster.souls(id) > before[id]:
			unlocked.append("%s %d/%d" % [Rules.item_name(Rules.animals_to_wear[id]), monster.souls(id), Rules.animals_to_wear[id].parts.size()])
	return "" if unlocked.is_empty() else Rules.text("soul_unlocked", {"name": monster.name, "parts": ", ".join(unlocked)})


## The magic glove: less love, but some coins. Returns the message to show.
func punish(monster: MonsterData) -> String:
	monster.love = Rules.add_love(monster.love, Rules.data.punish.love)
	coins += int(Rules.data.punish.coins)
	_done()
	return Rules.text("shakes_off", {"name": monster.name, "love": roundi(monster.love)})


# --- Soul Link ---

## Puts an animal part on, or takes it off if the monster wears it already.
func wear(monster: MonsterData, slot: String, animal: String) -> bool:
	if monster.equip.get(slot, "") == animal:
		monster.equip.erase(slot)
	elif monster.can_wear(slot, animal):
		monster.equip[slot] = animal
	else:
		return false
	_done()
	return true


## As many parts of one animal as the monster has souls for.
func wear_all(monster: MonsterData, animal: String) -> void:
	# Wings first, in case the points are not enough for all parts.
	for slot: String in ["wings"] + AnimalParts.SLOTS:
		if monster.can_wear(slot, animal):
			monster.equip[slot] = animal
	_done()


## A mix of the unlocked parts. Animals with many souls come first, but every part
## makes it less likely that the same animal gets another one.
func auto_dress(monster: MonsterData) -> void:
	monster.equip.clear()
	for slot in AnimalParts.SLOTS:
		var best := ""
		var most := -1.0
		for animal: String in Rules.animals_to_wear:
			var score := monster.souls(animal) * 10.0 - monster.worn(animal) * 4.0 + randf()
			if monster.can_wear(slot, animal) and score > most:
				most = score
				best = animal
		if best != "":
			monster.equip[slot] = best
	_done()


func take_all_off(monster: MonsterData) -> void:
	monster.equip.clear()
	_done()


# --- settings ---

func set_volume(kind: String, volume: float) -> void:
	settings[kind] = clampf(volume, 0.0, 1.0)
	Sound.set_volumes(settings.music, settings.sounds)


func set_option(option: String, on: bool) -> void:
	settings[option] = on
	save()


## Turns the tester tools on if the password is right. The rules only hold its salted
## hash, repeated many times so that guessing takes longer.
func unlock_cheats(password: String) -> bool:
	var lock: Dictionary = Rules.data.cheat_lock
	var hashed := password.strip_edges()
	for i in int(lock.rounds):
		hashed = (lock.salt + hashed).sha256_text()
	cheats = hashed == lock.hash
	return cheats


func choose_language(language: String) -> void:
	settings.language = language
	Rules.language = language
	save()


## "what" is "nitro" or "dash".
func set_key(what: String, code: int) -> void:
	settings["key_" + what] = code
	save()


## One Rabbit DNA, only the first time.
func give_tutorial_gift() -> void:
	if not settings.tutorial_gift:
		settings.tutorial_gift = true
		dna.rabbit.light += 1
		_done()


func choose_song(id: String) -> void:
	settings.song = id
	Sound.play_song(id)
	_done()


func next_song() -> void:
	var ids: Array = Rules.songs.keys()
	choose_song(ids[(ids.find(settings.song) + 1) % ids.size()])


# --- shop ---

func can_buy(id: String) -> bool:
	return int(stock.get(id, 0)) > 0 and coins >= Rules.price(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	coins -= Rules.price(id)
	stock[id] = int(stock[id]) - 1
	if id.begins_with("egg_"):
		eggs[id.trim_prefix("egg_")] += 1
	else:
		fruits[id] = fruits.get(id, 0) + 1
	_done()
	return true


func restock() -> void:
	stock = Rules.roll_stock()
	_done()


# --- mystery chest ---

## The gift for the first won race. It waits until the player opens the chest.
func has_free_chest() -> bool:
	return settings.free_chest in ["won", "shown"]


## Once per player: later wins change nothing.
func _count_win() -> void:
	_count("wins")
	if settings.free_chest == "":
		settings.free_chest = "won"


## The player was told about the gift and saw where the chest is.
func free_chest_shown() -> void:
	settings.free_chest = "shown"
	save()


func can_open_mystery_chest() -> bool:
	return has_free_chest() or coins >= int(Rules.data.mystery_chest.price)


## Pays and returns what was inside: {"brushes": [ids], "souls": [what _find_soul() says]}.
## Every rarity has its own chance, so there can be up to three souls, the best one last.
## Empty without coins.
func open_mystery_chest() -> Dictionary:
	if not can_open_mystery_chest():
		return {}
	var rule: Dictionary = Rules.data.mystery_chest
	if has_free_chest():
		settings.free_chest = "used"
	else:
		coins -= int(rule.price)
	var ids: Array = Rules.brushes.keys()
	ids.shuffle()
	var found := {"brushes": ids.slice(0, int(rule.brushes)), "souls": []}
	for id: String in found.brushes:
		brushes[id] = brushes.get(id, 0) + 1
	for rarity: String in rule.chances:
		if randf() * 100.0 < rule.chances[rarity]:
			found.souls.append(_find_soul(Rules.hidden_of(rarity).pick_random()))
	_done()
	return found


## {"soul": id, "count": parts}, with "shards" instead of a new part if the soul was complete.
func _find_soul(id: String) -> Dictionary:
	var count := int(hidden_souls.get(id, 0))
	if is_soul_complete(id):
		var gift := int(Rules.data.shards.duplicate[Rules.animals_to_wear[id].hidden])
		shards += gift
		return {"soul": id, "count": count, "shards": gift}
	hidden_souls[id] = count + 1
	return {"soul": id, "count": count + 1}


func is_soul_complete(id: String) -> bool:
	return hidden_souls.get(id, 0) >= Rules.animals_to_wear[id].parts.size()


func can_unlock_soul(id: String) -> bool:
	return id in Rules.hidden_animals and not is_soul_complete(id) and shards >= Rules.shard_price(id)


## Pays with shards for one more part of a hidden soul.
func unlock_soul(id: String) -> bool:
	if not can_unlock_soul(id):
		return false
	shards -= Rules.shard_price(id)
	hidden_souls[id] = int(hidden_souls.get(id, 0)) + 1
	_done()
	return true


# --- world map ---
# The functions change everything at once and save. The map shows it afterwards.

## Starts a new random map. Lives and relics stay after a won boss.
func new_map(keep := false, world := 1) -> void:
	run = MapRun.create(run if keep else null, world)
	stock = Rules.roll_stock()
	_done()


## Number of the island that is seen from the garden: the one of the map that runs.
func garden_world() -> int:
	if run == null or run.lives <= 0 or (run.is_over() and Rules.is_last_world(run.world)):
		return 1  # the next map begins there
	return run.world


## Makes sure there is a map that can be played.
func open_map() -> void:
	if run == null or run.is_over():
		if run and run.lives > 0 and not Rules.is_last_world(run.world):  # it was closed before the portal
			run = MapRun.create(run, Rules.world_after(run.world))
		else:
			run = MapRun.create()
		_done()
	elif run.has_changed:
		run.has_changed = false
		_done()


## The selected monster is on the island now: the run is its own until the next map.
func enter_world() -> void:
	if run.take(selected):
		_done()


## True if another monster started the run that is going on. Then the selected one can't
## go to the map.
func is_run_taken() -> bool:
	return run != null and not run.is_over() and not run.racers.is_empty() and not run.belongs_to(selected)


## The monster of the run that is going on. Null if there is none or if it was released.
func racer() -> MonsterData:
	if run == null or run.is_over():
		return null
	for monster in monsters:
		if run.belongs_to(monster):
			return monster
	return null


func open_chest(stop: Vector2i) -> Dictionary:
	var rule: Dictionary = Rules.data.map.chest
	var found := {"coins": randi_range(int(rule.coins[0]), int(rule.coins[1]))}
	if randf() < rule.relic_chance:
		found.relic = Rules.random_relic("green", run.relics)
	run.complete(stop)
	return _receive(found)


## What the relics add to a stat.
func relic_bonus(stat: String) -> float:
	return Rules.relic_bonus(run.relics, selected, stat)


## Up to three relics to choose from.
func roll_relics() -> Array[String]:
	var rule: Dictionary = Rules.data.map.relic_event
	var list: Array[String] = []
	for i in 60:
		if list.size() < int(rule.choices):
			var id := Rules.random_relic(Rules.pick({"green": rule.green, "blue": rule.blue, "purple": rule.purple}), run.relics + list)
			if id != "":
				list.append(id)
	return list


## With an empty id there were no relics left, so there are coins instead.
func take_relic(stop: Vector2i, id: String) -> Dictionary:
	run.complete(stop)
	return _receive({"relic": id} if id != "" else {"coins": int(Rules.data.map.relic_event.coins_if_none_left)})


## Returns true if the monster got a life back.
func rest(stop: Vector2i) -> bool:
	var tired := run.lives < int(Rules.data.map.lives)
	run.lives += int(tired)
	run.complete(stop)
	run.shop = _roll_shop()
	_done()
	return tired


# The little dragon at the resting spots.

## Every relic can be swapped once, for another one of the same rarity. No relic is offered
## twice, and nothing that the player has.
func _roll_shop() -> Dictionary:
	var mine := run.relics.duplicate()
	mine.shuffle()
	var taken: Array = run.relics.duplicate()
	var swaps := []
	for id in mine:
		var other := Rules.random_relic(Rules.relics[id].rarity, taken)
		if other != "" and swaps.size() < int(Rules.data.map.shop.swaps):
			taken.append(other)
			swaps.append({"give": id, "get": other, "done": false})
	return {"swaps": swaps, "sold": false}


func can_visit_shop() -> bool:
	return run != null and not run.shop.is_empty() and run.place != MapRun.START and run.kind(run.place) == "rest"


func swap_relic(number: int) -> bool:
	if not can_visit_shop() or number >= run.shop.swaps.size():
		return false
	var swap: Dictionary = run.shop.swaps[number]
	var place := run.relics.find(swap.give)
	if swap.done or place < 0:
		return false
	run.relics[place] = swap["get"]
	swap.done = true
	_count("shop")
	_done()
	return true


## Relics that the secret one can be.
func _secret_relics() -> Array:
	var offered: Array = run.shop.swaps.map(func(swap: Dictionary) -> String: return swap["get"])
	return Rules.relics.keys().filter(func(id: String) -> bool: return id not in run.relics and id not in offered)


func can_buy_relic() -> bool:
	return can_visit_shop() and not run.shop.sold and coins >= int(Rules.data.map.shop.relic_price) and not _secret_relics().is_empty()


## Returns the id of the new relic, or "".
func buy_relic() -> String:
	if not can_buy_relic():
		return ""
	var rule: Dictionary = Rules.data.map.relic_event
	var chances := {}
	var secret := _secret_relics()
	for id: String in secret:  # only rarities that are left
		chances[Rules.relics[id].rarity] = rule[Rules.relics[id].rarity]
	var rarity := Rules.pick(chances)
	var found: String = secret.filter(func(id: String) -> bool: return Rules.relics[id].rarity == rarity).pick_random()
	coins -= int(Rules.data.map.shop.relic_price)
	run.relics.append(found)
	run.shop.sold = true
	_count("shop")
	_done()
	return found


## Places 1 to 3 bring rewards. "difficulty" is only for the boss.
func win_race(stop: Vector2i, rank: int, difficulty := "normal") -> Dictionary:
	var rule: Dictionary = Rules.data.map.race
	var kind := run.kind(stop)
	var is_boss := kind == "boss"
	var world := Rules.world(run.world)
	var found := {"coins": int(rule.coins[rank - 1]) * (int(Rules.data.map.boss[difficulty].coins) if is_boss else 1), "dna": []}
	if randf() < rule.bonus_chance:
		found.coins += randi_range(int(rule.bonus_coins[0]), int(rule.bonus_coins[1]))
	found.coins = roundi(found.coins * world.coins)
	var chances := {"run": 1.0, "climb": 1.0, "swim": 1.0, "fly": 1.0}
	for stat in MapRun.stats_of(kind):
		chances[stat] = 2.0
	for i in 4 - rank:
		found.dna.append([Rules.dna_for(Rules.pick(chances)), Rules.pick(world.dna_quality)])
	if randf() < rule.relic_chance[rank - 1]:
		found.relic = Rules.random_relic(Rules.pick({"green": rule.green, "blue": rule.blue, "purple": rule.purple}), run.relics)
	if is_boss:
		found.dna.append(["injector", "light"])
		found.treasure = Rules.pick_treasure(world.treasure)
		worlds_open = maxi(worlds_open, mini(run.world + 1, Rules.worlds.size()))
		if difficulty == "normal" and world.id not in first_wins:
			first_wins.append(world.id)
			found.egg = ["light", "dark"].pick_random()
			found.first_win = true
		elif randf() < Rules.data.map.boss[difficulty].egg:
			found.egg = Rules.EGGS.pick_random()
	if rank == 1:
		for stat in MapRun.stats_of(kind):
			_collect("skills", stat)
	if is_boss:
		_count(world.id + "_boss")
		if difficulty == "extreme":
			_count("extreme")
		if run.lives >= int(Rules.data.map.lives):
			_count("untouched")
	run.complete(stop)
	_count_win()
	return _receive(found)


## Counts a race of the selected monster. Every 10 races it loses 1 stamina, but never
## the last one. Returns true if that happened.
func count_race() -> bool:
	selected.races += 1
	var tired: bool = selected.races % int(Rules.data.race.stamina_drops_every) == 0 and selected.stats.stamina > 1.0
	if tired:
		selected.stats.stamina = maxf(1.0, selected.stats.stamina - 1.0)
	_done()
	return tired


## Costs a life and some love.
func lose_race() -> void:
	var rule: Dictionary = Rules.data.map
	run.lives -= 1
	selected.love = Rules.add_love(selected.love, -rule.lost_love - (rule.lost_love_all_lives if run.lives <= 0 else 0.0))
	_done()


## The Special Boss can be tried once per map. Losing costs nothing.
## A holy champion leaves a light egg, a dark one a dark egg, a wild one a basic egg.
func finish_special(won: bool, egg: String) -> Dictionary:
	run.special_used = true
	if won:
		_count("special")
		_count_win()
	var coins: Array = Rules.world(run.world).special.coins
	return _receive({"coins": randi_range(int(coins[0]), int(coins[1])), "egg": egg} if won else {})


## Puts the things where they belong. "found" can have coins, dna, egg, treasure and relic.
func _receive(found: Dictionary) -> Dictionary:
	coins += int(found.get("coins", 0))
	for item: Array in found.get("dna", []):
		dna[item[0]][item[1]] += 1
	if found.has("egg"):
		eggs[found.egg] += 1
	if found.has("treasure"):
		fruits[found.treasure] = fruits.get(found.treasure, 0) + 1
	if found.get("relic", "") == "":
		found.erase("relic")
	else:
		run.relics.append(found.relic)
	_done()
	return found


# --- achievements ---

func _count(what: String) -> void:
	_raise(what, int(progress.get(what, 0)) + 1)


## Never goes down again, so an achievement stays even if the monster leaves.
func _raise(what: String, value: int) -> void:
	_change(what, maxi(value, int(progress.get(what, 0))))


func _collect(what: String, thing: String) -> void:
	var list: Array = progress.get(what, []).duplicate()
	if thing not in list:
		list.append(thing)
		_change(what, list)


func _change(what: String, value: Variant) -> void:
	var before := Rules.achievements.keys().filter(is_achieved)
	progress[what] = value
	for id: String in Rules.achievements:
		if id not in before and is_achieved(id):
			_just_achieved.append(id)


## Those that can be seen from the monsters and the parts that were found.
func _look_for_achievements() -> void:
	if first_egg:
		return
	var values := {"monsters": monsters.size(), "love": 0, "mix": 0, "king": 0, "soul": 0}
	for monster in monsters:
		values.love = maxi(values.love, floori(monster.love))
		var animals := {}
		for animal: String in monster.equip.values():
			animals[animal] = true
		values.mix = maxi(values.mix, animals.size())
		values.king = maxi(values.king, int(monster.beast_level >= 2))
	values.soul = int(Rules.hidden_animals.any(is_soul_complete))
	for what: String in values:
		if values[what] > int(progress.get(what, 0)):
			_raise(what, values[what])


## Saves from before the achievements get those that they can still prove.
func _use_achievements(saved: Variant) -> void:
	if saved is Dictionary:
		var counts: Variant = saved.get("progress")
		for id: String in Rules.achievements if counts is Dictionary else {}:
			var what: String = Rules.achievements[id].counts
			if counts.get(what) is float:
				progress[what] = maxi(0, int(counts[what]))
			elif counts.get(what) is Array:
				progress[what] = MapRun.RACE_KINDS.filter(func(stat: String) -> bool: return stat in counts[what])
	else:
		progress = {"wins": int(settings.free_chest != ""), "noob_boss": int("noob" in first_wins), "moon_boss": int("moon" in first_wins)}
	_look_for_achievements()
	var paid: Variant = saved.get("claimed") if saved is Dictionary else null
	for id: String in Rules.achievements if paid is Array else {}:
		if id in paid and is_achieved(id):
			claimed.append(id)
	_just_achieved = []


## How far it is, not more than its goal.
func achievement_count(id: String) -> int:
	var value: Variant = progress.get(Rules.achievements[id].counts, 0)
	return mini(value.size() if value is Array else int(value), int(Rules.achievements[id].goal))


func is_achieved(id: String) -> bool:
	return achievement_count(id) >= int(Rules.achievements[id].goal)


func can_claim(id: String) -> bool:
	return is_achieved(id) and id not in claimed


## Pays the coins, once.
func claim(id: String) -> int:
	if not can_claim(id):
		return 0
	var reward := Rules.achievement_reward(id)
	claimed.append(id)
	coins += reward
	_done()
	return reward


func count_perfect_start() -> void:
	_count("perfect")
	_done()


# --- test gifts, until races give rewards ---

func gift_coins() -> void:
	coins += int(Rules.data.test_gifts.coins)
	_done()


func test_chest_coins() -> void:
	coins += int(Rules.data.test_gifts.chest_coins)
	_done()


func test_shards() -> void:
	shards += int(Rules.data.test_gifts.shards)
	_done()


## Gives all parts of all hidden souls, or takes them away again.
func test_hidden_souls() -> void:
	var has_all := Rules.hidden_animals.all(is_soul_complete)
	for id in Rules.hidden_animals:
		hidden_souls[id] = 0 if has_all else Rules.animals_to_wear[id].parts.size()
	for monster in monsters:
		monster.check_parts()
	_done()


func gift_eggs() -> void:
	for egg in Rules.EGGS:
		eggs[egg] += int(Rules.data.test_gifts.eggs)
	_done()


func gift_dna() -> void:
	for animal in Rules.animals:
		for quality in Rules.QUALITIES:
			if animal != "injector" or quality == "light":
				dna[animal][quality] += int(Rules.data.test_gifts.dna)
	_done()


func test_open_worlds() -> void:
	worlds_open = Rules.worlds.size()
	_done()


func test_max_stats(for_all_parts := false) -> void:
	for stat in Rules.stats:
		selected.stats[stat] = float(Rules.data.stats.stamina_max) if stat == "stamina" else float(Rules.data.test_gifts["all_parts_stat" if for_all_parts else "max_stat"])
	_done()


## Parts that need higher stats come off.
func test_reset_stats() -> void:
	for stat in Rules.stats:
		selected.stats[stat] = float(Rules.data.stats.start)
	selected.check_parts()
	_done()


func _take(bag: Dictionary, id: String) -> bool:
	if int(bag.get(id, 0)) <= 0:
		return false
	bag[id] -= 1
	_done()
	return true
