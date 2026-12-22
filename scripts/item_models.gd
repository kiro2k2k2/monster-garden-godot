class_name ItemModels
extends RefCounted
## Small 3D models of things: fruits, eggs, DNA, brushes and coins.
## tools/bake_icons.gd takes pictures of them for the menus.

const CLEAR := Color(0, 0, 0, 0)
const WOOD := Color(0.45, 0.27, 0.22)
const LEAF := Color(0.25, 0.65, 0.35)
const LEAF_LIGHT := Color(0.50, 0.85, 0.40)
const DARK := Color(0.15, 0.08, 0.24)

const EGG_COLORS := {
	"basic": [Color("#f3dcae"), Color("#fff6e0"), Color("#c98f56")],
	"light": [Color("#ffe9a8"), Color("#fffbec"), Color("#ffc22e")],
	"dark": [Color("#3a2760"), Color("#6a4a9c"), Color("#b27bff")],
}


## Any item by its id: "apple", "brush3", "egg_light", "dna_rabbit" or "coin".
static func create(id: String) -> Node3D:
	if id.begins_with("egg_"):
		return egg(id.trim_prefix("egg_"))
	if id.begins_with("dna_"):
		return _single(_dna(id.trim_prefix("dna_")))
	if id.begins_with("brush"):
		return _single(_brush(Rules.brushes[id].hue))
	if id == "coin":
		return _single(_coin())
	return _single(_fruit(id))


static func _single(painter: MeshPainter) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = painter.build()
	return node


static func _fruit(id: String) -> MeshPainter:
	var color := Color(Rules.fruits[id].color)
	var low := color.darkened(0.14)
	var high := color.lightened(0.2)
	var p := MeshPainter.new()
	match id:
		"banana":
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 11:
				var t := i / 10.0
				var a := lerpf(-2.65, -0.35, t)
				points.append(Vector3(cos(a) * 0.24, sin(a) * 0.24 + 0.12, 0))
				radii.append(0.018 + 0.066 * sqrt(sin(clampf(t, 0.03, 0.97) * PI)))
			p.tube(points, radii, high, low, 10)
			p.ball(points[0], Vector3(0.028, 0.028, 0.028), WOOD, CLEAR, Basis.IDENTITY, 8)
			p.ball(points[10], Vector3(0.026, 0.04, 0.026), WOOD, CLEAR, Basis.IDENTITY, 8)
		"strawberry":
			p.ball(Vector3(0, -0.02, 0), Vector3(0.17, 0.2, 0.17), low, high, Basis.IDENTITY, 16,
				func(v: Vector3) -> Vector3: return Vector3(v.x * (0.72 + 0.32 * v.y), v.y, v.z * (0.72 + 0.32 * v.y)))
			for i in 14:
				var up := 0.55 - 0.11 * i
				var a := i * 2.4
				var r := sqrt(maxf(0.0, 1.0 - up * up)) * (0.72 + 0.32 * up)
				p.ball(Vector3(cos(a) * r * 0.17, up * 0.2 - 0.02, sin(a) * r * 0.17), Vector3(0.011, 0.016, 0.011), Color(1, 0.88, 0.45), CLEAR, Basis.IDENTITY, 6)
			for i in 5:
				var turn := Basis(Vector3.UP, TAU * i / 5) * Basis(Vector3.BACK, -0.25)
				p.ball(Vector3(0, 0.165, 0) + turn * Vector3(0.075, 0, 0), Vector3(0.085, 0.016, 0.036), LEAF, LEAF_LIGHT, turn, 8)
		"grapes":
			var row := [3, 3, 2, 1]
			for r in 4:
				for i in int(row[r]):
					var a: float = TAU * i / row[r] + r * 0.9
					var out := 0.09 - 0.02 * r if row[r] > 1 else 0.0
					p.ball(Vector3(cos(a) * out, 0.09 - 0.095 * r, sin(a) * out), Vector3.ONE * 0.075, low, high, Basis.IDENTITY, 10)
			p.tube(PackedVector3Array([Vector3(0, 0.13, 0), Vector3(0.02, 0.24, 0)]), PackedFloat32Array([0.014, 0.016]), WOOD, WOOD, 6)
			p.ball(Vector3(0.09, 0.19, 0), Vector3(0.085, 0.018, 0.06), LEAF, LEAF_LIGHT, Basis(Vector3.BACK, 0.3), 10)
		"watermelon":  # a slice
			var flat := func(v: Vector3) -> Vector3: return Vector3(v.x, minf(v.y, 0.0), v.z)
			p.ball(Vector3(0, 0.1, 0), Vector3(0.27, 0.27, 0.07), Color("#2f9c56"), LEAF_LIGHT, Basis.IDENTITY, 20, flat)
			p.ball(Vector3(0, 0.105, 0), Vector3(0.245, 0.235, 0.09), Color(0.95, 1.0, 0.85), CLEAR, Basis.IDENTITY, 20, flat)
			p.ball(Vector3(0, 0.112, 0), Vector3(0.222, 0.205, 0.108), Color("#ff5a6a"), Color("#ff7f88"), Basis.IDENTITY, 20, flat)
			for spot: Vector2 in [Vector2(-0.1, 0.05), Vector2(0, 0.0), Vector2(0.1, 0.05), Vector2(-0.05, -0.04), Vector2(0.06, -0.05)]:
				for side: float in [-1.0, 1.0]:
					p.ball(Vector3(spot.x, spot.y, side * 0.098), Vector3(0.012, 0.02, 0.01), DARK, CLEAR, Basis.IDENTITY, 6)
		"pineapple":
			p.ball(Vector3(0, -0.05, 0), Vector3(0.145, 0.19, 0.145), low.darkened(0.08), high, Basis.IDENTITY, 14,
				func(v: Vector3) -> Vector3: return v * (1.0 + 0.05 * sin(v.y * 16.0) * sin(atan2(v.z, v.x) * 7.0)))
			for i in 8:
				var turn := Basis(Vector3.UP, TAU * i / 8 * 2.0 + 0.3) * Basis(Vector3.BACK, 0.25 + 0.4 * int(i < 5))
				p.ball(Vector3(0, 0.12, 0) + turn * Vector3(0, 0.08, 0), Vector3(0.03, 0.12, 0.014), LEAF, LEAF_LIGHT, turn, 8)
		"mango":
			p.ball(Vector3.ZERO, Vector3(0.15, 0.2, 0.14), Color("#ff7a4a"), Color("#ffd34a"), Basis(Vector3.BACK, 0.5), 16,
				func(v: Vector3) -> Vector3: return Vector3(v.x + 0.16 * v.y * v.y, v.y, v.z))
			_stem(p, Vector3(-0.08, 0.17, 0))
		"dragonfruit":
			p.ball(Vector3.ZERO, Vector3(0.145, 0.19, 0.145), low, high, Basis.IDENTITY, 14)
			for i in 10:
				var up := 0.75 - 0.16 * i
				var a := i * 2.4
				var out := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
				p.ball(out * Vector3(0.15, 0.195, 0.15), Vector3(0.032, 0.075, 0.018), low, LEAF_LIGHT, Basis(Quaternion(Vector3.UP, (out + Vector3(0, 0.9, 0)).normalized())), 8)
		"peach":
			p.ball(Vector3.ZERO, Vector3(0.175, 0.165, 0.165), Color("#ff8f6a"), Color("#ffd0ac"), Basis.IDENTITY, 20,
				func(v: Vector3) -> Vector3: return v * (1.0 - 0.09 * exp(-60.0 * v.x * v.x) * maxf(0.0, v.z + 0.3)))
			_stem(p, Vector3(0, 0.12, 0))
			p.ball(Vector3(-0.09, 0.17, 0), Vector3(0.08, 0.018, 0.045), LEAF, LEAF_LIGHT, Basis(Vector3.BACK, -0.35), 8)
		"orange":
			p.ball(Vector3.ZERO, Vector3(0.17, 0.165, 0.17), low, high, Basis.IDENTITY, 16)
			p.ball(Vector3(0.06, 0.17, 0), Vector3(0.09, 0.02, 0.05), LEAF, LEAF_LIGHT, Basis(Vector3.BACK, 0.25), 8)
			p.ball(Vector3(0, 0.16, 0), Vector3(0.03, 0.02, 0.03), LEAF, CLEAR, Basis.IDENTITY, 8)
		_:
			p.ball(Vector3.ZERO, Vector3(0.17, 0.155, 0.17), low, high, Basis.IDENTITY, 16,
				func(v: Vector3) -> Vector3: return Vector3(v.x, v.y - 0.28 * exp(-6.0 * (v.x * v.x + v.z * v.z)) * signf(v.y), v.z))
			_stem(p, Vector3(0, 0.1, 0))
	return p


static func _stem(p: MeshPainter, at: Vector3) -> void:
	p.tube(PackedVector3Array([at, at + Vector3(0.01, 0.07, 0), at + Vector3(0.04, 0.13, 0)]), PackedFloat32Array([0.014, 0.014, 0.018]), WOOD, WOOD, 6)
	p.ball(at + Vector3(0.1, 0.09, 0), Vector3(0.08, 0.02, 0.045), LEAF, LEAF_LIGHT, Basis(Vector3.BACK, 0.35), 8)


## An egg with two children, "Top" and "Bottom", so that it can break open.
## It stands on the ground and is about 1.1 high.
static func egg(type: String) -> Node3D:
	var colors: Array = EGG_COLORS[type]
	var node := Node3D.new()
	var glow := 0.0 if type == "basic" else 0.18
	for part: String in ["Bottom", "Top"]:
		var top := part == "Top"
		var shell := MeshPainter.new()
		var profile := PackedVector2Array()
		var tints := PackedColorArray()
		for i in 9:
			var a := lerpf(0.0, PI / 2, i / 8.0) if top else lerpf(-PI / 2, 0.0, i / 8.0)
			profile.append(Vector2(cos(a) * 0.42, 0.45 + sin(a) * (0.66 if top else 0.45)))
			tints.append(colors[0].lerp(colors[1], profile[i].y / 1.1))
		shell.lathe(Vector3.ZERO, profile, tints, Basis.IDENTITY, 24)
		var dice := MonsterLook.Dice.new(type.length() * 31 + int(top))
		for i in 7:
			var up := dice.between(0.12, 0.85) * (1.0 if top else -1.0)
			var around := TAU * (i + dice.between(0.0, 0.5)) / 7
			var way := Vector3(cos(around) * sqrt(1.0 - up * up), up, sin(around) * sqrt(1.0 - up * up))
			var size := Vector3(0.42, 0.66 if top else 0.45, 0.42)
			var r := dice.between(0.045, 0.085)
			shell.ball(Vector3(0, 0.45, 0) + way * size, Vector3(r, 0.014, r), colors[2], CLEAR, Basis(Quaternion(Vector3.UP, (way / size).normalized())), 10)
		var half := shell.add_to(node, Vector3.ZERO, MeshPainter.toon(true, 0.0, glow))
		half.name = part
	return node


static func _dna(animal: String) -> MeshPainter:
	var p := MeshPainter.new()
	match animal:
		"rabbit":
			_animal_head(p, Color("#f6e6dc"), Color.WHITE)
			for side: float in [-1.0, 1.0]:
				var tilt := Basis(Vector3.BACK, -side * 0.16)
				p.ball(Vector3(side * 0.08, 0.22, 0) , Vector3(0.05, 0.15, 0.035), Color("#f6e6dc"), Color.WHITE, tilt, 10)
				p.ball(Vector3(side * 0.08, 0.22, 0.022), Vector3(0.026, 0.11, 0.022), Color("#ff9fb8"), CLEAR, tilt, 8)
			p.ball(Vector3(0, -0.02, 0.17), Vector3(0.022, 0.017, 0.015), Color("#ff7f9f"), CLEAR, Basis.IDENTITY, 8)
		"gorilla":
			var fur := Color("#4a5268")
			var fur_light := Color("#7c879f")
			var skin := Color("#a39aa6")
			var skin_light := Color("#cfc6cf")
			_animal_head(p, fur, fur_light, false)
			p.ball(Vector3(0, 0.13, -0.03), Vector3(0.11, 0.09, 0.12), fur, fur_light, Basis.IDENTITY, 12)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.185, 0.02, -0.01), Vector3(0.05, 0.055, 0.03), skin, skin_light, Basis.IDENTITY, 10)
				p.ball(Vector3(side * 0.06, 0.045, 0.1), Vector3(0.068, 0.062, 0.065), skin, skin_light, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.055, 0.105), Vector3(0.125, 0.085, 0.105), skin, skin_light, Basis.IDENTITY, 14)
			_eyes(p, 0.06, 0.045, 0.162)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.032, -0.025, 0.203), Vector3(0.02, 0.014, 0.01), DARK, CLEAR, Basis.IDENTITY, 8)
		"dolphin":
			_animal_head(p, Color("#d4eeff"), Color("#3fa0e8"))
			p.ball(Vector3(0, -0.05, 0.19), Vector3(0.06, 0.035, 0.09), Color("#d4eeff"), Color("#58b0ee"), Basis.IDENTITY, 12)
			p.ball(Vector3(0, 0.18, -0.06), Vector3(0.022, 0.1, 0.07), Color("#2c86cc"), Color("#3fa0e8"), Basis(Vector3.RIGHT, -0.6), 10)
		"eagle":
			_animal_head(p, Color("#e4e6ee"), Color.WHITE)
			p.ball(Vector3(0, -0.02, 0.19), Vector3(0.045, 0.045, 0.08), Color("#f0a020"), Color("#ffd24a"), Basis(Vector3.RIGHT, 0.45), 10)
			for i in 3:
				p.ball(Vector3((i - 1) * 0.05, 0.17, -0.05), Vector3(0.03, 0.08, 0.03), Color("#e4e6ee"), Color.WHITE, Basis(Vector3.BACK, -(i - 1) * 0.5), 8)
			p.ball(Vector3(0, -0.15, -0.02), Vector3(0.15, 0.06, 0.13), Color("#7a4a26"), Color("#a06a38"), Basis.IDENTITY, 12)
		_:  # injector: a syringe with green juice
			var turn := Basis(Vector3.BACK, -0.6)
			var glass := Color("#e8f6ff")
			p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.14), Vector2(0.075, -0.13), Vector2(0.08, 0.05)]), PackedColorArray([Color("#58c04e"), Color("#7ad66a"), Color("#9cec86")]), turn, 14)
			p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.08, 0.05), Vector2(0.08, 0.14), Vector2(0.12, 0.145), Vector2(0.12, 0.17), Vector2(0, 0.175)]), PackedColorArray([glass]), turn, 14)
			p.tube(PackedVector3Array([turn * Vector3(0, 0.17, 0), turn * Vector3(0, 0.26, 0)]), PackedFloat32Array([0.025, 0.025]), Color("#c9d2d6"), Color("#c9d2d6"), 8)
			p.ball(turn * Vector3(0, 0.27, 0), Vector3(0.075, 0.018, 0.075), Color("#ff7a90"), CLEAR, turn, 12)
			p.tube(PackedVector3Array([turn * Vector3(0, -0.13, 0), turn * Vector3(0, -0.27, 0)]), PackedFloat32Array([0.016, 0.005]), Color("#c9d2d6"), Color("#eef4f6"), 6)
	return p


static func _animal_head(p: MeshPainter, low: Color, high: Color, eyes := true) -> void:
	p.ball(Vector3.ZERO, Vector3(0.18, 0.16, 0.16), low, high, Basis.IDENTITY, 18)
	if eyes:
		_eyes(p, 0.075, 0.035, 0.14)


static func _eyes(p: MeshPainter, x: float, y: float, z: float) -> void:
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * x, y, z), Vector3(0.021, 0.028, 0.014), DARK, CLEAR, Basis.IDENTITY, 8)


static func _brush(hue: float) -> MeshPainter:
	var color := MonsterLook.from_hsl(hue, 0.7, 0.6)
	var turn := Basis(Vector3.BACK, -0.7)
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([turn * Vector3(0, 0.0, 0), turn * Vector3(0, 0.15, 0), turn * Vector3(0, 0.3, 0)]), PackedFloat32Array([0.03, 0.035, 0.018]), Color("#c98f56"), Color("#e8b880"), 8)
	p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.05, -0.06), Vector2(0.05, 0.03), Vector2(0.03, 0.04)]), PackedColorArray([Color("#c9d2d6")]), turn, 10)
	p.ball(turn * Vector3(0, -0.14, 0), Vector3(0.075, 0.13, 0.075), color.lightened(0.15), color, turn, 12,
		func(v: Vector3) -> Vector3: return Vector3(v.x * (0.75 + 0.25 * v.y), v.y, v.z * (0.75 + 0.25 * v.y)))
	return p


static func _coin() -> MeshPainter:
	var turn := Basis(Vector3.RIGHT, PI / 2)
	return MeshPainter.new() \
		.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.035), Vector2(0.17, -0.035), Vector2(0.19, 0), Vector2(0.17, 0.035), Vector2(0, 0.035)]), PackedColorArray([Color("#ffc83d")]), turn, 24) \
		.ball(Vector3(0, 0, 0.035), Vector3(0.115, 0.115, 0.012), Color("#f0a020"), Color("#ffdf70"), Basis.IDENTITY, 18)
