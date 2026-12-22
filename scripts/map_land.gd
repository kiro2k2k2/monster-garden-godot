class_name MapLand
extends Scenery
## Noob Island: a long island with a river, rocks, a gap full of clouds or a path to
## every stop. Built new for every random map.

## The Special Boss waits beside the start.
const SPECIAL := Vector2i(-9, -9)
const SPECIAL_PLACE := Vector2(-7.6, 3.2)
const LANE := 9.0
const ROW := 12.0
const CELL := 0.4
const WEST := -23.0
const SOUTH := 15.0
const FAR := 9.0  # "far away" in the distance fields
const REACH := 3.4  # how far the distance fields are exact
const SKY := Color(0.42, 0.74, 0.96)
const GAP_FLOOR := -3.8
const DARK_CROWN := Color(0.16, 0.50, 0.42)
const LIGHT_CROWN := Color(0.42, 0.80, 0.50)
const FISH := [[Color("#ff7a2a"), Color("#ffc27a")], [Color("#f04a7a"), Color("#ffb0c8")], [Color("#f2b21f"), Color("#fff0a0")], [Color("#8a5fe0"), Color("#cdb4ff")]]

var run: MapRun
var ways: Array[MapWay] = []
var stops: Dictionary = {}  # Vector2i -> MapStop
## Flags turn to the camera.
var flags: Array[Node3D] = []

var _columns := 0
var _lines := 0
# Distances to the nearest path, river, gap and boss path for every ground point.
var _paths := PackedFloat32Array()
var _rivers := PackedFloat32Array()
var _gaps := PackedFloat32Array()
var _darks := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _shores := PackedFloat32Array()
var _fishes: Array[Dictionary] = []
var _drifting: Array[Node3D] = []
var _time := 0.0


func _init(map_run: MapRun) -> void:
	run = map_run
	_random.seed = hash(run.stops) + hash(run.shifts)


func _ready() -> void:
	for way in run.ways:
		ways.append(MapWay.new(way, run.kind(way[1]), place_of(way[0]), place_of(way[1])))
	_measure()
	_build_ground()
	_build_sea()
	_build_ways()
	_build_stops()
	_build_plants()
	_build_clouds()


func place_of(stop: Vector2i) -> Vector2:
	if stop == MapRun.START:
		return Vector2.ZERO
	var at := Vector2((stop.x - run.lanes / 2) * LANE, -(stop.y + 1) * ROW)
	if stop == SPECIAL:
		return SPECIAL_PLACE
	if stop.y < run.rows:
		at += run.shifts[stop.y][stop.x] * Vector2(1.0, 1.2)
	return at


## North end of the island.
func _length() -> float:
	return (run.rows + 1) * ROW


func way_to_from(stop: Vector2i, start: Vector2i) -> MapWay:
	for way in ways:
		if way.from == start and way.to == stop:
			return way
	return null


func _process(delta: float) -> void:
	_time += delta
	for fish in _fishes:
		_swim(fish)
	for i in _drifting.size():
		_drifting[i].position.y = 0.12 * sin(_time * 0.8 + i * 1.7)
	var camera := get_viewport().get_camera_3d()
	if camera:
		for flag in flags:
			flag.rotation.y = camera.global_rotation.y


# --- shape of the land ---

func shore_distance(x: float, z: float) -> float:
	var middle := -_length() / 2.0
	var out := Vector2(maxf(absf(x) - 5.0, 0.0), maxf(absf(z - middle) - _length() / 2.0 + 1.5, 0.0))
	return 11.0 - out.length() + 0.9 * sin(z * 0.23 + 1.0 + signf(x)) + 0.5 * sin(z * 0.51 + x * 0.2) + 0.4 * sin(x * 0.6)


func height_at(x: float, z: float) -> float:
	var ix := clampf((x - WEST) / CELL, 0.0, _columns - 1.01)
	var iz := clampf((SOUTH - z) / CELL, 0.0, _lines - 1.01)
	var at := int(iz) * _columns + int(ix)
	return lerpf(lerpf(_heights[at], _heights[at + 1], fposmod(ix, 1.0)), lerpf(_heights[at + _columns], _heights[at + _columns + 1], fposmod(ix, 1.0)), fposmod(iz, 1.0))


## Distance to the nearest way or stop, exact only up to REACH.
func way_distance(x: float, z: float) -> float:
	var at := _cell(x, z)
	return minf(_paths[at], minf(_rivers[at], _gaps[at]))


func _cell(x: float, z: float) -> int:
	return clampi(roundi((SOUTH - z) / CELL), 0, _lines - 1) * _columns + clampi(roundi((x - WEST) / CELL), 0, _columns - 1)


func _measure() -> void:
	_columns = roundi(-WEST * 2.0 / CELL) + 1
	_lines = roundi((SOUTH * 2.0 + _length()) / CELL) + 1
	for field: PackedFloat32Array in [_paths, _rivers, _gaps, _darks]:
		field.resize(_columns * _lines)
		field.fill(FAR)
	for way in ways:
		var field := _paths
		if way.kind == "swim":
			field = _rivers
		elif way.kind == "fly":
			field = _gaps
		for i in range(floori(way.begin / MapWay.STEP), ceili(way.end / MapWay.STEP) + 1):
			_stamp(field, way.points[i], 0.0)
			if way.kind == "boss":
				_stamp(_darks, way.points[i], 0.0)
	for stop in _all_stops():
		_stamp(_paths, place_of(stop), 1.5)
	_stamp(_darks, place_of(run.boss()), 1.5)

	_heights.resize(_columns * _lines)
	_shores.resize(_columns * _lines)
	for iz in _lines:
		for ix in _columns:
			var at := iz * _columns + ix
			var x := WEST + ix * CELL
			var z := SOUTH - iz * CELL
			var shore := shore_distance(x, z)
			_shores[at] = shore
			if shore < 0.0:
				_heights[at] = maxf(shore * 0.32, -2.4)
				continue
			var free := smoothstep(1.2, 3.2, minf(_paths[at], minf(_rivers[at], _gaps[at])))
			var height := lerpf(0.42 * smoothstep(0.0, 2.6, shore) + 0.03 * shore, MapWay.LEVEL + free * (0.1 + 0.16 * sin(x * 0.7) * cos(z * 0.55)), smoothstep(2.7, 3.6, shore))
			# Rivers and gaps end where a stop or a path begins.
			var open := smoothstep(0.4, 1.9, _paths[at])
			if _rivers[at] < 2.0:
				height = lerpf(height, MapWay.LEVEL - 1.1, smoothstep(1.55, 0.75, _rivers[at]) * open)
			if _gaps[at] < 2.3:
				height = lerpf(height, GAP_FLOOR, smoothstep(2.0, 1.15, _gaps[at]) * open * smoothstep(1.4, 2.4, _rivers[at]))
			_heights[at] = height


func _all_stops() -> Array[Vector2i]:
	var list: Array[Vector2i] = [MapRun.START, run.boss(), SPECIAL]
	for row in run.rows:
		for lane in run.lanes:
			list.append(Vector2i(lane, row))
	return list


## Writes the distance to this point into all ground points around it.
func _stamp(field: PackedFloat32Array, point: Vector2, radius: float) -> void:
	var middle := Vector2((point.x - WEST) / CELL, (SOUTH - point.y) / CELL)
	var reach := (REACH + radius) / CELL
	for iz in range(maxi(ceili(middle.y - reach), 0), mini(floori(middle.y + reach), _lines - 1) + 1):
		var dz := iz - middle.y
		for ix in range(maxi(ceili(middle.x - reach), 0), mini(floori(middle.x + reach), _columns - 1) + 1):
			var dx := ix - middle.x
			var distance := maxf(sqrt(dx * dx + dz * dz) * CELL - radius, 0.0)
			var at := iz * _columns + ix
			if distance < field[at]:
				field[at] = distance


# --- ground and water ---

func _build_ground() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	for iz in _lines:
		for ix in _columns:
			var at := iz * _columns + ix
			verts.append(Vector3(WEST + ix * CELL, _heights[at], SOUTH - iz * CELL))
			var left := _heights[at - 1] if ix > 0 else _heights[at]
			var right := _heights[at + 1] if ix < _columns - 1 else _heights[at]
			var near := _heights[at - _columns] if iz > 0 else _heights[at]
			var far := _heights[at + _columns] if iz < _lines - 1 else _heights[at]
			var normal := Vector3(left - right, CELL * 2.0, far - near).normalized()
			norms.append(normal)
			var grass := smoothstep(2.9, 3.7, _shores[at]) * maxf(smoothstep(1.1, 1.7, _rivers[at]), smoothstep(1.2, 0.6, _paths[at]))
			grass *= maxf(smoothstep(1.85, 2.3, _gaps[at]), smoothstep(1.2, 0.6, _paths[at]))
			var earth := smoothstep(0.86, 0.7, normal.y) * smoothstep(1.5, 2.6, _shores[at])
			cols.append(Color(grass, 1.0 - smoothstep(0.45, 1.15, _paths[at]), earth, smoothstep(0.6, 1.3, _darks[at])))
	for iz in _lines - 1:
		for ix in _columns - 1:
			var a := iz * _columns + ix
			index.append_array([a, a + _columns, a + 1, a + 1, a + _columns, a + _columns + 1])
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/ground.gdshader")
	_add_surface(verts, norms, cols, index, material)


func _build_sea() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	for iz in _lines:
		for ix in _columns:
			var at := iz * _columns + ix
			verts.append(Vector3(WEST + ix * CELL, 0, SOUTH - iz * CELL))
			norms.append(Vector3.UP)
			cols.append(Color(clampf(-_heights[at] / 2.2, 0.0, 1.0), 0, 0))
	for iz in _lines - 1:
		for ix in _columns - 1:
			var a := iz * _columns + ix
			if _shores[a] < 1.0 or _shores[a + _columns + 1] < 1.0:
				index.append_array([a, a + _columns, a + 1, a + 1, a + _columns, a + _columns + 1])
	# Four big pieces around it, up to the horizon.
	const WIDE := 170.0
	var east := WEST + (_columns - 1) * CELL
	var north := SOUTH - (_lines - 1) * CELL
	for piece: Rect2 in [Rect2(-WIDE, SOUTH, WIDE * 2, WIDE), Rect2(-WIDE, north - WIDE, WIDE * 2, WIDE),
			Rect2(-WIDE, north, WIDE + WEST, SOUTH - north), Rect2(east, north, WIDE - east, SOUTH - north)]:
		var a := verts.size()
		for corner: Vector2 in [piece.position, Vector2(piece.end.x, piece.position.y), Vector2(piece.position.x, piece.end.y), piece.end]:
			verts.append(Vector3(corner.x, 0, corner.y))
			norms.append(Vector3.UP)
			cols.append(Color(1, 0, 0))
		index.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	_add_water(verts, norms, cols, index, 0.05)


func _add_water(verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, index: PackedInt32Array, foam: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	material.set_shader_parameter("foam_width", foam)
	_add_surface(verts, norms, cols, index, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- ways ---

func _build_ways() -> void:
	var props := {}  # name -> places
	for i in ways.size():
		var way := ways[i]
		match way.kind:
			"swim":
				_build_river(way, i * 0.004)
			"climb":
				_build_mounds(way)
			"fly":
				_build_gap(way)
			"run":
				_line_up(props, "slab", way, 1.1, 0.27, 0.03)
				_line_up(props, "fence", way, 2.6, 1.6, 0.0)
			"chest":
				_line_up(props, "coin", way, 1.0, 1.0, 0.05)
			"relic":
				_line_up(props, "crystal", way, 1.7, 1.4, 0.0)
			"rest":
				_line_up(props, "lantern", way, 2.8, 1.4, 0.0)
			"boss":
				_line_up(props, "torch", way, 2.8, 1.5, 0.0)
				_line_up(props, "spike", way, 1.4, 1.75, -0.05)
		_add_flag(way)
	for prop: String in props:
		_add_many(_prop(prop).build(), props[prop])


## Places things on both sides in turn.
func _line_up(props: Dictionary, prop: String, way: MapWay, gap: float, side: float, up: float) -> void:
	var list: Array = props.get_or_add(prop, [])
	var count := floori((way.end - way.begin) / gap)
	for i in count + 1:
		var distance := way.begin + (way.end - way.begin - count * gap) / 2.0 + i * gap
		for sign: float in [-1.0, 1.0]:
			if prop in ["slab", "coin", "spike"] and (i % 2 == 0) != (sign > 0.0):
				continue
			var at := way.beside(distance, side * sign)
			# Not on another way.
			if side > 0.9 and minf(_rivers[_cell(at.x, at.y)], _gaps[_cell(at.x, at.y)]) < 2.0:
				continue
			if side > 0.9 and _paths[_cell(at.x, at.y)] < side - 0.45:
				continue
			var ahead := way.direction(distance)
			var turn := atan2(ahead.x, ahead.y)
			if prop in ["slab", "coin", "crystal"]:
				turn = _random.randf() * TAU
			list.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * _random.randf_range(0.85, 1.1)), ground_point(at.x, at.y) + Vector3(0, up, 0)))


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


func _build_river(way: MapWay, lift: float) -> void:
	const ACROSS: Array[float] = [-1.7, -1.2, -0.85, -0.5, 0.0, 0.5, 0.85, 1.2, 1.7]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var steps := ceili((way.end - way.begin + 2.4) / 0.4)
	for i in steps + 1:
		var distance := way.begin - 1.2 + (way.end - way.begin + 2.4) * i / steps
		for side in ACROSS:
			var at := way.beside(distance, side)
			verts.append(Vector3(at.x, MapWay.WATER + lift, at.y))
			norms.append(Vector3.UP)
			cols.append(Color(clampf((MapWay.WATER - height_at(at.x, at.y)) / 1.1, 0.0, 1.0), 0, 0))
	for i in steps:
		for k in ACROSS.size() - 1:
			var a := i * ACROSS.size() + k
			index.append_array([a, a + ACROSS.size(), a + 1, a + 1, a + ACROSS.size(), a + ACROSS.size() + 1])
	_add_water(verts, norms, cols, index, 0.09)
	for i in 3:
		var colors: Array = FISH.pick_random()
		var node := MapModels.fish(colors[0], colors[1]).add_to(self)
		node.scale = Vector3.ONE * 1.25
		_fishes.append({"node": node, "way": way, "at": i / 3.0, "side": [-0.45, 0.4, 0.0][i], "speed": randf_range(0.8, 1.2)})
	for i in 5:
		var pad := MeshPainter.new()
		pad.ball(Vector3.ZERO, Vector3(0.27, 0.03, 0.25), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 12)
		if i % 2 == 0:
			for k in 5:
				var b := TAU * k / 5
				pad.ball(Vector3(cos(b) * 0.08, 0.08, sin(b) * 0.08), Vector3(0.09, 0.05, 0.055), Color(1, 0.62, 0.78), Color(1, 0.88, 0.94), Basis(Vector3.UP, -b) * Basis(Vector3.BACK, 0.5), 8)
		var at := way.beside(lerpf(way.begin + 0.6, way.end - 0.6, i / 4.0), 0.85 if i % 2 else -0.85)
		pad.add_to(self, Vector3(at.x, MapWay.WATER + 0.03, at.y))


## Fishes swim up the river and jump out of the water now and then.
func _swim(fish: Dictionary) -> void:
	var way: MapWay = fish.way
	var long := way.end - way.begin - 1.0
	var t := fposmod(fish.at + _time * fish.speed / long, 1.0)
	var distance := way.begin + 0.5 + t * long
	var beat := fposmod(t * long / 3.6 + fish.at * 2.0, 1.0)
	var jump := clampf((beat - 0.55) / 0.35, 0.0, 1.0)
	var at := way.beside(distance, fish.side)
	var ahead := way.direction(distance)
	var node: Node3D = fish.node
	node.position = Vector3(at.x, MapWay.WATER - 0.08 + 0.85 * sin(jump * PI), at.y)
	node.rotation = Vector3(-cos(jump * PI) * 0.9 if jump > 0.0 and jump < 1.0 else 0.0, atan2(ahead.x, ahead.y) + 0.2 * sin(_time * 9.0 + fish.at * 7.0), 0)
	# Small at the ends, so nobody sees it start again.
	node.scale = Vector3.ONE * 1.25 * clampf(minf(t, 1.0 - t) * 12.0, 0.01, 1.0)


func _build_mounds(way: MapWay) -> void:
	var rocks := MeshPainter.new()
	for mound in way.mounds:
		var at := way.spot(mound.x)
		var ahead := way.direction(mound.x)
		var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.y)) * Basis.from_scale(Vector3(1.55, mound.z, mound.y))
		var o := _random.randf() * 9.0
		var rows: Array[PackedVector3Array] = []
		var colors: Array[PackedColorArray] = []
		var low := Color("#8a6a58")
		var high := Color("#c9a27c")
		for r in 9:
			var out := r / 8.0
			var row := PackedVector3Array()
			var tints := PackedColorArray()
			for s in 21:
				var a := TAU * s / 20.0
				# Bumpy at the sides, smooth where the monster climbs.
				var side := absf(cos(a)) * out
				var bump := 1.0 + side * 0.16 * sin(a * 5.0 + o + r * 1.3)
				var up := 1.0 - out * out - 0.12 * side * (0.5 + 0.5 * sin(r * 2.6 + a * 3.0 + o))
				row.append(Vector3(at.x, MapWay.LEVEL - 0.04, at.y) + turn * Vector3(cos(a) * out * bump, up, sin(a) * out * bump))
				tints.append(Color("#f6faff") if up * mound.z > mound.z - 0.42 + 0.12 * sin(a * 4.0 + o) else low.lerp(high, clampf(up + 0.25 * sin(r * 2.6 + o), 0.0, 1.0)))
			rows.append(row)
			colors.append(tints)
		rocks.sheet(rows, colors)
	# Small rocks at the foot.
	for i in 7:
		var at := way.beside(lerpf(way.begin, way.end, i / 6.0), 1.7 if i % 2 else -1.7)
		if way_distance(at.x, at.y) > 1.0:
			_rock(rocks, ground_point(at.x, at.y), _random.randf_range(0.22, 0.42))
	rocks.add_to(self)


## Clouds and no floor.
func _build_gap(way: MapWay) -> void:
	# Blue sky hides the ground below.
	var sky := MeshPainter.new()
	var middle := way.spot((way.begin + way.end) / 2.0)
	var ahead := way.direction((way.begin + way.end) / 2.0)
	sky.ball(Vector3(middle.x, GAP_FLOOR + 1.0, middle.y), Vector3(3.2, 0.1, (way.end - way.begin) / 2.0 + 3.0), SKY, SKY, Basis(Vector3.UP, atan2(ahead.x, ahead.y)), 12)
	sky.add_to(self, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.9, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for layer in 2:
		var places: Array = []
		var count := ceili((way.end - way.begin) / (1.5 if layer == 0 else 1.0))
		for i in count + 1:
			var at := way.beside(way.begin + (way.end - way.begin) * i / count, _random.randf_range(0.45, 1.25) * (1.0 if (i + layer) % 2 else -1.0))
			var size := _random.randf_range(0.4, 0.68)
			places.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(at.x, _random.randf_range(-1.7, -0.9) if layer else _random.randf_range(-0.4, 0.2), at.y)))
		var node := _add_many(_cloud(1.0).build(MeshPainter.toon(false, 0.0, 0.12, 0.0)), places)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drifting.append(node)


## A flag at the beginning of every way shows what comes next.
func _add_flag(way: MapWay) -> void:
	# Where most space is left between the other ways and flags.
	var at := Vector2.ZERO
	var most := -1.0
	for along: float in [0.6, 1.6, 2.6]:
		for side: float in [-1.7, 1.7]:
			var place := way.beside(way.begin + along, side)
			var space := 2.6 - along * 0.2
			for other in ways:
				if other != way:
					for i in range(0, other.points.size(), 2):
						space = minf(space, place.distance_to(other.points[i]))
			for other in flags:
				space = minf(space, place.distance_to(Vector2(other.position.x, other.position.z)) * 0.8)
			if space > most:
				most = space
				at = place
	var flag := Node3D.new()
	flag.position = Vector3(at.x, MapWay.LEVEL, at.y)
	add_child(flag)
	flags.append(flag)
	var color := MapStop.color_of(way.kind)
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([Vector3(-0.52, -0.1, 0), Vector3(-0.52, 2.45, 0)]), PackedFloat32Array([0.07, 0.055]), WOOD_DARK, WOOD_LIGHT, 8)
	p.ball(Vector3(-0.52, 2.5, 0), Vector3.ONE * 0.11, MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 10)
	p.ball(Vector3(0.05, 1.78, 0), Vector3(0.6, 0.55, 0.05), color.darkened(0.12), color.lightened(0.12), Basis.IDENTITY, 24, func(v: Vector3) -> Vector3:
		var flat := MapModels._boxy(v)
		return Vector3(flat.x, flat.y + 0.1 * sin(flat.x * 3.0), flat.z + 1.4 * sin(flat.x * 3.0)))
	p.add_to(flag)
	var picture := MapStop.picture(way.kind, 0.78)
	picture.position = Vector3(0.07, 1.78, 0.16)
	flag.add_child(picture)


# --- stops ---

func _build_stops() -> void:
	for at in _all_stops():
		var stop := MapStop.new("special" if at == SPECIAL else run.kind(at))
		var place := place_of(at)
		stop.position = Vector3(place.x, MapWay.LEVEL, place.y)
		add_child(stop)
		stops[at] = stop


# --- plants and sky ---

func _build_plants() -> void:
	var trunks: Array = []
	var crowns := {"green": [], "dark": [], "pink": [], "apple": []}
	var taken: Array[Vector3] = []
	for i in 520:
		var spot := Vector2(_random.randf_range(-16, 16), _random.randf_range(-_length() - 9.0, 9.0))
		var size := _random.randf_range(0.5, 0.85)
		if trunks.size() > 46 or way_distance(spot.x, spot.y) < minf(2.0 + size * 1.4, REACH - 0.1) or shore_distance(spot.x, spot.y) < 4.2:
			continue
		if taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + size * 1.6):
			continue
		taken.append(Vector3(spot.x, spot.y, size * 1.6))
		var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		var at := ground_point(spot.x, spot.y) - Vector3(0, 0.1, 0)
		trunks.append(Transform3D(turn, at))
		crowns[["green", "green", "dark", "pink", "apple"][i % 5]].append(Transform3D(turn, at + Vector3(0, 2.95 * size, 0)))
	_add_many(_tree_trunk().build(), trunks)
	var leaves := MeshPainter.toon(true, 0.012)
	_add_many(_tree_crown(LEAF_DARK, LEAF_LIGHT, 0, true).build(leaves), crowns.green)
	_add_many(_tree_crown(DARK_CROWN, LIGHT_CROWN, 0, true).build(leaves), crowns.dark)
	_add_many(_tree_crown(Color(0.86, 0.33, 0.50), Color(1.0, 0.68, 0.74), 0, true).build(leaves), crowns.pink)
	_add_many(_tree_crown(LEAF_DARK, LEAF_LIGHT, 9, true).build(leaves), crowns.apple)

	# Palms and rocks along the beach.
	var palms: Array = []
	var tops: Array = []
	var rocks: Array = []
	for i in 400:
		var spot := Vector2(_random.randf_range(-19, 19), _random.randf_range(-_length() - 12.0, 12.0))
		var shore := shore_distance(spot.x, spot.y)
		if shore < -0.8 or shore > 2.3 or taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + 1.5):
			continue
		taken.append(Vector3(spot.x, spot.y, 1.5))
		var at := ground_point(spot.x, spot.y) - Vector3(0, 0.1, 0)
		if shore > 1.0:
			# They lean towards the sea.
			var sea := Vector2(shore_distance(spot.x - 0.5, spot.y) - shore_distance(spot.x + 0.5, spot.y), shore_distance(spot.x, spot.y - 0.5) - shore_distance(spot.x, spot.y + 0.5))
			var turn := Basis(Vector3.UP, -sea.angle()).scaled(Vector3.ONE * _random.randf_range(0.8, 1.05))
			palms.append(Transform3D(turn, at))
			tops.append(Transform3D(turn, at + turn * Vector3(1.0, 3.1, 0)))
		else:
			rocks.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.35, 0.8)), at))
	_add_many(_palm_trunk().build(), palms)
	_add_many(_palm_leaves().build(MeshPainter.toon(true, 0.03)), tops)
	var rock := MeshPainter.new()
	_rock(rock, Vector3.ZERO, 1.0)
	_rock(rock, Vector3(1.05, -0.2, 0.4), 0.55)
	_add_many(rock.build(), rocks)

	_scatter(_tuft().build(MeshPainter.toon(false, 0.12)), 900, 0.8, 1.5)
	for petals in PETALS:
		_scatter(_flower(petals).build(MeshPainter.toon(true, 0.08, 0.0, 0.09, 0.0014)), 90, 0.8, 1.3)


func _scatter(mesh: Mesh, count: int, smallest: float, biggest: float) -> void:
	var places: Array = []
	for i in count:
		var x := _random.randf_range(-15, 15)
		var z := _random.randf_range(-_length() - 8.0, 8.0)
		if shore_distance(x, z) > 3.9 and way_distance(x, z) > 1.6:
			places.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(smallest, biggest)), ground_point(x, z)))
	_add_many(mesh, places).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## Clouds over the sea, beside the island, so they never cover the monster.
func _build_clouds() -> void:
	var places: Array = []
	for i in 16:
		var side := 1.0 if i % 2 else -1.0
		places.append(Transform3D(Basis(Vector3.UP, _random.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * _random.randf_range(1.2, 2.4)), Vector3(side * _random.randf_range(24, 40), _random.randf_range(2.5, 5.0), 14.0 - i * 7.0)))
	_add_many(_cloud(1.0).build(MeshPainter.toon(false, 0.0, 0.45, 0.0)), places)
