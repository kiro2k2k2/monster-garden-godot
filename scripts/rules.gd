extends Node
## Loads rules, fruits and texts from the data folder.
## Balance numbers belong in data/*.json, not in the code.

var data: Dictionary = {}
var fruits: Dictionary = {}
var texts: Dictionary = {}
## "en" or "de". A language switch in the game comes in a later phase.
var language := "en"


func _ready() -> void:
	data = _read("res://data/rules.json")
	texts = _read("res://data/texts.json")
	for fruit: Dictionary in _read("res://data/fruits.json"):
		fruits[fruit.id] = fruit


func text(key: String, values: Dictionary = {}) -> String:
	var entry: Dictionary = texts.get(key, {})
	return String(entry.get(language, entry.get("en", key))).format(values)


func fruit_name(id: String) -> String:
	return fruits[id].name[language]


## Seconds between dashes in a race. More love means more frequent dashes.
func dash_cooldown(love: float) -> float:
	var rule: Dictionary = data.dash_cooldown
	var steps := floorf(absf(love) / 10.0) * signf(love)
	return rule.base_seconds * (1.0 - rule.change_per_10_love * steps)


func add_love(love: float, amount: float) -> float:
	return clampf(love + amount, data.love.min, data.love.max)


func _read(path: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed != null, "Could not read " + path)
	return parsed
