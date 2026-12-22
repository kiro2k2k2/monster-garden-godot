@tool
class_name AnimalParts
extends RefCounted
## Soul Link looks. Every animal has parts for ears, face, arms, chest and feet, and
## some have wings. MonsterBuilder asks for the parts that the monster wears.

const SLOTS: Array[String] = ["ears", "face", "arms", "chest", "feet", "wings"]

const DARK := Color(0.15, 0.08, 0.24)
const PINK := Color(1.0, 0.62, 0.70)
const YELLOW := Color(1.0, 0.74, 0.16)
const YELLOW_LIGHT := Color(1.0, 0.88, 0.42)

## Main colour, lighter main colour, second colour, lighter second colour.
const COLORS := {
	"rabbit": [Color(0.82, 0.78, 0.74), Color(0.94, 0.91, 0.87), Color(0.93, 0.86, 0.83), Color(1.0, 0.97, 0.94)],
	"gorilla": [Color(0.24, 0.24, 0.31), Color(0.38, 0.39, 0.48), Color(0.53, 0.50, 0.57), Color(0.70, 0.67, 0.73)],
	"dolphin": [Color(0.24, 0.54, 0.80), Color(0.45, 0.75, 0.94), Color(0.84, 0.94, 0.98), Color(1.0, 1.0, 1.0)],
	"eagle": [Color(0.45, 0.27, 0.14), Color(0.66, 0.43, 0.23), Color(0.98, 0.90, 0.74), Color(1.0, 0.98, 0.90)],
}

## Pivots that move by themselves. MonsterBody animates them.
var ears: Array[Node3D] = []
var wings: Array[Node3D] = []

var _equip: Dictionary


func _init(equip: Dictionary) -> void:
	_equip = equip


func animal(slot: String) -> String:
	return _equip.get(slot, "")


## Colour of a worn part, or "otherwise". See COLORS for the numbers.
func color(slot: String, number: int, otherwise: Color) -> Color:
	return COLORS[_equip[slot]][number] if _equip.has(slot) else otherwise


# --- ears ---

func build_ears(head: Node3D, size: Vector3, make_room: bool) -> void:
	if not _equip.has("ears"):
		return
	var c: Array = COLORS[_equip.ears]
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		head.add_child(ear)
		ears.append(ear)
		var p := MeshPainter.new()
		match _equip.ears:
			"rabbit":
				# Horns on the head? Then the ears grow behind them.
				ear.position = Vector3(side * size.x * 0.40, size.y * 0.80, -0.20 if make_room else -0.03)
				ear.rotation = Vector3(-0.10, 0, -side * 0.16)
				# The tip of one ear hangs a little.
				var bend := 0.16 if side > 0.0 else 0.03
				var shape := func(v: Vector3) -> Vector3:
					var up := maxf(v.y, 0.0)
					return Vector3(v.x * (0.82 + 0.25 * v.y) + side * bend * 9.0 * up * up * 0.55, v.y - bend * up * up * 1.2, v.z + up * up * bend * 2.0)
				p.ball(Vector3(0, 0.30, 0), Vector3(0.125, 0.37, 0.07), c[0], c[1], Basis.IDENTITY, 18, shape)
				p.ball(Vector3(0, 0.29, 0.042), Vector3(0.072, 0.28, 0.045), PINK, PINK.lightened(0.25), Basis.IDENTITY, 16, shape)
			"gorilla":
				ear.position = Vector3(side * size.x * 0.94, size.y * 0.08, -0.04)
				p.ball(Vector3(side * 0.07, 0, 0), Vector3(0.14, 0.15, 0.07), c[0], c[1], Basis.IDENTITY, 16)
				p.ball(Vector3(side * 0.08, 0, 0.04), Vector3(0.085, 0.095, 0.05), c[2], c[3], Basis.IDENTITY, 14)
			"dolphin":
				ear.position = Vector3(side * size.x * 0.88, size.y * 0.10, -0.08)
				ear.rotation = Vector3(0, side * 0.45, side * -0.25)
				p.ball(Vector3(side * 0.17, 0, 0), Vector3(0.25, 0.13, 0.045), c[0], c[1], Basis.IDENTITY, 18,
					func(v: Vector3) -> Vector3: return Vector3(v.x, v.y * (0.75 - 0.55 * v.x * side) + 0.75 * v.x * v.x, v.z))
			"eagle":
				ear.position = Vector3(side * size.x * 0.60, size.y * 0.66, -0.12 if make_room else -0.02)
				for i in 4:
					var lean := 0.10 + 0.34 * i
					var way := Vector3(side * sin(lean), cos(lean), -0.22)
					feather(p, Vector3(side * 0.035 * i, -0.03 - 0.05 * i, -0.012 * i), way, 0.40 - 0.055 * i, 0.075, c[0] if i % 2 == 0 else c[2], c[1] if i % 2 == 0 else c[3])
		p.add_to(ear)


# --- face ---

## Size of the snout, so that the mouth lies on it. Zero means no own snout.
func muzzle_size() -> Vector3:
	match animal("face"):
		"rabbit": return Vector3(0.31, 0.20, 0.27)
		"gorilla": return Vector3(0.41, 0.25, 0.28)
		"dolphin": return Vector3(0.33, 0.17, 0.43)
		"eagle": return Vector3(0.36, 0.21, 0.24)
	return Vector3.ZERO


## "front" gives the point on the face for x and y. "brow" is the height above the eyes.
func build_face(head: Node3D, front: Callable, size: Vector3, brow: float, mouth_closed: bool) -> void:
	if not _equip.has("face"):
		return
	var c: Array = COLORS[_equip.face]
	var p := MeshPainter.new()
	match _equip.face:
		"rabbit":
			p.ball(front.call(0, -0.03), Vector3(0.075, 0.052, 0.05), PINK.darkened(0.12), PINK.lightened(0.1), Basis.IDENTITY, 14,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.62 + 0.45 * v.y), v.y, v.z))
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.ball(front.call(side * 0.03, -0.235) + Vector3(0, 0, 0.012), Vector3(0.031, 0.05, 0.022), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10,
						func(v: Vector3) -> Vector3: return Vector3(clampf(v.x * 1.3, -0.9, 0.9), clampf(v.y * 1.2, -0.9, 0.9), v.z))
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var from: Vector3 = front.call(side * 0.21, -0.09 - 0.035 * i)
					p.tube(PackedVector3Array([from, from + Vector3(side * 0.16, 0.035 - 0.04 * i, 0.02), from + Vector3(side * 0.31, 0.05 - 0.065 * i, -0.03)]),
						PackedFloat32Array([0.009, 0.008, 0.002]), DARK, DARK, 5)
		"gorilla":
			# Heavy brow over both eyes.
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 17:
				var t := i / 8.0 - 1.0
				points.append(front.call(t * size.x * 0.66, brow - 0.05 * t * t + 0.02 * absf(t)))
				radii.append(0.05 * sqrt(maxf(0.0, 1.0 - pow(t, 6))) + 0.003)
			p.tube(points, radii, c[0].lerp(c[1], 0.5), c[0].lerp(c[1], 0.5), 10)
			p.ball(front.call(0, -0.035), Vector3(0.155, 0.075, 0.06), c[0], c[1], Basis.IDENTITY, 16)
			for side: float in [-1.0, 1.0]:
				p.ball(front.call(side * 0.07, -0.045) + Vector3(0, 0, 0.052), Vector3(0.036, 0.028, 0.018), DARK, DARK, Basis(Vector3.BACK, side * 0.35), 10)
		"dolphin":
			p.ball(Vector3(0, size.y * 0.99, 0.02), Vector3(0.055, 0.018, 0.04), DARK, DARK, Basis.IDENTITY, 12)  # blowhole
			for side: float in [-1.0, 1.0]:  # soft blue patches behind the eyes
				p.ball(front.call(side * size.x * 0.72, 0.0), Vector3(0.10, 0.06, 0.03), c[0], c[1], Basis(Vector3.UP, side * 0.8), 12)
		"eagle":
			var at: Vector3 = front.call(0, -0.035)
			p.tube(PackedVector3Array([at + Vector3(0, 0.03, -0.08), at + Vector3(0, 0.035, 0.05), at + Vector3(0, 0.005, 0.16), at + Vector3(0, -0.06, 0.21), at + Vector3(0, -0.125, 0.20)]),
				PackedFloat32Array([0.115, 0.105, 0.078, 0.046, 0.004]), YELLOW, YELLOW_LIGHT, 14)
			for side: float in [-1.0, 1.0]:
				p.ball(at + Vector3(side * 0.062, 0.065, 0.075), Vector3(0.018, 0.012, 0.024), DARK, DARK, Basis.IDENTITY, 8)
				for i in 3:  # cheek feathers
					var from: Vector3 = front.call(side * (size.x * 0.62 + 0.03 * i), 0.0 - 0.075 * i)
					feather(p, from, Vector3(side, -0.35 - 0.25 * i, -0.45), 0.19, 0.05, c[2], c[3], Vector3(side * 0.6, 0, 1))
	p.add_to(head)


# --- arms ---

## Builds a whole arm. Returns false if the monster keeps its own.
func build_arm(arm: Node3D, side: float) -> bool:
	if not _equip.has("arms"):
		return false
	var c: Array = COLORS[_equip.arms]
	var p := MeshPainter.new()
	var path := PackedVector3Array([Vector3(-side * 0.08, 0.02, 0), Vector3(side * 0.07, -0.1, 0.03), Vector3(side * 0.12, -0.24, 0.08)])
	var hand := Vector3(side * 0.125, -0.29, 0.1)
	match _equip.arms:
		"rabbit":
			p.tube(path, PackedFloat32Array([0.135, 0.13, 0.12]), c[0], c[1], 12)
			p.ball(hand, Vector3(0.155, 0.145, 0.15), c[0], c[1], Basis.IDENTITY, 16)
			p.ball(hand + Vector3(0, -0.02, 0.125), Vector3(0.062, 0.05, 0.035), PINK, PINK.lightened(0.2), Basis.IDENTITY, 12)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.066, 0.07 - 0.012 * absf(i - 1.0), 0.118), Vector3(0.024, 0.026, 0.022), PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
			_cuff(p, path[1] + Vector3(side * 0.01, 0.03, 0), 0.13, c[3])
		"gorilla":
			path = PackedVector3Array([Vector3(-side * 0.08, 0.05, 0), Vector3(side * 0.12, -0.05, 0.03), Vector3(side * 0.20, -0.2, 0.08), Vector3(side * 0.19, -0.30, 0.11)])
			hand = Vector3(side * 0.19, -0.37, 0.13)
			p.tube(path, PackedFloat32Array([0.16, 0.20, 0.17, 0.15]), c[1], c[0], 14)
			p.ball(hand, Vector3(0.185, 0.15, 0.18), c[0], c[1], Basis.IDENTITY, 16)
			for i in 4:
				p.ball(hand + Vector3((i - 1.5) * 0.085, -0.055, 0.135 - 0.02 * absf(i - 1.5)), Vector3(0.05, 0.055, 0.055), c[2], c[3], Basis.IDENTITY, 10)
		"dolphin":
			p.tube(PackedVector3Array([path[0], path[1]]), PackedFloat32Array([0.12, 0.10]), c[1], c[0], 12)
			p.ball(Vector3(side * 0.14, -0.21, 0.06), Vector3(0.135, 0.30, 0.055), c[0], c[1], Basis(Vector3.BACK, side * 0.32) * Basis(Vector3.UP, side * 0.35), 20,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.85 - 0.3 * v.y) + side * 0.35 * (1.0 - v.y) * 0.5, v.y, v.z))
		"eagle":
			p.tube(path, PackedFloat32Array([0.135, 0.13, 0.115]), c[0], c[1], 12)
			for i in 4:  # long feathers along the outside
				var from := path[0].lerp(path[2], 0.25 + 0.22 * i) + Vector3(side * 0.06, 0, -0.03)
				feather(p, from, Vector3(side * 0.75, -0.8, -0.25), 0.30 - 0.03 * i, 0.07, c[2] if i % 2 else c[0], c[3] if i % 2 else c[1], Vector3(side * 0.3, 0, 1))
			p.ball(hand, Vector3(0.12, 0.105, 0.12), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 14)
			for i in 3:
				_claw(p, hand + Vector3((i - 1) * 0.07, -0.05, 0.07), Vector3((i - 1) * 0.02, -0.07, 0.09), 0.034)
			_cuff(p, hand + Vector3(0, 0.09, -0.02), 0.115, c[2])
	p.add_to(arm)
	return true


# --- chest and tail ---

func build_chest(hips: Node3D, middle: Vector3, size: Vector3) -> void:
	if not _equip.has("chest"):
		return
	var c: Array = COLORS[_equip.chest]
	var p := MeshPainter.new()
	var on_front := func(x: float, y: float) -> Vector3:
		return middle + Vector3(x, y, sqrt(maxf(0.0, 1.0 - x * x - y * y)) + 0.05) * size
	var back := middle + Vector3(0, -0.45, -0.88) * size
	match _equip.chest:
		"rabbit":
			for spot: Vector3 in [Vector3(-0.42, 0.52, 0.11), Vector3(0.42, 0.52, 0.11), Vector3(-0.2, 0.42, 0.13), Vector3(0.2, 0.42, 0.13), Vector3(0, 0.22, 0.12), Vector3(0, 0.5, 0.14)]:
				p.ball(on_front.call(spot.x, spot.y), Vector3(spot.z, spot.z, spot.z * 0.75), c[2], c[3], Basis.IDENTITY, 12)
			for spot: Vector4 in [Vector4(0, 0, 0, 0.17), Vector4(0.09, 0.05, -0.03, 0.10), Vector4(-0.09, 0.04, -0.03, 0.10), Vector4(0, -0.08, -0.05, 0.10), Vector4(0, 0.10, -0.05, 0.09)]:
				p.ball(back + Vector3(spot.x, spot.y, spot.z - 0.08), Vector3.ONE * spot.w, c[2], c[3], Basis.IDENTITY, 14)
		"gorilla":
			for side: float in [-1.0, 1.0]:
				p.ball(on_front.call(side * 0.36, 0.26) - Vector3(0, 0, 0.05), Vector3(0.20, 0.15, 0.115), c[2], c[3], Basis(Vector3.BACK, side * 0.15), 16)
				for i in 2:
					p.ball(on_front.call(side * 0.17, -0.14 - 0.3 * i) - Vector3(0, 0, 0.035), Vector3(0.10, 0.075, 0.06), c[2], c[3], Basis.IDENTITY, 12)
			# Silver back.
			p.ball(middle + Vector3(0, 0.1, -0.22) * size, size * Vector3(0.82, 0.8, 0.85), c[2], c[3], Basis.IDENTITY, 20)
		"dolphin":
			p.ball(middle + Vector3(0, 0.55, -0.98) * size, Vector3(0.05, 0.25, 0.19), c[0], c[0].darkened(0.15), Basis(Vector3.RIGHT, -0.45), 18,
				func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, v.z * (0.62 - 0.5 * v.y) - 0.55 * maxf(v.y, 0.0) * v.y))
			var tail := PackedVector3Array([back + Vector3(0, 0.05, 0.1), back + Vector3(0, -0.02, -0.12), back + Vector3(0, 0.04, -0.28), back + Vector3(0, 0.12, -0.37)])
			p.tube(tail, PackedFloat32Array([0.17, 0.12, 0.07, 0.045]), c[0], c[1], 12)
			for side: float in [-1.0, 1.0]:
				p.ball(tail[3] + Vector3(side * 0.12, 0.02, -0.04), Vector3(0.18, 0.03, 0.09), c[0], c[1], Basis(Vector3.UP, side * 0.5) * Basis(Vector3.BACK, side * 0.2), 14)
		"eagle":
			for row in 4:  # from the lowest row up, so the upper feathers lie on top
				var count: int = [3, 4, 5, 4][row]
				for i in count:
					var x := (i - (count - 1) * 0.5) * 0.30
					var y := -0.34 + 0.29 * row
					var from: Vector3 = on_front.call(x, y) + Vector3(0, 0.03, 0.004 * row)
					feather(p, from, Vector3(x * 0.2, -1.0, 0.30 + y * 0.5), 0.21, 0.088, c[3], c[1] if row % 2 else c[2].lerp(c[1], 0.45), Vector3(x, 0.2, 1))
			for i in 5:
				var lean := (i - 2) * 0.32
				feather(p, back + Vector3(0, 0.08, 0.06), Vector3(sin(lean), -0.18, -cos(lean)), 0.50 - 0.03 * absf(i - 2.0), 0.09, c[0], c[2], Vector3(0, 1, 0))
	p.add_to(hips)


# --- feet ---

func build_foot(leg: Node3D, side: float) -> bool:
	if not _equip.has("feet"):
		return false
	var c: Array = COLORS[_equip.feet]
	var p := MeshPainter.new()
	p.ball(Vector3(0, -0.02, 0), Vector3(0.19, 0.2, 0.2), c[0], c[1], Basis.IDENTITY, 14)
	var x := side * 0.02
	match _equip.feet:
		"rabbit":
			p.ball(Vector3(x, -0.13, 0.17), Vector3(0.19, 0.12, 0.37), c[0], c[1], Basis.IDENTITY, 18)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.11, -0.13, 0.49 - 0.04 * absf(i - 1.0)), Vector3(0.068, 0.07, 0.075), c[2], c[3], Basis.IDENTITY, 10)
			_cuff(p, Vector3(0, 0.02, 0.02), 0.17, c[3])
		"gorilla":
			p.ball(Vector3(x, -0.13, 0.09), Vector3(0.24, 0.125, 0.28), c[0], c[1], Basis.IDENTITY, 16)
			for i in 4:
				p.ball(Vector3(x + side * (0.14 - i * 0.095), -0.15, 0.335 - 0.012 * i), Vector3(0.052, 0.055, 0.075), c[2], c[3], Basis.IDENTITY, 10)
			p.ball(Vector3(-side * 0.21, -0.16, 0.16), Vector3(0.06, 0.055, 0.10), c[2], c[3], Basis(Vector3.UP, -side * 0.6), 10)  # big toe to the side
		"dolphin":
			p.ball(Vector3(x, -0.14, 0.05), Vector3(0.18, 0.11, 0.22), c[0], c[1], Basis.IDENTITY, 14)
			for way: float in [-1.0, 1.0]:  # like a tail fin
				p.ball(Vector3(x + way * 0.10, -0.185, 0.33), Vector3(0.105, 0.04, 0.23), c[0], c[1], Basis(Vector3.UP, way * 0.42), 16,
					func(v: Vector3) -> Vector3: return Vector3(v.x * (0.72 + 0.3 * v.z), v.y, v.z))
		"eagle":
			p.ball(Vector3(0, -0.12, 0.03), Vector3(0.12, 0.10, 0.13), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 12)
			_cuff(p, Vector3(0, -0.06, 0.01), 0.16, c[2])
			for i in 4:
				var a: float = [-0.55, 0.0, 0.55, PI][i]
				var way := Vector3(sin(a), 0, cos(a))
				var long := 0.27 if i < 3 else 0.17
				var from := Vector3(0, -0.15, 0.04)
				p.tube(PackedVector3Array([from, from + way * long * 0.55 + Vector3(0, 0.02, 0), from + way * long + Vector3(0, -0.015, 0)]), PackedFloat32Array([0.065, 0.055, 0.05]), YELLOW, YELLOW_LIGHT, 10)
				p.ball(from + way * long + Vector3(0, -0.015, 0), Vector3.ONE * 0.052, YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 10)
				_claw(p, from + way * (long + 0.02) + Vector3(0, -0.005, 0), way * 0.13 + Vector3(0, -0.035, 0), 0.04)
	p.add_to(leg)
	return true


# --- wings ---

func build_wings(hips: Node3D, middle: Vector3, size: Vector3) -> void:
	if not _equip.has("wings"):
		return
	var c: Array = COLORS[_equip.wings]
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = middle + Vector3(side * 0.42, 0.42, -0.80) * size
		wing.rotation.y = side * 0.35
		hips.add_child(wing)
		wings.append(wing)
		var p := MeshPainter.new()
		var bone := PackedVector3Array([Vector3(-side * 0.05, -0.04, 0.03), Vector3(side * 0.20, 0.20, 0), Vector3(side * 0.46, 0.34, -0.02), Vector3(side * 0.70, 0.32, -0.04)])
		for i in 7:  # long feathers, dark with bright tips
			var t := i / 6.0
			var from := bone[0].lerp(bone[1], t * 3.0) if t < 0.333 else (bone[1].lerp(bone[2], t * 3.0 - 1.0) if t < 0.667 else bone[2].lerp(bone[3], t * 3.0 - 2.0))
			var lean := lerpf(-0.15, 1.35, t)
			feather(p, from + Vector3(0, 0, -0.03 - 0.008 * i), Vector3(side * sin(lean), -cos(lean), -0.05), lerpf(0.42, 0.66, t), 0.105, c[0], c[2])
		for i in 6:  # short feathers over them
			var t := i / 5.0
			var from := bone[0].lerp(bone[3], t) + Vector3(0, 0.10 * sin(t * PI), 0.015)
			var lean := lerpf(-0.05, 1.2, t)
			feather(p, from, Vector3(side * sin(lean), -cos(lean), 0.02), 0.31, 0.095, c[1], c[0])
		p.tube(bone, PackedFloat32Array([0.075, 0.075, 0.06, 0.03]), c[1], c[0], 10)
		p.ball(bone[3], Vector3.ONE * 0.032, c[0], c[0], Basis.IDENTITY, 8)
		p.add_to(wing)


# --- small helpers ---

## A flat, rounded feather that starts at "from". "face" is the side you look at.
static func feather(p: MeshPainter, from: Vector3, way: Vector3, long: float, wide: float, from_color: Color, tip: Color, face := Vector3.BACK) -> void:
	var y := way.normalized()
	var x := y.cross(face).normalized()
	var turn := Basis(x, y, x.cross(y))
	p.ball(from + y * long * 0.5, Vector3(wide, long * 0.5, 0.022), from_color, tip, turn, 12,
		func(v: Vector3) -> Vector3: return Vector3(v.x * (0.8 + 0.25 * v.y), v.y, v.z))


## A ring of small fluffy balls.
static func _cuff(p: MeshPainter, at: Vector3, radius: float, fluff: Color) -> void:
	for i in 8:
		var a := TAU * i / 8
		p.ball(at + Vector3(cos(a), 0, sin(a)) * radius * 0.82, Vector3.ONE * radius * 0.42, fluff.darkened(0.08), fluff, Basis.IDENTITY, 8)


static func _claw(p: MeshPainter, from: Vector3, way: Vector3, thick: float) -> void:
	p.tube(PackedVector3Array([from, from + way * 0.55 + Vector3(0, 0.012, 0), from + way]), PackedFloat32Array([thick, thick * 0.7, 0.003]), DARK, DARK.lightened(0.15), 8)
