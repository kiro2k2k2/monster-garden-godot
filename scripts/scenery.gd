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
static func palm_trunk() -> MeshPainter:
	var trunk := MeshPainter.new()
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		points.append(Vector3(1.0 * t * t, 3.1 * t, 0))
		radii.append(lerpf(0.27, 0.15, t) * (1.12 if i % 2 == 0 else 0.92))
	trunk.tube(points, radii, WOOD_DARK, Color(0.85, 0.62, 0.40), 10)
	return trunk


static func palm_leaves() -> MeshPainter:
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


func _add_water(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, index: PackedInt32Array, foam: float) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material.set_shader_parameter("foam_width", foam)
	var node := _add_surface(verts, norms, cols, index, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _add_many(mesh: Mesh, places: Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	add_child(node)
	return node


func _prop(prop: String) -> MeshPainter:
	var p := MeshPainter.new()
	match prop:
		"slab":
			p.ball(Vector3.ZERO, Vector3(0.36, 0.07, 0.29), STONE_DARK, STONE_LIGHT, Basis.IDENTITY, 12)
		"fence":
			for z: float in [-0.55, 0.55]:
				p.tube(PackedVector3Array([Vector3(0, -0.1, z), Vector3(0, 0.5, z), Vector3(0, 0.58, z)]), PackedFloat32Array([0.09, 0.09, 0.02]), WOOD_DARK, WOOD_LIGHT, 8)
			for y: float in [0.2, 0.4]:
				p.tube(PackedVector3Array([Vector3(0, y, -0.75), Vector3(0, y + 0.03, 0.75)]), PackedFloat32Array([0.05, 0.045]), WOOD_LIGHT, WOOD_LIGHT.lightened(0.2), 6)
		"coin":
			p.ball(Vector3(0, 0.03, 0), Vector3(0.2, 0.045, 0.2), MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 14)
			p.ball(Vector3(0.2, 0.02, 0.17), Vector3(0.16, 0.04, 0.16), MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 12)
		"crystal":
			for part: Vector3 in [Vector3(0, 0, 0.75), Vector3(0.2, 0.1, 0.45), Vector3(-0.17, 0.12, 0.38)]:
				MapModels._gem(p, Vector3(part.x, part.z * 0.45, part.y), part.z * 0.24, part.z * 0.55, Color("#1f8f9b"), Color("#8ff5ea"))
		"lantern":
			p.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.95, 0)]), PackedFloat32Array([0.07, 0.05]), WOOD_DARK, WOOD_LIGHT, 8)
			p.ball(Vector3(0, 1.08, 0), Vector3(0.17, 0.19, 0.17), Color("#ffc84a"), Color("#fff6c0"), Basis.IDENTITY, 12)
			p.ball(Vector3(0, 1.27, 0), Vector3(0.2, 0.06, 0.2), Color("#2f8a55"), Color("#6fd08a"), Basis.IDENTITY, 12)
		"torch":
			p.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.95, 0), Vector3(0, 1.0, 0)]), PackedFloat32Array([0.09, 0.12, 0.16]), Color("#3a2850"), Color("#6a4a8a"), 8)
			for flame: Array in [[0.17, 0.34, Color("#ff4a1a"), Color("#ff9a2a")], [0.1, 0.2, Color("#ffc83a"), Color("#fff6a0")]]:
				p.ball(Vector3(0, 1.0 + flame[1] * 0.8, 0.09 if flame[0] < 0.15 else 0.0), Vector3(flame[0], flame[1], flame[0]), flame[2], flame[3], Basis.IDENTITY, 12, func(v: Vector3) -> Vector3:
					var slim := 1.0 - 0.75 * maxf(v.y, 0.0)
					return Vector3(v.x * slim, v.y, v.z * slim))
		"spike":
			for part: Vector3 in [Vector3(0, 0, 0.6), Vector3(0.18, 0.2, 0.38)]:
				p.lathe(Vector3(part.x, 0, part.y), PackedVector2Array([Vector2(0.17, 0), Vector2(0.09, part.z * 0.5), Vector2(0, part.z)]), PackedColorArray([Color("#3a2850"), Color("#5a4080"), Color("#c8b0f0")]), Basis.IDENTITY, 7)
	return p


## A flag with the symbol of a stop or a terrain, see MapStop.
func _flag(kind: String) -> Node3D:
	var flag := Node3D.new()
	var color := MapStop.color_of(kind)
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([Vector3(-0.52, -0.1, 0), Vector3(-0.52, 2.45, 0)]), PackedFloat32Array([0.07, 0.055]), WOOD_DARK, WOOD_LIGHT, 8)
	p.ball(Vector3(-0.52, 2.5, 0), Vector3.ONE * 0.11, MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 10)
	p.ball(Vector3(0.05, 1.78, 0), Vector3(0.6, 0.55, 0.05), color.darkened(0.12), color.lightened(0.12), Basis.IDENTITY, 24, func(v: Vector3) -> Vector3:
		var flat := MapModels._boxy(v)
		return Vector3(flat.x, flat.y + 0.1 * sin(flat.x * 3.0), flat.z + 1.4 * sin(flat.x * 3.0)))
	p.add_to(flag)
	var picture := MapStop.picture(kind, 0.78)
	picture.position = Vector3(0.07, 1.78, 0.16)
	flag.add_child(picture)
	return flag
