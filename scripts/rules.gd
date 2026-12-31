extends Node
## Loads rules, fruits and texts from the data folder and answers rule questions.
## Balance numbers belong in data/*.json, not in the code.

const EGGS: Array[String] = ["basic", "light", "dark"]
const QUALITIES: Array[String] = ["light", "medium", "heavy"]

var data: Dictionary = {}
var fruits: Dictionary = {}
var brushes: Dictionary = {}
## Rare things from the bosses. They are fed like fruit, but give stats instead of love.
var treasures: Dictionary = {}
## The islands in their order. World 1 is the first one.
var worlds: Array = []
var texts: Dictionary = {}
var stats: Array[String] = []
var animals: Array[String] = []
## Soul Link animals by id, see data/animals.json.
var animals_to_wear: Dictionary = {}
## Those that every monster can earn with its stats, and those from the mystery chest.
var common_animals: Array[String] = []
var hidden_animals: Array[String] = []
## Songs of the jukebox by id, see data/songs.json.
var songs: Dictionary = {}
## Relics of the world map by id, see data/relics.json.
var relics: Dictionary = {}
## Achievements by id, see data/achievements.json. "counts" is what Game counts for it.
var achievements: Dictionary = {}
## All languages with their own name. A new one also needs its texts in data/, a case in
## flag.gd, and a font if Fredoka doesn't have its letters.
const LANGUAGES := {"en": "English", "de": "Deutsch", "ja": "日本語"}
## One of LANGUAGES. Game.choose_language() changes and saves it.
var language := "en"
var _phrase_ends: RegEx


func _ready() -> void:
	data = _read("res://data/rules.json")
	texts = _read("res://data/texts.json")
	for fruit: Dictionary in _read("res://data/fruits.json"):
		fruits[fruit.id] = fruit
	for brush: Dictionary in _read("res://data/brushes.json"):
		brushes[brush.id] = brush
	worlds = _read("res://data/worlds.json")
	for treasure: Dictionary in _read("res://data/treasures.json"):
		treasures[treasure.id] = treasure
		if treasure.has("one_stat"):
			_add_colors(treasure)
	for animal: Dictionary in _read("res://data/animals.json"):
		animals_to_wear[animal.id] = animal
		(hidden_animals if animal.has("hidden") else common_animals).append(animal.id)
	for song: Dictionary in _read("res://data/songs.json"):
		songs[song.id] = song
	for relic: Dictionary in _read("res://data/relics.json"):
		relics[relic.id] = relic
	for achievement: Dictionary in _read("res://data/achievements.json"):
		achievements[achievement.id] = achievement
	stats.assign(data.stats.order)
	animals.assign(data.dna.animals.keys())


## With a touch screen a text with "_touch" at the end of its key comes first.
func text(key: String, values: Dictionary = {}) -> String:
	if Phone.is_touch and texts.has(key + "_touch"):
		key += "_touch"
	var entry: Dictionary = texts.get(key, {})
	return with_breaks(String(entry.get(language, entry.get("en", key))).format(values))


func item_name(item: Dictionary) -> String:
	return in_language(item.name)


## For texts in data files: {"en": ..., "de": ..., "ja": ...}.
func in_language(words: Dictionary) -> String:
	return with_breaks(words.get(language, words.en))


## Japanese has no spaces, and the web build can't find the places for line breaks. So this puts
## invisible spaces where a new phrase starts: after 、 and 。, and where kana lead to a kanji,
## a katakana or a number. Not after お and ご, they belong to the word behind them.
func with_breaks(words: String) -> String:
	if language != "ja":
		return words
	if _phrase_ends == null:
		_phrase_ends = RegEx.create_from_string("(?<=[、。！？…])(?![、。！？…）」：\\s]|$)|(?<=[ぁ-ん])(?<![おご])(?=[一-龯々ァ-ヶ0-9「（])")
	return _phrase_ends.sub(words, "\u200b", true)


## "Run, Climb and Swim"
func list_of(names: Array) -> String:
	if language == "ja":
		return "、".join(names)
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " %s " % text("and") + names[-1]


## 1.0 is shown as "1" and 1.5 as "1.5".
func number(value: float) -> String:
	var rounded := one_digit(value)
	return "%d" % int(rounded) if is_equal_approx(rounded, roundf(rounded)) else "%.1f" % rounded


## A bonus beside a stat, or nothing. Very small ones have two digits: "+0.02".
func bonus(value: float) -> String:
	if value < 0.005:
		return ""
	return "+" + ("%.2f" % value if value < 0.05 else number(value))


## Rounds like Math.round(x * 10) / 10 in the browser game.
func one_digit(value: float) -> float:
	return floorf(value * 10.0 + 0.5) / 10.0


# --- love ---

## Seconds between dashes in a race. More love means more frequent dashes.
func dash_cooldown(love: float) -> float:
	var rule: Dictionary = data.dash_cooldown
	var steps := floorf(absf(love) / 10.0) * signf(love)
	return rule.base_seconds * (1.0 - rule.change_per_10_love * steps)


func add_love(love: float, amount: float) -> float:
	return clampf(love + amount, data.love.min, data.love.max)


func world(number: int) -> Dictionary:
	return worlds[number - 1]


func world_name(number: int) -> String:
	return in_language(world(number).name)


func is_last_world(number: int) -> bool:
	return number == worlds.size()


## The world behind the portal. After the last one it begins again.
func world_after(number: int) -> int:
	return number % worlds.size() + 1


## The chance in percent to find one part of this hidden soul in the mystery chest.
func soul_chance(id: String) -> float:
	var rarity: String = animals_to_wear[id].hidden
	return float(data.mystery_chest.chances[rarity]) / hidden_of(rarity).size()


func hidden_of(rarity: String) -> Array[String]:
	return hidden_animals.filter(func(id: String) -> bool: return animals_to_wear[id].hidden == rarity)


## What one part of this hidden soul costs.
func shard_price(id: String) -> int:
	return int(data.shards.unlock[animals_to_wear[id].hidden])


## "Run" or "Run + Swim" for the kind of a race stop.
func skills_text(kind: String) -> String:
	return " + ".join(MapRun.stats_of(kind).map(func(stat: String) -> String: return text("stat_" + stat)))


## A treasure for one stat comes in four colors, "monkeystaff_run" and so on. Only these
## are won and fed. The entry without a color is for the Codex and for texts.
func _add_colors(treasure: Dictionary) -> void:
	for stat: String in data.stats.order:
		if stat != "stamina":
			var id := "%s_%s" % [treasure.id, stat]
			treasures[id] = {"id": id, "name": treasure.name, "stats": {stat: treasure.one_stat}, "color": data.stats.colors[stat], "from": treasure.from, "color_of": treasure.id}


## The four colors of a treasure, or nothing if it has only one look.
func treasure_colors(id: String) -> Array:
	return treasures.keys().filter(func(other: String) -> bool: return treasures[other].get("color_of", "") == id)


## What the boss really gives: one of the colors by chance.
func pick_treasure(id: String) -> String:
	var all := treasure_colors(id)
	return id if all.is_empty() else all.pick_random()


## "+5 Run" or "+5 in one stat"
func treasure_text(id: String) -> String:
	if treasures[id].has("one_stat"):
		return text("treasure_one_stat", {"count": int(treasures[id].one_stat)})
	var gifts: Dictionary = treasures[id].stats
	return ", ".join(gifts.keys().map(func(stat: String) -> String: return "+%d %s" % [int(gifts[stat]), text("stat_" + stat)]))


func achievement_reward(id: String) -> int:
	return int(data.achievements[achievements[id].level])


# --- alignment: -100 is devilish, 0 neutral, 100 angelic ---

## The label entry from rules.json for this alignment, without Beast and King.
func alignment_label(align: float) -> Dictionary:
	for label: Dictionary in data.alignment.labels:
		if (label.has("from") and align >= label.from) or (label.has("above") and align > label.above):
			return label
	return data.alignment.labels.back()


## The label a monster shows. Calm monsters can be Beast or King.
func alignment_of(monster: MonsterData) -> Dictionary:
	if monster.beast_level > 0:
		return data.alignment.king if monster.beast_level >= 2 else data.alignment.beast
	return alignment_label(monster.align)


## How much an egg changes the alignment. It gets harder near the ends.
func alignment_gain(align: float, egg: String) -> float:
	var rule: Dictionary = data.alignment
	if egg == "basic":
		return -align if absf(align) <= rule.calm_within else -signf(align) * rule.basic_egg_step
	var way := 1.0 if egg == "light" else -1.0
	if align == 0.0 or signf(align) == way:
		return way * rule.egg_step * maxf(0.12, 1.0 - absf(align) / 120.0)
	return way * rule.egg_step


## Extra stat points from the alignment, used in races. Never added to the stats.
func alignment_boost(monster: MonsterData, stat: String) -> float:
	var label := alignment_of(monster)
	return monster.stats[stat] * label.boost / 100.0 if stat in label.stats else 0.0


## Bonus as shown in the panel: steps of a half, tiny ones are hidden.
func shown_boost(boost: float) -> float:
	return 0.0 if boost < 0.4 else maxf(0.5, floorf(boost * 2.0 + 0.5) / 2.0)


# --- shop ---

## A new random stock: item id -> how many.
func roll_stock() -> Dictionary:
	var stock := {}
	for id: String in fruits:
		var tier: int = fruits[id].tier
		if randf() < maxf(0.3, 0.9 - tier * 0.06):
			stock[id] = randi_range(2, 5) if tier <= 3 else (randi_range(1, 3) if tier <= 6 else randi_range(1, 2))
	while stock.size() < 3:
		var id: String = fruits.keys().pick_random()
		if not stock.has(id):
			stock[id] = randi_range(1, 2)
	for egg in EGGS:
		stock["egg_" + egg] = randi_range(1, 2) if randf() < data.shop.egg_chance[egg] else 0
	return stock


func price(id: String) -> int:
	if id.begins_with("egg_"):
		return int(data.shop.egg_price)
	return int(fruits[id].price)


# --- world map ---

## A random entry. "chances" is a dictionary: what -> how likely.
func pick(chances: Dictionary) -> String:
	var all := 0.0
	for chance: float in chances.values():
		all += chance
	var dice := randf() * all
	for what: String in chances:
		dice -= chances[what]
		if dice < 0.0:
			return what
	return chances.keys().back()


## A random relic that isn't in "without", or "" if there is none of this rarity.
func random_relic(rarity: String, without: Array) -> String:
	var list := relics.keys().filter(func(id: String) -> bool: return relics[id].rarity == rarity and id not in without)
	return "" if list.is_empty() else String(list.pick_random())


## What these relics add to a stat of the monster. Each one gives its fixed amount or its
## percentage of the monster's own stat, whichever is higher.
func relic_bonus(ids: Array[String], monster: MonsterData, stat: String) -> float:
	var bonus := 0.0
	for id in ids:
		if relics[id].effect.has(stat):
			bonus += maxf(relics[id].effect[stat], monster.stats[stat] * relics[id].percent / 100.0)
	return bonus


func dna_for(stat: String) -> String:
	return data.dna.animals.find_key(stat)


func _read(path: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed != null, "Could not read " + path)
	return parsed
