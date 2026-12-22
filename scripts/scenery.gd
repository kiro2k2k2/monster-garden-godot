@tool
class_name Scenery
extends Node3D
## Plants, rocks, clouds and helpers that the garden island and the world map share.

const LEAF_DARK := Color(0.20, 0.55, 0.31)
const LEAF_LIGHT := Color(0.56, 0.84, 0.32)
const WOOD_DARK := Color(0.52, 0.33, 0.27)
const WOOD_LIGHT := Color(0.76, 0.52, 0.35)
const STONE_DARK := Color(0.50, 0.50, 0.63)
const STONE_LIGHT := Color(0.80, 0.80, 0.85)
const APPLE_RED := Color("#e8445a")
const PETALS: Array[Color] = [Color(1, 0.55, 0.70), Color(1, 0.86, 0.38), Color(0.98, 0.96, 1.0), Color(0.62, 0.55, 1.0)]

## Things a monster can't walk through: x, z and radius.
var obstacles: Array[Vector3] = []

var _random := RandomNumberGenerator.new()


## Every land has its own shape.
func height_at(_x: float, _z: float) -> float:
	return 0.0


func ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


func _add_surface(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray,
		index: PackedInt32Array, material: Material) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	return node


## A tree stands on the ground at zero, its crown is 2.95 higher.
func _tree_trunk() -> MeshPainter:
	var trunk := MeshPainter.new()
	trunk.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.02, 0.25, 0), Vector3(0.1, 0.9, 0.02), Vector3(0.02, 1.6, 0), Vector3(0, 2.3, 0)]),
		PackedFloat32Array([0.52, 0.36, 0.27, 0.27, 0.3]), WOOD_DARK, WOOD_LIGHT, 12)
	for i in 4:
		var a := TAU * i / 4 + 0.5
		trunk.tube(PackedVector3Array([Vector3(cos(a) * 0.2, 0.32, sin(a) * 0.2), Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5), Vector3(cos(a) * 0.8, 0.0, sin(a) * 0.8)]),
			PackedFloat32Array([0.2, 0.15, 0.05]), WOOD_DARK, WOOD_DARK, 8)
	return trunk


## "rough" trees have fewer triangles, for places with many trees.
func _tree_crown(low: Color, high: Color, apples: int, rough := false) -> MeshPainter:
	var crown := MeshPainter.new()
	var detail := 11 if rough else 18
	var lumps := func(p: Vector3) -> Vector3:
		return p * (1.0 + 0.055 * sin(p.x * 6.0 + 1.0) * sin(p.y * 5.0) + 0.045 * sin(p.z * 7.0 + p.x * 3.0))
	crown.ball(Vector3(0, 0, 0), Vector3(1.35, 1.12, 1.35), low, high, Basis.IDENTITY, detail + 6, lumps)
	for i in 5:
		var a := TAU * i / 5 + 0.3
		var r := 0.72 + 0.1 * (i % 2)
		crown.ball(Vector3(cos(a) * 1.05, -0.3 + 0.18 * (i % 3), sin(a) * 1.05), Vector3(r, r * 0.86, r), low, high, Basis.IDENTITY, detail, lumps)
	crown.ball(Vector3(0.25, 0.85, 0.1), Vector3(0.85, 0.72, 0.85), low.lerp(high, 0.35), high, Basis.IDENTITY, detail, lumps)
	for i in apples:
		var a := TAU * i / apples + 0.2
		var up := -0.35 + 0.42 * (i % 3)
		var out := 1.6 - 0.35 * maxf(up, 0.0)
		crown.ball(Vector3(cos(a) * out, up, sin(a) * out), Vector3(0.19, 0.18, 0.19), APPLE_RED.darkened(0.15), APPLE_RED.lightened(0.15), Basis.IDENTITY, 6 if rough else 10)
	return crown


## A palm bends to the side: its leaves are at (1, 3.1, 0).
func _palm_trunk() -> MeshPainter:
	var trunk := MeshPainter.new()
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		points.append(Vector3(1.0 * t * t, 3.1 * t, 0))
		radii.append(lerpf(0.27, 0.15, t) * (1.12 if i % 2 == 0 else 0.92))
	trunk.tube(points, radii, WOOD_DARK, Color(0.85, 0.62, 0.40), 10)
	return trunk


func _palm_leaves() -> MeshPainter:
	var leaves := MeshPainter.new()
	for i in 7:
		var turn := Basis(Vector3.UP, TAU * i / 7)
		var droop := 0.75 + 0.25 * (i % 2)
		leaves.ball(Vector3.ZERO, Vector3.ONE, LEAF_DARK, LEAF_LIGHT, turn, 14, func(p: Vector3) -> Vector3:
			var t := (p.x + 1.0) * 0.5
			return Vector3(t * 1.75, p.y * 0.07 + 0.42 * sin(t * 2.2) - droop * t * t - absf(p.z) * 0.14, p.z * 0.33))
	for i in 3:
		leaves.ball(Vector3(cos(i * 2.1) * 0.2, -0.12, sin(i * 2.1) * 0.2), Vector3(0.16, 0.17, 0.16), WOOD_DARK, WOOD_LIGHT, Basis.IDENTITY, 10)
	return leaves


func _rock(painter: MeshPainter, at: Vector3, size: float) -> void:
	var o := _random.randf() * 9.0
	painter.ball(at, Vector3(size, size * 0.72, size * 0.85), STONE_DARK, STONE_LIGHT, Basis.IDENTITY, 14,
		func(p: Vector3) -> Vector3: return p * (1.0 + 0.13 * sin(p.x * 3.1 + o) * cos(p.z * 2.7 + o) + 0.07 * sin(p.y * 5.0 + o)))


func _tuft() -> MeshPainter:
	var tuft := MeshPainter.new()
	for i in 5:
		var a := TAU * i / 5
		var lean := Vector3(cos(a), 0, sin(a))
		tuft.tube(PackedVector3Array([lean * 0.03, lean * 0.08 + Vector3(0, 0.14, 0), lean * 0.17 + Vector3(0, 0.26, 0)]),
			PackedFloat32Array([0.035, 0.03, 0.002]), Color(0.27, 0.62, 0.30), Color(0.66, 0.90, 0.40), 5)
	return tuft


func _flower(petals: Color) -> MeshPainter:
	var flower := MeshPainter.new()
	flower.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, 0.13, 0), Vector3(0, 0.27, 0)]), PackedFloat32Array([0.018, 0.016, 0.016]), Color(0.27, 0.62, 0.30), Color(0.4, 0.75, 0.35), 5)
	for i in 5:
		var a := TAU * i / 5
		flower.ball(Vector3(cos(a) * 0.075, 0.28, sin(a) * 0.075), Vector3(0.07, 0.03, 0.055), petals.darkened(0.12), petals.lightened(0.15), Basis(Vector3.UP, -a), 8)
	flower.ball(Vector3(0, 0.3, 0), Vector3(0.045, 0.035, 0.045), Color(1, 0.75, 0.25) if petals.b > 0.5 else Color(0.95, 0.5, 0.3), Color(0, 0, 0, 0), Basis.IDENTITY, 8)
	return flower


func _cloud(size: float) -> MeshPainter:
	var cloud := MeshPainter.new()
	var low := Color(0.80, 0.88, 0.98)
	cloud.ball(Vector3.ZERO, Vector3(1.5, 0.85, 1.0) * size, low, Color.WHITE)
	cloud.ball(Vector3(1.3, -0.2, 0.1) * size, Vector3(0.95, 0.6, 0.8) * size, low, Color.WHITE)
	cloud.ball(Vector3(-1.35, -0.22, 0) * size, Vector3(0.9, 0.55, 0.75) * size, low, Color.WHITE)
	cloud.ball(Vector3(0.5, 0.45, 0) * size, Vector3(0.8, 0.65, 0.75) * size, low, Color.WHITE)
	return cloud
