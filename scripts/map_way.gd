class_name MapWay
extends RefCounted
## One way on the world map, from the middle of a stop to the middle of the next.
## The kind of the next stop decides what the ground between them looks like and how
## the monster moves there.

const STEP := 0.25
## Ground height of the world map.
const LEVEL := 1.2
const WATER := LEVEL - 0.3
## Free space around the middle of a stop.
const PAD := 2.5
## Half of the land between two sections of a mixed way, and where there are four sections.
const BRIDGE := 0.95
const SHORT_BRIDGE := 0.65
const SPEED := {"run": 5.2, "climb": 2.7, "swim": 3.4, "fly": 4.6}

var from: Vector2i
var to: Vector2i
var kind := ""
## Every STEP metres along the way.
var points := PackedVector2Array()
var length := 0.0
## All special ground lies between these two distances.
var begin := 0.0
var end := 0.0
## One for every main stat of the race.
var sections: Array[Section] = []

## A piece with only one kind of special ground.
class Section:
	var kind := ""
	var begin := 0.0
	var end := 0.0
	## Rocks to climb over: distance of the middle, half length and height.
	var mounds: Array[Vector3] = []

	func _init(ground: String, from: float, to: float, is_turned: bool) -> void:
		kind = ground
		begin = from
		end = to
		if kind != "climb":
			return
		var heights := [1.25, 2.0, 1.5] if to - from > 5.0 else [1.35, 1.9]
		if is_turned:
			heights.reverse()
		var half := (end - begin) / 2.0 / heights.size()
		for i in heights.size():
			# Lower where there is little space, or they would be too steep.
			mounds.append(Vector3(begin + half * (1 + 2 * i), half * 1.12, heights[i] * minf(1.0, (to - from) / 3.0)))

	func amount(distance: float) -> float:
		return smoothstep(begin - 0.7, begin + 0.5, distance) * (1.0 - smoothstep(end - 0.5, end + 0.7, distance))


func _init(way: Array, way_kind: String, a: Vector2, b: Vector2) -> void:
	from = way[0]
	to = way[1]
	kind = way_kind
	# It leaves and arrives a bit to the side, so that ways to other lanes don't overlap.
	var lean := clampf((b.x - a.x) / 9.0, -1.0, 1.0)
	var out := Vector2(lean * 0.95, -1.0).normalized()
	var into := Vector2(lean * 0.75, -1.0).normalized()
	var curve := Curve2D.new()
	curve.bake_interval = 0.1
	curve.add_point(a, Vector2.ZERO, out * PAD * 0.5)
	curve.add_point(a + out * PAD, -out * PAD * 0.4, out * 2.6)
	curve.add_point(b - into * PAD, -into * 2.6, into * PAD * 0.4)
	curve.add_point(b, -into * PAD * 0.5)
	length = curve.get_baked_length()
	begin = curve.get_closest_offset(a + out * PAD)
	end = curve.get_closest_offset(b - into * PAD)
	for i in ceili(length / STEP) + 1:
		points.append(curve.sample_baked(minf(i * STEP, length)))
	var is_turned := (from.x + from.y + to.x) % 2 != 0
	var stats := MapRun.stats_of(kind)
	if stats.size() > 1:
		var land := 2.0 * (SHORT_BRIDGE if stats.size() == 4 else BRIDGE)
		var step := (end - begin + land) / stats.size()
		# Where every race has all skills, at least the order is different.
		var first := (from.x + from.y * 2 + to.x + 4) % 4 if stats.size() == 4 else 0
		for i in stats.size():
			sections.append(Section.new(stats[(i + first) % stats.size()], begin + i * step, begin + (i + 1) * step - land, is_turned != (i == 2)))
	else:
		sections.append(Section.new(kind, begin, end, is_turned))


func spot(distance: float) -> Vector2:
	var at := clampf(distance, 0.0, length) / STEP
	var i := mini(int(at), points.size() - 2)
	return points[i].lerp(points[i + 1], at - i)


func direction(distance: float) -> Vector2:
	return (spot(distance + 0.4) - spot(distance - 0.4)).normalized()


## A point next to the way. Positive is to the right.
func beside(distance: float, side: float) -> Vector2:
	var ahead := direction(distance)
	return spot(distance) + Vector2(-ahead.y, ahead.x) * side


func section_at(distance: float) -> Section:
	for i in sections.size() - 1:
		if distance < bridge(i):
			return sections[i]
	return sections[-1]


## The middle of the land behind this section.
func bridge(section: int) -> float:
	return (sections[section].end + sections[section + 1].begin) / 2.0


## How the monster moves here. Only races have their own style.
func style(distance: float) -> String:
	var ground := section_at(distance).kind
	return ground if ground in MapRun.RACE_KINDS else "run"


## 0 on the stops and between two sections, 1 on the special ground.
func amount(distance: float) -> float:
	return section_at(distance).amount(distance)


## Where the feet of the monster are.
func feet(distance: float) -> Vector3:
	var at := spot(distance)
	var y := LEVEL
	var section := section_at(distance)
	match section.kind:
		"swim":
			y -= 1.0 * section.amount(distance)
		"fly":
			y += (1.35 + 0.2 * sin(distance * 1.1)) * section.amount(distance)
		"climb":
			for mound in section.mounds:
				y = maxf(y, LEVEL + mound_height(mound, distance))
	return Vector3(at.x, y, at.y)


static func mound_height(mound: Vector3, distance: float) -> float:
	var off := (distance - mound.x) / mound.y
	return mound.z * maxf(0.0, 1.0 - off * off)
