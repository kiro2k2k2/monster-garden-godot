extends Node
## The player's progress: monsters, items, coins and the shop. Saves itself after
## every change. Scenes ask this node to do things and listen to its signals.

## Something changed that menus show.
signal changed
## The selected monster is another one now.
signal selection_changed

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
## the tester tools are shown, the tutorial was seen and its gift was given.
var settings: Dictionary = {}
## Text key of a message about loading, or empty.
var load_message := ""
var save_works := true


# --- saving ---

func start() -> void:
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
		"coins": coins, "eggs": eggs, "fruits": fruits, "brushes": brushes, "dna": dna, "stock": stock, "settings": settings}, "\t")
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
	_take_counts(saved.get("eggs"), eggs, Rules.EGGS)
	_take_counts(saved.get("fruits"), fruits, Rules.fruits.keys())
	_take_counts(saved.get("brushes"), brushes, Rules.brushes.keys())
	var saved_dna: Variant = saved.get("dna")
	for animal in Rules.animals:
		if saved_dna is Dictionary:
			_take_counts(saved_dna.get(animal), dna[animal], Rules.QUALITIES)
	if saved.get("stock") is Dictionary:
		stock = saved.stock
	else:
		stock = Rules.roll_stock()
	var saved_settings: Variant = saved.get("settings")
	if saved_settings is Dictionary:
		for volume: String in ["music", "sounds"]:
			if saved_settings.get(volume) is float:
				settings[volume] = clampf(saved_settings[volume], 0.0, 1.0)
		if Rules.songs.has(saved_settings.get("song")):
			settings.song = saved_settings.song
		if saved_settings.get("language") in ["en", "de"]:
			settings.language = saved_settings.language
			Rules.language = settings.language
		for option: String in ["cheats", "tutorial_done", "tutorial_gift"]:
			if saved_settings.get(option) is bool:
				settings[option] = saved_settings[option]
	return true


func _empty() -> void:
	monsters = []
	selected = null
	coins = 0
	eggs = {"basic": 0, "light": 0, "dark": 0}
	fruits = {}
	brushes = {}
	stock = {}
	settings = {"music": 0.5, "sounds": 0.8, "song": Rules.songs.keys()[0],
		"language": "", "cheats": true, "tutorial_done": false, "tutorial_gift": false}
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
	save()
	changed.emit()


# --- monsters ---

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
	return _take(brushes if Rules.brushes.has(id) else fruits, id)


func take_egg(egg: String) -> bool:
	return _take(eggs, egg)


func take_dna(animal: String, quality: String) -> bool:
	if animal == "injector" and selected.stats.stamina >= Rules.data.stats.stamina_max:
		return false
	return _take(dna[animal], quality)


## Returns the message to show. The same goes for the next functions.
func give_fruit(monster: MonsterData, id: String) -> String:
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


func give_brush(monster: MonsterData, id: String) -> String:
	monster.brush = id
	_done()
	return Rules.text("new_color", {"name": monster.name, "color": Rules.brushes[id].color[Rules.language]})


func give_egg(monster: MonsterData, egg: String) -> String:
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
	var old_souls := {}
	for id: String in Rules.animals_to_wear:
		old_souls[id] = monster.souls(id)
	var amount: float = 1.0 if animal == "injector" else Rules.data.dna.quality[quality]
	monster.stats[stat] = Rules.one_digit(monster.stats[stat] + amount)
	if stat == "stamina":
		monster.stats[stat] = minf(monster.stats[stat], Rules.data.stats.stamina_max)
	_done()
	# One stat can unlock parts of several animals at once.
	var unlocked := PackedStringArray()
	for id: String in old_souls:
		if monster.souls(id) > old_souls[id]:
			unlocked.append("%s %d/%d" % [Rules.item_name(Rules.animals_to_wear[id]), monster.souls(id), Rules.animals_to_wear[id].parts.size()])
	if not unlocked.is_empty():
		return Rules.text("soul_unlocked", {"name": monster.name, "parts": ", ".join(unlocked)})
	return Rules.text("ate_dna", {"name": monster.name, "dna": Rules.text("dna_" + animal), "amount": Rules.number(amount), "stat": Rules.text("stat_" + stat)})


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


func choose_language(language: String) -> void:
	settings.language = language
	Rules.language = language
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
	return coins >= Rules.price(id) and (Rules.brushes.has(id) or int(stock.get(id, 0)) > 0)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	coins -= Rules.price(id)
	if Rules.brushes.has(id):
		brushes[id] = brushes.get(id, 0) + 1
	else:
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


# --- test gifts, until races give rewards ---

func gift_coins() -> void:
	coins += int(Rules.data.test_gifts.coins)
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
