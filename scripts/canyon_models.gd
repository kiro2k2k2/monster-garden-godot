class_name CanyonModels
extends RefCounted
## Red rocks and desert plants of Canyon Island. All of them stand on the ground at zero.

const CACTUS_DARK := Color("#2f7d4f")
const CACTUS_LIGHT := Color("#8fcf6a")
const BLOSSOM := Color("#ff5f8f")
const BLOSSOM_LIGHT := Color("#ffc4d4")
const BONE := Color("#d8c8b0")
const BONE_LIGHT := Color("#fffaf0")


## A tall cactus with two arms.
static func saguaro() -> MeshPainter:
	var p := MeshPainter.new()
	_ribbed(p, [Vector3(0, -0.1, 0), Vector3(0, 0.5, 0), Vector3(0, 1.4, 0), Vector3(0, 2.3, 0), Vector3(0, 2.6, 0), Vector3(0, 2.75, 0)], [0.27, 0.32, 0.34, 0.3, 0.2, 0.02])
	_ribbed(p, [Vector3(0.2, 0.95, 0), Vector3(0.6, 0.98, 0), Vector3(0.82, 1.15, 0), Vector3(0.86, 1.5, 0), Vector3(0.86, 1.95, 0), Vector3(0.86, 2.08, 0)], [0.17, 0.18, 0.2, 0.2, 0.15, 0.02])
	_ribbed(p, [Vector3(-0.2, 1.35, 0), Vector3(-0.52, 1.38, 0.03), Vector3(-0.72, 1.52, 0.04), Vector3(-0.75, 1.8, 0.04), Vector3(-0.75, 2.1, 0.04), Vector3(-0.75, 2.2, 0.04)], [0.15, 0.16, 0.18, 0.17, 0.13, 0.02])
	for top: Vector3 in [Vector3(0, 2.75, 0), Vector3(0.86, 2.08, 0), Vector3(-0.75, 2.2, 0.04)]:
		_blossom(p, top, 0.13)
	return p


## A round cactus with a crown of flowers.
static func barrel() -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3(0, 0.3, 0), Vector3(0.42, 0.4, 0.42), CACTUS_DARK, CACTUS_LIGHT, Basis.IDENTITY, 24, func(v: Vector3) -> Vector3:
		var rib := 1.0 + 0.09 * cos(atan2(v.z, v.x) * 8.0) * (1.0 - absf(v.y))
		return Vector3(v.x * rib, v.y, v.z * rib))
	for i in 5:
		_blossom(p, Vector3(cos(TAU * i / 5) * 0.17, 0.66, sin(TAU * i / 5) * 0.17), 0.08)
	return p


## A cactus made of flat round leaves, with red fruits.
static func prickly_pear() -> MeshPainter:
	var p := MeshPainter.new()
	for leaf: Array in [[Vector3(0, 0.35, 0), 0.0, 0.4], [Vector3(0.36, 0.86, 0.03), -0.55, 0.32], [Vector3(-0.32, 0.9, -0.03), 0.5, 0.34], [Vector3(0.62, 1.27, 0.05), -0.4, 0.22], [Vector3(-0.16, 1.4, 0.02), -0.25, 0.24], [Vector3(-0.66, 1.24, -0.05), 0.8, 0.2]]:
		var turn := Basis(Vector3.BACK, leaf[1])
		var size: float = leaf[2]
		p.ball(leaf[0], Vector3(size * 0.82, size, size * 0.3), CACTUS_DARK, CACTUS_LIGHT, turn, 14)
		if size < 0.33:
			for side: float in [-0.4, 0.4]:
				p.ball(leaf[0] + turn * Vector3(sin(side) * size * 0.82, cos(side) * size, 0), Vector3(0.07, 0.1, 0.07), Color("#d8305a"), Color("#ff8aa0"), turn, 6)
	return p


static func _blossom(p: MeshPainter, at: Vector3, size: float) -> void:
	p.ball(at + Vector3(0, size * 0.1, 0), Vector3(1.3, 0.4, 1.3) * size, BLOSSOM, BLOSSOM_LIGHT, Basis.IDENTITY, 10, func(v: Vector3) -> Vector3:
		var leaf := 0.75 + 0.3 * cos(atan2(v.z, v.x) * 5.0)
		return Vector3(v.x * leaf, v.y, v.z * leaf))
	p.ball(at + Vector3(0, size * 0.45, 0), Vector3.ONE * size * 0.4, Color("#ffc83a"), Color("#fff0a0"), Basis.IDENTITY, 6)


## Like a tube, but with ribs along it.
static func _ribbed(p: MeshPainter, path: Array, radii: Array) -> void:
	const AROUND := 16
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for i in path.size():
		var along: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.BACK).normalized()
		var other := along.cross(side)
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for s in AROUND + 1:
			var a := TAU * s / AROUND
			var rib := cos(a * 8.0)
			row.append(path[i] + (side * cos(a) + other * sin(a)) * radii[i] * (1.0 + 0.08 * rib))
			tints.append(CACTUS_DARK.lerp(CACTUS_LIGHT, clampf(0.25 + 0.3 * rib + 0.16 * path[i].y, 0.0, 1.0)))
		rows.append(row)
		colors.append(tints)
	p.sheet(rows, colors)


## The skull of a cow lies in the sand.
static func skull() -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3(0, 0.2, 0), Vector3(0.24, 0.2, 0.22), BONE, BONE_LIGHT, Basis.IDENTITY, 14)
	p.ball(Vector3(0, 0.13, 0.27), Vector3(0.14, 0.13, 0.25), BONE, BONE_LIGHT, Basis.IDENTITY, 12)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.13, 0.25, 0.15), Vector3(0.065, 0.075, 0.06), Color("#4a2a30"), Color("#4a2a30"), Basis.IDENTITY, 9)
		p.ball(Vector3(side * 0.05, 0.16, 0.49), Vector3(0.03, 0.04, 0.03), Color("#4a2a30"), Color("#4a2a30"), Basis.IDENTITY, 7)
		p.tube(PackedVector3Array([Vector3(side * 0.18, 0.28, -0.04), Vector3(side * 0.42, 0.32, -0.06), Vector3(side * 0.55, 0.48, -0.03), Vector3(side * 0.54, 0.64, 0.03)]), PackedFloat32Array([0.075, 0.06, 0.04, 0.006]), BONE, BONE_LIGHT, 8)
	return p


## Its middle is at zero, about 0.5 wide.
static func tumbleweed() -> MeshPainter:
	var p := MeshPainter.new()
	for i in 9:
		var turn := Basis(Vector3(sin(i * 2.3), cos(i * 1.7), sin(i * 0.9 + 1.0)).normalized(), i * 1.3)
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 13:
			var a := TAU * k / 12.0
			path.append(turn * Vector3(cos(a), 0.18 * sin(a * 3.0 + i), sin(a)) * (0.5 - 0.02 * (i % 4)))
			radii.append(0.028)
		p.tube(path, radii, Color("#a87a3a"), Color("#e8c47a"), 5)
	return p


## A pillar of layered stone with a heavy block on top.
static func hoodoo() -> MeshPainter:
	var p := MeshPainter.new()
	for pillar: Vector3 in [Vector3(0, 0, 1.0), Vector3(0.85, 0.3, 0.62)]:
		var size := pillar.z
		var rows: Array[PackedVector3Array] = []
		var colors: Array[PackedColorArray] = []
		var outline := [[0.62, -0.1], [0.5, 0.35], [0.4, 0.4], [0.36, 0.8], [0.46, 0.85], [0.44, 1.15], [0.31, 1.2], [0.29, 1.65], [0.38, 1.7], [0.35, 1.95], [0.24, 2.0], [0.24, 2.2], [0.56, 2.28], [0.6, 2.5], [0.46, 2.72], [0.02, 2.78]]
		for r in outline.size():
			var row := PackedVector3Array()
			var tints := PackedColorArray()
			for s in 15:
				var a := TAU * s / 14.0
				var out: float = outline[r][0] * (1.0 + 0.08 * sin(a * 3.0 + pillar.x * 5.0) + 0.05 * sin(a * 5.0 + r * 0.7))
				row.append(Vector3(pillar.x + cos(a) * out * size, outline[r][1] * size, pillar.y + sin(a) * out * size))
				tints.append(stone([0, 1, 3, 2, 5, 4][(r / 2) % 6]))
			rows.append(row)
			colors.append(tints)
		p.sheet(rows, colors)
	return p


## A natural bridge, about 6 wide and 3 high.
static func arch() -> MeshPainter:
	var p := MeshPainter.new()
	const STEPS := 30
	const AROUND := 18
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for i in STEPS + 1:
		var t := float(i) / STEPS
		var a := lerpf(-0.12, PI + 0.12, t)
		# Wider and flatter than a circle, with a heavy foot on both sides.
		var round_x := -signf(cos(a)) * pow(absf(cos(a)), 0.7)
		var round_y := signf(sin(a)) * pow(absf(sin(a)), 0.75)
		var middle := Vector3(round_x * 2.1, round_y * 2.5 - 0.1, 0)
		var out := Vector3(-cos(a) / 2.1, sin(a) / 2.5, 0).normalized()
		var thick := lerpf(0.8, 0.4, sin(clampf(a, 0.0, PI))) * (1.0 + 0.07 * sin(i * 1.1) + (0.12 if t > 0.55 and t < 0.7 else 0.0))
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for s in AROUND + 1:
			var b := TAU * s / AROUND
			# Nearly a square with round corners.
			var corner := 1.0 / pow(pow(absf(cos(b)), 4.0) + pow(absf(sin(b)), 4.0), 0.25)
			var at := middle + (out * cos(b) + Vector3.BACK * sin(b) * 1.15) * thick * corner * (0.96 + 0.05 * sin(b * 3.0 + i * 0.6))
			row.append(at)
			tints.append(stone(posmod(floori(at.y * 2.3 + 0.2 * sin(at.x * 2.0)), 6)))
		rows.append(row)
		colors.append(tints)
	return p.sheet(rows, colors)


## The colours of the canyon walls. They are paler here, because the rocks stand in front of them.
static func stone(layer: int) -> Color:
	return LandTheme.LAYERS[layer].lerp(Color("#f8d8b4"), 0.42)


## A table mountain: a slope of rubble, two steep walls with ridges and a flat top.
static func butte(p: MeshPainter, at: Vector3, wide: float, high: float, long := 1.0, seed := 0.0) -> MeshPainter:
	const AROUND := 40
	# From and to: half width and height, then the layer. Every layer has its own two rows, so the edges stay sharp.
	var bands := [
		[1.42, -0.05, 1.14, 0.18, 1], [1.14, 0.18, 1.02, 0.28, 3], [0.98, 0.28, 0.97, 0.40, 0], [0.97, 0.40, 0.95, 0.47, 4], [0.95, 0.47, 0.94, 0.60, 1],
		[0.88, 0.61, 0.87, 0.66, 5], [0.86, 0.66, 0.84, 0.80, 3], [0.84, 0.80, 0.83, 0.86, 2], [0.80, 0.87, 0.78, 0.96, 1], [0.78, 0.96, 0.72, 1.0, 5], [0.72, 1.0, 0.02, 1.01, 4]]
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for band: Array in bands:
		for end in 2:
			var row := PackedVector3Array()
			var tints := PackedColorArray()
			for s in AROUND + 1:
				var a := TAU * s / AROUND
				var out: float = band[end * 2]
				var up: float = band[end * 2 + 1]
				out *= 1.0 + 0.06 * sin(a * 3.0 + seed) + (0.05 * sin(a * 9.0 + seed * 2.0) + 0.035 * sin(a * 16.0 + seed)) * smoothstep(0.0, 0.3, up)
				row.append(at + Vector3(cos(a) * out * wide, up * high, sin(a) * out * wide * long))
				tints.append(stone(band[4]))
			rows.append(row)
			colors.append(tints)
	return p.sheet(rows, colors)


## Mountains behind the boss: a big one, a smaller one with a thumb and thin towers. "size" is the half width.
static func monument(size: float) -> MeshPainter:
	var p := MeshPainter.new()
	butte(p, Vector3(0, 0, -0.1) * size, size * 0.42, size * 0.78, 0.7, 1.0)
	butte(p, Vector3(-0.82, 0, 0.0) * size, size * 0.24, size * 0.56, 1.0, 2.6)
	butte(p, Vector3(-0.5, 0, 0.12) * size, size * 0.09, size * 0.42, 1.0, 0.4)
	butte(p, Vector3(0.72, 0, 0.02) * size, size * 0.17, size * 0.64, 1.0, 4.1)
	butte(p, Vector3(1.0, 0, 0.16) * size, size * 0.1, size * 0.42, 1.0, 5.3)
	return p
