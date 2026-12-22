class_name MapModels
extends RefCounted
## Small 3D models for the world map: the symbols of the stops and the relics.
## tools/bake_icons.gd takes pictures of them, see ItemModels.

const GOLD := Color("#ffb81f")
const GOLD_LIGHT := Color("#fff0a0")
const WHITE := Color("#ffffff")
const SILVER := Color("#9aa6c4")
const SILVER_LIGHT := Color("#e8eefc")
const WOOD := Color("#8a5230")
const WOOD_LIGHT := Color("#c98a52")
const PAPER := Color("#ecd6a0")
const DARK := Color("#2a1840")
const RED := Color("#d8364a")
const RED_LIGHT := Color("#ff7a6a")
const BLUE := Color("#2a7fd8")
const BLUE_LIGHT := Color("#7cc8ff")


## The symbol of a stop: "run", "climb", "swim", "fly", "chest", "relic", "rest",
## "boss" or "special".
static func stop_sign(kind: String) -> MeshPainter:
	var p := MeshPainter.new()
	match kind:
		"run":
			_shoe(p, Color("#f0563a"), Color("#ff9a6a"))
		"climb":
			_mountain(p, Vector3(0.09, 0, -0.05), 0.30, 0.20)
			_mountain(p, Vector3(-0.09, 0, 0.03), 0.40, 0.22)
		"swim":
			for i in 3:
				var points := PackedVector3Array()
				for k in 7:
					points.append(Vector3(-0.27 + k * 0.09, 0.11 * (1 - i) + (0.035 if k % 2 else -0.035), 0.0))
				ItemModels._curved(p, points, PackedFloat32Array([0.026, 0.036, 0.04, 0.04, 0.04, 0.036, 0.026]), Color("#1f86cc"), Color("#7fdcff"), true)
		"fly":
			_wing(p, Vector3(-0.2, -0.06, 0), 1.0, Color("#f2b21f"), Color("#fff3b0"))
		"chest":
			chest(p)
		"relic":
			_gem(p, Vector3.ZERO, 0.17, 0.25, Color("#1f8f9b"), Color("#8ff5ea"))
			for side: float in [-1.0, 1.0]:
				_gem(p, Vector3(side * 0.18, -0.12, 0.03), 0.07, 0.11, Color("#1f8f9b"), Color("#8ff5ea"))
		"rest":
			# A moon with a sleeping cap of stars.
			var points := PackedVector3Array()
			var sizes := PackedFloat32Array()
			for i in 17:
				var a := lerpf(-2.0, 2.0, i / 16.0)
				points.append(Vector3(-cos(a) * 0.19 + 0.05, sin(a) * 0.21, 0))
				sizes.append(0.004 + 0.085 * cos(a * 0.76))
			p.tube(points, sizes, Color("#ffcf4a"), Color("#fff2a8"), 14)
			_star(p, Vector3(0.14, 0.09, 0), 0.075, Color("#8fe0a8"), Color("#e8fff0"))
			_star(p, Vector3(0.17, -0.09, 0), 0.05, Color("#8fe0a8"), Color("#e8fff0"))
		"boss":
			_skull(p, Color("#e8dfd0"), WHITE)
			for side: float in [-1.0, 1.0]:
				ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.13, 0.13, 0), Vector3(side * 0.24, 0.18, 0), Vector3(side * 0.25, 0.32, 0)]), PackedFloat32Array([0.05, 0.04, 0.004]), Color("#7a1020"), Color("#ff5a4a"))
		"special":
			_star(p, Vector3.ZERO, 0.27, Color("#8a4fe0"), Color("#d9b8ff"))
			_star(p, Vector3(0, 0, 0.055), 0.14, GOLD, GOLD_LIGHT)
	return p


static func relic(id: String) -> MeshPainter:
	var p := MeshPainter.new()
	match id:
		"swift":
			_shoe(p, Color("#25a85a"), Color("#8af0a0"))
			_wing(p, Vector3(-0.17, 0.05, 0.1), 0.45, Color("#d8f0ff"), WHITE)
		"grapple":
			p.ball(Vector3(0, -0.02, 0), Vector3(0.15, 0.16, 0.09), Color("#a05a2a"), Color("#e8a05a"))
			for i in 4:
				ItemModels._curved(p, PackedVector3Array([Vector3((i - 1.5) * 0.075, 0.08, 0), Vector3((i - 1.5) * 0.085, 0.18, 0.02), Vector3((i - 1.5) * 0.09, 0.22, 0.06)]), PackedFloat32Array([0.04, 0.036, 0.03]), Color("#a05a2a"), SILVER, true)
			ItemModels._curved(p, PackedVector3Array([Vector3(0.1, -0.05, 0), Vector3(0.2, 0.0, 0.02), Vector3(0.23, 0.08, 0.03)]), PackedFloat32Array([0.045, 0.04, 0.034]), Color("#a05a2a"), Color("#e8a05a"), true)
			p.tube(PackedVector3Array([Vector3(0, -0.24, 0), Vector3(0, -0.13, 0)]), PackedFloat32Array([0.13, 0.12]), Color("#6a3a20"), Color("#6a3a20"))
		"flipper":
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.12, -0.04, 0), Vector3(0.105, 0.2, 0.035), Color("#138fa8"), Color("#6af0e0"), Basis(Vector3.BACK, side * 0.12), 24, func(v: Vector3) -> Vector3:
					return Vector3(v.x * (0.62 - 0.38 * v.y), v.y - 0.12 * absf(sin(v.x * 7.0)) * maxf(0.0, -v.y), v.z))
				p.ball(Vector3(side * 0.10, 0.13, 0.02), Vector3(0.065, 0.075, 0.06), DARK, Color("#4a3a70"))
		"feather":
			p.ball(Vector3(0, -0.04, 0), Vector3(0.2, 0.17, 0.2), Color("#2f8f4f"), Color("#7fe08a"), Basis.IDENTITY, 20, func(v: Vector3) -> Vector3: return Vector3(v.x, maxf(v.y, -0.25), v.z))
			p.ball(Vector3(0, -0.08, 0.05), Vector3(0.27, 0.03, 0.27), Color("#1f6a3a"), Color("#3f9f5a"))
			_feather(p, Vector3(0.13, -0.02, 0.12), 0.34, -0.45, Color("#e8445a"), Color("#ffb0a0"))
		"cloud":
			p.lathe(Vector3(0, -0.08, 0), ItemModels._ring(0.17, 0.04), PackedColorArray([GOLD, GOLD_LIGHT]), Basis(Vector3.RIGHT, 0.45), 28)
			_cloud(p, Vector3(0, 0.06, 0.1), 0.11, Color("#b8d8ff"), WHITE)
		"wind":
			p.tube(PackedVector3Array([Vector3(-0.17, -0.26, 0), Vector3(0.09, 0.14, 0)]), PackedFloat32Array([0.026, 0.026]), WOOD, WOOD_LIGHT)
			_swirl(p, Vector3(0.1, 0.15, 0), 0.13, 0.03, Color("#3aa8d8"), Color("#c8f8ff"))
		"pick":
			p.tube(PackedVector3Array([Vector3(-0.15, -0.26, 0), Vector3(0.07, 0.15, 0)]), PackedFloat32Array([0.03, 0.03]), WOOD, WOOD_LIGHT)
			ItemModels._curved(p, PackedVector3Array([Vector3(-0.2, 0.2, 0), Vector3(-0.05, 0.22, 0), Vector3(0.1, 0.16, 0), Vector3(0.2, 0.05, 0), Vector3(0.24, -0.06, 0)]), PackedFloat32Array([0.004, 0.036, 0.055, 0.036, 0.004]), SILVER, SILVER_LIGHT)
		"trident":
			var gold := Color("#1fa0a8")
			var light := Color("#9af8ea")
			p.tube(PackedVector3Array([Vector3(0, -0.32, 0), Vector3(0, 0.1, 0)]), PackedFloat32Array([0.024, 0.024]), gold, light)
			ItemModels._curved(p, PackedVector3Array([Vector3(-0.14, 0.3, 0), Vector3(-0.13, 0.12, 0), Vector3(0, 0.05, 0), Vector3(0.13, 0.12, 0), Vector3(0.14, 0.3, 0)]), PackedFloat32Array([0.004, 0.034, 0.036, 0.034, 0.004]), light, light)
			p.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 0.22, 0), Vector3(0, 0.36, 0)]), PackedFloat32Array([0.03, 0.036, 0.003]), light, light)
		"hawk":
			_feather(p, Vector3(-0.1, -0.26, 0), 0.56, -0.35, Color("#2a5fd0"), Color("#a8dcff"))
		"shadow":
			_scroll(p, Color("#4a3a70"), Color("#8a78b8"))
			_star(p, Vector3(0, 0, 0.05), 0.09, DARK, Color("#4a2a70"))
		"beans":
			for spot: Vector3 in [Vector3(-0.12, -0.08, 0), Vector3(0.12, -0.06, 0.02), Vector3(0, 0.07, 0.03)]:
				p.ball(spot, Vector3(0.12, 0.075, 0.07), Color("#5a8f1f"), Color("#b8e05a"), Basis(Vector3.BACK, spot.x * 4.0 + 0.3), 18, func(v: Vector3) -> Vector3: return Vector3(v.x, v.y - 0.45 * v.x * v.x + 0.2, v.z))
			_cloud(p, Vector3(0.02, 0.21, -0.02), 0.075, Color("#8fae3a"), Color("#dff08a"))
		"robo":
			ItemModels._curved(p, PackedVector3Array([Vector3(-0.2, -0.2, 0), Vector3(-0.17, 0.02, 0), Vector3(-0.02, 0.1, 0)]), PackedFloat32Array([0.06, 0.05, 0.05]), SILVER, SILVER_LIGHT, true)
			p.ball(Vector3(-0.17, 0.02, 0), Vector3.ONE * 0.075, RED, RED_LIGHT)
			p.ball(Vector3(0.04, 0.12, 0), Vector3.ONE * 0.075, RED, RED_LIGHT)
			for side: float in [-1.0, 1.0]:
				ItemModels._curved(p, PackedVector3Array([Vector3(0.07, 0.13, 0), Vector3(0.13 + side * 0.03, 0.13 + side * 0.11, 0), Vector3(0.25, 0.13 + side * 0.05, 0)]), PackedFloat32Array([0.04, 0.038, 0.012]), SILVER, SILVER_LIGHT)
		"quick":
			p.lathe(Vector3.ZERO, ItemModels._ring(0.19, 0.035), PackedColorArray([GOLD, GOLD_LIGHT]), Basis(Vector3.RIGHT, PI / 2), 28)
			p.ball(Vector3.ZERO, Vector3(0.17, 0.17, 0.03), Color("#cfe4ff"), WHITE)
			p.tube(PackedVector3Array([Vector3(0, 0.12, 0.04), Vector3(0, 0, 0.05), Vector3(0.08, -0.05, 0.04)]), PackedFloat32Array([0.018, 0.022, 0.018]), DARK, DARK)
			p.ball(Vector3(0, 0.25, 0), Vector3(0.045, 0.04, 0.04), GOLD, GOLD_LIGHT)
		"crest":
			p.ball(Vector3(0, 0, 0), Vector3(0.2, 0.24, 0.05), Color("#6a2fc0"), Color("#b884ff"), Basis.IDENTITY, 28, func(v: Vector3) -> Vector3:
				return Vector3(v.x * (1.0 if v.y > -0.1 else 1.1 + v.y * 0.6), minf(v.y * 1.05, 0.72), v.z))
			_star(p, Vector3(0, 0.0, 0.05), 0.12, GOLD, GOLD_LIGHT)
		"lungs":
			for side: float in [-1.0, 1.0]:
				p.ball(Vector3(side * 0.12, -0.05, 0), Vector3(0.1, 0.19, 0.08), Color("#d85a8a"), Color("#ffb8cc"), Basis(Vector3.BACK, side * 0.18), 18)
				ItemModels._curved(p, PackedVector3Array([Vector3(0, 0.15, 0), Vector3(side * 0.05, 0.07, 0.02), Vector3(side * 0.1, 0.0, 0.05)]), PackedFloat32Array([0.03, 0.028, 0.022]), Color("#8adcff"), Color("#d8f6ff"))
			p.tube(PackedVector3Array([Vector3(0, 0.27, 0), Vector3(0, 0.12, 0)]), PackedFloat32Array([0.036, 0.034]), Color("#8adcff"), Color("#d8f6ff"))
		"storm":
			_cloud(p, Vector3(0, 0.1, 0), 0.15, Color("#5a5a90"), Color("#a8a8d8"))
			_bolt(p, Vector3(0, -0.12, 0.05), 0.2)
		"thunder":
			_bolt(p, Vector3.ZERO, 0.36)
		"gust":
			_swirl(p, Vector3(0.03, 0.05, 0), 0.19, 0.04, Color("#5a6fe0"), Color("#d8e0ff"))
			for i in 2:
				ItemModels._curved(p, PackedVector3Array([Vector3(-0.25, -0.17 - i * 0.09, 0), Vector3(-0.05, -0.14 - i * 0.09, 0), Vector3(0.18 - i * 0.1, -0.19 - i * 0.09, 0)]), PackedFloat32Array([0.006, 0.026, 0.006]), Color("#5a6fe0"), Color("#d8e0ff"))
	return p


static func chest(p: MeshPainter, open := false) -> void:
	for box: Array in [[Vector3(0, -0.07, 0), Vector3(0.22, 0.13, 0.15), Color("#7a3fb0"), Color("#a868e0")]] + ([] if open else [[Vector3(0, 0.08, 0), Vector3(0.23, 0.12, 0.16), Color("#8f4fd0"), Color("#c88aff")]]):
		p.ball(box[0], box[1], box[2], box[3], Basis.IDENTITY, 28, _boxy)
	if open:
		p.ball(Vector3(0, 0.18, -0.15), Vector3(0.23, 0.16, 0.07), Color("#8f4fd0"), Color("#c88aff"), Basis(Vector3.RIGHT, -0.3), 28, _boxy)
		for i in 9:
			p.ball(Vector3(-0.14 + 0.07 * (i % 5), 0.05 + 0.03 * (i % 2), -0.05 + 0.08 * (i / 5)), Vector3(0.05, 0.03, 0.05), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, i * 0.4), 10)
	for x: float in [-0.15, 0.15]:
		p.ball(Vector3(x, -0.07, 0), Vector3(0.03, 0.14, 0.16), GOLD, GOLD_LIGHT, Basis.IDENTITY, 20, _boxy)
		if not open:
			p.ball(Vector3(x, 0.08, 0), Vector3(0.03, 0.13, 0.17), GOLD, GOLD_LIGHT, Basis.IDENTITY, 20, _boxy)
	p.ball(Vector3(0, 0.0, 0.16), Vector3(0.045, 0.055, 0.03), GOLD, GOLD_LIGHT, Basis.IDENTITY, 14)


## A cute fish that swims towards +Z.
static func fish(low: Color, high: Color) -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3.ZERO, Vector3(0.11, 0.13, 0.2), low, high, Basis.IDENTITY, 14)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.09, 0.03, 0.1), Vector3.ONE * 0.036, WHITE, WHITE, Basis.IDENTITY, 8)
		p.ball(Vector3(side * 0.115, 0.03, 0.115), Vector3.ONE * 0.02, DARK, DARK, Basis.IDENTITY, 8)
		p.ball(Vector3(side * 0.12, -0.03, -0.02), Vector3(0.06, 0.015, 0.05), high, high.lightened(0.3), Basis(Vector3.BACK, side * -0.5), 8)
		p.ball(Vector3(0, side * 0.07, -0.25), Vector3(0.02, 0.09, 0.05), high, high.lightened(0.3), Basis(Vector3.RIGHT, side * 0.6), 8)
	p.ball(Vector3(0, 0.14, -0.02), Vector3(0.02, 0.07, 0.08), high, high.lightened(0.3), Basis.IDENTITY, 8)
	return p


# --- shapes ---

static func _boxy(v: Vector3) -> Vector3:
	var most := maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))
	return v.lerp(v / maxf(most, 0.001), 0.72)


static func _shoe(p: MeshPainter, low: Color, high: Color) -> void:
	p.ball(Vector3(0.0, -0.12, 0), Vector3(0.27, 0.05, 0.11), Color("#d8dcea"), WHITE, Basis.IDENTITY, 20)
	p.ball(Vector3(0.09, -0.05, 0), Vector3(0.18, 0.1, 0.1), low, high, Basis.IDENTITY, 18)
	p.ball(Vector3(-0.12, 0.0, 0), Vector3(0.13, 0.16, 0.1), low, high, Basis(Vector3.BACK, 0.15), 18)
	p.ball(Vector3(-0.13, 0.14, 0), Vector3(0.09, 0.03, 0.075), DARK, DARK)
	for i in 3:
		p.ball(Vector3(-0.01 + i * 0.055, 0.045 - i * 0.03, 0), Vector3(0.018, 0.03, 0.095), WHITE, WHITE, Basis(Vector3.BACK, -0.5), 10)


static func _mountain(p: MeshPainter, at: Vector3, high: float, wide: float) -> void:
	var snow := Color("#f4f8ff")
	p.lathe(at + Vector3(0, -0.2, 0), PackedVector2Array([Vector2(0, 0), Vector2(wide, 0), Vector2(wide * 0.72, high * 0.36), Vector2(wide * 0.42, high * 0.66), Vector2(wide * 0.36, high * 0.69), Vector2(wide * 0.12, high * 0.96), Vector2(0, high)]),
		PackedColorArray([Color("#7a4f2e"), Color("#7a4f2e"), Color("#b08050"), Color("#b08050"), snow, snow, snow]), Basis.IDENTITY, 7)


static func _wing(p: MeshPainter, at: Vector3, size: float, low: Color, high: Color) -> void:
	for i in 4:
		var turn := 0.95 - i * 0.36
		var long := (0.24 - i * 0.03) * size
		p.ball(at + Vector3(cos(turn), sin(turn), 0) * long + Vector3(0, 0, -0.012 * i), Vector3(long, 0.062 * size, 0.035 * size), low, high, Basis(Vector3.BACK, turn), 16)
	p.ball(at, Vector3(0.075, 0.07, 0.05) * size, low, high)


static func _gem(p: MeshPainter, at: Vector3, wide: float, high: float, low: Color, light: Color) -> void:
	p.lathe(at, PackedVector2Array([Vector2(0, -high), Vector2(wide, high * 0.3), Vector2(wide * 0.62, high * 0.75), Vector2(0, high * 0.8)]),
		PackedColorArray([low, low.lerp(light, 0.45), light, WHITE]), Basis(Vector3.UP, 0.4), 6)


static func _star(p: MeshPainter, at: Vector3, size: float, low: Color, high: Color) -> void:
	p.ball(at, Vector3(size, size, size * 0.3), low, high, Basis.IDENTITY, 40, func(v: Vector3) -> Vector3:
		var a := atan2(v.x, v.y)
		var reach := 0.72 + 0.28 * cos(a * 5.0)
		return Vector3(v.x * reach, v.y * reach, v.z))


static func _skull(p: MeshPainter, low: Color, high: Color) -> void:
	p.ball(Vector3(0, 0.04, 0), Vector3(0.2, 0.18, 0.16), low, high)
	p.ball(Vector3(0, -0.12, 0.03), Vector3(0.12, 0.09, 0.11), low, high, Basis.IDENTITY, 18, _boxy)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.085, 0.02, 0.13), Vector3(0.055, 0.06, 0.04), DARK, DARK)
	p.ball(Vector3(0, -0.055, 0.155), Vector3(0.022, 0.03, 0.02), DARK, DARK, Basis.IDENTITY, 8)
	for i in 3:
		p.ball(Vector3((i - 1) * 0.055, -0.16, 0.135), Vector3(0.008, 0.04, 0.01), DARK, DARK, Basis.IDENTITY, 6)


static func _feather(p: MeshPainter, at: Vector3, long: float, lean: float, low: Color, high: Color) -> void:
	var turn := Basis(Vector3.BACK, lean)
	p.ball(at + turn * Vector3(0, long * 0.58, 0), Vector3(long * 0.17, long * 0.44, 0.022), low, high, turn, 26, func(v: Vector3) -> Vector3: return Vector3(v.x * (1.0 - 0.25 * v.y) + 0.25 * v.y * v.y, v.y, v.z))
	p.tube(PackedVector3Array([at, at + turn * Vector3(0, long * 0.45, 0.015), at + turn * Vector3(long * 0.03, long * 0.9, 0.02)]), PackedFloat32Array([0.013, 0.014, 0.004]), WHITE, WHITE, 8)


static func _cloud(p: MeshPainter, at: Vector3, size: float, low: Color, high: Color) -> void:
	p.ball(at, Vector3(1.0, 0.8, 0.8) * size, low, high)
	p.ball(at + Vector3(size * 0.95, -size * 0.2, 0), Vector3(0.7, 0.55, 0.6) * size, low, high)
	p.ball(at + Vector3(-size * 0.95, -size * 0.2, 0), Vector3(0.7, 0.55, 0.6) * size, low, high)


static func _swirl(p: MeshPainter, at: Vector3, size: float, thick: float, low: Color, high: Color) -> void:
	var points := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for i in 34:
		var t := i / 33.0
		var a := t * TAU * 1.6 - 1.4
		points.append(at + Vector3(cos(a), sin(a), 0) * size * (1.0 - t * 0.85))
		sizes.append(thick * minf(1.0, t * 6.0 + 0.1))
	p.tube(points, sizes, low, high, 10)


static func _scroll(p: MeshPainter, low: Color, high: Color) -> void:
	p.ball(Vector3.ZERO, Vector3(0.19, 0.17, 0.02), low, high, Basis.IDENTITY, 24, _boxy)
	for side: float in [-1.0, 1.0]:
		p.tube(PackedVector3Array([Vector3(-0.23, side * 0.17, 0), Vector3(-0.22, side * 0.17, 0), Vector3(0.22, side * 0.17, 0), Vector3(0.23, side * 0.17, 0)]), PackedFloat32Array([0.004, 0.045, 0.045, 0.004]), RED, RED_LIGHT, 12)


static func _bolt(p: MeshPainter, at: Vector3, size: float) -> void:
	var outline: Array[Vector2] = [Vector2(0.12, 0.8), Vector2(-0.42, -0.1), Vector2(-0.05, -0.1), Vector2(-0.2, -0.85), Vector2(0.42, 0.14), Vector2(0.06, 0.14), Vector2(0.45, 0.8), Vector2(0.12, 0.8)]
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for layer: Vector2 in [Vector2(0.0, 0.06), Vector2(1.0, 0.05), Vector2(1.0, -0.05), Vector2(0.0, -0.06)]:
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for i in range(outline.size() - 1, -1, -1):
			var spot := outline[i] * layer.x + Vector2(0.02, 0.0) * (1.0 - layer.x)
			row.append(at + Vector3(spot.x * size, spot.y * size, layer.y))
			tints.append(Color("#ffb300").lerp(Color("#fff27a"), clampf(spot.y * 0.6 + 0.5, 0.0, 1.0)))
		rows.append(row)
		colors.append(tints)
	p.sheet(rows, colors)
