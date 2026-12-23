class_name MoonModels
extends RefCounted
## Things on Moon Island. All of them stand on the ground at zero.

const DARK := Color("#4a4c78")
const LIGHT := Color("#a4a8d8")
const CYAN := [Color("#3f8fe0"), Color("#b8f4ff")]
const VIOLET := [Color("#7a4ad8"), Color("#e0c4ff")]


## Tall crystals that glow, use glow().
static func crystals(colors: Array) -> MeshPainter:
	var p := MeshPainter.new()
	for stone: Array in [[Vector3(0, 0, 0), 1.9, 0.0, 0.0], [Vector3(0.42, 0, 0.1), 1.25, -0.35, 0.1], [Vector3(-0.4, 0, 0.12), 1.4, 0.3, 0.15], [Vector3(0.1, 0, 0.42), 0.8, -0.1, 0.45], [Vector3(-0.15, 0, -0.4), 1.0, 0.15, -0.35]]:
		var high: float = stone[1]
		var turn := Basis(Vector3.BACK, stone[2]) * Basis(Vector3.RIGHT, stone[3])
		p.lathe(stone[0], PackedVector2Array([Vector2(0.13, -0.15), Vector2(0.22, high * 0.25), Vector2(0.2, high * 0.75), Vector2(0, high)]),
			PackedColorArray([colors[0], colors[0].lerp(colors[1], 0.35), colors[1], Color.WHITE]), turn, 6)
	return p


static func glow() -> ShaderMaterial:
	return MeshPainter.toon(true, 0.0, 0.45, 0.0)


## A bent stalk with a shining star at its tip.
static func star_plant() -> MeshPainter:
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.05, 0.8, 0), Vector3(-0.1, 1.7, 0), Vector3(0.15, 2.4, 0), Vector3(0.6, 2.65, 0), Vector3(0.9, 2.4, 0)]), PackedFloat32Array([0.2, 0.14, 0.11, 0.09, 0.07, 0.04]), DARK, LIGHT, 9)
	for i in 4:
		var turn := Basis(Vector3.UP, TAU * i / 4.0 + 0.4)
		p.ball(turn * Vector3(0.42, 0.14, 0), Vector3(0.42, 0.06, 0.17), Color("#3a5ac0"), Color("#8fb8ff"), turn * Basis(Vector3.BACK, 0.35), 9)
	MapModels._star(p, Vector3(0.92, 2.1, 0), 0.36, Color("#ffc83a"), Color("#fff8c0"))
	return p


## A flag that somebody left here.
static func flag() -> MeshPainter:
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 2.0, 0)]), PackedFloat32Array([0.05, 0.045]), Color("#c8cce0"), Color.WHITE, 8)
	p.ball(Vector3(0, 2.05, 0), Vector3.ONE * 0.09, MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 8)
	p.ball(Vector3(0.52, 1.6, 0), Vector3(0.5, 0.34, 0.04), Color("#ff5f8f"), Color("#ff9ab8"), Basis.IDENTITY, 20, func(v: Vector3) -> Vector3:
		var flat := MapModels._boxy(v)
		return Vector3(flat.x, flat.y + 0.12 * sin(flat.x * 3.0), flat.z + sin(flat.x * 3.0)))
	MapModels._star(p, Vector3(0.52, 1.6, 0.1), 0.2, Color("#ffd23a"), Color("#fff3a0"))
	return p


## A round little rocket with three fins and a window.
static func rocket() -> MeshPainter:
	var p := MeshPainter.new()
	var white := Color("#e4e8f8")
	var red := Color("#e83a4a")
	p.lathe(Vector3(0, 0.55, 0), PackedVector2Array([Vector2(0.38, 0), Vector2(0.62, 0.25), Vector2(0.78, 1.0), Vector2(0.7, 1.8), Vector2(0.62, 2.05), Vector2(0.6, 2.08), Vector2(0.38, 2.6), Vector2(0, 3.0)]),
		PackedColorArray([Color("#a8b0cc"), white, white, Color.WHITE, Color.WHITE, red, red.lightened(0.15), red.lightened(0.3)]), Basis.IDENTITY, 20)
	p.lathe(Vector3(0, 0.2, 0), PackedVector2Array([Vector2(0.42, 0), Vector2(0.3, 0.4)]), PackedColorArray([Color("#4a4c60"), Color("#7a7e98")]), Basis.IDENTITY, 14)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0 + PI / 6.0)
		p.ball(turn * Vector3(0.88, 0.6, 0), Vector3(0.42, 0.72, 0.09), red, red.lightened(0.25), turn * Basis(Vector3.BACK, 0.45), 12)
	p.ball(Vector3(0, 1.85, 0.7), Vector3(0.33, 0.33, 0.1), Color("#ffb82a"), Color("#ffe27a"), Basis.IDENTITY, 16)
	p.ball(Vector3(0, 1.85, 0.77), Vector3(0.23, 0.23, 0.08), Color("#3a9ae8"), Color("#b8f0ff"), Basis.IDENTITY, 14)
	return p


## A stone that floats in space, about 1 wide to each side.
static func asteroid(seed: float) -> MeshPainter:
	var p := MeshPainter.new()
	p.ball(Vector3.ZERO, Vector3(1.0, 0.8, 0.9), Color("#5a5c7c"), Color("#b4b6cc"), Basis.IDENTITY, 18, func(v: Vector3) -> Vector3:
		var out := 1.0 + 0.16 * sin(v.x * 3.0 + seed) * cos(v.z * 2.6 + seed) + 0.09 * sin(v.y * 5.0 + seed * 2.0)
		for hole: Vector3 in [Vector3(0.5, 0.6, 0.62), Vector3(-0.7, 0.1, 0.7), Vector3(0.1, -0.5, 0.86), Vector3(-0.3, 0.8, -0.5)]:
			out -= 0.16 * smoothstep(0.45, 0.2, v.distance_to(hole))
		return v * out)
	return p


## The Earth, with a radius of 1. Use glow() without a border.
static func earth() -> MeshPainter:
	const RINGS := 90
	const AROUND := 180
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for r in RINGS + 1:
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for s in AROUND + 1:
			var polar := PI * r / RINGS
			var a := TAU * s / AROUND
			var v := Vector3(sin(polar) * cos(a), cos(polar), sin(polar) * sin(a))
			row.append(v)
			var land := sin(v.x * 3.1 + 1.0) * cos(v.y * 3.7 + v.z * 1.3) + 0.55 * sin(v.z * 5.3 + v.x * 2.0) * sin(v.y * 4.1 + 0.6) + 0.2 * sin(v.x * 11.0) * sin(v.y * 9.0 + v.z * 7.0)
			var cloud := sin(v.y * 9.0 + 1.5 * sin(v.x * 3.0 + v.z * 2.0)) * sin(v.x * 4.0 - v.z * 3.0 + 1.0)
			var color := Color("#3f86cf")
			if land > 0.62:
				color = Color("#c9b98a")
			elif land > 0.3:
				color = Color("#6aa866")
			elif land > 0.16:
				color = Color("#62a6dc")
			if absf(v.y) > 0.9 or cloud > 0.72:
				color = Color("#eef2fa")
			tints.append(color)
		rows.append(row)
		colors.append(tints)
	return MeshPainter.new().sheet(rows, colors)
