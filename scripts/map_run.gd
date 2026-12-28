class_name MapRun
extends RefCounted
## One try at the world map: the random paths, the lives, the relics and how far the
## monster came. The rules come from genRun() in the browser game.

## Stops that are not races. A race stop has its stat as kind: "run", "climb"... On an
## island with mixed races it has more: "run+swim", "run+climb+swim".
const OTHER_KINDS: Array[String] = ["chest", "relic", "rest", "boss"]
const RACE_KINDS: Array[String] = ["run", "climb", "swim", "fly"]
const PAIRS: Array[String] = ["run+climb", "run+swim", "run+fly", "climb+swim", "climb+fly", "swim+fly"]
const TRIPLES: Array[String] = ["run+climb+swim", "run+climb+fly", "run+swim+fly", "climb+swim+fly"]
const ALL_FOUR: Array[String] = ["run+climb+swim+fly"]
const START := Vector2i(1, -1)

## Number of the island, see worlds.json.
var world := 1

## Rows from the start to the resting spots. The boss waits one row further.
var rows := 0
var lanes := 0
## Kinds of stops: stops[row][lane].
var stops: Array = []
## The parts of every race track in order, by stop. They are fixed when the map is
## made, so the info box, the race and a loaded game always agree.
var tracks: Dictionary = {}
## The Special Boss races on random parts only.
var special_track: Array[String] = []
## Small random shifts of the stops, -1 to 1: shifts[row][lane] is a Vector2.
var shifts: Array = []
## Ways between stops as [from, to]. A stop is Vector2i(lane, row).
var ways: Array[Array] = []
var lives := 3
var relics: Array[String] = []
var place := START
var cleared: Array[Vector2i] = []
var special_used := false
## What the little dragon at the resting spot offers. Empty before the monster is there.
## "swaps": [{"give": relic, "get": relic, "done": false}], "sold": the secret relic is gone.
var shop: Dictionary = {}
## The monster that started this world, and only this one can go on: its seed as text.
## A save from Phase 3t or 3u can have several.
var racers: Array[String] = []
## True until a map from before with its new number of rows or its new tracks is saved.
var has_changed := false


## The stats of a race stop. Empty for all other kinds.
static func stats_of(stop_kind: String) -> Array[String]:
	var list: Array[String] = []
	if stop_kind in RACE_KINDS or is_mixed(stop_kind):
		list.assign(stop_kind.split("+"))
	return list


static func is_mixed(stop_kind: String) -> bool:
	return stop_kind in PAIRS or stop_kind in TRIPLES or stop_kind in ALL_FOUR


## The kinds of races for an island where every race has 1 to 4 main stats.
static func race_kinds(skills: int) -> Array[String]:
	return [RACE_KINDS, PAIRS, TRIPLES, ALL_FOUR][skills - 1]


## A new random map. "before" keeps its lives and relics, after a won boss.
static func create(before: MapRun = null, number := 1) -> MapRun:
	var rule: Dictionary = Rules.data.map
	var run := MapRun.new()
	run.world = number
	run.rows = int(rule.rows)
	run.lanes = int(rule.lanes)
	run.lives = before.lives if before else int(rule.lives)
	if before:
		run.relics = before.relics.duplicate()
	for lane in run.lanes:
		run.ways.append([START, Vector2i(lane, 0)])
	run._roll_rows(rule, 0)
	return run


func boss() -> Vector2i:
	return Vector2i(lanes / 2, rows)


func kind(stop: Vector2i) -> String:
	if stop == START:
		return "start"
	return "boss" if stop.y == rows else String(stops[stop.y][stop.x])


func is_race(stop: Vector2i) -> bool:
	return not stats_of(kind(stop)).is_empty()


## Stops the monster can go to now.
func open_stops() -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for way in ways:
		if way[0] == place and way[1] not in cleared:
			list.append(way[1])
	return list


func complete(stop: Vector2i) -> void:
	cleared.append(stop)
	place = stop


## This monster takes the run. Returns false if nothing changed.
func take(monster: MonsterData) -> bool:
	if racers.size() == 1 or not (racers.is_empty() or belongs_to(monster)):
		return false  # it has its monster already
	racers = [str(monster.seed_number)]
	return true


func belongs_to(monster: MonsterData) -> bool:
	return str(monster.seed_number) in racers


func is_over() -> bool:
	return lives <= 0 or place == boss()


# --- random map ---

## Rolls all rows from "first" on. The rows before it stay as they are.
func _roll_rows(rule: Dictionary, first: int) -> void:
	_roll_stops(rule, first)
	_roll_ways(rule, first)
	_roll_tracks()


func _roll_stops(rule: Dictionary, first: int) -> void:
	for row in range(first, rows):
		var kinds := []
		var moves := []
		for lane in lanes:
			kinds.append("rest" if row == rows - 1 else "")
			moves.append(Vector2(randf_range(-1, 1), randf_range(-1, 1)))
		stops.append(kinds)
		shifts.append(moves)
	# Relic events and chests lie between the first row and the resting spots. Every
	# lane has one relic event, but not all of them in the same row.
	var from := maxi(first, 1)
	var events: Array[int] = []
	while events.is_empty() or events.min() == events.max():
		events.clear()
		for lane in lanes:
			events.append(randi_range(from, rows - 2))
	for lane in lanes:
		if not range(first).any(func(row: int) -> bool: return stops[row][lane] == "relic"):
			stops[events[lane]][lane] = "relic"
		for row in range(from, rows - 1):
			if stops[row][lane] == "" and randf() < rule.chest_chance:
				stops[row][lane] = "chest"
	if Rules.world(world).skills > 1:
		_roll_mixed(first)
		return
	# All four stats come about equally often, never twice in one row and rarely twice
	# in a line.
	var counts := {"run": 0, "climb": 0, "swim": 0, "fly": 0}
	for row in range(first, rows):
		var used := []
		for lane in lanes:
			if stops[row][lane] != "":
				continue
			var before: String = stops[row - 1][lane] if row > 0 else ""
			var options := RACE_KINDS.filter(func(stat: String) -> bool: return stat != before and stat not in used)
			var least: int = options.map(func(stat: String) -> int: return counts[stat]).min()
			var best := options.filter(func(stat: String) -> bool: return counts[stat] <= least + int(randf() < 0.35))
			var stat: String = best.pick_random()
			stops[row][lane] = stat
			counts[stat] += 1
			used.append(stat)


## Mixed races. All stats come about equally often, and no mix comes twice in a row
## or twice in a line.
func _roll_mixed(first: int) -> void:
	var counts := {"run": 0.0, "climb": 0.0, "swim": 0.0, "fly": 0.0}
	for row in range(first, rows):
		var used := []
		for lane in lanes:
			if stops[row][lane] != "":
				continue
			var best := ""
			var least := INF
			var mixes := race_kinds(int(Rules.world(world).skills))
			for mix in mixes:
				if mixes.size() > 1 and (mix in used or (row > 0 and stops[row - 1][lane] == mix)):
					continue
				var score := randf() * 1.6
				for stat in stats_of(mix):
					score += counts[stat]
				if score < least:
					least = score
					best = mix
			stops[row][lane] = best
			used.append(best)
			for stat in stats_of(best):
				counts[stat] += 1.0


## One part of the main stat first, then the main stat with some random other parts.
func _roll_tracks() -> void:
	var rule: Dictionary = Rules.world(world).track
	for row in rows:
		for lane in lanes:
			var stat: String = stops[row][lane]
			if stats_of(stat).is_empty() or tracks.has(Vector2i(lane, row)):
				continue
			if is_mixed(stat):
				tracks[Vector2i(lane, row)] = _mixed_track(stat)
				continue
			var parts: Array[String] = []
			for i in int(rule.parts):
				parts.append(stat)
			var others := RACE_KINDS.filter(func(other: String) -> bool: return other != stat)
			var places := range(1, int(rule.parts))
			places.shuffle()
			for i: int in places.slice(0, int(rule.random)):
				parts[i] = others.pick_random()
			tracks[Vector2i(lane, row)] = parts
	if special_track.is_empty():
		for i in int(Rules.data.map.special.parts):
			special_track.append(RACE_KINDS.pick_random())


## Nearly the same number of all its stats, and one random part that is never the first.
func _mixed_track(mix: String) -> Array[String]:
	var random := int(Rules.data.map.track.random_if_mixed)
	var main := stats_of(mix)
	main.shuffle()
	var parts: Array[String] = []
	for i in int(Rules.world(world).track.parts) - random:
		parts.append(main[i % main.size()])
	parts.shuffle()
	for i in random:
		var kinds := RACE_KINDS.duplicate()
		if mix not in PAIRS:  # no stat more than three times
			kinds = kinds.filter(func(stat: String) -> bool: return parts.count(stat) < 3)
		parts.insert(randi_range(1, parts.size()), kinds.pick_random())
	return parts


## The parts of a race or boss stop.
func track(stop: Vector2i) -> Array[String]:
	if stop == boss():
		var parts: Array[String] = []
		parts.assign(Rules.data.map.track.boss)
		return parts
	return tracks[stop]


func _roll_ways(rule: Dictionary, first: int) -> void:
	for row in range(first, rows - 1):
		_roll_ways_from(row, rule)
	for lane in lanes:
		ways.append([Vector2i(lane, rows - 1), boss()])


## The ways from one row to the next.
func _roll_ways_from(row: int, rule: Dictionary) -> void:
	for lane in lanes:
		var targets := _targets(lane, row)
		# Straight on is a bit more likely.
		var next: int = lane if randf() < 1.6 / (0.6 + targets.size()) else targets.pick_random()
		ways.append([Vector2i(lane, row), Vector2i(next, row + 1)])
		targets.erase(next)
		if not targets.is_empty() and randf() < rule.second_way:
			ways.append([Vector2i(lane, row), Vector2i(targets.pick_random(), row + 1)])
	for lane in lanes:
		if not ways.any(func(way: Array) -> bool: return way[1] == Vector2i(lane, row + 1)):
			ways.append([Vector2i(lane, row), Vector2i(lane, row + 1)])


## Lanes this stop can lead to. Two ways never cross, because a river can't run
## through a mountain.
func _targets(lane: int, row: int) -> Array[int]:
	var list: Array[int] = []
	for to in [lane - 1, lane, lane + 1]:
		if to >= 0 and to < lanes and [Vector2i(to, row), Vector2i(lane, row + 1)] not in ways or to == lane:
			list.append(to)
	return list


# --- saving ---

func to_save() -> Dictionary:
	return {
		"world": world,
		"stops": stops, "lives": lives, "relics": relics, "special_used": special_used, "place": _pair(place),
		"shifts": shifts.map(func(row: Array) -> Array: return row.map(func(move: Vector2) -> Array: return [snappedf(move.x, 0.01), snappedf(move.y, 0.01)])),
		"ways": ways.map(func(way: Array) -> Array: return _pair(way[0]) + _pair(way[1])),
		"cleared": cleared.map(_pair), "special_track": special_track, "racers": racers, "shop": shop,
		"tracks": tracks.keys().map(func(stop: Vector2i) -> Array: return [stop.x, stop.y, tracks[stop]]),
	}


static func _pair(stop: Vector2i) -> Array:
	return [stop.x, stop.y]


## Returns null if the saved map can't be used.
static func from_save(saved: Variant) -> MapRun:
	if saved is not Dictionary:
		return null
	for list: String in ["stops", "shifts", "ways", "relics", "place", "cleared"]:
		if saved.get(list) is not Array:
			return null
	var rule: Dictionary = Rules.data.map
	var run := MapRun.new()
	# Maps from before the second island have no number.
	run.world = clampi(int(saved.world), 1, Rules.worlds.size()) if saved.get("world") is float else 1
	var allowed: Array[String] = race_kinds(int(Rules.world(run.world).skills)) + OTHER_KINDS
	run.rows = saved.stops.size()
	run.lanes = int(rule.lanes)
	if run.rows not in [int(rule.rows)] + rule.rows_before.map(func(count: float) -> int: return int(count)) or saved.shifts.size() != run.rows:
		return null
	for row in run.rows:
		var kinds: Variant = saved.stops[row]
		var moves: Variant = saved.shifts[row]
		if kinds is not Array or moves is not Array or kinds.size() != run.lanes or moves.size() != run.lanes:
			return null
		var places := []
		for lane in run.lanes:
			if kinds[lane] not in allowed or not _numbers(moves[lane], 2):
				return null
			places.append(Vector2(moves[lane][0], moves[lane][1]))
		run.stops.append(kinds.duplicate())
		run.shifts.append(places)
	for way: Variant in saved.ways:
		if not _numbers(way, 4) or not run._exists(Vector2i(way[0], way[1])) or not run._exists(Vector2i(way[2], way[3])):
			return null
		run.ways.append([Vector2i(way[0], way[1]), Vector2i(way[2], way[3])])
	if not _numbers(saved.place, 2) or not run._exists(Vector2i(saved.place[0], saved.place[1])):
		return null
	run.place = Vector2i(saved.place[0], saved.place[1])
	for stop: Variant in saved.cleared:
		if _numbers(stop, 2):
			run.cleared.append(Vector2i(stop[0], stop[1]))
	for id: Variant in saved.relics:
		if Rules.relics.has(id) and id not in run.relics:
			run.relics.append(id)
	run._read_tracks(saved)
	run.lives = clampi(int(saved.get("lives", 0)), 0, int(rule.lives))
	run.special_used = saved.get("special_used") == true
	run._read_racers(saved)
	run._read_shop(saved.get("shop"))
	if run.open_stops().is_empty() and not run.is_over():
		return null
	if run.rows < int(rule.rows) and run.place.y < run.rows - 1:
		run._grow(rule)
	elif run.rows > int(rule.rows):
		run._shrink(rule)
	return run


## Makes a short map from before longer. The new rows come in front of the resting
## spots, so nothing that the player has already done changes.
func _grow(rule: Dictionary) -> void:
	var first := rows - 1
	stops.resize(first)
	shifts.resize(first)
	ways = ways.filter(func(way: Array) -> bool: return way[0].y < first)
	rows = int(rule.rows)
	_roll_rows(rule, first)
	has_changed = true


## Takes one row out of a long map from before. Only a row that the monster has not
## reached and that has no relic event can go. Without one the map stays long.
func _shrink(rule: Dictionary) -> void:
	var gone := rows - 2  # the last one before the resting spots
	while gone > place.y and "relic" in stops[gone]:
		gone -= 1
	if gone <= place.y or gone < 1:
		return
	stops.remove_at(gone)
	shifts.remove_at(gone)
	var old_tracks := tracks
	tracks = {}
	for stop: Vector2i in old_tracks:
		if stop.y != gone:
			tracks[_moved_up(stop, gone)] = old_tracks[stop]
	var old_ways := ways
	ways = []
	for way in old_ways:
		if way[0].y != gone and way[1].y != gone:
			ways.append([_moved_up(way[0], gone), _moved_up(way[1], gone)])
	rows -= 1
	_roll_ways_from(gone - 1, rule)
	has_changed = true


static func _moved_up(stop: Vector2i, gone: int) -> Vector2i:
	return stop - Vector2i(0, int(stop.y > gone))


## Maps from before the tracks were saved, or with tracks of another length, get new ones.
func _read_tracks(saved: Dictionary) -> void:
	var list: Variant = saved.get("tracks")
	for entry: Variant in list if list is Array else []:
		if entry is Array and entry.size() == 3 and _numbers(entry.slice(0, 2), 2) and _is_track(entry[2], int(Rules.world(world).track.parts)):
			var stop := Vector2i(entry[0], entry[1])
			if _exists(stop) and is_race(stop):
				var parts: Array[String] = []
				parts.assign(entry[2])
				tracks[stop] = parts
	if _is_track(saved.get("special_track"), int(Rules.data.map.special.parts)):
		special_track.assign(saved.special_track)
	var kept := tracks.size()
	_roll_tracks()
	has_changed = has_changed or tracks.size() > kept


## Maps from Phase 3t to 3z have "rival_stats" instead, with the seeds as keys. Older ones
## have nothing, then the monster that opens the map next takes the run.
func _read_racers(saved: Dictionary) -> void:
	var list: Variant = saved.get("racers")
	if list is not Array:
		list = saved.rival_stats.keys() if saved.get("rival_stats") is Dictionary else []
	for id: Variant in list:
		if id is String and id.is_valid_int() and id not in racers:
			racers.append(id)


func _read_shop(saved: Variant) -> void:
	if saved is not Dictionary or saved.get("swaps") is not Array:
		return
	var swaps := []
	for swap: Variant in saved.swaps:
		if swap is Dictionary and Rules.relics.has(swap.get("give")) and Rules.relics.has(swap.get("get")):
			swaps.append({"give": swap.give, "get": swap["get"], "done": swap.get("done") == true})
	shop = {"swaps": swaps, "sold": saved.get("sold") == true}


static func _is_track(parts: Variant, count: int) -> bool:
	return parts is Array and parts.size() == count and parts.all(func(part: Variant) -> bool: return part in RACE_KINDS)


func _exists(stop: Vector2i) -> bool:
	return stop == START or stop == boss() or (stop.x >= 0 and stop.x < lanes and stop.y >= 0 and stop.y < rows)


static func _numbers(list: Variant, count: int) -> bool:
	return list is Array and list.size() == count and list.all(func(value: Variant) -> bool: return value is float or value is int)
