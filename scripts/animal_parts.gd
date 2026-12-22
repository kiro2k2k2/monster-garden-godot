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

const ORANGE := Color(1.0, 0.56, 0.12)
const ORANGE_LIGHT := Color(1.0, 0.74, 0.30)
const BONE := Color(0.86, 0.77, 0.60)
const BONE_LIGHT := Color(0.99, 0.95, 0.84)
const HOOF := Color(0.27, 0.19, 0.22)
const HOOF_LIGHT := Color(0.46, 0.35, 0.36)

## Pivots that move by themselves. MonsterBody animates them.
var ears: Array[Node3D] = []
var wings: Array[Node3D] = []

var _equip: Dictionary
## Colours of the monster: skin, skin_light, skin_dark, cream, cream_light, accent
## and accent_light. Fur, feathers and scales use them, so all parts match. Only
## beaks, claws, horns, teeth and hooves keep their own colour.
var _colors: Dictionary


func _init(equip: Dictionary, monster_colors: Dictionary) -> void:
	_equip = equip
	_colors = monster_colors


func animal(slot: String) -> String:
	return _equip.get(slot, "")


## Main colour, lighter main colour, second colour, lighter second colour.
func colors(slot: String) -> Array[Color]:
	var m := _colors
	match animal(slot):
		"gorilla":  # bare skin is darker than the fur
			return [m.skin, m.skin_light, m.cream.lerp(m.skin_dark, 0.45), m.cream.lerp(m.skin_dark, 0.15)]
		"penguin":  # dark coat, bright belly
			return [m.skin_dark.lerp(m.skin, 0.25), m.skin, m.cream_light, Color.WHITE]
	return [m.skin, m.skin_light, m.cream, m.cream_light]


## Colour of a worn part, or "otherwise". See colors() for the numbers.
func color(slot: String, number: int, otherwise: Color) -> Color:
	return colors(slot)[number] if _equip.has(slot) else otherwise


# --- ears ---

func build_ears(head: Node3D, size: Vector3, make_room: bool) -> void:
	if not _equip.has("ears"):
		return
	var c := colors("ears")
	# Horns on the head? Then the ears grow behind them.
	var back := -0.18 if make_room else -0.03
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		head.add_child(ear)
		ears.append(ear)
		var p := AnimalPainter.new()
		match _equip.ears:
			"rabbit":
				ear.position = Vector3(side * size.x * 0.40, size.y * 0.80, back)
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
					p.feather(Vector3(side * 0.035 * i, -0.03 - 0.05 * i, -0.012 * i), way, 0.40 - 0.055 * i, 0.075, c[0] if i % 2 == 0 else c[2], c[1] if i % 2 == 0 else c[3])
			"goat":
				ear.position = Vector3(side * size.x * 0.90, size.y * 0.24, -0.04)
				ear.rotation = Vector3(0, side * 0.25, side * -0.30)
				var droop := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y * (0.85 - 0.35 * v.x * side) - 0.35 * v.x * v.x, v.z)
				p.ball(Vector3(side * 0.17, 0, 0), Vector3(0.23, 0.095, 0.055), c[0], c[1], Basis.IDENTITY, 18, droop)
				p.ball(Vector3(side * 0.18, 0, 0.035), Vector3(0.17, 0.058, 0.035), PINK, PINK.lightened(0.2), Basis.IDENTITY, 14, droop)
			"tiger":
				ear.position = Vector3(side * size.x * 0.60, size.y * 0.68, back)
				ear.rotation.z = -side * 0.42
				p.ear(0.27, 0.15, 0.25, c[0], c[1], c[3])
				p.ball(Vector3(0, 0.235, -0.008), Vector3(0.10, 0.045, 0.066), _stripes(), _stripes(), Basis.IDENTITY, 12)
			"pegasus":
				ear.position = Vector3(side * size.x * 0.44, size.y * 0.78, back)
				ear.rotation = Vector3(-0.1, side * 0.2, -side * 0.20)
				p.ear(0.44, 0.10, 0.8, c[0], c[1], PINK)
				p.ball(Vector3(-side * 0.02, 0.03, 0.05), Vector3(0.09, 0.07, 0.05), c[3], c[3], Basis.IDENTITY, 10)
			"frog":
				ear.position = Vector3(side * size.x * 0.46, size.y * 0.80, back * 0.7)
				p.ball(Vector3(0, 0.04, 0), Vector3(0.18, 0.165, 0.17), c[0], c[1], Basis.IDENTITY, 18)
				p.ball(Vector3(0, 0.055, 0.075), Vector3(0.12, 0.105, 0.11), c[2], c[3], Basis.IDENTITY, 16)
				p.tube(PackedVector3Array([Vector3(-0.075, 0.06, 0.165), Vector3(0, 0.035, 0.188), Vector3(0.075, 0.06, 0.165)]), PackedFloat32Array([0.004, 0.011, 0.004]), DARK, DARK, 6)
			"bat":
				ear.position = Vector3(side * size.x * 0.54, size.y * 0.66, back)
				ear.rotation = Vector3(0, side * 0.1, -side * 0.30)
				p.ear(0.60, 0.185, 0.8, c[0], c[1], PINK.lerp(_colors.skin_dark, 0.2))
				for i in 2:
					var y := 0.13 + 0.12 * i
					p.tube(PackedVector3Array([Vector3(-0.09 + 0.02 * i, y, 0.082), Vector3(0, y + 0.02, 0.098), Vector3(0.09 - 0.02 * i, y, 0.082)]), PackedFloat32Array([0.003, 0.009, 0.003]), _colors.skin_dark, _colors.skin_dark, 6)
			"penguin":
				# Golden crest feathers that sweep back over the eyes.
				ear.position = Vector3(side * size.x * 0.66, size.y * 0.60, 0.12 if not make_room else 0.02)
				for i in 4:
					var up := 0.05 + 0.065 * i
					p.curve([Vector3(-side * 0.10, -0.02 + 0.02 * i, 0.14), Vector3(side * 0.06, 0.03 + up * 0.4, 0.02), Vector3(side * 0.19, up, -0.14), Vector3(side * (0.33 - 0.03 * i), up * 1.5 + 0.02, -0.27)],
						0.04, 0.006, YELLOW, YELLOW_LIGHT, 8)
			"bear":
				ear.position = Vector3(side * size.x * 0.64, size.y * 0.68, back)
				ear.rotation.z = -side * 0.5
				p.ball(Vector3(0, 0.08, 0), Vector3(0.175, 0.17, 0.085), c[0], c[1], Basis.IDENTITY, 18)
				p.ball(Vector3(0, 0.08, 0.05), Vector3(0.11, 0.105, 0.055), c[2], c[3], Basis.IDENTITY, 14)
			"griffin":
				ear.position = Vector3(side * size.x * 0.54, size.y * 0.72, back)
				ear.rotation = Vector3(-0.1, side * 0.15, -side * 0.34)
				p.ear(0.40, 0.11, 0.8, c[0], c[1], c[3])
				for i in 3:
					p.feather(Vector3(side * 0.03 * i, 0.0, -0.04), Vector3(side * (0.35 + 0.35 * i), 1.0 - 0.25 * i, -0.3), 0.36 - 0.05 * i, 0.06, _colors.skin_dark, c[3])
			"duck":
				# Fluffy feathers that curl outwards.
				ear.position = Vector3(side * size.x * 0.52, size.y * 0.76, back)
				for i in 3:
					var out := 0.08 + 0.09 * i
					p.curve([Vector3(0, -0.03, 0), Vector3(side * out * 0.5, 0.13 - 0.03 * i, -0.02), Vector3(side * (out + 0.05), 0.24 - 0.065 * i, -0.04), Vector3(side * (out + 0.14), 0.23 - 0.08 * i, -0.04)],
						0.058, 0.022, c[0] if i % 2 == 0 else c[2], c[1] if i % 2 == 0 else c[3], 10)
			"squirrel":
				ear.position = Vector3(side * size.x * 0.58, size.y * 0.72, back)
				ear.rotation.z = -side * 0.30
				p.ear(0.27, 0.125, 0.35, c[0], c[1], c[3])
				for i in 3:
					p.spike(Vector3((i - 1) * 0.035, 0.22, 0), Vector3((i - 1) * 0.055, 0.17 - 0.03 * absf(i - 1.0), -0.02), 0.032, c[0], _colors.skin_dark)
			"dragon":
				ear.position = Vector3(side * size.x * 0.52, size.y * 0.72, back)
				p.curve([Vector3(0, -0.04, 0), Vector3(side * 0.09, 0.17, -0.03), Vector3(side * 0.20, 0.29, -0.16), Vector3(side * 0.27, 0.36, -0.33), Vector3(side * 0.27, 0.48, -0.45)], 0.10, 0.008, BONE, BONE_LIGHT, 14)
				p.ball(Vector3(0, -0.01, 0), Vector3(0.125, 0.07, 0.125), _colors.accent, _colors.accent_light, Basis.IDENTITY, 14)
				p.curve([Vector3(side * 0.15, -0.17, -0.02), Vector3(side * 0.26, -0.13, -0.08), Vector3(side * 0.36, -0.03, -0.20)], 0.055, 0.005, BONE, BONE_LIGHT, 10)
		p.add_to(ear)


# --- face ---

## Size of the snout, so that the mouth lies on it. Zero means no own snout.
func muzzle_size() -> Vector3:
	match animal("face"):
		"rabbit": return Vector3(0.31, 0.20, 0.27)
		"gorilla": return Vector3(0.41, 0.25, 0.28)
		"dolphin": return Vector3(0.33, 0.17, 0.43)
		"eagle", "griffin", "penguin", "duck": return Vector3(0.36, 0.21, 0.24)
		"goat": return Vector3(0.30, 0.20, 0.30)
		"tiger": return Vector3(0.35, 0.21, 0.27)
		"pegasus": return Vector3(0.32, 0.22, 0.34)
		"frog": return Vector3(0.46, 0.20, 0.22)
		"bat": return Vector3(0.27, 0.18, 0.22)
		"bear": return Vector3(0.35, 0.23, 0.31)
		"squirrel": return Vector3(0.29, 0.19, 0.25)
		"dragon": return Vector3(0.33, 0.21, 0.40)
	return Vector3.ZERO


## "front" gives the point on the face for x and y. "brow" is the height above the eyes.
func build_face(head: Node3D, front: Callable, size: Vector3, brow: float, mouth_closed: bool) -> void:
	if not _equip.has("face"):
		return
	var c := colors("face")
	var p := AnimalPainter.new()
	match _equip.face:
		"rabbit":
			p.ball(front.call(0, -0.03), Vector3(0.075, 0.052, 0.05), PINK.darkened(0.12), PINK.lightened(0.1), Basis.IDENTITY, 14,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.62 + 0.45 * v.y), v.y, v.z))
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.ball(front.call(side * 0.03, -0.235) + Vector3(0, 0, 0.012), Vector3(0.031, 0.05, 0.022), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10,
						func(v: Vector3) -> Vector3: return Vector3(clampf(v.x * 1.3, -0.9, 0.9), clampf(v.y * 1.2, -0.9, 0.9), v.z))
			for side: float in [-1.0, 1.0]:
				_whiskers(p, front, side, 3)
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
		"eagle", "griffin":
			var at: Vector3 = front.call(0, -0.035)
			p.tube(PackedVector3Array([at + Vector3(0, 0.03, -0.08), at + Vector3(0, 0.035, 0.05), at + Vector3(0, 0.005, 0.16), at + Vector3(0, -0.06, 0.21), at + Vector3(0, -0.125, 0.20)]),
				PackedFloat32Array([0.115, 0.105, 0.078, 0.046, 0.004]), YELLOW, YELLOW_LIGHT, 14)
			for side: float in [-1.0, 1.0]:
				p.ball(at + Vector3(side * 0.062, 0.065, 0.075), Vector3(0.018, 0.012, 0.024), DARK, DARK, Basis.IDENTITY, 8)
				for i in 3:  # cheek feathers
					var from: Vector3 = front.call(side * (size.x * 0.62 + 0.03 * i), 0.0 - 0.075 * i)
					p.feather(from, Vector3(side, -0.35 - 0.25 * i, -0.45), 0.19, 0.05, c[2], c[3], Vector3(side * 0.6, 0, 1))
				if _equip.face == "griffin":  # feathers over the eyes
					for i in 3:
						p.feather(front.call(side * (0.14 + 0.09 * i), brow + 0.02), Vector3(side * 0.8, 0.5, -0.35), 0.21, 0.045, _colors.skin_dark, c[3], Vector3(side * 0.4, 0.2, 1))
		"goat":
			p.ball(front.call(0, -0.04), Vector3(0.07, 0.042, 0.04), PINK.darkened(0.25), PINK, Basis.IDENTITY, 12)
			for side: float in [-1.0, 1.0]:
				# Big horns that curl back, and a beard.
				p.curve([Vector3(side * size.x * 0.33, size.y * 0.80, 0.02), Vector3(side * size.x * 0.42, size.y * 1.28, -0.05), Vector3(side * size.x * 0.58, size.y * 1.48, -0.27),
					Vector3(side * size.x * 0.76, size.y * 1.22, -0.46), Vector3(side * size.x * 0.88, size.y * 0.86, -0.42)], 0.098, 0.018, BONE, BONE_LIGHT, 14)
				for i in 3:
					var at := Vector3(side * size.x * (0.345 + 0.03 * i), size.y * (0.98 + 0.15 * i), 0.015 - 0.035 * i)
					p.ball(at, Vector3(0.102 - 0.004 * i, 0.017, 0.102 - 0.004 * i), BONE.darkened(0.25), BONE.darkened(0.15), Basis(Vector3.RIGHT, -0.18 * i), 14)
				p.curve([Vector3(side * 0.045, -0.32, size.z * 0.80), Vector3(side * 0.05, -0.41, size.z * 0.92), Vector3(side * 0.02, -0.52, size.z * 0.94)], 0.055, 0.006, c[0], c[1], 10)
			p.curve([Vector3(0, -0.32, size.z * 0.84), Vector3(0, -0.45, size.z * 0.98), Vector3(0, -0.60, size.z * 0.93)], 0.07, 0.006, c[0], c[1], 10)
		"tiger":
			_nose(p, front.call(0, -0.03), 0.08, PINK.darkened(0.12), PINK.lightened(0.1))
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.fang(front.call(side * 0.10, -0.235) + Vector3(0, 0, 0.012), 1.05)
			var dark := _stripes()
			for i in 3:
				p.stripe(Vector3.ZERO, size, Vector3((i - 1) * 0.27, 0.80, 0.52), Vector3((i - 1) * 0.40, 1.0, -0.12), 0.036, dark)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					var y := 0.24 - 0.27 * i
					p.stripe(Vector3.ZERO, size, Vector3(side * 0.93, y - 0.06, 0.52 - 0.05 * i), Vector3(side, y + 0.10, -0.28), 0.034, dark)
				_whiskers(p, front, side, 2)
		"pegasus":
			for side: float in [-1.0, 1.0]:
				p.ball(front.call(side * 0.085, -0.05), Vector3(0.022, 0.03, 0.014), DARK, DARK, Basis(Vector3.BACK, -side * 0.4), 8)
			# Mane along the middle of the head, with a forelock.
			for i in 9:
				var a := 0.42 - 0.30 * i
				var way := Vector3(0, cos(a), sin(a))
				var side := 1.0 if i % 2 else -1.0
				p.feather(way * size * 0.94 + Vector3(side * 0.03, 0, 0), Vector3(side * 0.32, way.y + 0.25, way.z - 0.55), 0.36, 0.10, _colors.accent if i % 2 else c[2], _colors.accent_light if i % 2 else c[3], Vector3(side, 0.2, 0.2))
			for i in 3:
				p.feather(Vector3((i - 1) * 0.07, size.y * 0.97, size.z * 0.30), Vector3((i - 1) * 0.35, 0.10, 1.0), 0.25, 0.06, _colors.accent if i != 1 else c[2], _colors.accent_light if i != 1 else c[3], Vector3(0, 1, 0))
		"frog":
			for side: float in [-1.0, 1.0]:
				p.ball(front.call(side * 0.055, -0.01), Vector3(0.019, 0.015, 0.012), DARK, DARK, Basis.IDENTITY, 8)
				p.ball(front.call(side * size.x * 0.80, -0.12) - Vector3(side * 0.02, 0, 0.02), Vector3(0.11, 0.085, 0.07), c[0], c[1], Basis(Vector3.UP, side * 0.8), 14)
				for i in 3:
					p.spot(Vector3.ZERO, size, Vector3(side * (0.45 + 0.22 * i), 0.62 - 0.12 * i, 0.12 - 0.45 * i), 0.065 - 0.01 * i, _colors.skin_dark)
		"bat":
			var at: Vector3 = front.call(0, -0.035)
			# A nose like a small leaf.
			p.ball(at + Vector3(0, 0.045, 0.0), Vector3(0.075, 0.10, 0.04), _colors.skin_dark, _colors.skin, Basis(Vector3.RIGHT, -0.2), 14,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.72 - 0.55 * v.y), v.y, v.z))
			for side: float in [-1.0, 1.0]:
				p.ball(at + Vector3(side * 0.033, -0.005, 0.034), Vector3(0.018, 0.014, 0.012), DARK, DARK, Basis(Vector3.BACK, side * 0.4), 8)
				if mouth_closed:
					p.fang(front.call(side * 0.085, -0.245) + Vector3(0, 0, 0.012), 1.2)
				for i in 3:  # fur on the cheeks
					p.spike(front.call(side * size.x * (0.74 + 0.05 * i), -0.02 - 0.09 * i) - Vector3(side * 0.02, 0, 0.02), Vector3(side * 0.13, -0.05, 0.0), 0.045, c[0], c[1])
		"penguin":
			var at: Vector3 = front.call(0, -0.035)
			p.curve([at + Vector3(0, 0.0, -0.08), at + Vector3(0, 0.015, 0.05), at + Vector3(0, -0.015, 0.15), at + Vector3(0, -0.06, 0.21)], 0.085, 0.008, ORANGE, ORANGE_LIGHT, 14)
			for side: float in [-1.0, 1.0]:
				p.ball(front.call(side * size.x * 0.70, -0.08) - Vector3(side * 0.01, 0, 0.015), Vector3(0.10, 0.12, 0.035), YELLOW, YELLOW_LIGHT, Basis(Vector3.UP, side * 0.8), 14)
		"bear":
			_nose(p, front.call(0, -0.03), 0.115, HOOF, HOOF_LIGHT)
			for side: float in [-1.0, 1.0]:  # fluffy cheeks
				for i in 2:
					p.ball(front.call(side * size.x * (0.80 - 0.10 * i), -0.10 - 0.10 * i) - Vector3(side * 0.02, 0, 0.03), Vector3(0.10, 0.09, 0.08), c[0], c[1], Basis.IDENTITY, 12)
		"duck":
			var at: Vector3 = front.call(0, -0.045)
			var flat := func(v: Vector3) -> Vector3: return Vector3(v.x * (0.86 + 0.18 * v.z), v.y + 0.35 * maxf(v.z, 0.0) * v.z - 0.18 * v.x * v.x, v.z)
			p.ball(at + Vector3(0, 0.0, 0.08), Vector3(0.185, 0.052, 0.20), ORANGE, ORANGE_LIGHT, Basis(Vector3.RIGHT, 0.12), 20, flat)
			p.ball(at + Vector3(0, -0.045, 0.05), Vector3(0.15, 0.035, 0.16), ORANGE.darkened(0.15), ORANGE, Basis(Vector3.RIGHT, 0.2), 16, flat)
			for side: float in [-1.0, 1.0]:
				p.ball(at + Vector3(side * 0.05, 0.052, 0.06), Vector3(0.016, 0.01, 0.024), DARK, DARK, Basis.IDENTITY, 8)
		"squirrel":
			_nose(p, front.call(0, -0.03), 0.06, PINK.darkened(0.12), PINK.lightened(0.1))
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.ball(front.call(side * 0.026, -0.23) + Vector3(0, 0, 0.012), Vector3(0.027, 0.045, 0.02), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10,
						func(v: Vector3) -> Vector3: return Vector3(clampf(v.x * 1.3, -0.9, 0.9), clampf(v.y * 1.2, -0.9, 0.9), v.z))
			for side: float in [-1.0, 1.0]:
				p.ball(front.call(side * size.x * 0.60, -0.14) - Vector3(0, 0, 0.03), Vector3(0.15, 0.125, 0.10), c[2], c[3], Basis(Vector3.UP, side * 0.6), 16)
				p.stripe(Vector3.ZERO, size, Vector3(side * 0.16, 0.80, 0.58), Vector3(side * 0.26, 0.92, -0.45), 0.035, _colors.skin_dark)
				_whiskers(p, front, side, 2)
		"dragon":
			for side: float in [-1.0, 1.0]:
				var at: Vector3 = front.call(side * 0.10, -0.045)
				p.ball(at, Vector3(0.036, 0.017, 0.014), DARK, DARK, Basis(Vector3.BACK, side * 0.5), 10)
				if mouth_closed:
					p.fang(front.call(side * 0.135, -0.225) + Vector3(0, 0, 0.012), 1.3)
				for i in 3:  # spikes on the cheeks
					p.spike(Vector3(side * size.x * (0.93 - 0.06 * i), -0.02 - 0.115 * i, 0.10), Vector3(side * 0.17, -0.02 - 0.05 * i, -0.13), 0.05, _colors.accent, _colors.accent_light)
			for i in 4:  # scales from the nose to the forehead
				var y: float = [0.0, 0.62, 0.80, 0.94][i]
				var at: Vector3 = front.call(0, 0.03) if i == 0 else Vector3(0, y, sqrt(1.0 - y * y)) * size
				p.spike(at - Vector3(0, 0.02, 0.03), Vector3(0, 0.10 + 0.02 * i, 0.03 - 0.045 * i), 0.045, _colors.accent, _colors.accent_light)
	p.add_to(head)


func _nose(p: AnimalPainter, at: Vector3, wide: float, low: Color, high: Color) -> void:
	p.ball(at, Vector3(wide, wide * 0.68, wide * 0.64), low, high, Basis.IDENTITY, 14,
		func(v: Vector3) -> Vector3: return Vector3(v.x * (0.66 + 0.4 * v.y), v.y, v.z))


func _whiskers(p: AnimalPainter, front: Callable, side: float, count: int) -> void:
	for i in count:
		var from: Vector3 = front.call(side * 0.21, -0.09 - 0.035 * i)
		p.tube(PackedVector3Array([from, from + Vector3(side * 0.16, 0.035 - 0.04 * i, 0.02), from + Vector3(side * 0.31, 0.05 - 0.065 * i, -0.03)]),
			PackedFloat32Array([0.009, 0.008, 0.002]), DARK, DARK, 5)


## Dark version of the monster's colour.
func _stripes() -> Color:
	return _colors.skin_dark.darkened(0.55)


# --- arms ---

## Builds a whole arm. Returns false if the monster keeps its own.
func build_arm(arm: Node3D, side: float) -> bool:
	if not _equip.has("arms"):
		return false
	var c := colors("arms")
	var p := AnimalPainter.new()
	var path := PackedVector3Array([Vector3(-side * 0.08, 0.02, 0), Vector3(side * 0.07, -0.1, 0.03), Vector3(side * 0.12, -0.24, 0.08)])
	var hand := Vector3(side * 0.125, -0.29, 0.1)
	match _equip.arms:
		"rabbit":
			p.tube(path, PackedFloat32Array([0.135, 0.13, 0.12]), c[0], c[1], 12)
			p.ball(hand, Vector3(0.155, 0.145, 0.15), c[0], c[1], Basis.IDENTITY, 16)
			p.ball(hand + Vector3(0, -0.02, 0.125), Vector3(0.062, 0.05, 0.035), PINK, PINK.lightened(0.2), Basis.IDENTITY, 12)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.066, 0.07 - 0.012 * absf(i - 1.0), 0.118), Vector3(0.024, 0.026, 0.022), PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
			p.cuff(path[1] + Vector3(side * 0.01, 0.03, 0), 0.13, c[3])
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
				p.feather(from, Vector3(side * 0.75, -0.8, -0.25), 0.30 - 0.03 * i, 0.07, c[2] if i % 2 else c[0], c[3] if i % 2 else c[1], Vector3(side * 0.3, 0, 1))
			p.ball(hand, Vector3(0.12, 0.105, 0.12), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 14)
			for i in 3:
				p.claw(hand + Vector3((i - 1) * 0.07, -0.05, 0.07), Vector3((i - 1) * 0.02, -0.07, 0.09), 0.034)
			p.cuff(hand + Vector3(0, 0.09, -0.02), 0.115, c[2])
		"goat":
			p.tube(path, PackedFloat32Array([0.14, 0.15, 0.13]), c[0], c[1], 12)
			for i in 6:
				var a := TAU * i / 6
				p.spike(path[2] + Vector3(cos(a) * 0.09, 0.05, sin(a) * 0.09), Vector3(cos(a) * 0.07, -0.13, sin(a) * 0.07), 0.055, c[2], c[3])
			_hoof(p, hand + Vector3(0, -0.02, 0), 0.115)
		"tiger":
			p.tube(path, PackedFloat32Array([0.14, 0.135, 0.125]), c[0], c[1], 12)
			for i in 2:
				p.ball(path[1].lerp(path[2], 0.05 + 0.55 * i), Vector3(0.142 - 0.006 * i, 0.022, 0.142 - 0.006 * i), _stripes(), _stripes(), Basis(Vector3.BACK, side * 0.4), 16)
			p.ball(hand, Vector3(0.16, 0.145, 0.155), c[0], c[1], Basis.IDENTITY, 16)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.085, -0.055, 0.115 - 0.02 * absf(i - 1.0)), Vector3(0.052, 0.05, 0.055), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(hand + Vector3(0, -0.075, 0.155), 0.085, Vector3(0, -0.035, 0.055), 0.02, Color(1, 0.98, 0.94))
		"pegasus":
			p.tube(path, PackedFloat32Array([0.13, 0.12, 0.11]), c[0], c[1], 12)
			for i in 3:
				p.feather(path[2] + Vector3(side * 0.06, 0.02 + 0.03 * i, -0.02 - 0.03 * i), Vector3(side * 0.8, 0.35 + 0.35 * i, -0.4), 0.24, 0.055, c[2] if i % 2 else _colors.accent, c[3] if i % 2 else _colors.accent_light, Vector3(side * 0.3, 0, 1))
			p.cuff(hand + Vector3(0, 0.075, -0.01), 0.125, c[3])
			_hoof(p, hand + Vector3(0, -0.02, 0), 0.115)
		"frog":
			p.tube(path, PackedFloat32Array([0.115, 0.095, 0.085]), c[0], c[1], 12)
			p.ball(hand, Vector3(0.12, 0.10, 0.11), c[0], c[1], Basis.IDENTITY, 14)
			for i in 3:
				var tip := hand + Vector3((i - 1) * 0.125, -0.085 + 0.02 * absf(i - 1.0), 0.11 - 0.03 * absf(i - 1.0))
				p.tube(PackedVector3Array([hand, hand.lerp(tip, 0.6), tip]), PackedFloat32Array([0.055, 0.042, 0.04]), c[0], c[1], 8)
				p.ball(tip, Vector3(0.066, 0.06, 0.055), c[2], c[3], Basis.IDENTITY, 12)
		"bat":
			p.tube(path, PackedFloat32Array([0.115, 0.095, 0.085]), c[0], c[1], 12)
			p.cuff(path[1] + Vector3(side * 0.01, 0.0, 0), 0.115, c[1])
			p.ball(hand, Vector3(0.12, 0.10, 0.115), _colors.skin_dark, c[0], Basis.IDENTITY, 14)
			p.claws(hand + Vector3(0, -0.04, 0.07), 0.075, Vector3(0, -0.13, 0.12), 0.036)
		"penguin":
			p.tube(PackedVector3Array([path[0], path[1]]), PackedFloat32Array([0.12, 0.11]), c[1], c[0], 12)
			for layer in 2:  # dark outside, bright inside
				p.ball(Vector3(side * (0.15 - 0.022 * layer), -0.21, 0.055 + 0.014 * layer), Vector3(0.05, 0.29, 0.135) * (1.0 - 0.16 * layer), c[2 * layer], c[2 * layer + 1], Basis(Vector3.BACK, side * 0.34), 20,
					func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, v.z * (0.88 + 0.22 * v.y)))
		"bear":
			p.tube(path, PackedFloat32Array([0.16, 0.165, 0.155]), c[0], c[1], 14)
			p.ball(hand, Vector3(0.19, 0.17, 0.18), c[0], c[1], Basis.IDENTITY, 16)
			p.ball(hand + Vector3(0, -0.03, 0.145), Vector3(0.08, 0.06, 0.045), c[2], c[3], Basis.IDENTITY, 12)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.082, 0.072 - 0.012 * absf(i - 1.0), 0.142), Vector3(0.032, 0.032, 0.03), c[2], c[3], Basis.IDENTITY, 8)
			p.claws(hand + Vector3(0, -0.105, 0.125), 0.09, Vector3(0, -0.075, 0.05), 0.03, BONE_LIGHT)
		"griffin":
			p.tube(path, PackedFloat32Array([0.14, 0.14, 0.12]), c[0], c[1], 12)
			for i in 7:  # a ruff of feathers over the claws
				var a := TAU * i / 7
				p.feather(path[2] + Vector3(cos(a) * 0.08, 0.10, sin(a) * 0.08), Vector3(cos(a) * 0.6, -1.0, sin(a) * 0.6), 0.19, 0.065, _colors.skin_dark if i % 2 else c[2], c[1] if i % 2 else c[3], Vector3(cos(a), 0.3, sin(a)))
			p.ball(hand, Vector3(0.115, 0.10, 0.115), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 14)
			p.claws(hand + Vector3(0, -0.05, 0.075), 0.075, Vector3(0, -0.10, 0.10), 0.038)
		"duck":
			p.tube(path, PackedFloat32Array([0.13, 0.125, 0.11]), c[0], c[1], 12)
			for i in 5:  # a small wing instead of a hand
				var lean := -0.5 + 0.30 * i
				p.feather(path[1].lerp(path[2], 0.75 - 0.12 * i) + Vector3(side * 0.02, 0, 0.02 - 0.012 * i), Vector3(side * sin(lean + 0.45), -cos(lean + 0.45), 0.16 - 0.08 * i), 0.30 - 0.02 * i, 0.08, c[2] if i % 2 else c[0], c[3] if i % 2 else c[1], Vector3(side * 0.35, 0, 1))
			p.ball(path[2], Vector3(0.13, 0.11, 0.12), c[0], c[1], Basis.IDENTITY, 14)
		"squirrel":
			p.ball(Vector3(side * 0.12, -0.12, -0.06), Vector3(0.16, 0.26, 0.026), c[2], c[0], Basis(Vector3.BACK, side * 0.42), 18)  # flying skin
			p.tube(path, PackedFloat32Array([0.125, 0.115, 0.10]), c[0], c[1], 12)
			p.cuff(hand + Vector3(0, 0.07, -0.01), 0.12, c[3])
			p.ball(hand, Vector3(0.12, 0.11, 0.125), c[0], c[1], Basis.IDENTITY, 14)
			p.claws(hand + Vector3(0, -0.055, 0.095), 0.065, Vector3(0, -0.05, 0.055), 0.024)
		"dragon":
			p.tube(path, PackedFloat32Array([0.15, 0.15, 0.13]), c[0], c[1], 12)
			for i in 3:
				p.spike(path[0].lerp(path[2], 0.32 + 0.25 * i) + Vector3(side * 0.10, 0.0, -0.02), Vector3(side * 0.13, 0.07, -0.05), 0.055 - 0.006 * i, _colors.accent, _colors.accent_light)
			p.ball(hand, Vector3(0.155, 0.135, 0.15), c[0], c[1], Basis.IDENTITY, 16)
			p.claws(hand + Vector3(0, -0.055, 0.105), 0.095, Vector3(0, -0.10, 0.12), 0.044)
	p.add_to(arm)
	return true


## A dark hoof with a gap in front.
func _hoof(p: AnimalPainter, at: Vector3, wide: float) -> void:
	for half: float in [-1.0, 1.0]:
		p.ball(at + Vector3(half * wide * 0.44, 0, 0), Vector3(wide * 0.62, wide * 0.95, wide * 1.12), HOOF, HOOF_LIGHT, Basis(Vector3.UP, half * 0.12), 14,
			func(v: Vector3) -> Vector3: return Vector3(v.x, clampf(v.y, -0.6, 0.8), v.z * (1.0 - 0.18 * v.y)))


# --- chest and tail ---

func build_chest(hips: Node3D, middle: Vector3, size: Vector3) -> void:
	if not _equip.has("chest"):
		return
	var c := colors("chest")
	var p := AnimalPainter.new()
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
					p.feather(from, Vector3(x * 0.2, -1.0, 0.30 + y * 0.5), 0.21, 0.088, c[3], c[1] if row % 2 else c[2].lerp(c[1], 0.45), Vector3(x, 0.2, 1))
			for i in 5:
				var lean := (i - 2) * 0.32
				p.feather(back + Vector3(0, 0.08, 0.06), Vector3(sin(lean), -0.18, -cos(lean)), 0.50 - 0.03 * absf(i - 2.0), 0.09, c[0], c[2], Vector3(0, 1, 0))
		"goat":
			for row in 4:  # wool
				for i in 5 - row % 2:
					var x := (i - (4 - row % 2) * 0.5) * 0.30
					p.ball(on_front.call(x, 0.62 - 0.34 * row) - Vector3(0, 0, 0.03), Vector3(0.115, 0.105, 0.085), c[2], c[3], Basis.IDENTITY, 12)
			p.ball(back + Vector3(0, 0.16, -0.05), Vector3(0.09, 0.09, 0.16), c[0], c[1], Basis(Vector3.RIGHT, 0.8), 14)
			p.ball(back + Vector3(0, 0.27, -0.13), Vector3(0.07, 0.08, 0.07), c[2], c[3], Basis.IDENTITY, 10)
		"tiger":
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var y := 0.62 - 0.36 * i
					p.stripe(middle, size, Vector3(side * 0.85, y, 0.42), Vector3(side * 0.35, y + 0.14, -1.0), 0.040, _stripes())
			var path: Array[Vector3] = [back + Vector3(0, 0.05, 0.05), back + Vector3(0.10, -0.03, -0.20), back + Vector3(0.36, 0.02, -0.26), back + Vector3(0.54, 0.24, -0.16), back + Vector3(0.52, 0.45, -0.10)]
			p.curve(path, 0.075, 0.065, c[0], c[1])
			p.ball(path[4], Vector3(0.078, 0.09, 0.078), _stripes(), _stripes(), Basis.IDENTITY, 12)
			for i in 3:
				p.ball(path[i + 1], Vector3.ONE * 0.081, _stripes(), _stripes(), Basis.IDENTITY, 12,
					func(v: Vector3) -> Vector3: return Vector3(v.x * (0.4 if i == 1 else 1.0), v.y * (1.0 if i < 2 else 0.4), v.z * (0.4 if i == 0 else 1.0)))
		"pegasus":
			for i in 7:  # soft feathers around the neck
				var x := (i - 3) * 0.24
				p.feather(on_front.call(x, 0.62 - 0.10 * absf(x)) - Vector3(0, 0, 0.02), Vector3(x * 0.5, -1.0, 0.35), 0.25 - 0.05 * absf(x), 0.085, c[2] if i % 2 else _colors.accent, c[3] if i % 2 else _colors.accent_light, Vector3(x, 0.2, 1))
			for i in 5:  # long flowing tail
				var x := (i - 2) * 0.10
				p.curve([back + Vector3(x * 0.3, 0.12, 0.05), back + Vector3(x * 0.8, 0.20, -0.18), back + Vector3(x * 1.7, 0.02, -0.38), back + Vector3(x * 2.4, -0.17, -0.44), back + Vector3(x * 2.9, -0.21, -0.58)],
					0.075, 0.012, c[2] if i % 2 else _colors.accent, c[3] if i % 2 else _colors.accent_light, 10)
		"frog":
			p.ball(on_front.call(0, 0.62) - Vector3(0, 0, 0.02), Vector3(0.24, 0.15, 0.14), c[2], c[3], Basis.IDENTITY, 18)
			for way: Vector3 in [Vector3(0.9, 0.35, 0.2), Vector3(-0.9, 0.1, 0.25), Vector3(-0.7, 0.6, -0.5), Vector3(0.35, 0.6, -0.8), Vector3(-0.2, 0.2, -1), Vector3(0.6, -0.1, -0.8), Vector3(-0.75, -0.3, -0.6), Vector3(0.95, -0.35, -0.1)]:
				p.spot(middle, size, way, 0.07 + 0.03 * absf(way.y), _colors.skin_dark)
		"bat":
			_fur_bib(p, on_front, 2, c)
			p.spike(back + Vector3(0, 0.08, 0.04), Vector3(0, -0.02, -0.24), 0.075, _colors.skin_dark, c[0])
		"penguin":
			p.ball(on_front.call(0, 0.66) - Vector3(0, 0, 0.05), Vector3(0.21, 0.09, 0.075), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 14)
			for i in 3:
				p.feather(back + Vector3(0, 0.02, 0.07), Vector3((i - 1) * 0.35, -0.22, -1.0), 0.33 - 0.03 * absf(i - 1.0), 0.09, c[0], c[1], Vector3(0, 1, 0))
		"bear":
			_fur_bib(p, on_front, 1, [c[2], c[3]])
			for side: float in [-1.0, 1.0]:
				for i in 3:
					p.ball(middle + Vector3(side * 0.92, 0.38 - 0.34 * i, 0.12) * size, Vector3(0.085, 0.095, 0.10), c[0], c[1], Basis.IDENTITY, 12)
			p.ball(back + Vector3(0, 0.05, -0.07), Vector3.ONE * 0.145, c[0], c[1], Basis.IDENTITY, 16)
		"griffin":
			_fur_bib(p, on_front, 2, [_colors.skin_dark, c[0], c[2], c[3]])  # lion's mane
			var tail: Array[Vector3] = [back + Vector3(0, 0.05, 0.05), back + Vector3(0.05, 0.02, -0.24), back + Vector3(0.24, 0.12, -0.42), back + Vector3(0.44, 0.36, -0.40)]
			p.curve(tail, 0.06, 0.042, c[0], c[1])
			for i in 5:
				var a := TAU * i / 5
				p.spike(tail[3] + Vector3(cos(a), 0, sin(a)) * 0.03, Vector3(0.09 + cos(a) * 0.05, 0.19, sin(a) * 0.05), 0.065, _colors.skin_dark, c[0])
		"duck":
			for i in 9:  # bright ring around the neck
				var x := (i - 4) * 0.19
				p.ball(on_front.call(x, 0.54 - 0.12 * x * x) - Vector3(0, 0, 0.03), Vector3(0.085, 0.07, 0.07), c[3], Color.WHITE, Basis.IDENTITY, 10)
			for i in 3:  # tail feathers that curl up
				var x := (i - 1) * 0.12
				p.curve([back + Vector3(x * 0.5, 0.05, 0.06), back + Vector3(x, 0.05, -0.16), back + Vector3(x * 1.5, 0.19, -0.30), back + Vector3(x * 1.7, 0.31, -0.22)], 0.10, 0.035, c[0] if i != 1 else c[2], c[1] if i != 1 else c[3], 10)
		"squirrel":
			_fur_bib(p, on_front, 3, [c[2], c[3]])
			# Huge bushy tail that stands up behind the back.
			var bone := [Vector3(0, 0.02, -0.02), Vector3(0, 0.03, -0.22), Vector3(0, 0.20, -0.40), Vector3(0, 0.45, -0.46), Vector3(0, 0.70, -0.44), Vector3(0, 0.90, -0.50), Vector3(0, 0.98, -0.66)]
			for i in bone.size():
				var r: float = [0.10, 0.15, 0.20, 0.235, 0.225, 0.18, 0.115][i]
				p.ball(back + bone[i], Vector3(r * 1.12, r, r), c[0], c[1], Basis.IDENTITY, 16)
				if i in [2, 3, 4, 5]:
					for side: float in [-1.0, 1.0]:
						p.spike(back + bone[i] + Vector3(side * r * 0.75, 0, 0), Vector3(side * 0.15, 0.13, 0), 0.085, c[0], c[3])
					p.stripe(back + bone[i], Vector3(r * 1.12, r, r), Vector3(0, -0.7, -1), Vector3(0, 0.7, -1), 0.05, _colors.skin_dark)
		"dragon":
			for i in 5:  # wide scales on the belly
				var y := 0.58 - 0.29 * i
				var wide := 0.56 * sqrt(1.0 - y * y)
				var path := PackedVector3Array()
				var radii := PackedFloat32Array()
				for k in 13:
					var t := k / 6.0 - 1.0
					path.append(on_front.call(wide * t, y + 0.10 * t * t) - Vector3(0, 0, 0.012))
					radii.append(0.068 * sqrt(maxf(0.0, 1.0 - pow(t, 4))) + 0.004)
				p.tube(path, radii, _colors.accent, _colors.accent_light, 12)
			for i in 3:
				var down := 0.80 - 0.42 * i
				p.spike(middle + Vector3(0, sin(down), -cos(down)) * size * 0.95, Vector3(0, 0.16, -0.17), 0.075, _colors.accent, _colors.accent_light)
			var tail: Array[Vector3] = [back + Vector3(0, 0.05, 0.10), back + Vector3(0.02, -0.02, -0.18), back + Vector3(0.17, 0.0, -0.42), back + Vector3(0.40, 0.12, -0.46), back + Vector3(0.55, 0.34, -0.38)]
			p.curve(tail, 0.17, 0.035, c[0], c[1], 14)
			for i in 3:
				p.spike(tail[i + 1] + Vector3(0, 0.10 - 0.025 * i, 0), Vector3(0, 0.12, -0.04), 0.05, _colors.accent, _colors.accent_light)
			p.spike(tail[4] - Vector3(0.02, 0.04, 0), Vector3(0.10, 0.24, 0.03), 0.095, _colors.accent, _colors.accent_light)
	p.add_to(hips)


## Rows of pointed fur below the neck. Every row takes two of the colours.
func _fur_bib(p: AnimalPainter, on_front: Callable, rows: int, fur: Array) -> void:
	for row in range(rows - 1, -1, -1):
		var count := 7 - row
		for i in count:
			var x := (i - (count - 1) * 0.5) * 0.24
			var k := row * 2 % fur.size()
			p.spike(on_front.call(x, 0.66 - 0.16 * absf(x) - 0.20 * row) - Vector3(0, 0, 0.03), Vector3(x * 0.14, -0.18, 0.09), 0.08, fur[k], fur[k + 1])


# --- feet ---

func build_foot(leg: Node3D, side: float) -> bool:
	if not _equip.has("feet"):
		return false
	var c := colors("feet")
	var p := AnimalPainter.new()
	p.ball(Vector3(0, -0.02, 0), Vector3(0.19, 0.2, 0.2), c[0], c[1], Basis.IDENTITY, 14)
	var x := side * 0.02
	match _equip.feet:
		"rabbit":
			p.ball(Vector3(x, -0.13, 0.17), Vector3(0.19, 0.12, 0.37), c[0], c[1], Basis.IDENTITY, 18)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.11, -0.13, 0.49 - 0.04 * absf(i - 1.0)), Vector3(0.068, 0.07, 0.075), c[2], c[3], Basis.IDENTITY, 10)
			p.cuff(Vector3(0, 0.02, 0.02), 0.17, c[3])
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
			p.cuff(Vector3(0, -0.06, 0.01), 0.16, c[2])
			for i in 4:
				var a: float = [-0.55, 0.0, 0.55, PI][i]
				var way := Vector3(sin(a), 0, cos(a))
				var long := 0.27 if i < 3 else 0.17
				var from := Vector3(0, -0.15, 0.04)
				p.tube(PackedVector3Array([from, from + way * long * 0.55 + Vector3(0, 0.02, 0), from + way * long + Vector3(0, -0.015, 0)]), PackedFloat32Array([0.065, 0.055, 0.05]), YELLOW, YELLOW_LIGHT, 10)
				p.ball(from + way * long + Vector3(0, -0.015, 0), Vector3.ONE * 0.052, YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 10)
				p.claw(from + way * (long + 0.02) + Vector3(0, -0.005, 0), way * 0.13 + Vector3(0, -0.035, 0), 0.04)
		"goat", "pegasus":
			_hoof(p, Vector3(0, -0.15, 0.06), 0.165)
			p.cuff(Vector3(0, -0.055, 0.02), 0.175, c[3])
			if _equip.feet == "pegasus":  # a small wing on the ankle
				for i in 3:
					p.feather(Vector3(side * 0.15, -0.06 + 0.03 * i, -0.02), Vector3(side * 0.7, 0.15 + 0.45 * i, -0.75), 0.24 - 0.02 * i, 0.055, _colors.accent if i % 2 else c[2], _colors.accent_light if i % 2 else c[3], Vector3(side, 0, 0.4))
		"tiger":
			p.ball(Vector3(x, -0.13, 0.10), Vector3(0.215, 0.125, 0.27), c[0], c[1], Basis.IDENTITY, 16)
			for i in 2:
				p.stripe(Vector3(x, -0.13, 0.10), Vector3(0.215, 0.125, 0.27), Vector3(-0.8, 0.5, 0.30 - 0.5 * i), Vector3(0.8, 0.5, 0.30 - 0.5 * i), 0.022, _stripes())
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.12, -0.15, 0.335 - 0.045 * absf(i - 1.0)), Vector3(0.068, 0.062, 0.075), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.165, 0.39), 0.12, Vector3(0, -0.02, 0.07), 0.022, Color(1, 0.98, 0.94))
		"frog", "penguin", "duck":
			var frog: bool = _equip.feet == "frog"
			var low := c[0] if frog else ORANGE
			var high := c[1] if frog else ORANGE_LIGHT
			if not frog:
				p.cuff(Vector3(0, -0.05, 0.0), 0.17, c[1])
			p.ball(Vector3(x, -0.145, 0.03), Vector3(0.13, 0.09, 0.15), low, high, Basis.IDENTITY, 14)
			p.ball(Vector3(x, -0.185, 0.20), Vector3(0.23, 0.032, 0.25), low.darkened(0.12), high, Basis.IDENTITY, 18,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.72 + 0.38 * v.z), v.y, v.z))
			for i in 3:
				var tip := Vector3(x + (i - 1) * 0.19, -0.165, 0.45 - 0.055 * absf(i - 1.0))
				p.tube(PackedVector3Array([Vector3(x, -0.13, 0.05), Vector3(x, -0.14, 0.05).lerp(tip, 0.55), tip]), PackedFloat32Array([0.07, 0.052, 0.045]), low, high, 10)
				p.ball(tip, Vector3.ONE * (0.068 if frog else 0.048), c[2] if frog else low, c[3] if frog else high, Basis.IDENTITY, 12)
		"bat":
			p.ball(Vector3(x, -0.13, 0.06), Vector3(0.17, 0.115, 0.20), _colors.skin_dark, c[0], Basis.IDENTITY, 14)
			p.cuff(Vector3(0, -0.02, 0.0), 0.17, c[1])
			p.claws(Vector3(x, -0.145, 0.215), 0.105, Vector3(0, -0.035, 0.19), 0.046)
		"bear":
			p.ball(Vector3(x, -0.12, 0.09), Vector3(0.25, 0.14, 0.29), c[0], c[1], Basis.IDENTITY, 16)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.135, -0.14, 0.345 - 0.05 * absf(i - 1.0)), Vector3(0.078, 0.07, 0.075), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.15, 0.395), 0.135, Vector3(0, -0.035, 0.10), 0.032, BONE_LIGHT)
		"griffin":
			p.ball(Vector3(x, -0.13, 0.09), Vector3(0.22, 0.125, 0.27), c[0], c[1], Basis.IDENTITY, 16)
			p.cuff(Vector3(0, 0.0, 0.0), 0.18, _colors.skin_dark)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.12, -0.15, 0.325 - 0.045 * absf(i - 1.0)), Vector3(0.066, 0.06, 0.075), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.155, 0.375), 0.12, Vector3(0, -0.035, 0.12), 0.036)
		"squirrel":
			p.ball(Vector3(x, -0.135, 0.13), Vector3(0.165, 0.11, 0.31), c[0], c[1], Basis.IDENTITY, 16)
			p.cuff(Vector3(0, -0.01, 0.0), 0.17, c[3])
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.095, -0.145, 0.40 - 0.04 * absf(i - 1.0)), Vector3(0.055, 0.05, 0.065), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.15, 0.445), 0.095, Vector3(0, -0.03, 0.06), 0.022)
		"dragon":
			p.ball(Vector3(x, -0.12, 0.09), Vector3(0.235, 0.135, 0.29), c[0], c[1], Basis.IDENTITY, 16)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.13, -0.145, 0.34 - 0.05 * absf(i - 1.0)), Vector3(0.072, 0.066, 0.08), c[0], c[1], Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.145, 0.385), 0.13, Vector3(0, -0.045, 0.16), 0.045)
			p.spike(Vector3(0, -0.08, -0.15), Vector3(0, 0.08, -0.17), 0.055, _colors.accent, _colors.accent_light)
			for i in 2:
				p.ball(Vector3(x, -0.005 - 0.045 * i, 0.17 + 0.09 * i), Vector3(0.11, 0.04, 0.06), _colors.accent, _colors.accent_light, Basis(Vector3.RIGHT, 0.6), 12)
	p.add_to(leg)
	return true


# --- wings ---

func build_wings(hips: Node3D, middle: Vector3, size: Vector3) -> void:
	if not _equip.has("wings"):
		return
	var c := colors("wings")
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = middle + Vector3(side * 0.42, 0.42, -0.80) * size
		wing.rotation.y = side * 0.35
		hips.add_child(wing)
		wings.append(wing)
		var p := AnimalPainter.new()
		match _equip.wings:
			"eagle": _feather_wing(p, side, 1.0, c[0], c[2])
			"griffin": _feather_wing(p, side, 1.12, _colors.skin_dark, c[2])
			"pegasus": _feather_wing(p, side, 1.0, c[2], _colors.accent_light)
			"duck": _feather_wing(p, side, 0.74, c[0], c[3])
			"bat": _skin_wing(p, side, 1.0, c[0], _colors.skin_dark, false)
			"dragon": _skin_wing(p, side, 1.25, c[0], _colors.accent, true)
			"squirrel":
				# Flying skin with a bright edge, wide like a cape.
				for layer in 2:
					var big := 1.0 - 0.14 * layer
					p.skin(func(t: float) -> Vector3: return Vector3(side * 0.80 * t * big, (0.05 + 0.30 * sin(t * 1.9)) * big, 0.02 * layer),
						func(t: float) -> Vector3: return Vector3(side * (0.80 * t + 0.10 * sin(t * PI)) * big, (-0.55 + 0.80 * pow(t, 3)) * big, 0.02 * layer),
						c[2] if layer == 0 else c[1], c[3] if layer == 0 else c[0])
				p.ball(Vector3(side * 0.80, 0.27, 0.0), Vector3.ONE * 0.06, c[0], c[1], Basis.IDENTITY, 12)
		p.add_to(wing)


## Long feathers from "low" to "tip" with short ones over them.
func _feather_wing(p: AnimalPainter, side: float, big: float, low: Color, tip: Color) -> void:
	var c := colors("wings")
	var bone := PackedVector3Array([Vector3(-side * 0.05, -0.04, 0.03), Vector3(side * 0.20, 0.20, 0) * big, Vector3(side * 0.46, 0.34, -0.02) * big, Vector3(side * 0.70, 0.32, -0.04) * big])
	for i in 7:
		var t := i / 6.0
		var from := bone[0].lerp(bone[1], t * 3.0) if t < 0.333 else (bone[1].lerp(bone[2], t * 3.0 - 1.0) if t < 0.667 else bone[2].lerp(bone[3], t * 3.0 - 2.0))
		var lean := lerpf(-0.15, 1.35, t)
		p.feather(from + Vector3(0, 0, -0.03 - 0.008 * i), Vector3(side * sin(lean), -cos(lean), -0.05), lerpf(0.42, 0.66, t) * big, 0.105 * big, low, tip)
	for i in 6:
		var t := i / 5.0
		var from := bone[0].lerp(bone[3], t) + Vector3(0, 0.10 * sin(t * PI), 0.015)
		var lean := lerpf(-0.05, 1.2, t)
		p.feather(from, Vector3(side * sin(lean), -cos(lean), 0.02), 0.31 * big, 0.095 * big, c[1], c[0])
	p.tube(bone, PackedFloat32Array([0.075, 0.075, 0.06, 0.03]), c[1], c[0], 10)
	p.ball(bone[3], Vector3.ONE * 0.032, c[0], c[0], Basis.IDENTITY, 8)


## Thin skin between long fingers, like a bat.
func _skin_wing(p: AnimalPainter, side: float, big: float, bone_color: Color, skin_color: Color, spikes: bool) -> void:
	var light := bone_color.lightened(0.15)
	var wrist := Vector3(side * 0.42, 0.44, 0.0) * big
	var top := func(t: float) -> Vector3:
		return Vector3(side * 1.05 * t, 0.44 * sin(minf(t / 0.4, 1.0) * PI / 2) if t < 0.4 else 0.44 - 0.42 * pow((t - 0.4) / 0.6, 1.6), 0.0) * big
	var bottom := func(t: float) -> Vector3:
		return Vector3(side * 1.05 * t, -0.36 + 0.36 * t * t + 0.15 * absf(sin(t * PI * 3.0)) * (1.0 - 0.4 * t), 0.0) * big
	p.skin(top, bottom, skin_color, skin_color.lightened(0.18), 36)
	p.curve([Vector3(0, -0.02, 0.02), Vector3(side * 0.20, 0.24, 0.02) * big, wrist], 0.06, 0.05, bone_color, light, 10)
	for t: float in [0.333, 0.667, 1.0]:
		var tip: Vector3 = bottom.call(t)
		p.curve([wrist, wrist.lerp(tip, 0.5) + Vector3(side * 0.05, 0.05, 0.012), tip], 0.042, 0.012, bone_color, light, 8)
		if spikes:
			p.spike(tip, Vector3(side * 0.03, -0.10, 0), 0.032, BONE, BONE_LIGHT)
	p.ball(wrist, Vector3.ONE * 0.065, bone_color, light, Basis.IDENTITY, 12)
	p.spike(wrist, Vector3(side * 0.03, 0.17, 0.02), 0.048, BONE, BONE_LIGHT)
