class_name MonsterData
extends RefCounted
## Everything the game remembers about one monster. This is what gets saved.

var seed_number := 0
var name := ""
## The egg it hatched from: "basic", "light" or "dark".
var born := "basic"
var align := 0.0
var love := 0.0
var stats: Dictionary = {}
## How many basic eggs it ate while calm, and what it became: 1 Beast, 2 King.
var calm_eggs := 0
var beast_level := 0
## Colour brush id, or empty for its own colour.
var brush := ""
## Races so far. Stamina gets less now and then.
var races := 0
## Worn animal parts: slot -> animal, for example "ears" -> "rabbit".
var equip: Dictionary = {}


static func hatch(egg: String) -> MonsterData:
	var monster := MonsterData.new()
	monster.seed_number = MonsterLook.random_seed()
	monster.name = MonsterLook.name_from_seed(monster.seed_number)
	monster.born = egg
	var start := (randf() - 0.5) * 8.0
	if egg == "light":
		start = 25.0 + randf() * 6.0
	elif egg == "dark":
		start = -25.0 - randf() * 6.0
	monster.align = Rules.one_digit(start)
	monster.love = Rules.data.love.start
	for stat in Rules.stats:
		monster.stats[stat] = float(Rules.data.stats.start)
	return monster


func look() -> MonsterLook:
	var result := MonsterLook.from_seed(seed_number)
	if brush != "":
		result.hue = Rules.brushes[brush].hue
	result.align = align
	result.beast_level = beast_level
	result.equip = equip.duplicate()
	return result


# --- Soul Link ---

## How many parts of this animal the monster may wear. Every 10 points in all stats
## the animal needs give one, up to all its parts: 5, or 6 for animals with wings.
func souls(animal: String) -> int:
	var rule: Dictionary = Rules.animals_to_wear[animal]
	if rule.has("hidden"):  # found in the mystery chest, for all monsters
		return mini(Game.hidden_souls.get(animal, 0), rule.parts.size())
	var count: int = rule.parts.size()
	for stat: String in rule.needs:
		count = mini(count, int((stats[stat] + 0.0001) / rule.step))
	return count


func worn(animal: String) -> int:
	return equip.values().count(animal)


## What the worn hidden souls add to this stat, a percentage of the monster's own value. It
## is never a part of the stats, so it is gone when the parts come off.
func hidden_bonus(stat: String) -> float:
	if stat == "stamina":
		return 0.0
	var worn_parts := equip.values().filter(func(animal: String) -> bool: return animal in Rules.hidden_animals).size()
	return stats[stat] * Rules.data.mystery_chest.percent_per_part * worn_parts / 100.0


func can_wear(slot: String, animal: String) -> bool:
	if not Rules.animals_to_wear.has(animal) or slot not in Rules.animals_to_wear[animal].parts:
		return false
	return equip.get(slot, "") == animal or worn(animal) < souls(animal)


## Takes off parts the stats don't allow any more.
func check_parts() -> void:
	for i in range(AnimalParts.SLOTS.size() - 1, -1, -1):
		var animal: String = equip.get(AnimalParts.SLOTS[i], "")
		if animal != "" and worn(animal) > souls(animal):
			equip.erase(AnimalParts.SLOTS[i])


## No longer Beast or King.
func lose_form() -> void:
	beast_level = 0
	calm_eggs = 0


func to_save() -> Dictionary:
	return {"seed": seed_number, "name": name, "born": born, "align": align, "love": love,
		"stats": stats.duplicate(), "calm_eggs": calm_eggs, "beast_level": beast_level, "brush": brush, "equip": equip.duplicate(), "races": races}


## Returns null if the saved monster can't be used.
static func from_save(saved: Variant) -> MonsterData:
	if saved is not Dictionary or not (saved.get("seed") is float or saved.get("seed") is int):
		return null
	var monster := MonsterData.new()
	monster.seed_number = int(saved.seed)
	monster.name = str(saved.get("name", MonsterLook.name_from_seed(monster.seed_number)))
	monster.born = saved.get("born", "basic") if saved.get("born", "basic") in Rules.EGGS else "basic"
	monster.align = clampf(_number(saved.get("align"), 0.0), -100.0, 100.0)
	monster.love = Rules.add_love(_number(saved.get("love"), 0.0), 0.0)
	var saved_stats: Variant = saved.get("stats")
	for stat in Rules.stats:
		var value := _number(saved_stats.get(stat), 1.0) if saved_stats is Dictionary else 1.0
		monster.stats[stat] = minf(value, Rules.data.stats.stamina_max) if stat == "stamina" else value
	monster.calm_eggs = int(_number(saved.get("calm_eggs"), 0.0))
	monster.beast_level = clampi(int(_number(saved.get("beast_level"), 0.0)), 0, 2)
	if monster.beast_level > 0 and Rules.alignment_label(monster.align).id != "neutral":
		monster.lose_form()  # from a save before this rule
	monster.races = maxi(0, int(_number(saved.get("races"), 0.0)))
	monster.brush = saved.get("brush", "") if Rules.brushes.has(saved.get("brush", "")) else ""
	var saved_equip: Variant = saved.get("equip")
	if saved_equip is Dictionary:
		for slot in AnimalParts.SLOTS:
			if monster.can_wear(slot, str(saved_equip.get(slot, ""))):
				monster.equip[slot] = saved_equip[slot]
	return monster


static func _number(value: Variant, otherwise: float) -> float:
	return float(value) if value is float or value is int else otherwise
