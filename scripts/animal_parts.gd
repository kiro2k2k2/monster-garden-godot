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
const BAMBOO := Color(0.36, 0.66, 0.24)
const BAMBOO_LIGHT := Color(0.66, 0.88, 0.36)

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
		"panda":
			return [m.skin, m.skin_light, m.cream_light, Color.WHITE]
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
			"fox":
				ear.position = Vector3(side * size.x * 0.56, size.y * 0.70, back)
				ear.rotation = Vector3(0, side * 0.12, -side * 0.26)
				p.ear(0.50, 0.155, 0.85, c[0], c[1], c[3])
				p.ball(Vector3(0, 0.44, -0.004), Vector3(0.062, 0.115, 0.060), _stripes(), _stripes(), Basis.IDENTITY, 14,
					func(v: Vector3) -> Vector3: return Vector3(v.x * (0.72 - 0.55 * v.y), v.y, v.z))
				for i in 3:
					p.spike(Vector3(-side * 0.07 + side * 0.05 * i, 0.03, 0.05), Vector3(side * 0.02 * i, 0.15, 0.03), 0.032, c[2], c[3])
			"wolf":
				ear.position = Vector3(side * size.x * 0.58, size.y * 0.68, back)
				ear.rotation = Vector3(-0.08, side * 0.10, -side * 0.34)
				p.ear(0.40, 0.15, 0.7, c[0], c[1], c[2])
				for i in 4:  # wild fur at the outer edge
					p.spike(Vector3(side * (0.11 - 0.018 * i), 0.02 + 0.085 * i, -0.02), Vector3(side * 0.12, 0.09, -0.02), 0.045, c[0], _colors.skin_dark)
			"mouse":
				ear.position = Vector3(side * size.x * 0.72, size.y * 0.80, back)
				ear.rotation = Vector3(0, side * 0.12, -side * 0.42)
				p.ball(Vector3(0, 0.20, 0), Vector3(0.29, 0.285, 0.075), c[0], c[1], Basis.IDENTITY, 24)
				p.ball(Vector3(0, 0.195, 0.045), Vector3(0.215, 0.21, 0.05), PINK, PINK.lightened(0.25), Basis.IDENTITY, 20)
			"panda":
				ear.position = Vector3(side * size.x * 0.66, size.y * 0.70, back)
				ear.rotation.z = -side * 0.55
				p.ball(Vector3(0, 0.09, 0), Vector3(0.19, 0.18, 0.10), _panda(), _panda().lightened(0.12), Basis.IDENTITY, 18)
				p.ball(Vector3(0, 0.08, 0.062), Vector3(0.105, 0.10, 0.05), _colors.skin_dark, _colors.skin, Basis.IDENTITY, 14)
			"elephant":
				ear.position = Vector3(side * size.x * 0.84, size.y * 0.12, -0.10)
				ear.rotation = Vector3(0, -side * 0.38, side * 0.06)
				var flap := func(v: Vector3) -> Vector3:
					var out := v.x * side
					return Vector3(v.x, v.y * (0.86 + 0.20 * out) - 0.18 * maxf(out, 0.0) - 0.10 * maxf(-v.y, 0.0) * out, v.z + 0.6 * out * out)
				p.ball(Vector3(side * 0.31, 0.02, 0), Vector3(0.38, 0.40, 0.055), c[0], c[1], Basis.IDENTITY, 26, flap)
				p.ball(Vector3(side * 0.31, 0.015, 0.032), Vector3(0.29, 0.30, 0.045), PINK, PINK.lightened(0.22), Basis.IDENTITY, 22, flap)
			"lion":
				ear.position = Vector3(side * size.x * 0.62, size.y * 0.74, 0.02)
				ear.rotation.z = -side * 0.46
				p.ball(Vector3(0, 0.12, 0), Vector3(0.165, 0.165, 0.085), c[0], c[1], Basis.IDENTITY, 18)
				p.ball(Vector3(0, 0.115, 0.05), Vector3(0.105, 0.105, 0.05), c[2], c[3], Basis.IDENTITY, 14)
				for i in 3:
					p.spike(Vector3((i - 1) * 0.05, 0.03, 0.06), Vector3((i - 1) * 0.05, 0.13, 0.03), 0.034, _colors.accent, _colors.accent_light)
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
		"fox": return Vector3(0.27, 0.17, 0.41)
		"wolf": return Vector3(0.32, 0.21, 0.40)
		"mouse": return Vector3(0.24, 0.17, 0.33)
		"panda": return Vector3(0.34, 0.21, 0.26)
		"elephant": return Vector3(0.34, 0.19, 0.22)
		"lion": return Vector3(0.38, 0.23, 0.31)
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
		"fox":
			_nose(p, front.call(0, -0.02) + Vector3(0, 0, 0.01), 0.075, DARK, DARK.lightened(0.18))
			for side: float in [-1.0, 1.0]:
				for i in 4:  # bright fur sweeps back over the cheeks
					p.spike(Vector3(side * size.x * (0.80 - 0.05 * i), 0.0 - 0.10 * i, size.z * 0.42), Vector3(side * (0.27 - 0.02 * i), -0.02 - 0.045 * i, -0.17), 0.085 - 0.006 * i, c[2], c[3])
				p.spot(Vector3.ZERO, size, Vector3(side * 0.42, 0.62, 0.72), 0.052, c[3])
				_whiskers(p, front, side, 2)
			p.stripe(Vector3.ZERO, size, Vector3(0, 0.42, 0.95), Vector3(0, 0.98, 0.10), 0.05, c[1])
		"wolf":
			_nose(p, front.call(0, -0.02) + Vector3(0, 0, 0.01), 0.10, DARK, DARK.lightened(0.18))
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.fang(front.call(side * 0.10, -0.235) + Vector3(0, 0, 0.012), 1.35)
			for side: float in [-1.0, 1.0]:
				for i in 5:  # a thick ruff at both sides of the head
					p.spike(Vector3(side * size.x * (0.90 - 0.045 * i), 0.10 - 0.105 * i, 0.10 - 0.015 * i), Vector3(side * (0.27 - 0.025 * i), 0.03 - 0.055 * i, -0.09), 0.095, c[0] if i % 2 else _colors.skin_dark, c[1] if i % 2 else c[0])
					p.spike(Vector3(side * size.x * (0.80 - 0.05 * i), 0.02 - 0.09 * i, size.z * 0.40), Vector3(side * 0.17, -0.02 - 0.03 * i, -0.09), 0.065, c[2], c[3])
				p.stripe(Vector3.ZERO, size, Vector3(side * 0.16, 0.66, 0.74), Vector3(side * 0.50, 0.80, 0.40), 0.036, c[3])
			for i in 3:  # the dark line over the forehead
				p.spike(Vector3((i - 1) * 0.07, size.y * 0.90, size.z * 0.32), Vector3((i - 1) * 0.04, 0.10, -0.20), 0.06, _colors.skin_dark, _colors.skin)
		"mouse":
			p.ball(front.call(0, -0.02) + Vector3(0, 0, 0.02), Vector3(0.082, 0.068, 0.066), PINK.darkened(0.08), PINK.lightened(0.2), Basis.IDENTITY, 14)
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.ball(front.call(side * 0.029, -0.225) + Vector3(0, 0, 0.012), Vector3(0.03, 0.055, 0.02), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10,
						func(v: Vector3) -> Vector3: return Vector3(clampf(v.x * 1.3, -0.9, 0.9), clampf(v.y * 1.2, -0.9, 0.9), v.z))
			for side: float in [-1.0, 1.0]:
				_whiskers(p, front, side, 3)
				p.ball(front.call(side * size.x * 0.66, -0.15) - Vector3(side * 0.01, 0, 0.03), Vector3(0.11, 0.085, 0.06), c[2], c[3], Basis(Vector3.UP, side * 0.7), 14)
			for i in 3:  # a small tuft of hair
				p.curve([Vector3((i - 1) * 0.03, size.y * 0.95, 0.06), Vector3((i - 1) * 0.07, size.y * 1.18, 0.07), Vector3((i - 1) * 0.13, size.y * 1.24, 0.13)], 0.03, 0.006, c[0], c[1], 8)
		"panda":
			_nose(p, front.call(0, -0.02), 0.09, DARK, DARK.lightened(0.18))
			for side: float in [-1.0, 1.0]:  # round cheeks
				p.ball(front.call(side * size.x * 0.76, -0.14) - Vector3(side * 0.02, 0, 0.03), Vector3(0.13, 0.115, 0.09), c[2], c[3], Basis.IDENTITY, 14)
			# A leaf of bamboo in the corner of the mouth.
			var from: Vector3 = front.call(0.15, -0.17)
			p.tube(PackedVector3Array([from - Vector3(0.05, 0, 0.03), from + Vector3(0.13, -0.02, 0.08), from + Vector3(0.27, 0.03, 0.10)]), PackedFloat32Array([0.018, 0.017, 0.014]), BAMBOO, BAMBOO_LIGHT, 8)
			for i in 2:
				p.feather(from + Vector3(0.21 + 0.06 * i, 0.01 + 0.02 * i, 0.10), Vector3(0.7 - 0.5 * i, 0.55 - 1.2 * i, 0.1), 0.17, 0.042, BAMBOO, BAMBOO_LIGHT)
		"elephant":
			# The trunk hangs beside the mouth and curls up.
			var root: Vector3 = front.call(0, -0.02)
			var trunk: Array[Vector3] = [root + Vector3(0, 0.05, -0.10), root + Vector3(0.0, 0.0, 0.10), root + Vector3(0.07, -0.16, 0.20), root + Vector3(0.21, -0.27, 0.25), root + Vector3(0.36, -0.20, 0.29), root + Vector3(0.39, -0.04, 0.30)]
			p.curve(trunk, 0.135, 0.068, c[0], c[1], 14)
			for i in 6:
				var t := 0.8 + 0.6 * i
				var k := int(t)
				var at := trunk[k].lerp(trunk[k + 1], t - k)
				var way := (trunk[k + 1] - trunk[k]).normalized()
				p.ball(at, Vector3(1.0, 0.13, 1.0) * lerpf(0.128, 0.078, t / 5.0), _colors.skin_dark, _colors.skin, Basis(Quaternion(Vector3.UP, way)), 14)
			p.ball(trunk[5] + Vector3(0, 0.018, 0), Vector3(0.076, 0.028, 0.076), PINK, PINK.lightened(0.2), Basis.IDENTITY, 12)
			for side: float in [-1.0, 1.0]:
				p.curve([front.call(side * 0.23, -0.13) - Vector3(0, 0, 0.05), front.call(side * 0.27, -0.21) + Vector3(0, 0, 0.09), front.call(side * 0.29, -0.17) + Vector3(0, 0, 0.23)], 0.05, 0.010, BONE_LIGHT, Color.WHITE, 12)
			for i in 2:  # folds on the forehead
				p.stripe(Vector3.ZERO, size, Vector3(-0.34, 0.80 + 0.10 * i, 0.50 - 0.16 * i), Vector3(0.34, 0.80 + 0.10 * i, 0.50 - 0.16 * i), 0.017, _colors.skin_dark)
		"lion":
			_nose(p, front.call(0, -0.02), 0.10, PINK.darkened(0.30), PINK)
			if mouth_closed:
				for side: float in [-1.0, 1.0]:
					p.fang(front.call(side * 0.10, -0.235) + Vector3(0, 0, 0.012), 1.25)
			# The mane: three rings of thick fur around the whole head.
			for ring in 3:
				var count: int = [17, 19, 17][ring]
				for i in count:
					var a := TAU * (i + 0.5 * (ring % 2)) / count
					var out := Vector3(sin(a), cos(a), 0)
					var long: float = [0.24, 0.34, 0.36][ring] * (1.0 - 0.22 * maxf(-out.y, 0.0)) * (1.12 if i % 2 else 0.92)
					var from := Vector3(out.x * size.x * [0.86, 0.94, 0.84][ring], out.y * size.y * [0.88, 0.94, 0.84][ring], [0.20, 0.02, -0.17][ring])
					var low: Color = [_colors.accent, _colors.skin_dark, _colors.accent][ring]
					var high: Color = [_colors.accent_light, _colors.accent, _colors.skin_dark][ring]
					p.spike(from, (out + Vector3(0.12 * cos(a * 3.0), 0, [0.10, -0.25, -0.75][ring])).normalized() * long, [0.092, 0.115, 0.125][ring], low, high)
			for row in 3:  # and down the back of the head
				for i in 9 - row * 2:
					var a := (i - (8 - row * 2) * 0.5) * 0.42
					var up := 0.62 - 0.42 * row
					var out := Vector3(sin(a) * sqrt(1.0 - up * up), up, -cos(a) * sqrt(1.0 - up * up))
					p.spike(out * size * 0.90, Vector3(out.x * 0.20, -0.16 + 0.10 * up, out.z * 0.22), 0.125, _colors.skin_dark if (i + row) % 2 else _colors.accent, _colors.accent if (i + row) % 2 else _colors.accent_light)
			for side: float in [-1.0, 1.0]:
				_whiskers(p, front, side, 3)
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


## The dark parts of a panda: nearly black, with a bit of the monster's colour.
func _panda() -> Color:
	return _colors.skin_dark.darkened(0.62)


## Dark fur around an eye, with a bright ring so that dark eyes can still be seen.
func build_eye_patch(head: Node3D, at: Vector3, turn: Vector3, radius: Vector2, side: float) -> void:
	if animal("face") != "panda":
		return
	var p := AnimalPainter.new()
	var lean := Basis.from_euler(turn) * Basis(Vector3.BACK, side * 0.45)
	var out := Basis.from_euler(turn) * Vector3.BACK
	p.ball(at + Vector3(side * 0.02, -0.03, 0) - out * 0.012, Vector3(radius.x * 1.55, radius.y * 1.62, 0.045), _panda(), _panda().lightened(0.1), lean, 18)
	p.ball(at - out * 0.002, Vector3(radius.x + 0.02, radius.y + 0.02, 0.048), Color.WHITE, Color.WHITE, Basis.from_euler(turn), 18)
	p.add_to(head)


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
		"fox", "wolf":
			var is_fox: bool = _equip.arms == "fox"
			var sock: Color = _stripes() if is_fox else c[2]
			var sock_light: Color = _colors.skin_dark if is_fox else c[3]
			p.tube(path, PackedFloat32Array([0.135, 0.13, 0.115]) if is_fox else PackedFloat32Array([0.15, 0.15, 0.13]), c[0], c[1], 12)
			for i in 6:  # the fur ends in points above the paw
				var a := TAU * i / 6
				p.spike(path[1].lerp(path[2], 0.45) + Vector3(cos(a) * 0.085, 0.06, sin(a) * 0.085), Vector3(cos(a) * 0.055, -0.15, sin(a) * 0.055), 0.058, c[0], c[1])
			if not is_fox:
				for i in 3:
					p.spike(path[1] + Vector3(side * 0.08, 0.02 - 0.075 * i, -0.04), Vector3(side * 0.15, -0.05, -0.10), 0.055, _colors.skin_dark, c[0])
			p.ball(hand, Vector3(0.15, 0.14, 0.15) * (1.0 if is_fox else 1.1), sock, sock_light, Basis.IDENTITY, 16)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.08, -0.05, 0.115 - 0.02 * absf(i - 1.0)), Vector3(0.05, 0.05, 0.055), sock, sock_light, Basis.IDENTITY, 10)
			p.claws(hand + Vector3(0, -0.07, 0.15), 0.08, Vector3(0, -0.04, 0.06) if is_fox else Vector3(0, -0.06, 0.10), 0.018 if is_fox else 0.03, BONE_LIGHT)
		"mouse":
			p.tube(path, PackedFloat32Array([0.115, 0.10, 0.085]), c[0], c[1], 12)
			p.cuff(path[2] + Vector3(0, 0.02, -0.01), 0.10, c[1])
			p.ball(hand, Vector3(0.095, 0.085, 0.09), PINK, PINK.lightened(0.2), Basis.IDENTITY, 14)
			for i in 4:
				var tip := hand + Vector3((i - 1.5) * 0.072, -0.065 + 0.012 * absf(i - 1.5), 0.10 - 0.02 * absf(i - 1.5))
				p.tube(PackedVector3Array([hand, tip]), PackedFloat32Array([0.036, 0.027]), PINK, PINK.lightened(0.2), 8)
				p.ball(tip, Vector3.ONE * 0.033, PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
		"panda":
			var dark := _panda()
			p.tube(path, PackedFloat32Array([0.165, 0.165, 0.15]), dark, dark.lightened(0.1), 14)
			p.ball(hand, Vector3(0.18, 0.165, 0.175), dark, dark.lightened(0.12), Basis.IDENTITY, 16)
			p.ball(hand + Vector3(0, -0.025, 0.14), Vector3(0.075, 0.058, 0.045), PINK, PINK.lightened(0.2), Basis.IDENTITY, 12)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.078, 0.07 - 0.012 * absf(i - 1.0), 0.137), Vector3(0.03, 0.03, 0.028), PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
		"elephant":
			path = PackedVector3Array([Vector3(-side * 0.08, 0.04, 0), Vector3(side * 0.11, -0.08, 0.03), Vector3(side * 0.16, -0.25, 0.08), Vector3(side * 0.16, -0.37, 0.10)])
			p.tube(path, PackedFloat32Array([0.16, 0.165, 0.16, 0.175]), c[0], c[1], 16)
			p.ball(path[3], Vector3(0.18, 0.085, 0.18), c[0], c[1], Basis.IDENTITY, 16)
			for i in 2:
				p.ball(path[1].lerp(path[2], 0.35 + 0.55 * i), Vector3(0.169, 0.017, 0.169), _colors.skin_dark, _colors.skin_dark, Basis(Vector3.BACK, side * 0.2), 16)
			for i in 3:
				p.ball(path[3] + Vector3((i - 1) * 0.10, -0.02, 0.155 - 0.03 * absf(i - 1.0)), Vector3(0.045, 0.05, 0.03), BONE, BONE_LIGHT, Basis(Vector3.UP, (i - 1) * 0.5), 10)
		"lion":
			p.tube(path, PackedFloat32Array([0.15, 0.15, 0.14]), c[0], c[1], 14)
			for i in 7:  # a cuff of the same fur as the mane
				var a := TAU * i / 7
				p.spike(path[2] + Vector3(cos(a) * 0.09, 0.09, sin(a) * 0.09), Vector3(cos(a) * 0.09, -0.15, sin(a) * 0.09), 0.062, _colors.accent if i % 2 else _colors.skin_dark, _colors.accent_light if i % 2 else _colors.accent)
			p.ball(hand, Vector3(0.18, 0.16, 0.175), c[0], c[1], Basis.IDENTITY, 16)
			for i in 3:
				p.ball(hand + Vector3((i - 1) * 0.095, -0.06, 0.13 - 0.02 * absf(i - 1.0)), Vector3(0.058, 0.055, 0.06), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(hand + Vector3(0, -0.08, 0.175), 0.095, Vector3(0, -0.05, 0.085), 0.026, BONE_LIGHT)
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
		"fox":
			_fur_bib(p, on_front, 3, [c[2], c[3]])
			_bushy_tail(p, back, [Vector3(0, 0.03, 0.02), Vector3(0.10, -0.02, -0.18), Vector3(0.28, 0.02, -0.36), Vector3(0.48, 0.17, -0.44), Vector3(0.64, 0.38, -0.42), Vector3(0.71, 0.58, -0.36), Vector3(0.70, 0.74, -0.30)],
				[0.09, 0.14, 0.19, 0.22, 0.20, 0.145, 0.08], c[0], c[1], c[2], c[3], 4)
		"wolf":
			_fur_bib(p, on_front, 3, [_colors.skin_dark, c[0], c[0], c[1], c[2], c[3]])
			for side: float in [-1.0, 1.0]:  # shoulders
				for i in 3:
					p.spike(middle + Vector3(side * (0.70 + 0.08 * i), 0.62 - 0.24 * i, -0.25) * size, Vector3(side * 0.17, 0.03 - 0.06 * i, -0.13), 0.09, _colors.skin_dark, c[0])
			_bushy_tail(p, back, [Vector3(0, 0.06, 0.02), Vector3(0.03, 0.10, -0.17), Vector3(0.08, 0.06, -0.36), Vector3(0.15, -0.04, -0.52), Vector3(0.22, -0.10, -0.68), Vector3(0.29, -0.08, -0.82)],
				[0.09, 0.13, 0.165, 0.17, 0.13, 0.07], c[0], c[1], _colors.skin_dark, c[0], 3)
		"mouse":
			p.ball(on_front.call(0, -0.10) - Vector3(0, 0, 0.09), Vector3(size.x * 0.66, size.y * 0.68, 0.12), c[2], c[3], Basis.IDENTITY, 20)
			for i in 5:
				var x := (i - 2) * 0.17
				p.ball(on_front.call(x, 0.60 - 0.3 * x * x) - Vector3(0, 0, 0.03), Vector3(0.085, 0.075, 0.065), c[2], c[3], Basis.IDENTITY, 10)
			p.curve([back + Vector3(0, 0.03, 0.05), back + Vector3(0.10, -0.06, -0.24), back + Vector3(0.36, -0.03, -0.36), back + Vector3(0.62, 0.14, -0.26), back + Vector3(0.66, 0.40, -0.16), back + Vector3(0.50, 0.56, -0.16), back + Vector3(0.40, 0.44, -0.18)],
				0.055, 0.016, PINK, PINK.lightened(0.2), 10)
		"panda":
			# A dark band over the shoulders.
			for i in 13:
				var a := TAU * i / 13
				p.ball(middle + Vector3(sin(a) * 0.80, 0.56, cos(a) * 0.80) * size, Vector3(0.17, 0.145, 0.17), _panda(), _panda().lightened(0.1), Basis.IDENTITY, 14)
			p.ball(on_front.call(0, -0.22) - Vector3(0, 0, 0.11), Vector3(size.x * 0.74, size.y * 0.62, 0.15), c[2], c[3], Basis.IDENTITY, 20)
			p.ball(back + Vector3(0, 0.05, -0.05), Vector3.ONE * 0.14, _panda(), _panda().lightened(0.12), Basis.IDENTITY, 16)
		"elephant":
			for i in 9:  # a chain with a gem
				var x := (i - 4) * 0.19
				p.ball(on_front.call(x, 0.36 + 0.55 * x * x) - Vector3(0, 0, 0.02), Vector3.ONE * 0.045, YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 10)
			p.ball(on_front.call(0, 0.22) - Vector3(0, 0, 0.01), Vector3(0.10, 0.115, 0.05), YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 16)
			p.ball(on_front.call(0, 0.22) + Vector3(0, 0, 0.03), Vector3(0.062, 0.075, 0.04), _colors.accent, _colors.accent_light, Basis.IDENTITY, 12)
			# A festive blanket with golden balls.
			p.ball(middle + Vector3(0, 0.22, -0.16) * size, size * Vector3(1.02, 0.86, 0.98), _colors.accent, _colors.accent_light, Basis.IDENTITY, 26,
				func(v: Vector3) -> Vector3: return Vector3(v.x, maxf(v.y, -0.12), v.z))
			for i in 15:
				var a := TAU * i / 15
				p.ball(middle + Vector3(sin(a) * 1.03, 0.09, cos(a) * 0.99 - 0.16) * size, Vector3.ONE * 0.045, YELLOW, YELLOW_LIGHT, Basis.IDENTITY, 10)
			p.curve([back + Vector3(0, 0.05, 0.05), back + Vector3(0.04, -0.03, -0.18), back + Vector3(0.12, -0.20, -0.26), back + Vector3(0.17, -0.27, -0.36)], 0.045, 0.024, c[0], c[1], 10)
			for i in 4:
				p.spike(back + Vector3(0.17, -0.27, -0.35), Vector3(0.03 + 0.035 * (i - 1.5), -0.03 - 0.02 * i, -0.13), 0.036, _colors.skin_dark, _colors.skin_dark)
		"lion":
			_fur_bib(p, on_front, 3, [_colors.accent, _colors.accent_light, _colors.skin_dark, _colors.accent, _colors.accent, _colors.accent_light])
			for i in 11:  # the mane goes around the shoulders
				var a := lerpf(PI * 0.42, PI * 1.58, i / 10.0)
				p.spike(middle + Vector3(sin(a) * 0.70, 0.62, cos(a) * 0.70) * size, Vector3(sin(a) * 0.20, -0.17, cos(a) * 0.20), 0.12, _colors.skin_dark if i % 2 else _colors.accent, _colors.accent if i % 2 else _colors.accent_light)
			var tail: Array[Vector3] = [back + Vector3(0, 0.05, 0.05), back + Vector3(-0.08, -0.02, -0.24), back + Vector3(-0.30, 0.03, -0.40), back + Vector3(-0.52, 0.25, -0.38), back + Vector3(-0.56, 0.48, -0.30)]
			p.curve(tail, 0.066, 0.046, c[0], c[1])
			for i in 8:
				var a := TAU * i / 8
				p.spike(tail[4] + Vector3(cos(a) * 0.03, -0.03, sin(a) * 0.03), Vector3(cos(a) * 0.11, 0.21, sin(a) * 0.11), 0.075, _colors.accent if i % 2 else _colors.skin_dark, _colors.accent_light if i % 2 else _colors.accent)
			p.spike(tail[4], Vector3(-0.01, 0.30, 0.01), 0.09, _colors.accent, _colors.accent_light)
	p.add_to(hips)


## Rows of pointed fur below the neck. Every row takes two of the colours.
func _fur_bib(p: AnimalPainter, on_front: Callable, rows: int, fur: Array) -> void:
	for row in range(rows - 1, -1, -1):
		var count := 7 - row
		for i in count:
			var x := (i - (count - 1) * 0.5) * 0.24
			var k := row * 2 % fur.size()
			p.spike(on_front.call(x, 0.66 - 0.16 * absf(x) - 0.20 * row) - Vector3(0, 0, 0.03), Vector3(x * 0.14, -0.18, 0.09), 0.08, fur[k], fur[k + 1])


## A row of thick balls with pointed fur. The last ones have the colours of the tip.
func _bushy_tail(p: AnimalPainter, back: Vector3, bone: Array, thick: Array, low: Color, high: Color, tip: Color, tip_light: Color, tip_from: int) -> void:
	for i in bone.size():
		var r: float = thick[i]
		var is_tip := i >= tip_from
		p.ball(back + bone[i], Vector3.ONE * r, tip if is_tip else low, tip_light if is_tip else high, Basis.IDENTITY, 16)
		if i == 0:
			continue
		var way: Vector3 = (bone[mini(i + 1, bone.size() - 1)] - bone[i - 1]).normalized()
		var across := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		for k in 5:
			var out := across.rotated(way, TAU * k / 5.0 + i)
			p.spike(back + bone[i] + out * r * 0.62, out * r * 0.62 + way * 0.17, r * 0.45, tip if is_tip else low, tip_light if is_tip else high)
	var end: Vector3 = (bone[-1] - bone[-2]).normalized()
	p.spike(back + bone[-1], end * 0.20, thick[-1] * 0.9, tip, tip_light)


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
		"fox", "wolf":
			var is_fox: bool = _equip.feet == "fox"
			var sock: Color = _stripes() if is_fox else c[2]
			var sock_light: Color = _colors.skin_dark if is_fox else c[3]
			p.ball(Vector3(x, -0.13, 0.10), Vector3(0.20, 0.12, 0.27) if is_fox else Vector3(0.225, 0.13, 0.28), sock, sock_light, Basis.IDENTITY, 16)
			for i in 7:
				var a := TAU * i / 7
				p.spike(Vector3(cos(a) * 0.12, 0.04, sin(a) * 0.12), Vector3(cos(a) * 0.09, -0.14, sin(a) * 0.09), 0.075, c[0], c[1])
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.115, -0.15, 0.335 - 0.045 * absf(i - 1.0)), Vector3(0.065, 0.06, 0.075), sock, sock_light, Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.16, 0.39), 0.115, Vector3(0, -0.025, 0.06) if is_fox else Vector3(0, -0.035, 0.11), 0.02 if is_fox else 0.032, BONE_LIGHT)
		"mouse":
			p.cuff(Vector3(0, -0.05, 0.01), 0.15, c[1])
			p.ball(Vector3(x, -0.155, 0.15), Vector3(0.12, 0.075, 0.27), PINK, PINK.lightened(0.2), Basis.IDENTITY, 16)
			for i in 4:
				var toe := Vector3(x + (i - 1.5) * 0.085, -0.165, 0.42 - 0.025 * absf(i - 1.5))
				p.tube(PackedVector3Array([Vector3(x + (i - 1.5) * 0.05, -0.155, 0.28), toe]), PackedFloat32Array([0.042, 0.034]), PINK, PINK.lightened(0.2), 8)
				p.ball(toe, Vector3.ONE * 0.041, PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
		"panda":
			var dark := _panda()
			p.ball(Vector3(0, -0.03, 0), Vector3(0.205, 0.21, 0.21), dark, dark.lightened(0.1), Basis.IDENTITY, 14)
			p.ball(Vector3(x, -0.11, 0.12), Vector3(0.235, 0.155, 0.24), dark, dark.lightened(0.12), Basis.IDENTITY, 16)
			# Soles that look forward.
			p.ball(Vector3(x, -0.12, 0.315), Vector3(0.10, 0.075, 0.055), PINK, PINK.lightened(0.2), Basis.IDENTITY, 12)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.10, -0.015 - 0.018 * absf(i - 1.0), 0.295 - 0.02 * absf(i - 1.0)), Vector3(0.036, 0.036, 0.034), PINK, PINK.lightened(0.2), Basis.IDENTITY, 8)
		"elephant":
			p.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(x, -0.07, 0.03), Vector3(x, -0.18, 0.05)]), PackedFloat32Array([0.19, 0.205, 0.235]), c[0], c[1], 18)
			p.ball(Vector3(x, -0.165, 0.05), Vector3(0.24, 0.06, 0.245), c[0], c[1], Basis.IDENTITY, 18)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.125, -0.165, 0.265 - 0.04 * absf(i - 1.0)), Vector3(0.056, 0.05, 0.035), BONE, BONE_LIGHT, Basis(Vector3.UP, (i - 1) * 0.45), 10)
			p.ball(Vector3(x, -0.03, 0.02), Vector3(0.212, 0.018, 0.212), _colors.skin_dark, _colors.skin_dark, Basis.IDENTITY, 16)
		"lion":
			p.ball(Vector3(x, -0.125, 0.10), Vector3(0.24, 0.135, 0.285), c[0], c[1], Basis.IDENTITY, 16)
			for i in 8:
				var a := TAU * i / 8
				p.spike(Vector3(cos(a) * 0.11, 0.05, sin(a) * 0.11), Vector3(cos(a) * 0.12, -0.13, sin(a) * 0.12), 0.08, _colors.accent if i % 2 else _colors.skin_dark, _colors.accent_light if i % 2 else _colors.accent)
			for i in 3:
				p.ball(Vector3(x + (i - 1) * 0.13, -0.15, 0.345 - 0.045 * absf(i - 1.0)), Vector3(0.074, 0.066, 0.08), c[2], c[3], Basis.IDENTITY, 10)
			p.claws(Vector3(x, -0.16, 0.40), 0.13, Vector3(0, -0.035, 0.09), 0.028, BONE_LIGHT)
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
