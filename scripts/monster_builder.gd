@tool
class_name MonsterBuilder
extends RefCounted
## Builds the placeholder monster model from a MonsterLook.
## There are no ears, no tail and no wings on purpose, and no stripes: animal looks
## (Soul Link) add those later.

const CLEAR := Color(0, 0, 0, 0)
const DARK := Color(0.15, 0.08, 0.24)
const PINK := Color(1.0, 0.60, 0.68)
const PINK_LIGHT := Color(1.0, 0.78, 0.80)
const LEAF := Color(0.27, 0.66, 0.34)
const LEAF_LIGHT := Color(0.60, 0.88, 0.40)

const HAIR := Color(0.57, 0.32, 0.17)
const HAIR_LIGHT := Color(0.80, 0.51, 0.28)
const GOLD := Color(1.0, 0.72, 0.16)

var look: MonsterLook

var hips: Node3D
var head: Node3D
var mouth: Node3D
var smile: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var eyes: Array[Node3D] = []
## Soft things on the head that wobble, for example a sprout.
var wobble: Node3D
## Front of the mouth, relative to the head.
var mouth_point := Vector3.ZERO
var head_top := 0.46
## Extra red cheeks, only shown while it is shy.
var blush: Node3D
## Floats over holy monsters.
var halo: Node3D
## Worn Soul Link parts.
var animal: AnimalParts

var _skin: Color
var _skin_light: Color
var _skin_dark: Color
var _accent: Color
var _accent_light: Color
var _cream: Color
var _cream_light: Color
var _head_size: Vector3
var _has_muzzle := true
var _muzzle_at := Vector3(0, -0.14, 0.30)
var _muzzle_size := Vector3(0.36, 0.23, 0.27)


func build(parent: Node3D, monster_look: MonsterLook) -> void:
	look = monster_look
	var skin := look.skin_hsl()
	_skin = MonsterLook.from_hsl(skin.x, skin.y, skin.z)
	_skin_light = MonsterLook.from_hsl(skin.x + 0.015, skin.y, minf(skin.z + 0.13, 0.9))
	_skin_dark = MonsterLook.from_hsl(skin.x - 0.02, skin.y, maxf(skin.z - 0.17, 0.08))
	_accent = MonsterLook.from_hsl(look.accent_hue, 0.9, 0.62)
	_accent_light = MonsterLook.from_hsl(look.accent_hue + 0.03, 0.95, 0.76)
	_cream = MonsterLook.from_hsl(0.09, 0.8, 0.85).lerp(MonsterLook.from_hsl(look.hue, 0.8, 0.88), 0.4)
	if look.align <= -40.0:
		_cream = _cream.lerp(_skin_light, 0.45)
	_cream_light = _cream.lightened(0.5)
	animal = AnimalParts.new(look.equip, {"skin": _skin, "skin_light": _skin_light, "skin_dark": _skin_dark, "cream": _cream, "cream_light": _cream_light, "accent": _accent, "accent_light": _accent_light})
	_head_size = Vector3(0.60, 0.46, 0.50) * look.head
	head_top = _head_size.y
	_has_muzzle = look.muzzle
	if animal.animal("face") != "":
		_has_muzzle = true
		_muzzle_size = animal.muzzle_size()
	_muzzle_size.x *= look.head.x
	_muzzle_at.z = _head_size.z - 0.20

	hips = _pivot(parent, Vector3(0, 0.2, 0))
	_build_body()
	_build_limbs(parent)
	head = _pivot(hips, Vector3(0, 0.36 + 0.42 * look.body.y + 0.2 * look.head.y, 0.06))
	_build_head()
	_build_eyes()
	_build_mouth()
	_build_top()
	_build_alignment()
	animal.build_ears(head, _head_size, look.top == "horns" or look.align <= -60.0)


## Top of everything on the head, relative to the head.
func highest_point() -> float:
	return _top_of(head, Transform3D.IDENTITY)


func _top_of(node: Node3D, place: Transform3D) -> float:
	var top := head_top
	for child in node.get_children():
		if child is Node3D:
			var there: Transform3D = place * child.transform
			if child is MeshInstance3D:
				top = maxf(top, (there * child.get_aabb()).end.y)
			top = maxf(top, _top_of(child, there))
	return top


# --- body ---

func _build_body() -> void:
	var size := Vector3(0.50 * look.body.x, 0.46 * look.body.y, 0.44 * look.body.x)
	var middle := Vector3(0, 0.36 * look.body.y, 0)
	var body := MeshPainter.new()
	var has_chest := animal.animal("chest") != ""
	body.ball(middle, size, animal.color("chest", 0, _skin), animal.color("chest", 1, _skin_light), Basis.IDENTITY, 24)
	if look.belly or has_chest:
		body.ball(middle + Vector3(0, -0.03, size.z * 0.3), size * Vector3(0.74, 0.78, 0.81), animal.color("chest", 2, _cream), animal.color("chest", 3, _cream_light), Basis.IDENTITY, 28)
	animal.build_chest(hips, middle, size)
	animal.build_wings(hips, middle, size)
	if look.back != "none" and not has_chest and animal.animal("wings") == "":
		for i in 3:
			var down := 0.75 - 0.55 * i
			var way := Vector3(0, sin(down), -cos(down))
			var at := middle + way * size * 0.97
			if look.back == "spikes":
				body.ball(at, Vector3(0.08, 0.17, 0.12), _accent, _accent_light, Basis(Quaternion(Vector3.UP, (way + Vector3(0, 0.5, 0)).normalized())), 12)
			else:
				body.ball(at, Vector3(0.12, 0.12, 0.09), _accent, _accent_light, Basis.IDENTITY, 12)
	body.add_to(hips)
	var marks := MeshPainter.new()
	if not has_chest:
		_paint_pattern(marks, middle, size, false)
	_add_marks(marks, hips)


func _build_limbs(parent: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(parent, Vector3(side * 0.25 * look.body.x, 0.24, 0))
		if not animal.build_foot(leg, side):
			_build_foot(leg, side)
		legs.append(leg)

		var arm := _pivot(hips, Vector3(side * 0.43 * look.body.x, 0.52 * look.body.y + 0.03, 0.04))
		if not animal.build_arm(arm, side):
			_build_arm(arm, side)
		arms.append(arm)


func _build_foot(leg: Node3D, side: float) -> void:
	var foot := MeshPainter.new()
	foot.ball(Vector3(0, -0.02, 0), Vector3(0.19, 0.2, 0.2), _skin, _skin_light, Basis.IDENTITY, 14)
	foot.ball(Vector3(side * 0.02, -0.13, 0.09), Vector3(0.21, 0.12, 0.27), _skin, _skin_light, Basis.IDENTITY, 16)
	if look.claws:
		for toe: float in [-1.0, 0.0, 1.0]:
			foot.ball(Vector3(side * 0.02 + toe * 0.115, -0.15, 0.32 - absf(toe) * 0.045), Vector3(0.055, 0.055, 0.075), _cream, _cream_light, Basis.IDENTITY, 8)
	foot.add_to(leg)


func _build_arm(arm: Node3D, side: float) -> void:
	var hand := MeshPainter.new()
	hand.tube(PackedVector3Array([Vector3(-side * 0.08, 0.02, 0), Vector3(side * 0.07, -0.1, 0.03), Vector3(side * 0.12, -0.24, 0.08)]),
		PackedFloat32Array([0.13, 0.12, 0.11]), _skin_light, _skin, 12)
	hand.ball(Vector3(side * 0.125, -0.29, 0.1), Vector3(0.145, 0.135, 0.145), _skin, _skin_light, Basis.IDENTITY, 14)
	hand.add_to(arm)


## Spots lie flat on the skin.
func _paint_pattern(painter: MeshPainter, middle: Vector3, size: Vector3, on_head: bool) -> void:
	var dice := MonsterLook.Dice.new(look.number + (11 if on_head else 12))
	if look.pattern == "spots":
		for i in 7 if on_head else 8:
			# Around the back and sides, never across the face.
			var around := dice.between(PI * 0.95, PI * 2.05) if not on_head or i > 2 else dice.between(0.0, TAU)
			var up := dice.between(-0.2, 0.75) if not on_head or i > 2 else dice.between(0.68, 0.9)
			var way := Vector3(cos(around) * sqrt(1.0 - up * up), up, sin(around) * sqrt(1.0 - up * up))
			var r := dice.between(0.05, 0.11)
			var normal := (way / size).normalized()
			painter.ball(middle + way * size, Vector3(r, 0.012, r), _skin_dark, CLEAR, Basis(Quaternion(Vector3.UP, normal)), 12)


# --- head ---

func _build_head() -> void:
	var painter := MeshPainter.new()
	painter.ball(Vector3.ZERO, _head_size, _skin, _skin_light, Basis.IDENTITY, 28)
	if _has_muzzle:
		painter.ball(_muzzle_at, _muzzle_size, animal.color("face", 2, _cream), animal.color("face", 3, _cream_light), Basis.IDENTITY, 24)
	if look.back == "spikes" and look.beast_level == 0 and look.top not in ["mohawk", "mushrooms"]:
		painter.ball(Vector3(0, _head_size.y * 0.72, -_head_size.z * 0.62), Vector3(0.08, 0.16, 0.12), _accent, _accent_light, Basis(Vector3.RIGHT, -0.7), 12)
	var marks := MeshPainter.new()
	_paint_pattern(marks, Vector3.ZERO, _head_size, true)

	for side: float in [-1.0, 1.0]:
		if look.cheeks == "blush":
			_on_face(marks, Vector2(side * 0.40 * look.head.x, -0.10), Vector3(0.095, 0.06, 0.02), Color(1.0, 0.52, 0.66))
		elif look.cheeks == "freckles":
			for spot: Vector2 in [Vector2(0.35, -0.06), Vector2(0.43, -0.03), Vector2(0.40, -0.12)]:
				_on_face(marks, Vector2(side * spot.x * look.head.x, spot.y), Vector3(0.022, 0.022, 0.012), _skin_dark)

	_add_marks(marks, head)
	blush = _pivot(head, Vector3.ZERO)
	blush.visible = false
	var red := MeshPainter.new()
	for side: float in [-1.0, 1.0]:
		_on_face(red, Vector2(side * 0.40 * look.head.x, -0.10), Vector3(0.13, 0.085, 0.026), Color(1.0, 0.36, 0.52))
	_add_marks(red, blush)

	var nose_y := -0.02
	match look.nose if animal.animal("face") == "" else "none":
		"dot":
			_on_face(painter, Vector2(0, nose_y), Vector3(0.042, 0.036, 0.04), DARK.lightened(0.15))
		"button":
			_on_face(painter, Vector2(0, nose_y), Vector3(0.085, 0.055, 0.05), Color(0.42, 0.25, 0.50))
		"triangle":
			var at := _front(0, nose_y)
			painter.ball(at, Vector3(0.075, 0.05, 0.045), PINK.darkened(0.2), PINK, Basis.IDENTITY, 12,
				func(p: Vector3) -> Vector3: return Vector3(p.x * (0.62 + 0.45 * p.y), p.y, p.z))
		"snout":
			var at := _front(0, nose_y - 0.02)
			painter.ball(at, Vector3(0.145, 0.095, 0.08), _accent, _accent_light, Basis.IDENTITY, 16)
			for side: float in [-1.0, 1.0]:
				painter.ball(at + Vector3(side * 0.052, 0.005, 0.07), Vector3(0.022, 0.034, 0.014), DARK, CLEAR, Basis.IDENTITY, 8)
	painter.add_to(head)
	var brow := look.eye_height + _eye_radius(look.eye_size).y + 0.05
	if look.beast_level > 0:
		brow = minf(brow, _hairline() - 0.05)
	animal.build_face(head, _front, _head_size, brow, look.align > -60.0 and look.align < 50.0)


func _build_eyes() -> void:
	var places: Array[float] = [-1.0, 1.0]
	if look.one_eye:
		places = [0.0]
	for side in places:
		var size := look.eye_size * (1.55 if look.one_eye else 1.0)
		var at := Vector2(side * look.eye_gap * look.head.x, look.eye_height + (0.05 if look.one_eye else 0.0))
		if look.one_eye and animal.animal("face") != "":
			# Room for the animal's nose.
			size *= 0.82
			at.y += 0.07
		if look.beast_level > 0:
			# Stay below the monkey hair.
			size *= minf(1.0, 0.2 / _eye_radius(size).y)
			at.y = minf(at.y, _hairline() - 0.045 - _eye_radius(size).y)
		if look.pattern == "eye_bags":
			_build_eye_bag(at, size)
		var eye := _pivot(head, _front(at.x, at.y) - Vector3(0, 0, 0.012))
		eye.rotation = _face_turn(at.x, at.y)
		animal.build_eye_patch(head, eye.position, eye.rotation, _eye_radius(size), side)
		_build_eye(eye, size, side)
		eyes.append(eye)
		if animal.animal("face") == "gorilla":
			continue  # it has one heavy brow
		if look.brows != "none" or look.align >= 30.0 or look.align <= -15.0:
			_build_brow(at, size, side)


func _build_eye(eye: Node3D, size: float, side: float) -> void:
	var iris_hue := look.iris_hue + (0.45 if look.odd_eyes and side > 0.0 else 0.0)
	if look.align <= -60.0:
		iris_hue = 0.99  # glowing red eyes
	var iris := MonsterLook.from_hsl(iris_hue, 0.85, 0.55)
	var iris_light := MonsterLook.from_hsl(iris_hue + 0.04, 0.95, 0.74)
	var r := _eye_radius(size)
	var flat := MeshPainter.toon(false, 0.0, 0.0, 0.0)
	var ball := MeshPainter.new()
	if look.eyes == "cat":
		ball.ball(Vector3.ZERO, Vector3(r.x + 0.012, r.y + 0.012, 0.05), DARK, CLEAR, Basis.IDENTITY, 18)
		ball.ball(Vector3(0, 0, 0.012), Vector3(r.x, r.y, 0.05), iris_light, iris, Basis.IDENTITY, 18)
		ball.ball(Vector3(0, 0, 0.03), Vector3(r.x * 0.24, r.y * 0.78, 0.045), DARK, CLEAR, Basis.IDENTITY, 14)
	else:
		ball.ball(Vector3.ZERO, Vector3(r.x, r.y, 0.055), DARK, CLEAR, Basis.IDENTITY, 18)
		if look.eyes != "dot":
			# Coloured glow in the lower half of the eye.
			ball.ball(Vector3(0, -r.y * 0.22, 0.014), Vector3(r.x * 0.74, r.y * 0.66, 0.05), iris_light, iris.darkened(0.35), Basis.IDENTITY, 16)
			ball.ball(Vector3(0, 0, 0.026), Vector3(r.x * 0.48, r.y * 0.5, 0.045), DARK, CLEAR, Basis.IDENTITY, 14)
	ball.add_to(eye, Vector3.ZERO, flat)

	var shine := MeshPainter.new()
	shine.ball(Vector3(-r.x * 0.32, r.y * 0.38, 0.05), Vector3(r.x * 0.34, r.y * 0.3, 0.024), Color.WHITE, CLEAR, Basis.IDENTITY, 10)
	if look.eyes != "dot":
		shine.ball(Vector3(r.x * 0.36, -r.y * 0.4, 0.05), Vector3(r.x * 0.17, r.y * 0.14, 0.018), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
	if look.eyes == "sparkle":
		shine.ball(Vector3(r.x * 0.42, r.y * 0.3, 0.05), Vector3(r.x * 0.16, r.y * 0.14, 0.018), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
		shine.ball(Vector3(-r.x * 0.36, -r.y * 0.42, 0.05), Vector3(r.x * 0.13, r.y * 0.11, 0.018), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
	shine.add_to(eye, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.7, 0.0))

	if look.eyes == "sleepy" or look.pattern == "eye_bags":
		var lid := MeshPainter.new()
		lid.ball(Vector3(0, r.y * 0.62, 0.012), Vector3(r.x * 1.16, r.y * 0.62, 0.085), _skin_dark.lerp(_skin, 0.5), _skin_light, Basis.IDENTITY, 16)
		lid.add_to(eye)


func _eye_radius(size: float) -> Vector2:
	return {
		"round": Vector2(0.115, 0.118), "oval": Vector2(0.098, 0.138), "wide": Vector2(0.138, 0.108),
		"sleepy": Vector2(0.122, 0.12), "sparkle": Vector2(0.13, 0.152), "dot": Vector2(0.066, 0.074), "cat": Vector2(0.122, 0.128),
	}[look.eyes] * size


## One soft, puffy bag that hugs the lower edge of the eye.
func _build_eye_bag(at: Vector2, size: float) -> void:
	var r := _eye_radius(size)
	var marks := MeshPainter.new()
	var tint := _skin.lerp(_skin_dark, 0.35)
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 15:
		var t := i / 7.0 - 1.0
		var a := t * 1.05
		points.append(_front(at.x + sin(a) * (r.x + 0.012), at.y - cos(a) * (r.y + 0.016)))
		radii.append(0.034 * size * sqrt(maxf(0.0, 1.0 - t * t)) + 0.001)
	marks.tube(points, radii, tint, tint, 10)
	_add_marks(marks, head)


func _build_brow(at: Vector2, size: float, side: float) -> void:
	var up := at.y + 0.175 * size
	if look.beast_level > 0:
		up = minf(up, _hairline() - 0.05)
	var half := 0.085 * size
	var thick: float = {"thin": 0.014, "thick": 0.034, "arc": 0.017, "none": 0.016}[look.brows]
	# Dark monsters frown.
	var frown := remap(clampf(-look.align, 15.0, 80.0), 15.0, 80.0, 0.03, 0.07) if look.align <= -15.0 else 0.0
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 9:
		var t := i / 4.0 - 1.0
		var lift := (0.035 if look.brows == "arc" else 0.012) * (1.0 - t * t) - 0.012 * t * side + frown * t * side - frown * 0.3
		points.append(_front(at.x + t * half, up + lift) + Vector3(0, 0, 0.012))
		radii.append(thick * (1.0 - 0.75 * t * t) + 0.002)
	var brow := MeshPainter.new()
	brow.tube(points, radii, _skin_dark.darkened(0.45), _skin_dark.darkened(0.45), 8)
	brow.add_to(head, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))


func _build_mouth() -> void:
	var y := -0.17
	var half := (0.2 if animal.animal("face") == "frog" else look.mouth_width) * (0.5 if look.mouth == "small" else 1.0)
	smile = _pivot(head, Vector3.ZERO)
	var painter := MeshPainter.new()
	if look.align <= -60.0:
		_paint_evil_grin(painter, y)
	elif look.align <= -15.0:
		_paint_sly_grin(painter, y)
	elif look.align >= 50.0:
		_paint_big_smile(painter, y, half)
	else:
		_paint_calm_mouth(painter, y, half)
	painter.add_to(smile, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))

	mouth_point = _front(0, y)
	mouth = _pivot(head, mouth_point - Vector3(0, 0.0, 0.045))
	var hole := MeshPainter.new()
	hole.ball(Vector3.ZERO, Vector3(0.15, 0.12, 0.085), Color(0.35, 0.08, 0.20), Color(0.45, 0.12, 0.25), Basis.IDENTITY, 14)
	hole.ball(Vector3(0, -0.05, 0.035), Vector3(0.09, 0.05, 0.055), Color(1.0, 0.48, 0.55), CLEAR, Basis.IDENTITY, 10)
	hole.add_to(mouth, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))
	mouth.visible = false


## The mouth from the seed. It smiles more from 15.
func _paint_calm_mouth(painter: MeshPainter, y: float, half: float) -> void:
	var happy := smoothstep(10.0, 50.0, look.align)
	half = lerpf(half, maxf(half, 0.15) * 1.25, happy)
	var underbite := look.mouth == "underbite" and look.align < 15.0
	var height := func(t: float) -> float:
		var curve := (0.05 + 0.07 * happy) * (t * t - 0.5)
		if look.mouth == "cat":  # two small bows side by side
			curve = -(0.042 + 0.035 * happy) * absf(sin(t * PI)) + 0.02 * happy * t * t
		elif underbite:
			curve = 0.022 - 0.03 * t * t
		return y + curve
	_paint_line(painter, half, height)
	for t in _teeth():
		_paint_tooth(painter, Vector2(t * half, height.call(t)), 1.0 if underbite else -1.0)


## Open and laughing, wider the holier the monster is.
func _paint_big_smile(painter: MeshPainter, y: float, half: float) -> void:
	var holy := smoothstep(50.0, 90.0, look.align)
	half = maxf(half, 0.14) * lerpf(1.2, 1.5, holy)
	var deep := lerpf(0.085, 0.135, holy)
	var top := func(t: float) -> float: return y + 0.03 + 0.045 * t * t
	_paint_opening(painter, half, top, deep)
	painter.ball(Vector3.ZERO, Vector3.ONE, Color(1.0, 0.45, 0.55), CLEAR, Basis.IDENTITY, 14, func(p: Vector3) -> Vector3:
		return _front(p.x * half * 0.5, y + 0.03 - deep * (0.68 - 0.22 * p.y)) + Vector3(0, 0, 0.008 + 0.012 * p.z))
	for t in _teeth():
		_paint_tooth(painter, Vector2(t * half, top.call(t)), -1.0)


## A closed grin from -15. It gets wider, and from -40 both corners show a fang.
func _paint_sly_grin(painter: MeshPainter, y: float) -> void:
	var evil := smoothstep(10.0, 60.0, -look.align)
	var half := maxf(look.mouth_width, 0.14) * lerpf(1.05, 1.45, evil)
	# One corner is higher. This evens out as the grin grows.
	var height := func(t: float) -> float:
		var corner := lerpf(0.085, 0.10, evil) if t > 0.0 else lerpf(0.03, 0.085, evil)
		return y - 0.025 + corner * pow(absf(t), 1.8)
	_paint_line(painter, half, height, 0.0145)
	for t: float in [0.6] if look.align > -40.0 else [-0.6, 0.6]:
		_paint_tooth(painter, Vector2(t * half, height.call(t)), -1.0, lerpf(0.9, 1.15, evil))


## A wide open grin full of pointed teeth from -60, and even bigger from -80.
func _paint_evil_grin(painter: MeshPainter, y: float) -> void:
	var devil := look.align <= -80.0
	var half := maxf(look.mouth_width, 0.15) * (1.5 if devil else 1.3)
	var deep := 0.115 if devil else 0.07
	var top := func(t: float) -> float: return y + 0.015 + 0.08 * t * t
	_paint_opening(painter, half, top, deep)
	for i in 6:
		var t := (i - 2.5) / 3.1
		_paint_tooth(painter, Vector2(t * half, top.call(t) + 0.006), -1.0, 1.1 if devil else 0.8)


func _teeth() -> Array[float]:
	if look.mouth == "tooth":
		return [0.5]
	if look.mouth in ["fangs", "underbite"]:
		return [-0.62, 0.62]
	return []


## Dark line across the face. "height" gives y for t from -1 to 1.
func _paint_line(painter: MeshPainter, half: float, height: Callable, thick := 0.0135) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 21:
		var t := i / 10.0 - 1.0
		points.append(_front(t * half, height.call(t)) + Vector3(0, 0, 0.004))
		radii.append(thick if i % 20 else 0.004)
	painter.tube(points, radii, DARK, DARK, 6)


## The dark inside of an open mouth with a line around it.
func _paint_opening(painter: MeshPainter, half: float, top: Callable, deep: float) -> void:
	var bottom := func(t: float) -> float: return top.call(t) - deep * sqrt(maxf(0.0, 1.0 - t * t))
	painter.ball(Vector3.ZERO, Vector3.ONE, Color(0.42, 0.08, 0.20), Color(0.30, 0.05, 0.16), Basis.IDENTITY, 26, func(p: Vector3) -> Vector3:
		return _front(p.x * half, top.call(p.x) + deep * minf(p.y, 0.0)) + Vector3(0, 0, 0.002 + 0.006 * p.z))
	_paint_line(painter, half, top, 0.012)
	_paint_line(painter, half, bottom, 0.012)


func _paint_tooth(painter: MeshPainter, at: Vector2, up: float, size := 1.0) -> void:
	painter.ball(_front(at.x, at.y + up * 0.028 * size) + Vector3(0, 0, 0.008), Vector3(0.024, 0.042, 0.02) * size, Color.WHITE, CLEAR, Basis.IDENTITY, 8,
		func(p: Vector3) -> Vector3: return Vector3(p.x * (1.0 - 0.45 * p.y * up), p.y, p.z))


func _build_top() -> void:
	wobble = _pivot(head, Vector3(0, _head_size.y, 0))
	var painter := MeshPainter.new()
	var sway := 0.0
	if look.beast_level > 0:
		return  # the monkey hair is there instead
	match look.top:
		"sprout":
			painter.tube(PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0.01, 0.1, 0), Vector3(0, 0.2, 0)]), PackedFloat32Array([0.04, 0.03, 0.025]), LEAF, LEAF, 8)
			for side: float in [-1.0, 1.0]:
				painter.ball(Vector3(side * 0.13, 0.25, 0), Vector3(0.15, 0.035, 0.085), LEAF, LEAF_LIGHT, Basis(Vector3.BACK, side * 0.45), 14)
		"curl":
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 20:
				var t := i / 19.0
				var a := -0.4 + t * 5.4
				var r := 0.15 * (1.0 - 0.72 * t)
				points.append(Vector3(-r * cos(a) + 0.06, 0.13 + r * sin(a), 0.03 * t) if i > 0 else Vector3(-0.03, -0.05, 0))
				radii.append(lerpf(0.06, 0.02, t) if i < 19 else 0.003)
			painter.tube(points, radii, _skin, _accent_light, 10)
		"tuft":
			for i in 5:
				var lean := (i - 2) * 0.42
				var way := Vector3(sin(lean), cos(lean), 0.1 * (i % 2))
				painter.tube(PackedVector3Array([way * -0.05, way * 0.12, way * (0.27 - 0.03 * absf(i - 2.0)) + Vector3(0, 0, -0.04)]), PackedFloat32Array([0.07, 0.055, 0.004]), _accent, _accent_light, 8)
		"bump":
			for i in 3:
				painter.ball(Vector3((i - 1) * 0.17, 0.02 - 0.05 * absf(i - 1.0), 0.02), Vector3(0.1, 0.1, 0.1) * (1.25 if i == 1 else 0.95), _accent, _accent_light, Basis.IDENTITY, 12)
		"horns":
			for side: float in [-1.0, 1.0]:
				painter.tube(PackedVector3Array([Vector3(side * 0.24, -0.14, 0.05), Vector3(side * 0.31, 0.04, 0.05), Vector3(side * 0.33, 0.16, 0.1), Vector3(side * 0.31, 0.25, 0.17)]),
					PackedFloat32Array([0.12, 0.095, 0.06, 0.008]), Color(0.93, 0.66, 0.34), Color(1.0, 0.92, 0.62), 12)
		"mohawk":
			for i in 5:
				var a := 0.75 - 0.42 * i
				var way := Vector3(0, cos(a), sin(a))
				painter.ball(way * _head_size - Vector3(0, _head_size.y, 0), Vector3(0.055, 0.2 - 0.025 * absf(i - 1.5), 0.1), _accent, _accent_light, Basis(Quaternion(Vector3.UP, (way + Vector3(0, 0.3, -0.25)).normalized())), 12)
		"mushrooms":
			for spot: Vector4 in [Vector4(-0.14, -0.04, 0.06, 1.05), Vector4(0.08, -0.03, 0.16, 0.7), Vector4(0.12, -0.03, -0.1, 0.9), Vector4(0.29, -0.1, 0.06, 0.6)]:
				_tiny_mushroom(painter, Vector3(spot.x, spot.y, spot.z), spot.w)
		"feelers":
			for side: float in [-1.0, 1.0]:
				painter.tube(PackedVector3Array([Vector3(side * 0.12, -0.06, 0.05), Vector3(side * 0.16, 0.14, 0.05), Vector3(side * 0.26, 0.29, 0.1)]), PackedFloat32Array([0.035, 0.026, 0.024]), _skin, _skin, 8)
				painter.ball(Vector3(side * 0.27, 0.31, 0.11), Vector3(0.075, 0.075, 0.075), _accent, _accent_light, Basis.IDENTITY, 12)
		"flower":
			var at := Vector3(0.2, -0.02, 0.14)
			var turn := Basis(Quaternion(Vector3.UP, Vector3(0.35, 0.75, 0.55).normalized()))
			for i in 5:
				var a := TAU * i / 5
				painter.ball(at + turn * Vector3(cos(a) * 0.115, 0.02, sin(a) * 0.115), Vector3(0.1, 0.03, 0.075), _accent_light, Color.WHITE, turn * Basis(Vector3.UP, -a), 12)
			painter.ball(at + turn * Vector3(0, 0.04, 0), Vector3(0.065, 0.045, 0.065), Color(1, 0.72, 0.25), Color(1, 0.88, 0.45), turn, 12)
			for side: float in [-1.0, 1.0]:
				painter.ball(at + turn * Vector3(side * 0.2, -0.01, -0.1), Vector3(0.11, 0.02, 0.055), LEAF, LEAF_LIGHT, turn * Basis(Vector3.UP, side * 0.6), 10)
		"crystals":
			for i in 3:
				var lean := (i - 1) * 0.5
				var tall: float = [0.2, 0.31, 0.16][i]
				painter.lathe(Vector3((i - 1) * 0.13, -0.06, 0), PackedVector2Array([Vector2(0.06, 0), Vector2(0.085, tall * 0.65), Vector2(0.0, tall * 1.1)]),
					PackedColorArray([_accent, _accent_light, Color.WHITE]), Basis(Vector3.BACK, -lean), 6)
		"none":
			return
	painter.add_to(wobble, Vector3.ZERO, MeshPainter.toon(true, sway))


## Halo, devil horns and monkey hair.
func _build_alignment() -> void:
	var top := _head_size.y
	if look.align >= 60.0:
		halo = _pivot(head, Vector3(0, top + 0.5, 0))
		var size := 0.24 if look.align < 80.0 else 0.31
		var ring := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 25:
			var a := TAU * i / 24
			ring.append(Vector3(cos(a), 0, sin(a)) * size)
			radii.append(0.036)
		MeshPainter.new().tube(ring, radii, Color(1.0, 0.80, 0.30), Color(1.0, 0.80, 0.30), 8) \
			.add_to(halo, Vector3.ZERO, MeshPainter.toon(true, 0.0, 0.5, 0.0))
	elif look.align <= -60.0:
		var size := 0.8 if look.align > -80.0 else 1.15
		var horns := MeshPainter.new()
		for side: float in [-1.0, 1.0]:
			# Further out than normal horns, so both fit.
			var from := Vector3(side * _head_size.x * 0.68, top * 0.62, 0.0)
			horns.tube(PackedVector3Array([from, from + Vector3(side * 0.12, 0.1, 0) * size, from + Vector3(side * 0.17, 0.24, 0.02) * size, from + Vector3(side * 0.1, 0.38, 0.05) * size]),
				PackedFloat32Array([0.085 * size, 0.07 * size, 0.045 * size, 0.004]), Color(0.25, 0.08, 0.14), Color(0.75, 0.13, 0.20), 10)
		horns.add_to(head)
	if look.beast_level > 0:
		_build_monkey_hair(look.beast_level >= 2)


## Height of the hair above the eyes. The King's headband sits here.
func _hairline() -> float:
	return _head_size.y * 0.6


## Monkey King style, like in the browser game: a smooth cap of hair with a zigzag
## edge and a flame-like tuft. The King has fuller hair and the golden headband.
func _build_monkey_hair(is_king: bool) -> void:
	var hair := MeshPainter.new()
	var volume := 0.085 if is_king else 0.05
	var front := acos(_hairline() / _head_size.y) - (0.13 if is_king else 0.12)
	var back := 1.9 if is_king else 1.75
	var bangs := 0.2 if is_king else 0.3
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for i in 15:
		var t := i / 14.0
		var row := PackedVector3Array()
		var row_colors := PackedColorArray()
		for j in 85:
			var around := TAU * j / 84
			var ahead := cos(around)
			var edge := front + (back - front) * (1.0 - ahead) / 2.0
			if ahead > 0.35:
				edge += bangs * (ahead - 0.35) / 0.65 * pow(maxf(0.0, cos(around * 7.0)), 3)
			var down := edge * t
			var r := 1.012 + volume * (1.0 - t * t)
			row.append(Vector3(sin(down) * sin(around), cos(down), sin(down) * ahead) * r * _head_size)
			var strand := 0.5 + 0.5 * cos(around * 14.0 + t * 2.0)
			row_colors.append(HAIR.lerp(HAIR_LIGHT, clampf(0.75 - t * 0.75 + strand * 0.35 * t, 0.0, 1.0)))
		rows.append(row)
		colors.append(row_colors)
	hair.sheet(rows, colors)
	# Each lock: size, direction around the head, distance from the top, lean.
	var locks: Array[Vector4] = [Vector4(1.7, 0, 0.1, 0.18), Vector4(1.15, 0.9, 0.24, -0.5)]
	if is_king:
		locks = [Vector4(1.75, 0, 0.08, 0.2), Vector4(1.15, 1.0, 0.26, -0.55), Vector4(0.95, -1.1, 0.3, 0.6)]
	for lock in locks:
		var way := Vector3(sin(lock.z) * sin(lock.y), cos(lock.z), sin(lock.z) * cos(lock.y))
		var turn := Basis(Quaternion(Vector3.UP, (way / _head_size).normalized())) * Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, lock.w)
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 9:
			var t := i / 8.0
			var bend := Vector3(0, -0.04 + 0.27 * t, 0.1 * sin(t * PI) - 0.075 * t * t)
			path.append(way * _head_size * 1.02 + turn * bend * lock.x * 0.82)
			radii.append((0.1 * (1.0 - pow(t, 1.5)) + 0.004) * lock.x * 0.82)
		hair.tube(path, radii, HAIR, HAIR_LIGHT, 10)
	hair.add_to(head)
	if is_king:
		_build_headband()


## Golden band around the head. It is open in front, where both ends curl up.
func _build_headband() -> void:
	var curl := 0.062
	var gap := (curl + 0.012) / _head_size.z
	var on_band := func(around: float) -> Vector3:  # 0 is the front
		var y := _hairline() - _head_size.y * 0.12 * (1.0 - cos(around)) / 2.0
		var wide := sqrt(1.0 - pow(y / _head_size.y, 2)) * 1.085
		return Vector3(sin(around) * _head_size.x * wide, y, cos(around) * _head_size.z * wide)
	var path := PackedVector3Array()
	for side: float in [1.0, -1.0]:
		var spiral := PackedVector3Array()
		var start: Vector3 = on_band.call(side * gap)
		var inward := Vector3(-side, 0, 0)
		for i in 35:
			var t := i / 34.0
			var a := -PI / 2 + t * TAU * 1.2
			var r := curl * (1.0 - 0.62 * t)
			spiral.append(start + inward * r * cos(a) + Vector3(0, curl + r * sin(a), 0.012 + 0.012 * t))
		if side > 0.0:
			spiral.reverse()
			path.append_array(spiral)
			for i in range(1, 60):
				path.append(on_band.call(gap + (TAU - 2.0 * gap) * i / 60.0))
		else:
			path.append_array(spiral)
	var radii := PackedFloat32Array()
	radii.resize(path.size())
	radii.fill(0.027)
	var band := MeshPainter.new()
	band.tube(path, radii, GOLD, GOLD, 8)
	for tip: Vector3 in [path[0], path[-1]]:
		band.ball(tip, Vector3.ONE * 0.032, GOLD, Color(1.0, 0.92, 0.5), Basis.IDENTITY, 10)
	band.add_to(head, Vector3.ZERO, MeshPainter.toon(true, 0.0, 0.2, 0.0))


func _tiny_mushroom(painter: MeshPainter, at: Vector3, size: float) -> void:
	var lean := Basis(Vector3.BACK, -at.x * 1.3)
	painter.tube(PackedVector3Array([at, at + lean * Vector3(0, 0.09, 0) * size, at + lean * Vector3(0, 0.17, 0) * size]),
		PackedFloat32Array([0.045 * size, 0.036 * size, 0.034 * size]), _cream, _cream_light, 8)
	painter.lathe(at + lean * Vector3(0, 0.13, 0) * size, PackedVector2Array([Vector2(0.03, 0.02) * size, Vector2(0.115, -0.01) * size, Vector2(0.125, 0.02) * size,
		Vector2(0.1, 0.075) * size, Vector2(0.055, 0.112) * size, Vector2(0, 0.122) * size]),
		PackedColorArray([_cream, _accent, _accent, _accent, _accent_light, _accent_light]), lean, 14)
	for i in 4:
		var a := TAU * i / 4 + 0.75
		var out := lean * Vector3(cos(a), 0.9, sin(a)).normalized()
		painter.ball(at + lean * Vector3(cos(a) * 0.085, 0.215, sin(a) * 0.085) * size, Vector3(0.026, 0.009, 0.026) * size, Color(1, 0.97, 0.9), CLEAR, Basis(Quaternion(Vector3.UP, out)), 8)


# --- helpers ---

## Flat colour on the skin, without an outline.
func _add_marks(marks: MeshPainter, parent: Node3D) -> void:
	if not marks.is_empty():
		marks.add_to(parent, Vector3.ZERO, MeshPainter.toon(false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Point on the front of the face at a given height and distance from the middle.
func _front(x: float, y: float) -> Vector3:
	var z := _head_size.z * sqrt(maxf(0.0, 1.0 - pow(x / _head_size.x, 2) - pow(y / _head_size.y, 2)))
	if _has_muzzle:
		var left := 1.0 - pow(x / _muzzle_size.x, 2) - pow((y - _muzzle_at.y) / _muzzle_size.y, 2)
		if left > 0.0:
			z = maxf(z, _muzzle_at.z + _muzzle_size.z * sqrt(left))
	return Vector3(x, y, z)


## Turns something flat so that it lies on the round face.
func _face_turn(x: float, y: float) -> Vector3:
	var z := _head_size.z * sqrt(maxf(0.05, 1.0 - pow(x / _head_size.x, 2) - pow(y / _head_size.y, 2)))
	var normal := Vector3(x / pow(_head_size.x, 2), y / pow(_head_size.y, 2), z / pow(_head_size.z, 2)).normalized()
	return Vector3(-asin(normal.y), atan2(normal.x, normal.z), 0)


func _on_face(painter: MeshPainter, at: Vector2, size: Vector3, color: Color) -> void:
	painter.ball(_front(at.x, at.y), size, color, CLEAR, Basis.from_euler(_face_turn(at.x, at.y)), 14)


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node
