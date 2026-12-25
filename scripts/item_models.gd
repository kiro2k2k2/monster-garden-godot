class_name ItemModels
extends RefCounted
## Small 3D models of things: fruits, eggs, DNA, brushes, coins and signs for the menus.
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
	if id.begins_with("stop_"):
		return _single(MapModels.stop_sign(id.trim_prefix("stop_")))
	if id.begins_with("relic_"):
		return _single(MapModels.relic(id.trim_prefix("relic_")))
	if Rules.treasures.has(id) and Rules.treasures[id].has("color_of"):
		var color := Color(Rules.treasures[id].color)
		return _single(_monkey_staff(color) if Rules.treasures[id].color_of == "monkeystaff" else _rock_orb(color))
	match id:
		"coin":
			return _single(_coin())
		"shard":
			return _single(_shard())
		"heart":
			return _single(heart(Color("#e8447a"), Color("#ff8fae")))
		"heart_broken":
			return _single(broken_heart(Color("#6a2fb0"), Color("#b27bff")))
		"halo", "horns", "crown":
			return _single(_sign(id))
		"hand":
			return _single(_pointing_hand())
		"glove":
			return _single(glove())
		"eye":
			return _single(_eye())
		"camera":
			return _single(_camera())
		"mystery_chest":
			return MysteryChest.new()
		"dragon_kid":
			return DragonKid.new()
		"trophy":
			return _single(_trophy())
		"monkeystaff":
			return _single(_monkey_staff())
		"fireorb":
			return _single(_fire_orb())
		"rockorb":
			return _single(_rock_orb())
		"moonorb":
			return _single(_moon_orb())
	return _single(_fruit(id))


## A drop of lava held by three claws of black rock, with a flame on top.
static func _fire_orb() -> MeshPainter:
	var p := MeshPainter.new()
	var flame := func(v: Vector3) -> Vector3:
		var slim := 1.0 - 0.8 * maxf(v.y, 0.0)
		return Vector3(v.x * slim + 0.16 * maxf(v.y, 0.0) * sin(v.y * 3.0), v.y, v.z * slim)
	for side: Vector3 in [Vector3(0, 0.3, 0.3), Vector3(-0.17, 0.2, 0.2), Vector3(0.17, 0.2, 0.2)]:
		p.ball(Vector3(side.x, side.y, -0.03), Vector3(0.1, side.z, 0.08), Color("#ff5a14"), Color("#ffc22a"), Basis.IDENTITY, 14, flame)
	p.ball(Vector3.ZERO, Vector3.ONE * 0.25, Color("#d8280c"), Color("#ffa01e"), Basis.IDENTITY, 24)
	# Glowing cracks around it.
	p.ball(Vector3(-0.07, 0.07, 0.19), Vector3(0.075, 0.055, 0.05), Color("#ffd23a"), Color("#fff6b0"), Basis(Vector3.BACK, 0.7), 12)
	for points: Array in [[Vector3(-0.17, -0.06, 0.18), Vector3(-0.04, -0.02, 0.253), Vector3(0.05, -0.1, 0.236), Vector3(0.17, -0.03, 0.19)], [Vector3(0.05, -0.1, 0.236), Vector3(0.1, 0.07, 0.226), Vector3(0.05, 0.18, 0.17)]]:
		_curved(p, PackedVector3Array(points), PackedFloat32Array([0.008, 0.02, 0.02, 0.008] if points.size() == 4 else [0.01, 0.02, 0.006]), Color("#ffe04a"), Color("#fff3a0"))
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		_curved(p, PackedVector3Array([Vector3(0, -0.33, 0) + out * 0.06, Vector3(0, -0.27, 0) + out * 0.21, Vector3(0, -0.12, 0) + out * 0.28]), PackedFloat32Array([0.09, 0.07, 0.008]), Color("#2c2734"), Color("#7a7088"))
	p.lathe(Vector3(0, -0.4, 0), PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.21, 0.05), Vector2(0.12, 0.11), Vector2(0, 0.11)]), PackedColorArray([Color("#2c2734"), Color("#2c2734"), Color("#5a5068"), Color("#7a7088"), Color("#7a7088")]), Basis.IDENTITY, 9)
	return p


## A pale ball with craters in a golden crescent, with two small stars.
static func _moon_orb() -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3.ZERO, Vector3.ONE * 0.26, Color("#8f9fe0"), Color("#fbfcff"), Basis.IDENTITY, 28)
	for hole: Array in [[Vector3(-0.08, 0.08, 0.225), 0.065], [Vector3(0.1, 0.0, 0.235), 0.045], [Vector3(-0.03, -0.11, 0.23), 0.05], [Vector3(0.08, 0.14, 0.195), 0.032]]:
		var out: Vector3 = hole[0].normalized()
		var side := Vector3.UP.cross(out).normalized()
		var turn := Basis(side, out, side.cross(out))
		p.ball(out * 0.255, Vector3(hole[1], 0.012, hole[1]), Color("#7f8fd0"), Color("#a8b6ec"), turn, 12)
	var points := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for i in 21:
		var a := lerpf(-2.75, 0.35, i / 20.0)
		points.append(Vector3(cos(a), sin(a), 0) * 0.33)
		sizes.append(0.006 + 0.055 * sin(PI * i / 20.0))
	p.tube(points, sizes, MapModels.GOLD, MapModels.GOLD_LIGHT, 12)
	MapModels._star(p, Vector3(0.27, 0.27, 0.06), 0.095, Color("#ffc83a"), Color("#fff8c0"))
	MapModels._star(p, Vector3(-0.29, 0.25, 0.06), 0.06, Color("#8fd8ff"), Color.WHITE)
	return p


## A ball of layered canyon stone with golden veins, on a stand of three rocks.
## With a color the stone has shades of it.
static func _rock_orb(color := CLEAR) -> MeshPainter:
	var p := MeshPainter.new()
	const RINGS := 26
	const AROUND := 32
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	var layers: Array[Color] = [Color("#9c3f2a"), Color("#d9683a"), Color("#f7b070"), Color("#b84a2c"), Color("#ffd9a0"), Color("#e07a42"), Color("#8f3826")]
	if color != CLEAR:
		layers = [color.darkened(0.4), color, color.lightened(0.4), color.darkened(0.2), color.lightened(0.65), color.lightened(0.15), color.darkened(0.45)]
	for r in RINGS + 1:
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for s in AROUND + 1:
			var a := TAU * s / AROUND
			var polar := PI * r / RINGS
			var v := Vector3(sin(polar) * cos(a), cos(polar), sin(polar) * sin(a))
			# Every layer sticks out a bit differently.
			var level := (v.y + 1.0) * 3.4 + 0.22 * sin(a * 2.0 + 0.6)
			row.append(v * 0.29 * (1.0 + 0.035 * sin(floorf(level) * 2.4) + 0.02 * sin(a * 7.0)))
			tints.append(layers[clampi(floori(level), 0, 6)])
		rows.append(row)
		colors.append(tints)
	p.sheet(rows, colors)
	for points: Array in [[Vector3(-0.19, 0.17, 0.17), Vector3(-0.08, 0.08, 0.282), Vector3(-0.11, -0.04, 0.28), Vector3(-0.01, -0.15, 0.256)], [Vector3(-0.08, 0.08, 0.282), Vector3(0.05, 0.12, 0.27), Vector3(0.16, 0.04, 0.248)]]:
		_curved(p, PackedVector3Array(points), PackedFloat32Array([0.008, 0.024, 0.02, 0.006] if points.size() == 4 else [0.02, 0.018, 0.006]), MapModels.GOLD, MapModels.GOLD_LIGHT)
	p.ball(Vector3(0.1, 0.2, 0.2), Vector3(0.06, 0.035, 0.03), Color("#fff0d0"), Color.WHITE, Basis(Vector3.BACK, -0.5), 10)
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0
		p.ball(Vector3(cos(a) * 0.17, -0.31, sin(a) * 0.17), Vector3(0.13, 0.1, 0.11), Color("#5a3a3a"), Color("#a8705a"), Basis(Vector3.UP, -a), 9)
	return p


## Short and thick, so that it can be seen well in a small picture.
static func _monkey_staff(color := CLEAR) -> MeshPainter:
	var p := MeshPainter.new()
	var turn := Basis(Vector3.BACK, -0.75)
	var shades: Array[Color] = [Color("#a81f1a"), Color("#d9402b"), Color("#ff6a4a")]
	if color != CLEAR:
		shades = [color.darkened(0.3), color, color.lightened(0.25)]
	p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.32), Vector2(0.045, -0.32), Vector2(0.045, 0.32), Vector2(0, 0.32)]), PackedColorArray([shades[0], shades[1], shades[2], shades[2]]), turn, 14)
	for side: float in [-1.0, 1.0]:
		p.lathe(turn * Vector3(0, side * 0.31, 0), PackedVector2Array([Vector2(0, -0.075), Vector2(0.068, -0.075), Vector2(0.075, 0.0), Vector2(0.068, 0.075), Vector2(0, 0.08)]), PackedColorArray([MapModels.GOLD, MapModels.GOLD, MapModels.GOLD_LIGHT, MapModels.GOLD_LIGHT, MapModels.GOLD]), turn, 14)
		p.ball(turn * Vector3(0, side * 0.16, 0), Vector3(0.06, 0.02, 0.06), MapModels.GOLD, MapModels.GOLD_LIGHT, turn, 12)
	return p


## About 0.3 wide.
static func heart(low: Color, high: Color) -> MeshPainter:
	return MeshPainter.new().ball(Vector3.ZERO, Vector3(0.15, 0.14, 0.07), low, high, Basis.IDENTITY, 24, _heart_shape)


## Two halves with a zigzag gap.
static func broken_heart(low: Color, high: Color) -> MeshPainter:
	var p := MeshPainter.new()
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.012, 0, 0), Vector3(0.15, 0.14, 0.07), low, high, Basis(Vector3.BACK, -side * 0.12), 40, func(v: Vector3) -> Vector3:
			var q := _heart_shape(v)
			var cut := 0.10 * (absf(fposmod(q.y * 1.9, 2.0) - 1.0) * 2.0 - 1.0)
			return Vector3(minf(q.x, cut) if side < 0.0 else maxf(q.x, cut), q.y, q.z))
	return p


static func _heart_shape(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y * 0.95 + absf(v.x) * 0.75 - 0.25, v.z)


## Pictures for the sides in the Codex.
static func _sign(id: String) -> MeshPainter:
	var p := MeshPainter.new()
	var gold := Color("#ffb81f")
	var light := Color("#fff0a0")
	match id:
		"halo":
			p.lathe(Vector3.ZERO, _ring(0.17, 0.04), PackedColorArray([gold, light]), Basis(Vector3.RIGHT, 0.45), 32)
		"horns":
			for side: float in [-1.0, 1.0]:
				_curved(p, PackedVector3Array([Vector3(side * 0.07, -0.14, 0), Vector3(side * 0.15, -0.06, 0), Vector3(side * 0.18, 0.05, 0), Vector3(side * 0.13, 0.17, 0)]),
					PackedFloat32Array([0.065, 0.055, 0.036, 0.004]), Color("#7a1020"), Color("#ff5a4a"))
		"crown":
			p.lathe(Vector3(0, -0.06, 0), _ring(0.17, 0.035), PackedColorArray([gold, light]), Basis.IDENTITY, 32)
			for i in 6:
				var a := TAU * (i + 0.5) / 6.0
				var out := Vector3(sin(a), 0, cos(a))
				_curved(p, PackedVector3Array([out * 0.17 + Vector3(0, -0.06, 0), out * 0.18 + Vector3(0, 0.03, 0), out * 0.19 + Vector3(0, 0.12, 0)]), PackedFloat32Array([0.07, 0.042, 0.008]), gold, light)
				p.ball(out * 0.19 + Vector3(0, 0.13, 0), Vector3.ONE * 0.026, Color("#e0304a"), Color("#ff8f9c"), Basis.IDENTITY, 10)
	return p


static func _ring(radius: float, thick: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		var a := TAU * i / 12.0
		points.append(Vector2(radius + cos(a) * thick, sin(a) * thick))
	return points


const GLOVE := Color("#dfe6ff")
const GLOVE_LIGHT := Color.WHITE


## The magic glove, open, with the fingers up. It looks along the z axis.
static func glove() -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3.ZERO, Vector3(0.34, 0.36, 0.2), GLOVE, GLOVE_LIGHT, Basis.IDENTITY, 20)
	for i in 4:
		var x := (i - 1.5) * 0.17
		var high := 0.58 if i in [1, 2] else 0.48
		_curved(p, PackedVector3Array([Vector3(x * 0.8, 0.12, 0), Vector3(x, 0.3, 0.02), Vector3(x * 1.18, high + 0.03, 0.045)]), PackedFloat32Array([0.09, 0.095, 0.085]), GLOVE, GLOVE_LIGHT, true)
	_curved(p, PackedVector3Array([Vector3(0.2, -0.1, 0), Vector3(0.38, 0.0, 0.03), Vector3(0.51, 0.15, 0.05)]), PackedFloat32Array([0.09, 0.095, 0.08]), GLOVE, GLOVE_LIGHT, true)
	_cuff(p, Basis.IDENTITY)
	return p


## Open eye for the button that hides and shows the menus.
static func _eye() -> MeshPainter:
	var p := MeshPainter.new()
	var almond := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y * (1.0 - 0.75 * v.x * v.x), v.z)
	p.ball(Vector3.ZERO, Vector3(0.56, 0.36, 0.14), Color("#dfe6fa"), Color.WHITE, Basis.IDENTITY, 36, almond)
	p.ball(Vector3(0, 0, 0.1), Vector3(0.24, 0.24, 0.08), Color("#6a3fc0"), Color("#a884ea"), Basis.IDENTITY, 26)
	p.ball(Vector3(0, 0, 0.16), Vector3(0.12, 0.12, 0.05), Color("#23103a"), Color("#23103a"), Basis.IDENTITY, 18)
	p.ball(Vector3(-0.08, 0.09, 0.2), Vector3(0.05, 0.05, 0.03), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10)
	return p


## Camera for the button that sets the view free.
static func _camera() -> MeshPainter:
	var p := MeshPainter.new()
	var boxy := func(v: Vector3) -> Vector3: return v.sign() * Vector3(pow(absf(v.x), 0.42), pow(absf(v.y), 0.5), pow(absf(v.z), 0.5))
	var front := Basis(Vector3.RIGHT, PI / 2.0)
	p.ball(Vector3(-0.02, 0.3, 0), Vector3(0.2, 0.12, 0.13), Color("#7a4fc0"), Color("#a884ea"), Basis.IDENTITY, 24, boxy)
	p.ball(Vector3(0.33, 0.29, 0), Vector3(0.09, 0.08, 0.09), Color("#d8402b"), Color("#ff8a5a"), Basis.IDENTITY, 16, boxy)
	p.ball(Vector3.ZERO, Vector3(0.52, 0.31, 0.2), Color("#7a4fc0"), Color("#b394f0"), Basis.IDENTITY, 32, boxy)
	p.lathe(Vector3(0, -0.02, 0.18), PackedVector2Array([Vector2(0.25, 0), Vector2(0.25, 0.1), Vector2(0.19, 0.12), Vector2(0.18, 0.06), Vector2(0, 0.08)]),
		PackedColorArray([Color("#fff3d8"), Color("#fff3d8"), Color("#fff3d8"), Color("#2f7fd0"), Color("#8fdcff")]), front, 28)
	p.ball(Vector3(-0.07, 0.06, 0.28), Vector3(0.05, 0.05, 0.02), Color.WHITE, Color.WHITE, Basis.IDENTITY, 10)
	p.ball(Vector3(-0.37, 0.17, 0.19), Vector3(0.07, 0.05, 0.03), Color("#fff0a0"), Color.WHITE, Basis.IDENTITY, 10)
	return p


## White glove that points to the right.
static func _trophy() -> MeshPainter:
	var gold := Color("#f2a81e")
	var light := Color("#fff0a0")
	var p := MeshPainter.new()
	p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.26), Vector2(0.17, -0.26), Vector2(0.17, -0.18), Vector2(0.12, -0.17), Vector2(0.04, -0.13), Vector2(0.035, -0.06), Vector2(0.12, -0.01), Vector2(0.19, 0.08), Vector2(0.21, 0.25), Vector2(0.23, 0.27), Vector2(0.2, 0.28), Vector2(0.17, 0.22), Vector2(0, 0.2)]),
		PackedColorArray([WOOD, WOOD, WOOD, gold, gold, gold, gold, light, light, gold, gold, gold, gold]), Basis.IDENTITY, 28)
	for side: float in [-1.0, 1.0]:
		_curved(p, PackedVector3Array([Vector3(side * 0.19, 0.21, 0), Vector3(side * 0.31, 0.19, 0), Vector3(side * 0.29, 0.05, 0), Vector3(side * 0.15, 0.02, 0)]), PackedFloat32Array([0.028, 0.03, 0.03, 0.026]), gold, light)
	MapModels._star(p, Vector3(0, 0.11, 0.2), 0.085, Color("#ff6a4a"), Color("#ffd0a0"))
	return p


static func _pointing_hand() -> MeshPainter:
	var p := MeshPainter.new()
	var turn := Basis(Vector3.BACK, -PI / 2)
	p.ball(Vector3.ZERO, Vector3(0.30, 0.29, 0.2), GLOVE, GLOVE_LIGHT, Basis.IDENTITY, 20)
	_curved(p, PackedVector3Array([Vector3(0.05, 0.14, 0.05), Vector3(0.35, 0.15, 0.05), Vector3(0.66, 0.15, 0.04)]), PackedFloat32Array([0.11, 0.108, 0.1]), GLOVE, GLOVE_LIGHT, true)
	for i in 3:  # closed fingers
		p.ball(Vector3(0.19 - 0.02 * i, 0.02 - 0.125 * i, 0.15), Vector3(0.13, 0.072, 0.1), GLOVE, GLOVE_LIGHT, Basis.IDENTITY, 14)
	_curved(p, PackedVector3Array([Vector3(-0.1, 0.15, 0.08), Vector3(0.0, 0.31, 0.1), Vector3(0.12, 0.40, 0.1)]), PackedFloat32Array([0.1, 0.1, 0.09]), GLOVE, GLOVE_LIGHT, true)
	_cuff(p, turn)
	return p


static func _cuff(p: MeshPainter, turn: Basis) -> void:
	p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.5), Vector2(0.3, -0.5), Vector2(0.33, -0.44), Vector2(0.27, -0.27), Vector2(0, -0.27)]), PackedColorArray([Color("#ffb81f"), Color("#ffb81f"), Color("#ffe27a")]), turn, 24)


## A smooth tube through a few points. "round_end" closes it like a fingertip.
static func _curved(p: MeshPainter, points: PackedVector3Array, radii: PackedFloat32Array, low: Color, high: Color, round_end := false) -> void:
	var path := PackedVector3Array()
	var sizes := PackedFloat32Array()
	var last := points.size() - 1
	for i in last * 6 + 1:
		var part := mini(i / 6, last - 1)
		var t := i / 6.0 - part
		path.append(points[part].cubic_interpolate(points[part + 1], points[maxi(part - 1, 0)], points[mini(part + 2, last)], t))
		sizes.append(lerpf(radii[part], radii[part + 1], t))
	if round_end:
		var way := (points[last] - points[last - 1]).normalized()
		for i in range(1, 7):
			var a := PI / 2.0 * i / 6.0
			path.append(points[last] + way * sin(a) * radii[last])
			sizes.append(maxf(cos(a) * radii[last], 0.002))
	p.tube(path, sizes, low, high, 14)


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


## Shell and spots in the colours of the monster inside.
static func egg_colors_for(monster: MonsterData) -> Array:
	var hue := monster.look().hue
	return [MonsterLook.from_hsl(hue, 0.75, 0.72), MonsterLook.from_hsl(hue, 0.9, 0.9), MonsterLook.from_hsl(hue, 0.7, 0.52)]


static func add_crack(egg: Node3D) -> void:
	var crack := MeshPainter.new()
	var around := randf_range(0.6, 2.2)
	var points := PackedVector3Array()
	for i in 6:
		var a := around + (0.16 if i % 2 else -0.1)
		var y := 0.5 + i * 0.075
		var r := 0.42 * sqrt(maxf(0.0, 1.0 - pow((y - 0.45) / 0.66, 2))) + 0.004
		points.append(Vector3(cos(a) * r, y, sin(a) * r))
	crack.tube(points, PackedFloat32Array([0.004, 0.016, 0.016, 0.014, 0.012, 0.003]), Color(0.24, 0.13, 0.33), Color(0.24, 0.13, 0.33), 6)
	crack.add_to(egg.get_node("Top"), Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))


## An egg with two children, "Top" and "Bottom", so that it can break open.
## It stands on the ground and is about 1.1 high.
static func egg(type: String, colors: Array = EGG_COLORS[type]) -> Node3D:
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


## Head of an animal, for its DNA and for the Soul Link menu.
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
		"goat":
			_animal_head(p, Color("#eadfc6"), Color("#fffaf0"))
			p.ball(Vector3(0, -0.055, 0.12), Vector3(0.085, 0.07, 0.08), Color("#fff6e6"), CLEAR, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.03, 0.2), Vector3(0.022, 0.015, 0.012), Color("#e07a90"), CLEAR, Basis.IDENTITY, 8)
			p.ball(Vector3(0, -0.17, 0.10), Vector3(0.035, 0.08, 0.035), Color("#d8c9a4"), Color("#fff6e6"), Basis.IDENTITY, 10)
			for side: float in [-1.0, 1.0]:
				p.tube(PackedVector3Array([Vector3(side * 0.07, 0.12, 0), Vector3(side * 0.11, 0.25, 0), Vector3(side * 0.20, 0.28, 0), Vector3(side * 0.26, 0.20, 0)]), PackedFloat32Array([0.045, 0.04, 0.03, 0.008]), Color("#b99a6a"), Color("#e6d2a4"), 10)
				p.ball(Vector3(side * 0.21, 0.03, 0), Vector3(0.075, 0.032, 0.03), Color("#eadfc6"), Color.WHITE, Basis(Vector3.BACK, -side * 0.3), 10)
		"tiger":
			_animal_head(p, Color("#f07f22"), Color("#ffab4a"))
			_round_ears(p, Color("#f07f22"), Color("#fff3df"), 0.055)
			p.ball(Vector3(0, -0.055, 0.11), Vector3(0.09, 0.065, 0.075), Color.WHITE, CLEAR, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.02, 0.182), Vector3(0.024, 0.017, 0.014), Color("#ff7f9f"), CLEAR, Basis.IDENTITY, 8)
			for i in 3:
				p.ball(Vector3((i - 1) * 0.055, 0.115 - 0.008 * absf(i - 1.0), 0.112), Vector3(0.014, 0.042, 0.02), DARK, CLEAR, Basis(Vector3.RIGHT, -0.75), 8)
			for side: float in [-1.0, 1.0]:
				for i in 2:
					p.ball(Vector3(side * 0.155, 0.02 - 0.06 * i, 0.075), Vector3(0.036, 0.012, 0.025), DARK, CLEAR, Basis(Vector3.BACK, side * 0.3), 8)
		"pegasus":
			_animal_head(p, Color("#dfe8ff"), Color.WHITE)
			p.ball(Vector3(0, -0.065, 0.12), Vector3(0.09, 0.075, 0.09), Color("#ffe0e6"), Color.WHITE, Basis.IDENTITY, 12)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.03, -0.05, 0.205), Vector3(0.012, 0.016, 0.01), DARK, CLEAR, Basis.IDENTITY, 8)
				_pointed_ear(p, side, 0.12, 0.05, Color("#dfe8ff"), Color("#ffb3c6"))
				for i in 3:
					p.ball(Vector3(side * (0.22 + 0.03 * i), 0.07 - 0.065 * i, -0.06), Vector3(0.10 - 0.02 * i, 0.034, 0.02), Color("#8fc4ff"), Color("#d8ecff"), Basis(Vector3.BACK, side * (0.6 - 0.35 * i)), 10)
			for i in 3:
				p.ball(Vector3((i - 1) * 0.04, 0.15, 0.06), Vector3(0.028, 0.075, 0.035), Color("#5ea8f5"), Color("#a8d4ff"), Basis(Vector3.BACK, -(i - 1) * 0.5), 10)
		"frog":
			_animal_head(p, Color("#a8e86a"), Color("#4fc25c"), false)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.09, 0.14, 0.03), Vector3(0.062, 0.06, 0.06), Color("#4fc25c"), Color("#7ade7a"), Basis.IDENTITY, 12)
				p.ball(Vector3(side * 0.09, 0.145, 0.065), Vector3(0.044, 0.042, 0.04), Color.WHITE, CLEAR, Basis.IDENTITY, 10)
				p.ball(Vector3(side * 0.088, 0.145, 0.098), Vector3(0.02, 0.026, 0.012), DARK, CLEAR, Basis.IDENTITY, 8)
			var smile := PackedVector3Array()
			var thick := PackedFloat32Array()
			for i in 13:
				var t := i / 6.0 - 1.0
				smile.append(Vector3(t * 0.12, -0.065 + 0.05 * t * t, 0.163 - 0.045 * t * t))
				thick.append(0.011 * sqrt(1.0 - pow(t, 4)) + 0.002)
			p.tube(smile, thick, DARK, DARK, 8)
		"bat":
			_animal_head(p, Color("#5a3a86"), Color("#8a62bc"))
			for side: float in [-1.0, 1.0]:
				_pointed_ear(p, side, 0.20, 0.085, Color("#5a3a86"), Color("#f09ac8"))
				p.ball(Vector3(side * 0.035, -0.095, 0.145), Vector3(0.014, 0.03, 0.012), Color.WHITE, CLEAR, Basis.IDENTITY, 8, func(v: Vector3) -> Vector3: return Vector3(v.x * (0.6 + 0.5 * v.y), v.y, v.z))
			p.ball(Vector3(0, -0.02, 0.158), Vector3(0.026, 0.024, 0.014), Color("#35205a"), CLEAR, Basis.IDENTITY, 8)
		"penguin":
			_animal_head(p, Color("#2b3348"), Color("#4a5674"), false)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.062, -0.015, 0.075), Vector3(0.085, 0.10, 0.085), Color.WHITE, CLEAR, Basis.IDENTITY, 14)
				for i in 2:
					p.tube(PackedVector3Array([Vector3(side * 0.07, 0.10 + 0.03 * i, 0.11), Vector3(side * 0.16, 0.13 + 0.04 * i, 0.03), Vector3(side * 0.25, 0.19 + 0.05 * i, -0.02)]), PackedFloat32Array([0.018, 0.02, 0.005]), Color("#ffc21a"), Color("#ffe680"), 8)
			_eyes(p, 0.07, 0.02, 0.158)
			p.ball(Vector3(0, -0.035, 0.18), Vector3(0.045, 0.028, 0.06), Color("#f58a1a"), Color("#ffb347"), Basis.IDENTITY, 10)
		"bear":
			_animal_head(p, Color("#7a4a2c"), Color("#a86f45"))
			_round_ears(p, Color("#7a4a2c"), Color("#e2bd94"), 0.06)
			p.ball(Vector3(0, -0.055, 0.115), Vector3(0.085, 0.068, 0.08), Color("#e2bd94"), Color("#f6dcbc"), Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.025, 0.188), Vector3(0.032, 0.022, 0.016), DARK, CLEAR, Basis.IDENTITY, 8)
		"griffin":
			_animal_head(p, Color("#d79a30"), Color("#ffd070"))
			for side: float in [-1.0, 1.0]:
				_pointed_ear(p, side, 0.13, 0.05, Color("#d79a30"), Color("#fff2d0"))
				for i in 3:
					p.ball(Vector3(side * (0.17 - 0.015 * i), -0.02 - 0.055 * i, 0.03), Vector3(0.06, 0.028, 0.03), Color("#7e4d22"), Color("#b87838"), Basis(Vector3.BACK, side * (0.2 - 0.3 * i)), 10)
			p.ball(Vector3(0, -0.02, 0.18), Vector3(0.045, 0.045, 0.08), Color("#f0a020"), Color("#ffe07a"), Basis(Vector3.RIGHT, 0.45), 10)
		"duck":
			_animal_head(p, Color("#ffcf3a"), Color("#fff08a"))
			p.ball(Vector3(0, -0.045, 0.18), Vector3(0.095, 0.026, 0.085), Color("#f5861a"), Color("#ffab45"), Basis.IDENTITY, 14)
			for i in 3:
				p.ball(Vector3((i - 1) * 0.03, 0.18 - 0.01 * absf(i - 1.0), -0.01), Vector3(0.02, 0.06, 0.02), Color("#ffcf3a"), Color("#fff08a"), Basis(Vector3.BACK, -(i - 1) * 0.5), 8)
		"squirrel":
			for i in 4:  # tail behind the head
				p.ball(Vector3(0.17 + 0.05 * sin(i * 1.0), -0.10 + 0.11 * i, -0.10), Vector3.ONE * (0.085 + 0.02 * sin(i * 1.0)), Color("#8a6a4c"), Color("#c49f78"), Basis.IDENTITY, 12)
			_animal_head(p, Color("#96765a"), Color("#c9a680"))
			for side: float in [-1.0, 1.0]:
				_pointed_ear(p, side, 0.10, 0.05, Color("#96765a"), Color("#fff0da"))
				p.ball(Vector3(side * 0.045, -0.055, 0.115), Vector3(0.06, 0.052, 0.055), Color("#fff0da"), Color.WHITE, Basis.IDENTITY, 10)
			p.ball(Vector3(0, -0.095, 0.155), Vector3(0.022, 0.028, 0.012), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
			p.ball(Vector3(0, -0.025, 0.17), Vector3(0.02, 0.014, 0.012), Color("#ff7f9f"), CLEAR, Basis.IDENTITY, 8)
		"dragon":
			_animal_head(p, Color("#b52b34"), Color("#ee5a52"))
			p.ball(Vector3(0, -0.055, 0.13), Vector3(0.09, 0.062, 0.10), Color("#c9343c"), Color("#f57a68"), Basis.IDENTITY, 12)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.035, -0.03, 0.215), Vector3(0.014, 0.01, 0.01), DARK, CLEAR, Basis.IDENTITY, 8)
				p.tube(PackedVector3Array([Vector3(side * 0.09, 0.10, 0), Vector3(side * 0.15, 0.20, -0.01), Vector3(side * 0.18, 0.31, -0.02)]), PackedFloat32Array([0.042, 0.032, 0.005]), Color("#d6b878"), Color("#fff2cc"), 10)
				for i in 2:
					p.tube(PackedVector3Array([Vector3(side * 0.15, 0.0 - 0.07 * i, 0.02), Vector3(side * 0.25, 0.02 - 0.08 * i, 0.0)]), PackedFloat32Array([0.035, 0.004]), Color("#ffb52a"), Color("#ffdf70"), 8)
			for i in 2:
				p.ball(Vector3(0, 0.155 - 0.06 * i, 0.03 + 0.075 * i), Vector3(0.02, 0.045, 0.03), Color("#ffb52a"), Color("#ffdf70"), Basis.IDENTITY, 8)
		"fox":
			_animal_head(p, Color("#e8702a"), Color("#ff9a4a"), false)
			for side: float in [-1.0, 1.0]:
				_pointed_ear(p, side, 0.17, 0.062, Color("#e8702a"), Color("#fff0dc"))
				p.ball(Vector3(side * 0.142, 0.262, 0.002), Vector3(0.026, 0.05, 0.034), Color("#4a2430"), CLEAR, Basis(Vector3.BACK, -side * 0.35), 10)
				for i in 3:
					p.tube(PackedVector3Array([Vector3(side * (0.12 - 0.02 * i), -0.03 - 0.035 * i, 0.07), Vector3(side * (0.235 - 0.03 * i), -0.06 - 0.055 * i, 0.03)]), PackedFloat32Array([0.05, 0.004]), Color("#ffe9d0"), Color.WHITE, 8)
			p.ball(Vector3(0, -0.06, 0.15), Vector3(0.062, 0.048, 0.10), Color("#fff0dc"), Color.WHITE, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.035, 0.243), Vector3(0.025, 0.02, 0.018), DARK, CLEAR, Basis.IDENTITY, 8)
			_eyes(p, 0.075, 0.035, 0.145)
		"wolf":
			for i in 11:
				var a := lerpf(-2.6, 2.6, i / 10.0)
				p.tube(PackedVector3Array([Vector3(sin(a) * 0.13, cos(a) * 0.11, -0.03), Vector3(sin(a) * 0.255, cos(a) * 0.20, -0.05)]), PackedFloat32Array([0.065, 0.004]), Color("#5a6580"), Color("#8894b0"), 8)
			_animal_head(p, Color("#77839f"), Color("#a8b4cc"), false)
			for side: float in [-1.0, 1.0]:
				_pointed_ear(p, side, 0.14, 0.058, Color("#66718c"), Color("#d8dfee"))
				p.ball(Vector3(side * 0.045, -0.07, 0.205), Vector3(0.012, 0.028, 0.01), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
				p.ball(Vector3(side * 0.07, 0.085, 0.13), Vector3(0.035, 0.013, 0.02), Color("#e8eefa"), CLEAR, Basis(Vector3.BACK, side * 0.4), 8)
			p.ball(Vector3(0, -0.05, 0.145), Vector3(0.075, 0.055, 0.10), Color("#d8dfee"), Color.WHITE, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.022, 0.238), Vector3(0.03, 0.022, 0.018), DARK, CLEAR, Basis.IDENTITY, 8)
			_eyes(p, 0.075, 0.035, 0.145)
		"mouse":
			_animal_head(p, Color("#a9a3b8"), Color("#d6d0e2"))
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.17, 0.15, -0.03), Vector3(0.115, 0.115, 0.03), Color("#a9a3b8"), Color("#d6d0e2"), Basis.IDENTITY, 16)
				p.ball(Vector3(side * 0.17, 0.15, -0.008), Vector3(0.082, 0.082, 0.02), Color("#ff9fb8"), Color("#ffc4d4"), Basis.IDENTITY, 14)
				p.ball(Vector3(side * 0.016, -0.105, 0.17), Vector3(0.015, 0.026, 0.01), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
			p.ball(Vector3(0, -0.045, 0.14), Vector3(0.062, 0.05, 0.075), Color("#efe8f4"), Color.WHITE, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.025, 0.213), Vector3(0.026, 0.022, 0.02), Color("#ff7f9f"), CLEAR, Basis.IDENTITY, 8)
		"panda":
			_animal_head(p, Color("#e8e8f2"), Color.WHITE, false)
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.135, 0.13, -0.02), Vector3(0.065, 0.062, 0.035), Color("#2c2838"), Color("#4a4458"), Basis.IDENTITY, 12)
				p.ball(Vector3(side * 0.078, 0.018, 0.128), Vector3(0.05, 0.062, 0.03), Color("#2c2838"), CLEAR, Basis(Vector3.BACK, side * 0.45), 12)
				p.ball(Vector3(side * 0.07, 0.036, 0.158), Vector3(0.016, 0.018, 0.01), Color.WHITE, CLEAR, Basis.IDENTITY, 8)
			p.ball(Vector3(0, -0.06, 0.12), Vector3(0.075, 0.05, 0.065), Color.WHITE, CLEAR, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.035, 0.18), Vector3(0.03, 0.02, 0.016), DARK, CLEAR, Basis.IDENTITY, 8)
		"elephant":
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.23, 0.02, -0.05), Vector3(0.135, 0.15, 0.03), Color("#7a8fb8"), Color("#a9bcdc"), Basis(Vector3.UP, -side * 0.3), 18)
				p.ball(Vector3(side * 0.23, 0.015, -0.03), Vector3(0.10, 0.11, 0.025), Color("#ffa8bc"), Color("#ffc8d6"), Basis(Vector3.UP, -side * 0.3), 16)
				p.tube(PackedVector3Array([Vector3(side * 0.075, -0.07, 0.11), Vector3(side * 0.09, -0.12, 0.17), Vector3(side * 0.095, -0.10, 0.23)]), PackedFloat32Array([0.024, 0.02, 0.004]), Color("#fff0d0"), Color.WHITE, 8)
			_animal_head(p, Color("#8499c2"), Color("#b4c6e4"))
			p.tube(PackedVector3Array([Vector3(0, 0.0, 0.12), Vector3(0, -0.03, 0.20), Vector3(0.01, -0.12, 0.23), Vector3(0.05, -0.18, 0.24), Vector3(0.11, -0.17, 0.25), Vector3(0.13, -0.11, 0.25)]), PackedFloat32Array([0.062, 0.055, 0.046, 0.04, 0.036, 0.034]), Color("#8499c2"), Color("#a9bcdc"), 12)
		"lion":
			for ring in 2:
				for i in 15:
					var a := TAU * (i + 0.5 * ring) / 15
					var out := Vector3(sin(a), cos(a), 0)
					p.tube(PackedVector3Array([out * 0.13 + Vector3(0, 0, 0.02 - 0.06 * ring), out * (0.245 + 0.035 * ring) + Vector3(0, 0, -0.02 - 0.06 * ring)]), PackedFloat32Array([0.062, 0.006]), Color("#e07818") if ring == 0 else Color("#a84c12"), Color("#ffb03a") if ring == 0 else Color("#e07818"), 8)
			_animal_head(p, Color("#f2b13c"), Color("#ffd978"))
			_round_ears(p, Color("#f2b13c"), Color("#fff0d0"), 0.052)
			p.ball(Vector3(0, -0.055, 0.115), Vector3(0.088, 0.066, 0.078), Color("#fff0d0"), Color.WHITE, Basis.IDENTITY, 12)
			p.ball(Vector3(0, -0.02, 0.188), Vector3(0.03, 0.021, 0.016), Color("#c0504a"), CLEAR, Basis.IDENTITY, 8)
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


static func _round_ears(p: MeshPainter, fur: Color, inside: Color, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.125, 0.125, -0.01), Vector3(size, size, 0.03), fur, fur.lightened(0.15), Basis.IDENTITY, 12)
		p.ball(Vector3(side * 0.125, 0.125, 0.015), Vector3(size * 0.6, size * 0.6, 0.02), inside, CLEAR, Basis.IDENTITY, 10)


static func _pointed_ear(p: MeshPainter, side: float, high: float, wide: float, fur: Color, inside: Color) -> void:
	var tilt := Basis(Vector3.BACK, -side * 0.35)
	var shape := func(v: Vector3) -> Vector3: return Vector3(v.x * (0.75 - 0.5 * v.y), v.y, v.z)
	var at := Vector3(side * 0.10, 0.11, 0) + tilt * Vector3(0, high * 0.5, 0)
	p.ball(at, Vector3(wide * 1.25, high * 0.68, 0.03), fur, fur.lightened(0.2), tilt, 12, shape)
	p.ball(at + Vector3(0, 0, 0.022), Vector3(wide * 0.75, high * 0.5, 0.018), inside, CLEAR, tilt, 10, shape)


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


## A big purple crystal with two small ones.
static func _shard() -> MeshPainter:
	var p := MeshPainter.new()
	var deep := Color("#8d1fd0")
	var bright := Color("#f3b4ff")
	for stone: Array in [[Vector3(0, 0, 0), 0.34, 0.15, -0.2], [Vector3(-0.17, -0.16, 0.06), 0.17, 0.08, 0.35], [Vector3(0.17, -0.17, 0.08), 0.14, 0.07, -0.6]]:
		var high: float = stone[1]
		var wide: float = stone[2]
		var sides: Array[PackedColorArray] = []
		for shade: float in [0.35, 0.75, 0.2, 0.5, 0.1, 0.6]:
			sides.append(PackedColorArray([deep, deep.lerp(bright, shade * 0.5), deep.lerp(bright, shade), Color("#f8ecff")]))
		p.lathe(stone[0], PackedVector2Array([Vector2(0, -high), Vector2(wide, -high * 0.35), Vector2(wide * 0.9, high * 0.45), Vector2(0, high)]),
			sides[0], Basis(Vector3.BACK, stone[3]), 6, sides)
	return p


static func _coin() -> MeshPainter:
	var turn := Basis(Vector3.RIGHT, PI / 2)
	return MeshPainter.new() \
		.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.035), Vector2(0.17, -0.035), Vector2(0.19, 0), Vector2(0.17, 0.035), Vector2(0, 0.035)]), PackedColorArray([Color("#ffc83d")]), turn, 24) \
		.ball(Vector3(0, 0, 0.035), Vector3(0.115, 0.115, 0.012), Color("#f0a020"), Color("#ffdf70"), Basis.IDENTITY, 18)
