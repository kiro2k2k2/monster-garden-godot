class_name RaceTrack
extends RefCounted
## The shape of a race track. Racers only know how far they have come. The track says
## where that is: how far ahead on the ground, and how high.

var parts: Array[String] = []
## Racing distance of the whole track. Every part is equally long.
var length := 0.0
## Where each part begins on the ground, and how high it lies. One more entry for the end.
var starts: Array[float] = [0.0]
var levels: Array[float] = [0.0]

var _part := 0.0
var _before := 0.0
var _wall := 0.0
var _after := 0.0


func _init(track: Array[String]) -> void:
	var rule: Dictionary = Rules.data.race
	parts = track
	_part = rule.part_length
	_before = rule.wall.before
	_wall = rule.wall.height
	_after = rule.wall.after
	length = parts.size() * _part
	for part in parts:
		var is_wall := part == "climb"
		starts.append(starts.back() + (_before + _after if is_wall else _part))
		levels.append(levels.back() + (_wall if is_wall else 0.0))


func part_at(distance: float) -> int:
	return clampi(floori(distance / _part), 0, parts.size() - 1)


## "run", "climb", "swim" or "fly". Before the start and after the finish it is flat.
func kind_at(distance: float) -> String:
	return "run" if distance < 0.0 or distance >= length else parts[part_at(distance)]


## The wall of a climbing part stands here on the ground.
func wall_at(part: int) -> float:
	return starts[part] + _before


## How far ahead on the ground (x), and the height of the ground there (y).
func place(distance: float) -> Vector2:
	if distance < 0.0:
		return Vector2(distance, 0.0)
	if distance >= length:
		return Vector2(starts.back() + distance - length, levels.back())
	var part := part_at(distance)
	var inside := distance - part * _part
	var at := Vector2(starts[part], levels[part])
	if parts[part] != "climb":
		return at + Vector2(inside, 0.0)
	# The racer stays a bit in front of the wall.
	const FREE := 0.55
	if inside < _before:
		return at + Vector2(inside * (_before - FREE) / _before, 0.0)
	if inside < _before + _wall:
		return at + Vector2(_before - FREE, inside - _before)
	return at + Vector2(_before - FREE + (inside - _before - _wall) * (_after + FREE) / _after, _wall)


func is_on_wall(distance: float) -> bool:
	if kind_at(distance) != "climb":
		return false
	var inside := distance - part_at(distance) * _part
	return inside >= _before and inside < _before + _wall
