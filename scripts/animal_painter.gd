@tool
class_name AnimalPainter
extends MeshPainter
## Shapes that many animal parts share: feathers, claws, fur, horns and wing skin.

const DARK := Color(0.15, 0.08, 0.24)


## A flat, rounded feather that starts at "from". "face" is the side you look at.
func feather(from: Vector3, way: Vector3, long: float, wide: float, from_color: Color, tip: Color, face := Vector3.BACK) -> void:
	var y := way.normalized()
	var x := y.cross(face).normalized()
	var turn := Basis(x, y, x.cross(y))
	ball(from + y * long * 0.5, Vector3(wide, long * 0.5, 0.022), from_color, tip, turn, 12,
		func(v: Vector3) -> Vector3: return Vector3(v.x * (0.8 + 0.25 * v.y), v.y, v.z))


## A ring of small fluffy balls.
func cuff(at: Vector3, radius: float, fluff: Color) -> void:
	for i in 8:
		var a := TAU * i / 8
		ball(at + Vector3(cos(a), 0, sin(a)) * radius * 0.82, Vector3.ONE * radius * 0.42, fluff.darkened(0.08), fluff, Basis.IDENTITY, 8)


func claw(from: Vector3, way: Vector3, thick: float, color := DARK) -> void:
	tube(PackedVector3Array([from, from + way * 0.55 + Vector3(0, 0.012, 0), from + way]), PackedFloat32Array([thick, thick * 0.7, 0.003]), color, color.lightened(0.15), 8)


## Three claws or toes side by side.
func claws(middle: Vector3, apart: float, way: Vector3, thick: float, color := DARK) -> void:
	for i in 3:
		claw(middle + Vector3((i - 1) * apart, 0, -0.03 * absf(i - 1.0)), way + Vector3((i - 1) * 0.02, 0, 0), thick, color)


## A pointed tooth that hangs down.
func fang(at: Vector3, size: float) -> void:
	ball(at, Vector3(0.026, 0.05, 0.022) * size, Color.WHITE, Color.WHITE, Basis.IDENTITY, 10,
		func(v: Vector3) -> Vector3: return Vector3(v.x * (0.62 + 0.5 * v.y), v.y, v.z * (0.62 + 0.5 * v.y)))


## A round cone, for example a spike or a tuft of fur.
func spike(from: Vector3, way: Vector3, thick: float, low: Color, high: Color) -> void:
	tube(PackedVector3Array([from, from + way * 0.5, from + way * 0.85, from + way]), PackedFloat32Array([thick, thick * 0.62, thick * 0.25, 0.003]), low, high, 9)


## A smooth tube through a few points that gets thinner, for horns and tails.
func curve(points: Array[Vector3], thick: float, thin: float, from: Color, to: Color, detail := 12) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	var parts := points.size() - 1
	for i in parts * 6 + 1:
		var t := i / 6.0
		var k := mini(int(t), parts - 1)
		var before := points[maxi(k - 1, 0)]
		var after := points[mini(k + 2, parts)]
		path.append(points[k].cubic_interpolate(points[k + 1], before, after, t - k))
		radii.append(lerpf(thick, thin, t / parts))
	tube(path, radii, from, to, detail)


## A line on a round body, from one direction to another.
func stripe(center: Vector3, size: Vector3, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		path.append(center + from.normalized().slerp(to.normalized(), t) * size)
		radii.append(thick * sqrt(maxf(0.0, 1.0 - pow(2.0 * t - 1.0, 4))) + 0.002)
	tube(path, radii, color, color, 8)


## A flat spot on a round body.
func spot(center: Vector3, size: Vector3, way: Vector3, radius: float, color: Color) -> void:
	way = way.normalized()
	ball(center + way * size, Vector3(radius, 0.014, radius), color, color, Basis(Quaternion(Vector3.UP, (way / size).normalized())), 12)


## Thin skin between two edges. Both edges get t from 0 to 1.
func skin(top: Callable, bottom: Callable, high: Color, low: Color, detail := 24) -> void:
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for i in detail + 1:
		var a: Vector3 = top.call(i / float(detail))
		var b: Vector3 = bottom.call(i / float(detail))
		var row := PackedVector3Array()
		var row_colors := PackedColorArray()
		for k in 13:
			var around := TAU * k / 12
			var down := 0.5 - 0.5 * cos(around)
			row.append(a.lerp(b, down) + Vector3(0, 0, 0.016 * sin(around)))
			row_colors.append(high.lerp(low, down))
		rows.append(row)
		colors.append(row_colors)
	sheet(rows, colors)


## Animal ear with a coloured inside. "pointed" goes from 0 (round) to 1.
func ear(high: float, wide: float, pointed: float, outside: Color, outside_light: Color, inside: Color) -> void:
	var shape := func(v: Vector3) -> Vector3:
		return Vector3(v.x * (1.0 - pointed * (0.42 * v.y + 0.30)) if pointed > 0.0 else v.x, v.y, v.z)
	ball(Vector3(0, high * 0.42, 0), Vector3(wide * (1.0 + 0.35 * pointed), high * 0.58, 0.07), outside, outside_light, Basis.IDENTITY, 18, shape)
	ball(Vector3(0, high * 0.40, 0.045), Vector3(wide * (1.0 + 0.35 * pointed) * 0.62, high * 0.43, 0.045), inside, inside.lightened(0.2), Basis.IDENTITY, 16, shape)
