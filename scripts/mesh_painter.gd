@tool
class_name MeshPainter
extends RefCounted
## Builds chunky cartoon meshes from soft shapes, with colours painted into the
## vertices. Used for all placeholder models until real .glb models replace them.

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _cols := PackedColorArray()
var _index := PackedInt32Array()


## A stretched ball. "top" gives a second colour towards the upper side.
## "shape" can bend the ball: it gets a point on the unit ball and returns a new one.
func ball(center: Vector3, radius: Vector3, color: Color, top := Color(0, 0, 0, 0),
		turn := Basis.IDENTITY, detail := 18, shape := Callable()) -> MeshPainter:
	var points: Array[PackedVector3Array] = []
	var tops := top if top.a > 0.0 else color
	var rings := maxi(6, detail / 2 + 2)
	var colors: Array[PackedColorArray] = []
	for r in rings + 1:
		var row := PackedVector3Array()
		var row_colors := PackedColorArray()
		var polar := PI * r / rings
		for s in detail + 1:
			var around := TAU * s / detail
			var p := Vector3(sin(polar) * cos(around), cos(polar), sin(polar) * sin(around))
			row_colors.append(color.lerp(tops, smoothstep(-0.7, 0.9, p.y)))
			if shape.is_valid():
				p = shape.call(p)
			row.append(center + turn * (p * radius))
		points.append(row)
		colors.append(row_colors)
	_grid(points, colors)
	return self


## Turns a side outline around the Y axis. Each profile point is (radius, height).
## With more than one entry in "sectors", each part around has its own colours, the
## first one on the left.
func lathe(origin: Vector3, profile: PackedVector2Array, colors: PackedColorArray,
		turn := Basis.IDENTITY, detail := 18, sectors: Array[PackedColorArray] = []) -> MeshPainter:
	var points: Array[PackedVector3Array] = []
	var all_colors: Array[PackedColorArray] = []
	for i in profile.size():
		var row := PackedVector3Array()
		var row_colors := PackedColorArray()
		for s in detail + 1:
			var around := TAU * s / detail
			row.append(origin + turn * Vector3(cos(around) * profile[i].x, profile[i].y, sin(around) * profile[i].x))
			var shown := colors
			if sectors.size() > 1:
				shown = sectors[int(fposmod(around / TAU - 0.5 + 0.5 / sectors.size(), 1.0) * sectors.size()) % sectors.size()]
			row_colors.append(shown[mini(i, shown.size() - 1)])
		points.append(row)
		all_colors.append(row_colors)
	_grid(points, all_colors)
	return self


## A bent tube through the given points. Radii near zero close the ends.
func tube(path: PackedVector3Array, radii: PackedFloat32Array, from: Color, to: Color,
		detail := 10) -> MeshPainter:
	var points: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	var side := Vector3.ZERO
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = along.cross(Vector3.RIGHT if absf(along.x) < 0.8 else Vector3.UP).normalized()
		else:
			side = (side - along * side.dot(along)).normalized()
		var other := along.cross(side)
		var row := PackedVector3Array()
		var row_colors := PackedColorArray()
		for s in detail + 1:
			var around := TAU * s / detail
			row.append(path[i] + (side * cos(around) + other * sin(around)) * radii[i])
			row_colors.append(from.lerp(to, float(i) / (path.size() - 1)))
		points.append(row)
		colors.append(row_colors)
	_grid(points, colors)
	return self


## A free surface. Every row goes once around, so its first and last point are equal.
func sheet(rows: Array[PackedVector3Array], colors: Array[PackedColorArray]) -> MeshPainter:
	_grid(rows, colors)
	return self


func is_empty() -> bool:
	return _verts.is_empty()


func build(material: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _norms
	arrays[Mesh.ARRAY_COLOR] = _cols
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material if material else toon())
	return mesh


## Builds the mesh and puts it in a node under "parent".
func add_to(parent: Node3D, position := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = build(material)
	node.position = position
	parent.add_child(node)
	return node


static var _materials: Dictionary = {}


## Meshes with the same settings share one material, which is faster to draw.
static func toon(outline := true, sway := 0.0, glow := 0.0, paint := 0.09,
		line_width := 0.0026) -> ShaderMaterial:
	var key := "%s %s %s %s %s" % [outline, sway, glow, paint, line_width]
	if _materials.has(key):
		return _materials[key]
	var material := ShaderMaterial.new()
	material.shader = TOON
	material.set_shader_parameter("sway", sway)
	material.set_shader_parameter("glow", glow)
	material.set_shader_parameter("paint_strength", paint)
	if outline:
		var line := ShaderMaterial.new()
		line.shader = OUTLINE
		line.set_shader_parameter("sway", sway)
		line.set_shader_parameter("width", line_width)
		material.next_pass = line
	_materials[key] = material
	return material


## Adds a grid of points as a smooth surface with outward normals.
func _grid(points: Array[PackedVector3Array], colors: Array[PackedColorArray]) -> void:
	var start := _verts.size()
	var rows := points.size()
	var width := points[0].size()
	var middle := Vector3.ZERO
	for row in points:
		for p in row:
			middle += p
	middle /= rows * width

	var normals := PackedVector3Array()
	var outward := 0.0
	for r in rows:
		for c in width:
			# The first and last column are the same place, so wrap around.
			var left := points[r][c - 1 if c > 0 else width - 2]
			var right := points[r][c + 1 if c < width - 1 else 1]
			var up := points[maxi(r - 1, 0)][c]
			var down := points[mini(r + 1, rows - 1)][c]
			var normal := (right - left).cross(down - up)
			if normal.length_squared() < 1e-12:
				# All points of an end row can meet in one spot.
				normal = Vector3.ZERO
			normals.append(normal.normalized())
			outward += normal.dot(points[r][c] - middle)
	var flip := outward < 0.0
	for r in [0, rows - 1]:
		if points[r][0].distance_to(points[r][width / 2]) < 1e-4:
			var axis: Vector3 = (points[r][0] - _row_center(points[1 if r == 0 else rows - 2])).normalized()
			for c in width:
				normals[r * width + c] = -axis if flip else axis

	for r in rows:
		for c in width:
			_verts.append(points[r][c])
			_norms.append(-normals[r * width + c] if flip else normals[r * width + c])
			_cols.append(colors[r][c])
	for r in rows - 1:
		for c in width - 1:
			var a := start + r * width + c
			var b := a + 1
			var d := a + width
			var e := d + 1
			if flip:
				_index.append_array([a, b, d, b, e, d])
			else:
				_index.append_array([a, d, b, b, d, e])


func _row_center(row: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for i in row.size() - 1:
		sum += row[i]
	return sum / (row.size() - 1)
