class_name RaceSim
extends RefCounted
## The rules of a race: how fast everyone is, nitro, dash, rivals and relics. It has
## no pictures, so tests can run it quickly. All numbers come from the browser game.

## "dash", "section", "finished", "gas", "storm" or "recharged", and who.
signal happened(what: String, racer: Racer)

class Racer:
	var data: MonsterData
	var is_player := false
	## The Special Boss, or the leader of the boss race.
	var is_champion := false
	## What the Special Boss leaves behind.
	var egg := "basic"
	var nitro_seconds := 0.0
	## Far behind the player: free nitro until it is close again.
	var is_chasing := false
	## How far it has come. Everybody starts on the start line, at 0.
	var distance := 0.0
	var speed := 0.0
	var part := 0
	var is_dashing := false
	var is_using_nitro := false
	var dash_until := 0.0
	var slow_until := 0.0
	var is_finished := false
	var time := 0.0
	# Only rivals:
	var base: Dictionary = {}  # speed for each stat
	var next_dash := 0.0
	var nitro_from := 0.0
	var wave := 0.0

var track: RaceTrack
var racers: Array[Racer] = []
var player: Racer
## Seconds since GO.
var time := 0.0
var nitro := 0.0
var nitro_max := 0.0
var dash_cooldown := 6.0
var dash_ready := 0.0
## What the relics do, effect -> strength. For a stat it is what they add to it.
var effects: Dictionary = {}
## The ones the player has in this race.
var relics: Array[String] = []

## The numbers of the island, see worlds.json.
var _world: Dictionary
var _rule: Dictionary = Rules.data.race
var _next_gas := 0.0
## How much faster the dash of the player is that runs now.
var _dash_boost := 0.0


## "main" is the kind of the race, like "run" or "run+swim", and "row" its row on the map: later rivals are stronger.
## It can also be "boss", with a difficulty, "special", or "first" for the first race of a new player.
func _init(parts: Array[String], monster: MonsterData, own_relics: Array[String], main: String, row: int, difficulty := "normal", world := 1) -> void:
	_world = Rules.world(world)
	track = RaceTrack.new(parts)
	relics = own_relics
	for id in relics:
		var effect: Dictionary = Rules.relics[id].effect
		for what: String in effect:
			if what not in MapRun.RACE_KINDS:
				effects[what] = effects.get(what, 0.0) + effect[what]
	for stat in MapRun.RACE_KINDS:
		effects[stat] = Rules.relic_bonus(relics, monster, stat)
	player = Racer.new()
	player.data = monster
	player.is_player = true
	racers.append(player)
	nitro_max = _rule.nitro.seconds + clampf(monster.stats.stamina - 1.0, 0.0, _rule.nitro.most_from_stamina) + effects.get("nitro", 0.0)
	nitro = nitro_max
	dash_cooldown = maxf(_rule.dash.shortest_cooldown, Rules.dash_cooldown(monster.love) - effects.get("dashcd", 0.0))
	_next_gas = _rule.relics.gas_every
	if main == "special":
		_add_champion()
	elif main == "first":
		_add_first_rival()
	else:
		_add_rivals(main, row, difficulty)


## The DNA that the rivals of a race are made from, before the numbers of the world and the
## race. It fits the permanent stats of the player at this moment. A stat far above the other
## three counts only up to a limit. The stats this track needs count a bit more, and strong
## monsters get a small advantage. "extra" is what relics, worn parts and the alignment of
## the player add for one stat of the rivals, see rival_bonus(). Every world has a minimum.
static func reference_dna(stats: Dictionary, parts: Array[String], world: Dictionary, extra := 0.0) -> float:
	var rule: Dictionary = Rules.data.race.rivals.reference
	var all := 0.0
	for stat in MapRun.RACE_KINDS:
		all += stats[stat]
	var counted := {}
	var average := 0.0
	for stat in MapRun.RACE_KINDS:
		var others: float = (all - stats[stat]) / (MapRun.RACE_KINDS.size() - 1)
		counted[stat] = minf(stats[stat], others * rule.most_of_others)
		average += counted[stat] / MapRun.RACE_KINDS.size()
	var on_track := 0.0
	for part in parts:
		on_track += counted[part] / parts.size()
	var advantage: float = rule.most_advantage * maxf(0.0, average - 1.0) / (average + rule.advantage_slowness)
	return maxf(lerpf(average, on_track, rule.track_share) * (1.0 - advantage) + extra, world.least_dna)


func _add_rivals(main: String, row: int, difficulty: String) -> void:
	var is_boss := main == "boss"
	var costumes := _boss_costumes() if is_boss else []
	var rule: Dictionary = _rule.rivals
	# A world can have its own numbers for the boss.
	var boss_strength: float = _world.get("boss_strength", {}).get(difficulty, Rules.data.map.boss[difficulty].strength)
	var reference := {}
	for stat in MapRun.RACE_KINDS:
		reference[stat] = reference_dna(player.data.stats, track.parts, _world, rival_bonus(stat))
	var names: Array = rule.names.duplicate()
	names.shuffle()
	for i in int(rule.count):
		var racer := Racer.new()
		var strength: float = ((boss_strength if is_boss else rule.strength + rule.stronger_per_row * row) + randf_range(-0.5, 0.5) * rule.spread) * _world.rivals
		for stat in MapRun.RACE_KINDS:
			var focus: float = 1.0 if is_boss else (rule.main_stat if stat in MapRun.stats_of(main) else rule.other_stats)
			racer.base[stat] = speed_of(reference[stat] * strength * focus * (1.0 + randf_range(-0.5, 0.5) * rule.luck))
		_plan(racer)
		racer.data = MonsterData.hatch("basic")
		racer.data.name = names[i]
		racer.data.align = randf_range(-15.0, 15.0)
		if is_boss:
			racer.data.equip = full_costume(costumes[i])
			if i == 0:
				racer.data.name = "Rex"
				racer.is_champion = true
				racer.nitro_from = randf_range(rule.leader_nitro_start[0], rule.leader_nitro_start[1])
		else:
			_dress(racer.data)
		racers.append(racer)


## When a rival uses its dash and nitro.
func _plan(racer: Racer) -> void:
	var rule: Dictionary = _rule.rivals
	racer.next_dash = randf_range(rule.first_dash[0], rule.first_dash[1])
	racer.nitro_from = randf_range(rule.nitro_start[0], rule.nitro_start[1])
	racer.nitro_seconds = rule.nitro_seconds
	racer.wave = randf() * TAU


## The Special Boss: a holy or dark animal that copies most of the player's stats and
## is much better at the weakest ones. Like every rival it gets a share of the player's bonuses.
func _add_champion() -> void:
	var rule: Dictionary = Rules.data.map.special
	var racer := Racer.new()
	racer.is_champion = true
	racer.data = MonsterData.hatch("basic")
	var weakest := MapRun.RACE_KINDS.duplicate()
	weakest.shuffle()
	weakest.sort_custom(func(a: String, b: String) -> bool: return player.data.stats[a] < player.data.stats[b])
	for stat in MapRun.RACE_KINDS:
		racer.data.stats[stat] = player.data.stats[stat] * _world.special.stats
	for stat in weakest.slice(0, int(_world.special.weakest)):
		racer.data.stats[stat] += rule.weakest_bonus
	for stat in MapRun.RACE_KINDS:
		racer.data.stats[stat] += rival_bonus(stat)
		racer.base[stat] = speed_of(racer.data.stats[stat])
	_plan(racer)
	racers.append(racer)
	if _world.special.get("is_dragon", false):
		racer.data.align = 0.0
		racer.data.equip = full_costume("dragon")
		racer.data.name = Rules.text("champion_dragon")
		return
	if randf() < _world.special.wild_chance:
		racer.data.beast_level = randi_range(1, 2)
		racer.data.name = Rules.text("champion_" + ("beast" if racer.data.beast_level == 1 else "king"))
		return
	var is_holy := randf() < 0.5
	var animal: String = Rules.common_animals.filter(func(id: String) -> bool: return id != "dragon").pick_random()
	racer.data.align = rule.align * (1.0 if is_holy else -1.0)
	racer.egg = "light" if is_holy else "dark"
	racer.data.equip = full_costume(animal)
	racer.data.name = Rules.text("champion_holy" if is_holy else "champion_dark", {"animal": Rules.item_name(Rules.animals_to_wear[animal])})


## The only rival of the very first race. It looks like a fair one with 1 in every stat,
## but it is always slower, so that a new player wins.
func _add_first_rival() -> void:
	var racer := Racer.new()
	racer.data = MonsterData.hatch("basic")
	racer.data.name = Rules.text("first_race_rival")
	racer.data.equip = full_costume(_rule.first.rival_costume)
	for stat in MapRun.RACE_KINDS:
		racer.base[stat] = speed_of(racer.data.stats[stat]) * _rule.first.rival_speed
	_plan(racer)
	racers.append(racer)


static func full_costume(animal: String) -> Dictionary:
	var parts := {}
	for slot: String in Rules.animals_to_wear[animal].parts:
		parts[slot] = animal
	return parts


## Every boss rival is another animal: four that need few stats and one that needs more.
func _boss_costumes() -> Array:
	var list := []
	for i in _world.costumes.size():
		var fitting := Rules.common_animals.filter(func(id: String) -> bool: return Rules.animals_to_wear[id].needs.size() == int(_world.costume_needs[i]))
		fitting.shuffle()
		list += fitting.slice(0, int(_world.costumes[i]))
	list.shuffle()
	# The first one is Rex.
	if "dragon" in list:
		list.erase("dragon")
		list.push_front("dragon")
	return list


## Rivals wear random parts of two animals.
func _dress(monster: MonsterData) -> void:
	var rule: Dictionary = _rule.rivals
	var animals := [Rules.common_animals.pick_random(), Rules.common_animals.pick_random()]
	for slot in AnimalParts.SLOTS:
		var animal: String = animals[0 if randf() < rule.first_animal else 1]
		if randf() < rule.part_chance and slot in Rules.animals_to_wear[animal].parts:
			monster.equip[slot] = animal


func speed_of(value: float) -> float:
	return _rule.speed.base + _rule.speed.factor * sqrt(maxf(0.0, value))


## A stat of the player with everything that counts in this race.
func stat_value(stat: String) -> float:
	return player.data.stats[_used_stat(stat)] + bonus(stat)


## What relics, worn hidden parts and the alignment add to a stat of the player.
func bonus(stat: String) -> float:
	var from := _used_stat(stat)
	return player.data.hidden_bonus(from) + effects.get(from, 0.0) + Rules.alignment_boost(player.data, from)


## The share of the player's bonus that the rivals get in the same stat.
func rival_bonus(stat: String) -> float:
	return bonus(stat) * _rule.rivals.bonus_share


## With the Shadow Scroll the monster climbs with its run stat.
func _used_stat(stat: String) -> String:
	return "run" if stat == "climb" and effects.has("wall") else stat


func is_thunder_on() -> bool:
	return effects.has("thunder") and time < _rule.relics.thunder_seconds


## Average speed of the rivals on this ground.
func rival_speed(stat: String) -> float:
	var sum := 0.0
	for racer in racers:
		if not racer.is_player:
			sum += racer.base[stat]
	return sum / maxf(1.0, racers.size() - 1)


func can_dash() -> bool:
	return not player.is_finished and time >= dash_ready


## What pressing dash is worth while the countdown still runs, "left" seconds before the
## start: "" for nothing, "dash" or "perfect".
static func start_press(left: float) -> String:
	var rule: Dictionary = Rules.data.race.start
	if left > rule.dash_from:
		return ""
	return "dash" if left > rule.perfect_from else "perfect"


## How full the start meter is, 0 to 1. The red part at the top begins with the last second.
static func start_level(left: float) -> float:
	var rule: Dictionary = Rules.data.race.start
	var red: float = 1.0 - rule.perfect_share
	if left > rule.perfect_from:
		return red * clampf(inverse_lerp(Rules.data.race.countdown, rule.perfect_from, left), 0.0, 1.0)
	return lerpf(1.0, red, clampf(left / rule.perfect_from, 0.0, 1.0))


## "boost" is only given for a perfect start, which is stronger than a normal dash.
func dash(boost := 0.0) -> bool:
	if not can_dash():
		return false
	_dash_boost = maxf(boost, _rule.dash.boost)
	player.dash_until = time + _rule.dash.seconds
	dash_ready = time + dash_cooldown
	happened.emit("dash", player)
	if effects.has("storm"):
		for racer in racers:
			if not racer.is_player:
				racer.slow_until = maxf(racer.slow_until, time + _rule.relics.storm_seconds)
		happened.emit("storm", player)
	return true


func step(delta: float, wants_nitro: bool) -> void:
	time += delta
	if effects.has("beans") and not player.is_finished:
		_next_gas -= delta
		if _next_gas <= 0.0:
			_next_gas = _rule.relics.gas_every
			for racer in racers:
				if racer.distance < player.distance:
					racer.slow_until = maxf(racer.slow_until, time + _rule.relics.gas_seconds)
			happened.emit("gas", player)
	for racer in racers:
		if racer.is_finished:
			racer.speed *= pow(0.25, delta)
			racer.distance += racer.speed * delta
			continue
		var kind := track.parts[track.part_at(racer.distance)]
		if racer.is_player:
			_move_player(kind, delta, wants_nitro)
		else:
			_move_rival(racer, kind)
		racer.distance += racer.speed * delta
		if racer.distance >= track.length:
			racer.is_finished = true
			racer.is_dashing = false
			racer.is_using_nitro = false
			racer.time = time - (racer.distance - track.length) / racer.speed
			happened.emit("finished", racer)


func _move_player(kind: String, delta: float, wants_nitro: bool) -> void:
	var part := track.part_at(player.distance)
	if part != player.part:
		player.part = part
		if effects.has("robo") and kind == "climb" and dash_ready > time:
			dash_ready = time
			happened.emit("recharged", player)
		happened.emit("section", player)
	player.is_dashing = time < player.dash_until
	player.is_using_nitro = wants_nitro and nitro > 0.0
	if player.is_using_nitro:
		nitro = maxf(0.0, nitro - delta)
	var boost := 1.0
	if player.is_dashing:
		boost += _dash_boost + (_rule.relics.cloud_dash if effects.has("cloud") and kind == "fly" else 0.0)
	if player.is_using_nitro:
		boost += _rule.nitro.boost
	player.speed = speed_of(stat_value(kind) * (1.0 + _rule.relics.thunder_boost if is_thunder_on() else 1.0)) * boost
	if effects.has("gust") and kind == "fly":
		nitro = minf(nitro_max, nitro + _rule.relics.gust * delta)


func _move_rival(racer: Racer, kind: String) -> void:
	var rule: Dictionary = _rule.rivals
	if time >= racer.next_dash:
		racer.dash_until = time + _rule.dash.seconds
		racer.next_dash = time + rule.dash_every
	racer.part = track.part_at(racer.distance)
	racer.is_dashing = time < racer.dash_until
	racer.is_chasing = _should_chase(racer)
	racer.is_using_nitro = racer.is_chasing or (time >= racer.nitro_from and time < racer.nitro_from + racer.nitro_seconds)
	racer.speed = racer.base[kind] * (1.0 + (_rule.dash.boost if racer.is_dashing else 0.0) + (_rule.nitro.boost if racer.is_using_nitro else 0.0)) \
		* (1.0 + rule.wave * sin(time * 0.9 + racer.wave))
	if time < racer.slow_until:
		racer.speed *= 1.0 - _rule.relics.slow


## Rivals that fall far behind catch up, so that even a very strong monster feels chased.
## The gap is measured in shares of the whole track. An island can have its own numbers.
func _should_chase(racer: Racer) -> bool:
	if player.is_finished:
		return false
	var gap := (player.distance - racer.distance) / track.length
	var chase: Dictionary = _world.get("chase", _rule.chase)
	return gap > (chase.until if racer.is_chasing else chase.from)


## Everybody from first to last.
func order() -> Array[Racer]:
	var list := racers.duplicate()
	list.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.is_finished != b.is_finished:
			return a.is_finished
		return a.time < b.time if a.is_finished else a.distance > b.distance)
	return list


## 1 for the first.
func rank(racer: Racer) -> int:
	return order().find(racer) + 1


func is_over() -> bool:
	return racers.all(func(racer: Racer) -> bool: return racer.is_finished)


## Nobody has to wait for very slow racers. Their time is guessed.
func finish_all() -> void:
	for racer in racers:
		if not racer.is_finished:
			racer.is_finished = true
			racer.time = time + (track.length - racer.distance) / maxf(1.0, racer.speed)
