class_name MapRun
extends RefCounted
## One try at the world map: the random paths, the lives, the relics and how far the
## monster came. The rules come from genRun() in the browser game.

## Stops that are not races. A race stop has its stat as kind: "run", "climb"...
const OTHER_KINDS: Array[String] = ["chest", "relic", "rest", "boss"]
const RACE_KINDS: Array[String] = ["run", "climb", "swim", "fly"]
const START := Vector2i(1, -1)

## Rows from the start to the resting spots. The boss waits one row further.
var rows := 0
var lanes := 0
## Kinds of stops: stops[row][lane].
var stops: Array = []
## Small random shifts of the stops, -1 to 1: shifts[row][lane] is a Vector2.
var shifts: Array = []
## Ways between stops as [from, to]. A stop is Vector2i(lane, row).
var ways: Array[Array] = []
var lives := 3
var relics: Array[String] = []
var place := START
var cleared: Array[Vector2i] = []
var special_used := false


## A new random map. "before" keeps its lives and relics, after a won boss.
static func create(before: MapRun = null) -> MapRun:
	var rule: Dictionary = Rules.data.map
	var run := MapRun.new()
	run.rows = int(rule.rows)
	run.lanes = int(rule.lanes)
	run.lives = before.lives if before else int(rule.lives)
	if before:
		run.relics = before.relics.duplicate()
	run._roll_stops(rule)
	run._roll_ways(rule)
	return run


func boss() -> Vector2i:
	return Vector2i(lanes / 2, rows)


func kind(stop: Vector2i) -> String:
	if stop == START:
		return "start"
	return "boss" if stop.y == rows else String(stops[stop.y][stop.x])


func is_race(stop: Vector2i) -> bool:
	return kind(stop) in RACE_KINDS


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


func is_over() -> bool:
	return lives <= 0 or place == boss()


# --- random map ---

func _roll_stops(rule: Dictionary) -> void:
	for row in rows:
		var kinds := []
		var moves := []
		for lane in lanes:
			kinds.append("rest" if row == rows - 1 else "")
			moves.append(Vector2(randf_range(-1, 1), randf_range(-1, 1)))
		stops.append(kinds)
		shifts.append(moves)
	# Relic events and chests lie between the first row and the resting spots.
	var free: Array[Vector2i] = []
	for row in range(1, rows - 1):
		for lane in lanes:
			free.append(Vector2i(lane, row))
	free.shuffle()
	var events := 1 + int(randf() < rule.second_relic_event)
	for i in free.size():
		if i < events:
			stops[free[i].y][free[i].x] = "relic"
		elif randf() < rule.chest_chance:
			stops[free[i].y][free[i].x] = "chest"
	# All four stats come about equally often, never twice in one row and rarely twice
	# in a line.
	var counts := {"run": 0, "climb": 0, "swim": 0, "fly": 0}
	for row in rows:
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


func _roll_ways(rule: Dictionary) -> void:
	for lane in lanes:
		ways.append([START, Vector2i(lane, 0)])
	for row in rows - 1:
		for lane in lanes:
			var targets := _targets(lane, row)
			# Straight on is a bit more likely.
			var first: int = lane if randf() < 1.6 / (0.6 + targets.size()) else targets.pick_random()
			ways.append([Vector2i(lane, row), Vector2i(first, row + 1)])
			targets.erase(first)
			if not targets.is_empty() and randf() < rule.second_way:
				ways.append([Vector2i(lane, row), Vector2i(targets.pick_random(), row + 1)])
		for lane in lanes:
			if not ways.any(func(way: Array) -> bool: return way[1] == Vector2i(lane, row + 1)):
				ways.append([Vector2i(lane, row), Vector2i(lane, row + 1)])
	for lane in lanes:
		ways.append([Vector2i(lane, rows - 1), boss()])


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
		"stops": stops, "lives": lives, "relics": relics, "special_used": special_used, "place": _pair(place),
		"shifts": shifts.map(func(row: Array) -> Array: return row.map(func(move: Vector2) -> Array: return [snappedf(move.x, 0.01), snappedf(move.y, 0.01)])),
		"ways": ways.map(func(way: Array) -> Array: return _pair(way[0]) + _pair(way[1])),
		"cleared": cleared.map(_pair),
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
	run.rows = int(rule.rows)
	run.lanes = int(rule.lanes)
	if saved.stops.size() != run.rows or saved.shifts.size() != run.rows:
		return null
	for row in run.rows:
		var kinds: Variant = saved.stops[row]
		var moves: Variant = saved.shifts[row]
		if kinds is not Array or moves is not Array or kinds.size() != run.lanes or moves.size() != run.lanes:
			return null
		var places := []
		for lane in run.lanes:
			if kinds[lane] not in RACE_KINDS + OTHER_KINDS or not _numbers(moves[lane], 2):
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
	run.lives = clampi(int(saved.get("lives", 0)), 0, int(rule.lives))
	run.special_used = saved.get("special_used") == true
	return null if run.open_stops().is_empty() and not run.is_over() else run


func _exists(stop: Vector2i) -> bool:
	return stop == START or stop == boss() or (stop.x >= 0 and stop.x < lanes and stop.y >= 0 and stop.y < rows)


static func _numbers(list: Variant, count: int) -> bool:
	return list is Array and list.size() == count and list.all(func(value: Variant) -> bool: return value is float or value is int)
