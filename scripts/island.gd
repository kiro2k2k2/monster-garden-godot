@tool
class_name Island
extends Scenery
## Builds the garden island: ground, water, plants, hut and clouds.
## Runs in the editor too, so the island is visible while editing the scene.

## The selected monster stands here.
const CENTER := Vector2(0.0, 0.4)
const POND := Vector2(5.6, 3.4)
const POND_LEVEL := 0.92
const HILL := Vector2(6.0, -6.2)
const HUT := Vector2(-2.2, -7.0)
const PATH: Array[Vector2] = [
	Vector2(-2.0, -5.0), Vector2(-1.2, -2.8), Vector2(0.0, -0.8), Vector2(-0.2, 2.2),
	Vector2(-2.2, 5.0), Vector2(-2.8, 8.0), Vector2(-3.2, 11.0),
]

var _tops: Array[Node3D] = []  # tree tops: hidden when the camera is close
var _top_sizes: Array[float] = []
var _clouds: Array[Node3D] = []
var _butterflies: Array[Node3D] = []
var _time := 0.0
var _sea: MeshInstance3D
## Clouds and islands far away, as they belong to Noob Island.
var _home_view := Node3D.new()
## The same for the other islands, or null.
var _view: GardenView


func _ready() -> void:
	_random.seed = 7
	_build_ground()
	_build_water()
	_build_hut()
	_build_trees()
	_build_beach()
	_build_small_things()
	_build_plants()
	_build_sky()


func _process(delta: float) -> void:
	_time += delta
	for i in _clouds.size():
		var cloud := _clouds[i]
		cloud.position.x += delta * (0.25 + 0.05 * (i % 3))
		if cloud.position.x > 75.0:
			cloud.position.x = -75.0
	for i in _butterflies.size():
		var home: Vector3 = _butterflies[i].get_meta("home")
		var t := _time * 0.5 + i * 2.1
		var spot := home + Vector3(sin(t) * 1.5, sin(t * 2.7) * 0.25, cos(t * 1.3) * 1.2)
		var ahead := spot - _butterflies[i].position
		_butterflies[i].position = spot
		if ahead.length() > 0.001:
			_butterflies[i].rotation.y = atan2(ahead.x, ahead.z)
		var flap := absf(sin(_time * 11.0 + i)) * 1.1
		_butterflies[i].get_child(0).rotation.z = flap
		_butterflies[i].get_child(1).rotation.z = -flap
	if Engine.is_editor_hint():
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		for i in _tops.size():
			_tops[i].visible = camera.global_position.distance_to(_tops[i].global_position) > _top_sizes[i]


## Sky, sea and everything far away look like the island of that number. The garden stays as it is.
func show_world(number: int) -> void:
	LandTheme.paint_garden(get_viewport(), _sea.mesh.surface_get_material(0), number)
	if number == world_around():
		return
	if _view:
		_view.queue_free()
		_view = null
	_home_view.visible = number == 1
	if number > 1:
		_view = GardenView.new(number)
		add_child(_view)


func world_around() -> int:
	return _view.world if _view else 1


# --- shape of the land ---

## Distance from the shoreline. Positive is on land.
func shore_distance(x: float, z: float) -> float:
	var a := atan2(z, x)
	var edge := 13.2 + 1.1 * sin(2.0 * a + 0.6) + 0.7 * sin(3.0 * a + 2.0) + 0.35 * sin(5.0 * a)
	return edge - Vector2(x, z).length()


func path_distance(p: Vector2) -> float:
	# The path widens to a round place in the middle.
	var best := maxf(0.0, p.distance_to(CENTER) - 1.0)
	for i in PATH.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, PATH[i], PATH[i + 1])))
	return best


func height_at(x: float, z: float) -> float:
	var d := shore_distance(x, z)
	if d < 0.0:
		return maxf(d * 0.32, -2.4)
	var p := Vector2(x, z)
	var beach := 0.42 * smoothstep(0.0, 2.6, d) + 0.03 * d
	var on_path := 1.0 - smoothstep(0.7, 1.7, path_distance(p))
	# A short steep bank between beach and grass, gentle where the path goes down.
	var bank := lerpf(smoothstep(2.7, 3.5, d), smoothstep(1.2, 5.5, d), on_path)
	var plateau := 1.12 + 0.09 * sin(x * 0.55 + 1.0) * cos(z * 0.5)
	plateau += 1.9 * smoothstep(4.6, 1.2, p.distance_to(HILL))
	var h := lerpf(beach, plateau, bank)
	var pond := p.distance_to(POND) + 0.22 * sin(atan2(z - POND.y, x - POND.x) * 3.0)
	return lerpf(h, 0.12, smoothstep(2.75, 1.7, pond))


## True where a monster may stand.
func is_walkable(x: float, z: float, margin := 0.55) -> bool:
	if shore_distance(x, z) < 1.2 or Vector2(x, z).distance_to(POND) < 3.0 + margin * 0.5:
		return false
	for o in obstacles:
		if Vector2(x - o.x, z - o.y).length() < o.z + margin:
			return false
	# No steep banks.
	return absf(height_at(x + 0.3, z) - height_at(x - 0.3, z)) < 0.36 \
		and absf(height_at(x, z + 0.3) - height_at(x, z - 0.3)) < 0.36


## With "keep_center_free" the way must not cross the selected monster's place.
func is_way_clear(from: Vector3, to: Vector3, keep_center_free := false) -> bool:
	var steps := int(from.distance_to(to) / 0.3) + 1
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		if not is_walkable(p.x, p.z):
			return false
		if keep_center_free and Vector2(p.x, p.z).distance_to(CENTER) < 1.7:
			return false
	return true


## A random place for a monster near the middle.
func random_spot() -> Vector3:
	for i in 200:
		var at := CENTER + Vector2.from_angle(randf() * TAU) * randf_range(2.6, 5.5)
		if is_walkable(at.x, at.y):
			return ground_point(at.x, at.y)
	return ground_point(CENTER.x - 2.5, CENTER.y)


# --- building ---

func _build_ground() -> void:
	const SIZE := 42.0
	const CELLS := 190
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	# Heights first, with one extra cell on each side, so slopes are cheap to read.
	var step := SIZE / CELLS
	var row := CELLS + 3
	var heights := PackedFloat32Array()
	for iz in row:
		for ix in row:
			heights.append(height_at((ix - 1) * step - SIZE / 2, (iz - 1) * step - SIZE / 2))
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			var at := (iz + 1) * row + ix + 1
			var x := (float(ix) / CELLS - 0.5) * SIZE
			var z := (float(iz) / CELLS - 0.5) * SIZE
			verts.append(Vector3(x, heights[at], z))
			var normal := Vector3(heights[at - 1] - heights[at + 1], step * 2.0,
				heights[at - row] - heights[at + row]).normalized()
			norms.append(normal)
			var p := Vector2(x, z)
			var d := shore_distance(x, z)
			var way := path_distance(p)
			var grass := smoothstep(2.9, 3.7, d) * smoothstep(1.9, 2.9, p.distance_to(POND))
			var earth := smoothstep(0.86, 0.72, normal.y) * smoothstep(1.5, 2.6, d)
			cols.append(Color(grass, 1.0 - smoothstep(0.35, 1.0, way), earth))
	for iz in CELLS:
		for ix in CELLS:
			var a := iz * (CELLS + 1) + ix
			index.append_array([a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1])
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/ground.gdshader")
	_add_surface(verts, norms, cols, index, material)


func _build_water() -> void:
	# Sea: rings that get wider towards the horizon.
	var rings := PackedFloat32Array()
	var radius := 9.0
	while radius < 24.0:
		rings.append(radius)
		radius += 0.35
	rings.append_array([32.0, 50.0, 90.0, 170.0])
	_sea = _add_round_water(Vector3.ZERO, rings, 0.0, 2.2, 0.05, 160)
	rings = PackedFloat32Array()
	for i in 14:
		rings.append(0.01 + i * 0.25)
	_add_round_water(Vector3(POND.x, POND_LEVEL, POND.y), rings, POND_LEVEL, 0.8, 0.09, 48)


func _add_round_water(center: Vector3, rings: PackedFloat32Array, level: float, full_depth: float,
		foam: float, detail: int) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	for r in rings.size():
		for s in detail + 1:
			var a := TAU * s / detail
			var p := Vector3(cos(a) * rings[r], 0, sin(a) * rings[r])
			var depth := (level - height_at(center.x + p.x, center.z + p.z)) / full_depth
			verts.append(p)
			norms.append(Vector3.UP)
			cols.append(Color(clampf(depth, 0.0, 1.0), 0, 0))
	for r in rings.size() - 1:
		for s in detail:
			var a := r * (detail + 1) + s
			index.append_array([a, a + detail + 1, a + 1, a + 1, a + detail + 1, a + detail + 2])
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material.set_shader_parameter("foam_width", foam)
	var node := _add_surface(verts, norms, cols, index, material)
	node.position = center
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _build_hut() -> void:
	obstacles.append(Vector3(HUT.x, HUT.y, 1.9))
	var hut := Node3D.new()
	hut.position = ground_point(HUT.x, HUT.y) - Vector3(0, 0.08, 0)
	hut.rotation.y = 0.12
	add_child(hut)
	var wall := Color(1.0, 0.93, 0.78)
	var wall_low := Color(0.90, 0.72, 0.55)
	var body := MeshPainter.new()
	body.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.45, 0), Vector2(1.62, 0.35), Vector2(1.62, 0.9),
		Vector2(1.45, 1.5), Vector2(1.2, 2.0)]), PackedColorArray([wall_low, wall_low, wall, wall, wall]), Basis.IDENTITY, 28)
	for i in 11:  # stones around the base
		var a := TAU * i / 11 + 0.42
		if absf(wrapf(a - PI / 2, -PI, PI)) > 0.42:
			body.ball(Vector3(cos(a) * 1.55, 0.1, sin(a) * 1.55), Vector3(0.36, 0.24 + 0.05 * (i % 3), 0.3), STONE_DARK, STONE_LIGHT, Basis(Vector3.UP, -a), 10)
	body.add_to(hut)

	var roof_low := Color(0.80, 0.22, 0.36)
	var roof_high := Color(1.0, 0.50, 0.42)
	var roof := MeshPainter.new()
	roof.lathe(Vector3(0, 1.55, 0), PackedVector2Array([Vector2(1.1, 0.12), Vector2(2.0, 0.0), Vector2(2.24, 0.14),
		Vector2(2.12, 0.42), Vector2(1.7, 0.95), Vector2(1.1, 1.5), Vector2(0.5, 1.95), Vector2(0.18, 2.35), Vector2(0.0, 2.55)]),
		PackedColorArray([roof_low, roof_low, roof_low, roof_low, roof_low.lerp(roof_high, 0.4), roof_low.lerp(roof_high, 0.8), roof_high, roof_high, roof_high]),
		Basis.IDENTITY, 30)
	for spot: Vector3 in [Vector3(0.35, 0.75, 0.42), Vector3(1.5, 0.95, 0.3), Vector3(2.5, 0.7, 0.4),
			Vector3(3.6, 1.0, 0.3), Vector3(4.6, 0.65, 0.42), Vector3(5.6, 1.1, 0.26)]:
		var r := lerpf(2.12, 1.1, inverse_lerp(0.42, 1.5, spot.y))
		var out := Vector3(cos(spot.x), 0.85, sin(spot.x)).normalized()
		roof.ball(Vector3(cos(spot.x) * r, 1.55 + spot.y, sin(spot.x) * r), Vector3(spot.z, 0.1, spot.z),
			Color(1, 0.94, 0.82), Color(0, 0, 0, 0), Basis(Quaternion(Vector3.UP, out)), 14)
	roof.add_to(hut)

	var parts := MeshPainter.new()
	parts.ball(Vector3(0, 0.62, 1.5), Vector3(0.62, 0.88, 0.2), WOOD_DARK, WOOD_LIGHT)
	parts.ball(Vector3(0, 0.58, 1.6), Vector3(0.48, 0.74, 0.16), Color(0.40, 0.22, 0.27), Color(0.56, 0.32, 0.31))
	parts.ball(Vector3(0.28, 0.6, 1.78), Vector3(0.06, 0.06, 0.06), Color(1, 0.82, 0.35))
	parts.ball(Vector3(0, 0.02, 1.95), Vector3(0.75, 0.12, 0.42), STONE_DARK, STONE_LIGHT)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, side * 0.8)
		parts.ball(turn * Vector3(0, 1.12, 1.52), Vector3(0.33, 0.33, 0.12), WOOD_DARK, WOOD_LIGHT, turn, 14)
		parts.ball(turn * Vector3(0, 1.12, 1.6), Vector3(0.24, 0.24, 0.08), Color(1.0, 0.78, 0.35), Color(1, 0.93, 0.6), turn, 14)
	parts.tube(PackedVector3Array([Vector3(-0.95, 2.5, -0.3), Vector3(-1.0, 3.2, -0.3), Vector3(-1.0, 3.55, -0.3), Vector3(-1.0, 3.56, -0.3)]),
		PackedFloat32Array([0.2, 0.22, 0.28, 0.02]), STONE_DARK, STONE_LIGHT, 12)
	parts.add_to(hut)


func _build_trees() -> void:
	_add_tree(Vector2(HILL.x, HILL.y), 1.3, Color(0.86, 0.33, 0.50), Color(1.0, 0.68, 0.74), 0)
	_add_tree(Vector2(-8.4, -3.2), 1.12, LEAF_DARK, LEAF_LIGHT, 0)
	_add_tree(Vector2(-7.0, 4.4), 0.98, LEAF_DARK, LEAF_LIGHT, 9)
	_add_tree(Vector2(2.4, -9.0), 0.92, Color(0.16, 0.50, 0.42), Color(0.42, 0.80, 0.50), 0)
	_add_tree(Vector2(-6.6, -8.0), 0.85, Color(0.16, 0.50, 0.42), Color(0.42, 0.80, 0.50), 0)


func _add_tree(at: Vector2, size: float, low: Color, high: Color, apples: int) -> void:
	obstacles.append(Vector3(at.x, at.y, 0.45 * size))
	var tree := Node3D.new()
	tree.position = ground_point(at.x, at.y) - Vector3(0, 0.1, 0)
	tree.scale = Vector3.ONE * size
	tree.rotation.y = _random.randf() * 0.8 - 0.4
	add_child(tree)
	_tree_trunk().add_to(tree)
	var top := _tree_crown(low, high, apples).add_to(tree, Vector3(0, 2.95, 0), MeshPainter.toon(true, 0.012))
	_tops.append(top)
	_top_sizes.append(3.4 * size)


func _build_beach() -> void:
	for a: float in [0.35, 0.62, 2.62, 4.05]:
		_add_palm(_shore_spot(a, 1.7), 0.95 + 0.2 * _random.randf(), a)
	for a: float in [0.05, 1.15, 1.32, 3.1, 3.3, 4.6, 5.3, 5.6]:
		var at := _shore_spot(a, _random.randf_range(-0.6, 1.5))
		var size := _random.randf_range(0.35, 0.75)
		var rock := MeshPainter.new()
		_rock(rock, Vector3.ZERO, size)
		_rock(rock, Vector3(size * 1.05, -0.08, size * 0.4), size * 0.55)
		rock.add_to(self, ground_point(at.x, at.y)).rotation.y = a * 3.0
		obstacles.append(Vector3(at.x, at.y, size * 1.3))
	for i in 9:  # shells
		var at := _shore_spot(1.3 + i * 0.17, 0.5 + (i * 37 % 10) * 0.12)
		var shell := MeshPainter.new()
		var tint: Color = [Color(1, 0.72, 0.72), Color(1, 0.9, 0.72), Color(0.82, 0.76, 1)][i % 3]
		shell.ball(Vector3.ZERO, Vector3(0.13, 0.07, 0.11), tint, tint.lightened(0.5), Basis.IDENTITY, 10,
			func(p: Vector3) -> Vector3: return p * (1.0 + 0.12 * cos(atan2(p.z, p.x) * 7.0)))
		shell.add_to(self, ground_point(at.x, at.y) + Vector3(0, 0.03, 0)).rotation.y = i * 1.3


func _shore_spot(angle: float, inland: float) -> Vector2:
	var way := Vector2(cos(angle), sin(angle))
	return way * (shore_distance(way.x, way.y) + 1.0 - inland)


func _add_palm(at: Vector2, size: float, angle: float) -> void:
	obstacles.append(Vector3(at.x, at.y, 0.35))
	var palm := Node3D.new()
	palm.position = ground_point(at.x, at.y) - Vector3(0, 0.1, 0)
	palm.scale = Vector3.ONE * size
	palm.rotation.y = -angle
	add_child(palm)
	palm_trunk().add_to(palm)
	palm_leaves().add_to(palm, Vector3(1.0, 3.1, 0), MeshPainter.toon(true, 0.03))


func _build_small_things() -> void:
	# Basket with apples, next to the path.
	var basket_at := Vector2(1.9, -0.1)
	obstacles.append(Vector3(basket_at.x, basket_at.y, 0.45))
	var basket := MeshPainter.new()
	var straw := Color(0.90, 0.66, 0.36)
	var straw_dark := Color(0.72, 0.46, 0.27)
	basket.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.36, 0.0), Vector2(0.44, 0.12), Vector2(0.42, 0.18), Vector2(0.5, 0.28),
		Vector2(0.47, 0.34), Vector2(0.56, 0.42), Vector2(0.5, 0.48), Vector2(0.4, 0.4), Vector2(0.0, 0.36)]),
		PackedColorArray([straw_dark, straw_dark, straw, straw_dark, straw, straw_dark, straw, straw, straw_dark, straw_dark]), Basis.IDENTITY, 20)
	for i in 6:
		var a := TAU * i / 5
		var out := 0.26 if i < 5 else 0.0
		var up := 0.48 if i < 5 else 0.62
		basket.ball(Vector3(cos(a) * out, up, sin(a) * out), Vector3(0.16, 0.15, 0.16), APPLE_RED.darkened(0.15), APPLE_RED.lightened(0.15), Basis.IDENTITY, 12)
		basket.tube(PackedVector3Array([Vector3(cos(a) * out, up + 0.1, sin(a) * out), Vector3(cos(a) * out + 0.03, up + 0.21, sin(a) * out)]), PackedFloat32Array([0.018, 0.018]), WOOD_DARK, WOOD_DARK, 6)
	basket.add_to(self, ground_point(basket_at.x, basket_at.y))

	# Stepping stones on the path.
	for i in 13:
		var t := i / 12.0 * (PATH.size() - 1.01)
		var at := PATH[int(t)].lerp(PATH[int(t) + 1], fposmod(t, 1.0)) + Vector2(0.24 * (1 if i % 2 else -1), 0)
		if at.distance_to(CENTER) < 1.5:
			continue
		var slab := MeshPainter.new()
		slab.ball(Vector3.ZERO, Vector3(0.34, 0.07, 0.27), STONE_DARK, Color(0.80, 0.78, 0.80), Basis(Vector3.UP, i * 1.7), 12)
		slab.add_to(self, ground_point(at.x, at.y) + Vector3(0, 0.01, 0))

	# Fence pieces along the grass edge.
	for a: float in [1.95, 2.08, 2.21, 1.25, 1.12, 0.99]:
		var from := _shore_spot(a, 4.1)
		var to := _shore_spot(a + (0.13 if a > 1.5 else -0.13), 4.1)
		var start := ground_point(from.x, from.y)
		var end := ground_point(to.x, to.y)
		var wood := MeshPainter.new()
		wood.tube(PackedVector3Array([start, start + Vector3(0, 0.72, 0), start + Vector3(0, 0.8, 0)]), PackedFloat32Array([0.12, 0.12, 0.02]), WOOD_DARK, WOOD_LIGHT, 8)
		wood.tube(PackedVector3Array([end, end + Vector3(0, 0.72, 0), end + Vector3(0, 0.8, 0)]), PackedFloat32Array([0.12, 0.12, 0.02]), WOOD_DARK, WOOD_LIGHT, 8)
		for up: float in [0.28, 0.56]:
			wood.tube(PackedVector3Array([start + Vector3(0, up, 0), end + Vector3(0, up + 0.04, 0)]), PackedFloat32Array([0.065, 0.055]), WOOD_LIGHT, WOOD_LIGHT.lightened(0.15), 8)
		wood.add_to(self)
		obstacles.append(Vector3(from.x, from.y, 0.25))
		obstacles.append(Vector3(to.x, to.y, 0.25))
		obstacles.append(Vector3((from.x + to.x) / 2, (from.y + to.y) / 2, 0.45))

	# Mushrooms and rocks on the grass.
	for spot: Vector3 in [Vector3(-7.4, -2.0, 0.8), Vector3(-7.9, -1.6, 0.5), Vector3(4.3, -7.8, 0.7), Vector3(4.0, -7.3, 0.45),
			Vector3(-4.9, -6.4, 0.75), Vector3(-5.3, -6.0, 0.5), Vector3(8.4, 0.5, 0.65)]:
		var cap_low := Color(0.45, 0.36, 0.86) if spot.x > 0 else Color(0.95, 0.55, 0.22)
		var cap_high := Color(0.70, 0.62, 1.0) if spot.x > 0 else Color(1.0, 0.80, 0.36)
		var mushroom := MeshPainter.new()
		mushroom.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.02, 0.3, 0), Vector3(0, 0.62, 0)]), PackedFloat32Array([0.24, 0.17, 0.15]), Color(0.88, 0.76, 0.66), Color(1, 0.95, 0.86), 10)
		mushroom.lathe(Vector3(0, 0.5, 0), PackedVector2Array([Vector2(0.14, 0.08), Vector2(0.5, 0), Vector2(0.58, 0.1), Vector2(0.48, 0.32), Vector2(0.24, 0.5), Vector2(0, 0.55)]),
			PackedColorArray([Color(1, 0.9, 0.8), cap_low, cap_low, cap_low.lerp(cap_high, 0.5), cap_high, cap_high]), Basis.IDENTITY, 18)
		for i in 5:
			var a := TAU * i / 5
			var out := Vector3(cos(a), 0.8, sin(a)).normalized()
			mushroom.ball(Vector3(cos(a) * 0.46, 0.84, sin(a) * 0.46), Vector3(0.1, 0.035, 0.1), Color(1, 0.97, 0.9), Color(0, 0, 0, 0), Basis(Quaternion(Vector3.UP, out)), 8)
		var node := mushroom.add_to(self, ground_point(spot.x, spot.y) - Vector3(0, 0.04, 0))
		node.scale = Vector3.ONE * spot.z
		obstacles.append(Vector3(spot.x, spot.y, 0.5 * spot.z))
	for i in 12:  # stones around the pond
		var a := TAU * i / 12 + 0.1
		if i in [4, 5, 6]:
			continue  # open side towards the garden
		var stone := MeshPainter.new()
		_rock(stone, Vector3.ZERO, _random.randf_range(0.2, 0.42))
		var at := POND + Vector2(cos(a), sin(a)) * 2.65
		stone.add_to(self, ground_point(at.x, at.y))
	for i in 5:  # lily pads
		var a := i * 1.35 + 0.4
		var pad := MeshPainter.new()
		pad.ball(Vector3.ZERO, Vector3(0.32, 0.03, 0.3), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 12)
		if i % 2 == 0:
			for k in 5:
				var b := TAU * k / 5
				pad.ball(Vector3(cos(b) * 0.09, 0.09, sin(b) * 0.09), Vector3(0.1, 0.05, 0.06), Color(1, 0.62, 0.78), Color(1, 0.88, 0.94), Basis(Vector3.UP, -b) * Basis(Vector3.BACK, 0.5), 8)
			pad.ball(Vector3(0, 0.1, 0), Vector3(0.05, 0.05, 0.05), Color(1, 0.85, 0.35), Color(0, 0, 0, 0), Basis.IDENTITY, 8)
		var at := POND + Vector2(cos(a), sin(a)) * (0.6 + 0.22 * i)
		pad.add_to(self, Vector3(at.x, POND_LEVEL + 0.03, at.y))


func _build_plants() -> void:
	_scatter(_tuft().build(MeshPainter.toon(false, 0.12)), 420, 0.8, 1.5)
	for petals in PETALS:
		_scatter(_flower(petals).build(MeshPainter.toon(true, 0.08, 0.0, 0.09, 0.0014)), 34, 0.7, 1.1)


func _scatter(mesh: Mesh, count: int, smallest: float, biggest: float) -> void:
	var places: Array[Transform3D] = []
	for i in count * 6:
		if places.size() >= count:
			break
		var x := _random.randf_range(-12, 12)
		var z := _random.randf_range(-12, 12)
		if shore_distance(x, z) < 3.9 or path_distance(Vector2(x, z)) < 1.0 or Vector2(x, z).distance_to(POND) < 3.1:
			continue
		if Vector2(x, z).distance_to(HUT) < 2.2:
			continue
		var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(smallest, biggest))
		places.append(Transform3D(turn, ground_point(x, z)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_sky() -> void:
	add_child(_home_view)
	for i in 9:
		var a := TAU * i / 9 + 0.3
		var far := _random.randf_range(38, 62)
		var size := _random.randf_range(2.2, 3.8)
		var node := _cloud(size).add_to(_home_view, Vector3(cos(a) * far, _random.randf_range(11, 24), sin(a) * far), MeshPainter.toon(false, 0.0, 0.45, 0.0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clouds.append(node)
	for i in 4:  # small islands far away
		var a: float = [0.9, 2.5, 3.9, 5.4][i]
		var islet := MeshPainter.new()
		islet.ball(Vector3(0, -0.4, 0), Vector3(5.0, 1.3, 4.2), Color(0.93, 0.80, 0.58), Color(0.98, 0.89, 0.66), Basis.IDENTITY, 20)
		islet.ball(Vector3(0, 0.4, 0), Vector3(3.8, 1.9, 3.1), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 20)
		islet.ball(Vector3(1.2, 1.8, 0), Vector3(1.5, 2.2, 1.5), STONE_DARK, STONE_LIGHT, Basis.IDENTITY, 14)
		islet.ball(Vector3(-1.3, 2.4, 0.4), Vector3(1.2, 1.1, 1.2), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 14)
		islet.add_to(_home_view, Vector3(cos(a), 0, sin(a)) * (44.0 + 5.0 * i)).rotation.y = a * 2.0
	for i in 4:
		var butterfly := Node3D.new()
		var tint: Color = [Color(1, 0.72, 0.3), Color(1, 0.6, 0.8), Color(0.6, 0.75, 1), Color(1, 1, 0.75)][i]
		for side: float in [-1.0, 1.0]:
			var wing := MeshPainter.new()
			wing.ball(Vector3(side * 0.11, 0, 0.05), Vector3(0.12, 0.012, 0.1), tint, Color(0, 0, 0, 0), Basis.IDENTITY, 8)
			wing.ball(Vector3(side * 0.08, 0, -0.08), Vector3(0.08, 0.012, 0.07), tint.lightened(0.3), Color(0, 0, 0, 0), Basis.IDENTITY, 8)
			wing.add_to(butterfly)
		var home: Vector2 = [Vector2(-3.8, 1.5), Vector2(2.8, -3.6), Vector2(-5.2, -3.4), Vector2(3.0, 5.8)][i]
		butterfly.set_meta("home", ground_point(home.x, home.y) + Vector3(0, 1.0, 0))
		add_child(butterfly)
		_butterflies.append(butterfly)
