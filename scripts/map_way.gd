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
const SPEED := {"run": 5.2, "climb": 2.7, "swim": 3.4, "fly": 4.6}

var from: Vector2i
var to: Vector2i
var kind := ""
## Every STEP metres along the way.
var points := PackedVector2Array()
var length := 0.0
## The special ground lies between these two distances.
var begin := 0.0
var end := 0.0
## Rocks to climb over: distance of the middle, half length and height.
var mounds: Array[Vector3] = []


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
	if kind == "climb":
		var heights := [1.25, 2.0, 1.5]
		if (from.x + from.y + to.x) % 2:
			heights.reverse()
		var half := (end - begin) / 6.0
		for i in 3:
			mounds.append(Vector3(begin + half * (1 + 2 * i), half * 1.12, heights[i]))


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


## How the monster moves on this way. Only races have their own style.
func style() -> String:
	return kind if kind in MapRun.RACE_KINDS else "run"


## 0 on the stops, 1 on the special ground.
func amount(distance: float) -> float:
	return smoothstep(begin - 0.7, begin + 0.5, distance) * (1.0 - smoothstep(end - 0.5, end + 0.7, distance))


## Where the feet of the monster are.
func feet(distance: float) -> Vector3:
	var at := spot(distance)
	var y := LEVEL
	match kind:
		"swim":
			y -= 1.0 * amount(distance)
		"fly":
			y += (1.35 + 0.2 * sin(distance * 1.1)) * amount(distance)
		"climb":
			for mound in mounds:
				y = maxf(y, LEVEL + mound_height(mound, distance))
	return Vector3(at.x, y, at.y)


static func mound_height(mound: Vector3, distance: float) -> float:
	var off := (distance - mound.x) / mound.y
	return mound.z * maxf(0.0, 1.0 - off * off)
