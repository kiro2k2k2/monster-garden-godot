class_name MapLand
extends Scenery
## An island of the world map: a long land with a river, rocks, a gap full of clouds or a path to
## every stop. Built new for every random map.

## The Special Boss has its own islet in the sea.
const SPECIAL := Vector2i(-9, -9)
const LANE := 9.0
## A way with more kinds of ground needs more space.
const ROWS: Array[float] = [12.0, 14.5, 18.6, 20.8]
const TERRACE := 0.85  # height of the steps in the canyon walls
const CELL := 0.4
const WEST := -23.0
const SOUTH := 15.0
const FAR := 9.0  # "far away" in the distance fields
const REACH := 3.4  # how far the distance fields are exact
const SKY := Color(0.42, 0.74, 0.96)
const SKY_LIGHT := Color(0.66, 0.88, 1.0)
const GAP_FLOOR := -3.8
const DARK_CROWN := Color(0.16, 0.50, 0.42)
const LIGHT_CROWN := Color(0.42, 0.80, 0.50)
const FISH := [[Color("#ff7a2a"), Color("#ffc27a")], [Color("#f04a7a"), Color("#ffb0c8")], [Color("#f2b21f"), Color("#fff0a0")], [Color("#8a5fe0"), Color("#cdb4ff")]]

var run: MapRun
var row_length := ROWS[0]
var ways: Array[MapWay] = []
var stops: Dictionary = {}  # Vector2i -> MapStop
## Flags turn to the camera.
var flags: Array[Node3D] = []
var islet := SpecialIslet.new()

var _columns := 0
var _lines := 0
# Distances to the nearest path, river, gap and boss path for every ground point.
var _paths := PackedFloat32Array()
var _rivers := PackedFloat32Array()
var _gaps := PackedFloat32Array()
var _darks := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _shores := PackedFloat32Array()
var _craters := PackedFloat32Array()  # only on the moon
var _fishes: Array[Dictionary] = []
var _drifting: Array[Node3D] = []
var _weeds: Array[Dictionary] = []
var _time := 0.0
var _haze: StandardMaterial3D


func _init(map_run: MapRun) -> void:
	run = map_run
	world = run.world
	row_length = ROWS[int(Rules.world(world).skills) - 1]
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
	var at := Vector2((stop.x - run.lanes / 2) * LANE, -(stop.y + 1) * row_length)
	if stop.y < run.rows:
		at += run.shifts[stop.y][stop.x] * Vector2(1.0, 1.2)
	return at


## North end of the island.
func _length() -> float:
	return (run.rows + 1) * row_length


## Where the free camera may fly: far over the sea, but not to its end.
func camera_room() -> AABB:
	return AABB(Vector3(-45, 0, -_length() - 45.0), Vector3(90, 60, _length() + 90.0))


func way_to_from(stop: Vector2i, start: Vector2i) -> MapWay:
	for way in ways:
		if way.from == start and way.to == stop:
			return way
	return null


func _process(delta: float) -> void:
	_time += delta
	for fish in _fishes:
		_swim(fish)
	for weed in _weeds:
		_roll(weed)
	for i in _drifting.size():
		_drifting[i].position.y = 0.12 * sin(_time * 0.8 + i * 1.7)
	var camera := get_viewport().get_camera_3d()
	if camera:
		for flag in flags:
			flag.rotation.y = camera.global_rotation.y


# --- shape of the land ---

func shore_distance(x: float, z: float) -> float:
	var middle := -_length() / 2.0
	var out := Vector2(maxf(absf(x) - 3.0, 0.0), maxf(absf(z - middle) - _length() / 2.0 + 1.5, 0.0))
	return 11.0 - out.length() + 0.5 * sin(z * 0.23 + 1.0 + signf(x)) + 0.3 * sin(z * 0.51 + x * 0.2) + 0.4 * sin(x * 0.6)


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
		for part in way.sections:
			var field := _paths
			if part.kind == "swim":
				field = _rivers
			elif part.kind == "fly":
				field = _gaps
			for i in range(floori(part.begin / MapWay.STEP), ceili(part.end / MapWay.STEP) + 1):
				_stamp(field, way.points[i], 0.0)
				if part.kind == "boss":
					_stamp(_darks, way.points[i], 0.0)
		for i in way.sections.size() - 1:  # a piece of land between two kinds of ground
			_stamp(_paths, way.spot(way.bridge(i)), 0.3)
	for stop in _all_stops():
		_stamp(_paths, place_of(stop), 1.5)
	_stamp(_darks, place_of(run.boss()), 1.5)

	_heights.resize(_columns * _lines)
	_shores.resize(_columns * _lines)
	var is_canyon := LandTheme.id_of(world) == "canyon"
	var is_moon := LandTheme.id_of(world) == "moon"
	if is_moon:
		_dig_craters()
	for iz in _lines:
		for ix in _columns:
			var at := iz * _columns + ix
			var x := WEST + ix * CELL
			var z := SOUTH - iz * CELL
			var shore := shore_distance(x, z)
			_shores[at] = shore
			if shore < 0.0:
				_heights[at] = maxf(shore * (1.3 if is_canyon or is_moon else 0.32), -2.4)
				continue
			var free := smoothstep(1.2, 3.2, minf(_paths[at], minf(_rivers[at], _gaps[at])))
			var height := lerpf(0.42 * smoothstep(0.0, 2.6, shore) + 0.03 * shore, MapWay.LEVEL + free * (0.1 + 0.16 * sin(x * 0.7) * cos(z * 0.55)), smoothstep(2.7, 3.6, shore))
			if is_canyon:
				height = _canyon_height(x, z, shore, minf(_paths[at], minf(_rivers[at], _gaps[at])))
			elif is_moon:
				height = lerpf(-0.1, MapWay.LEVEL, smoothstep(0.0, 0.9, shore)) + free * smoothstep(0.6, 2.0, shore) * (0.3 + 0.35 * sin(x * 0.45 + 1.0) * cos(z * 0.3)) + _craters[at]
			# Rivers and gaps end where a stop or a path begins.
			var open := smoothstep(0.4, 1.9, _paths[at])
			if _rivers[at] < 2.0:
				height = lerpf(height, MapWay.LEVEL - 1.1, smoothstep(1.55, 0.75, _rivers[at]) * open)
			if _gaps[at] < 2.3:
				# A river keeps its bank, but it doesn't fill the middle of a gap beside it.
				var dry := maxf(smoothstep(1.4, 2.4, _rivers[at]), smoothstep(0.6, 1.4, _rivers[at] - _gaps[at]))
				height = lerpf(height, GAP_FLOOR, smoothstep(2.0, 1.15, _gaps[at]) * open * dry)
			_heights[at] = height


## Steep shores, walls with steps along them and table mountains between the ways.
func _canyon_height(x: float, z: float, shore: float, way: float) -> float:
	var hill := 0.5 + 0.5 * sin(x * 0.43 + z * 0.19 + 0.7) * cos(z * 0.31 - x * 0.17)
	var edge := smoothstep(8.5, 12.0, absf(x))
	var up := lerpf(3.4 * smoothstep(0.5, 0.85, hill), 1.0 + 2.6 * hill, edge) + 0.35 * sin(x * 2.1 + z * 0.6) * sin(z * 1.7 - x * 0.4)
	# Nothing stands in front of the start, where it would hide the monster.
	up *= smoothstep(2.3, 3.4, way) * smoothstep(0.2, 1.1, shore) * smoothstep(3.0, -3.0, z)
	var steps := maxf(up, 0.0) / TERRACE
	var terrace := (floorf(steps) + smoothstep(0.55, 0.95, fposmod(steps, 1.0))) * TERRACE
	return lerpf(-0.1, MapWay.LEVEL, smoothstep(0.0, 0.7, shore)) + terrace + 0.04 * sin(x * 0.7) * cos(z * 0.55)


## Round holes with a rim between the ways, big and small ones.
func _dig_craters() -> void:
	_craters.resize(_columns * _lines)
	var taken: Array[Vector3] = []
	for i in roundi(_length() * 3.0):
		var spot := Vector2(_random.randf_range(-13.0, 13.0), _random.randf_range(-_length() - 7.0, 9.0))
		var size := _random.randf_range(0.7, 2.0)
		if way_distance(spot.x, spot.y) < minf(size * 1.3 + 1.0, REACH - 0.05) or shore_distance(spot.x, spot.y) < size * 1.2 + 0.7:
			continue
		if taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < (other.z + size) * 1.3):
			continue
		taken.append(Vector3(spot.x, spot.y, size))
		var reach := size * 1.7 / CELL
		var middle := Vector2((spot.x - WEST) / CELL, (SOUTH - spot.y) / CELL)
		for iz in range(maxi(ceili(middle.y - reach), 0), mini(floori(middle.y + reach), _lines - 1) + 1):
			for ix in range(maxi(ceili(middle.x - reach), 0), mini(floori(middle.x + reach), _columns - 1) + 1):
				var t := Vector2(ix, iz).distance_to(middle) * CELL / size
				var hole := -0.42 * smoothstep(1.0, 0.45, t)
				var rim := 0.34 * exp(-pow((t - 1.05) / 0.24, 2.0))
				_craters[iz * _columns + ix] += (hole + rim) * size


func _all_stops() -> Array[Vector2i]:
	var list: Array[Vector2i] = [MapRun.START, run.boss()]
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
	# In the canyon and on the moon there is no beach.
	var has_beach := LandTheme.id_of(world) not in ["canyon", "moon"]
	var shore_from := 2.9 if has_beach else 0.1
	var steep_from := 1.5 if has_beach else 0.0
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
			var grass := smoothstep(shore_from, shore_from + 0.8, _shores[at]) * maxf(smoothstep(1.1, 1.7, _rivers[at]), smoothstep(1.2, 0.6, _paths[at]))
			grass *= maxf(smoothstep(1.85, 2.3, _gaps[at]), smoothstep(1.2, 0.6, _paths[at]))
			var earth := smoothstep(0.86, 0.7, normal.y) * smoothstep(steep_from, steep_from + 1.1, _shores[at])
			cols.append(Color(grass, 1.0 - smoothstep(0.45, 1.15, _paths[at]), earth, smoothstep(0.6, 1.3, _darks[at])))
	for iz in _lines - 1:
		for ix in _columns - 1:
			var a := iz * _columns + ix
			index.append_array([a, a + _columns, a + 1, a + 1, a + _columns, a + _columns + 1])
	_add_surface(verts, norms, cols, index, _ground_material())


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
	_add_water(verts, norms, cols, index, 0.05, true)


# --- ways ---

func _build_ways() -> void:
	var props := {}  # name -> places
	for i in ways.size():
		var way := ways[i]
		for part in way.sections:
			match part.kind:
				"swim":
					_build_river(way, part, i * 0.004)
				"climb":
					_build_mounds(way, part)
				"fly":
					_build_gap(way, part)
				"run":
					_line_up(props, "slab", way, part, 1.1, 0.27, 0.03)
					_line_up(props, "fence", way, part, 2.6, 1.6, 0.0)
				"chest":
					_line_up(props, "coin", way, part, 1.0, 1.0, 0.05)
				"relic":
					_line_up(props, "crystal", way, part, 1.7, 1.4, 0.0)
				"rest":
					_line_up(props, "lantern", way, part, 2.8, 1.4, 0.0)
				"boss":
					_line_up(props, "torch", way, part, 2.8, 1.5, 0.0)
					_line_up(props, "spike", way, part, 1.4, 1.75, -0.05)
		_add_flag(way)
	for prop: String in props:
		_add_many(_prop(prop).build(), props[prop])


## Places things on both sides in turn.
func _line_up(props: Dictionary, prop: String, way: MapWay, part: MapWay.Section, gap: float, side: float, up: float) -> void:
	var list: Array = props.get_or_add(prop, [])
	var count := floori((part.end - part.begin) / gap)
	for i in count + 1:
		var distance := part.begin + (part.end - part.begin - count * gap) / 2.0 + i * gap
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


func _build_river(way: MapWay, part: MapWay.Section, lift: float) -> void:
	const ACROSS: Array[float] = [-1.7, -1.2, -0.85, -0.5, 0.0, 0.5, 0.85, 1.2, 1.7]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var steps := ceili((part.end - part.begin + 2.4) / 0.4)
	for i in steps + 1:
		var distance := part.begin - 1.2 + (part.end - part.begin + 2.4) * i / steps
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
	var fishes := 3 if part.end - part.begin > 5.0 else 2
	for i in fishes:
		var colors: Array = FISH.pick_random()
		var node := MapModels.fish(colors[0], colors[1]).add_to(self)
		node.scale = Vector3.ONE * 1.25
		_fishes.append({"node": node, "way": way, "part": part, "at": float(i) / fishes, "side": [-0.45, 0.4, 0.0][i], "speed": randf_range(0.8, 1.2)})
	for i in 5:
		var pad := MeshPainter.new()
		pad.ball(Vector3.ZERO, Vector3(0.27, 0.03, 0.25), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 12)
		if i % 2 == 0:
			for k in 5:
				var b := TAU * k / 5
				pad.ball(Vector3(cos(b) * 0.08, 0.08, sin(b) * 0.08), Vector3(0.09, 0.05, 0.055), Color(1, 0.62, 0.78), Color(1, 0.88, 0.94), Basis(Vector3.UP, -b) * Basis(Vector3.BACK, 0.5), 8)
		var at := way.beside(lerpf(part.begin + 0.6, part.end - 0.6, i / 4.0), 0.85 if i % 2 else -0.85)
		pad.add_to(self, Vector3(at.x, MapWay.WATER + 0.03, at.y))


## Fishes swim up the river and jump out of the water now and then.
func _swim(fish: Dictionary) -> void:
	var way: MapWay = fish.way
	var part: MapWay.Section = fish.part
	var long := part.end - part.begin - 1.0
	var t := fposmod(fish.at + _time * fish.speed / long, 1.0)
	var distance := part.begin + 0.5 + t * long
	var beat := fposmod(t * long / 3.6 + fish.at * 2.0, 1.0)
	var jump := clampf((beat - 0.55) / 0.35, 0.0, 1.0)
	var at := way.beside(distance, fish.side)
	var ahead := way.direction(distance)
	var node: Node3D = fish.node
	node.position = Vector3(at.x, MapWay.WATER - 0.08 + 0.85 * sin(jump * PI), at.y)
	node.rotation = Vector3(-cos(jump * PI) * 0.9 if jump > 0.0 and jump < 1.0 else 0.0, atan2(ahead.x, ahead.y) + 0.2 * sin(_time * 9.0 + fish.at * 7.0), 0)
	# Small at the ends, so nobody sees it start again.
	node.scale = Vector3.ONE * 1.25 * clampf(minf(t, 1.0 - t) * 12.0, 0.01, 1.0)


func _build_mounds(way: MapWay, part: MapWay.Section) -> void:
	var rocks := MeshPainter.new()
	for mound in part.mounds:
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
		var at := way.beside(lerpf(part.begin, part.end, i / 6.0), 1.7 if i % 2 else -1.7)
		if way_distance(at.x, at.y) > 1.0:
			_rock(rocks, ground_point(at.x, at.y), _random.randf_range(0.22, 0.42))
	rocks.add_to(self)


## Blue sky instead of a floor, and clouds in the air.
func _build_gap(way: MapWay, part: MapWay.Section) -> void:
	_build_haze(way, part)
	# A few soft clouds in the air, as high as the monster flies.
	var long := part.end - part.begin
	var count := 3 if long > 5.0 else 2
	for i in count:
		var side := _random.randf_range(0.5, 1.0) * (1.0 if i % 2 else -1.0)
		var at := way.beside(part.begin + long * (i + 0.5) / count, side)
		add_child(SoftCloud.new(Vector3(at.x, MapWay.LEVEL + _random.randf_range(1.0, 1.9), at.y), _random.randf_range(3.3, 4.3)))


## The walls of a gap fade into the sky below: thin blue layers, one over the other.
func _build_haze(way: MapWay, part: MapWay.Section) -> void:
	const LAYERS := 9
	const EDGE := 24
	var middle := way.spot((part.begin + part.end) / 2.0)
	var ahead := way.direction((part.begin + part.end) / 2.0)
	var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.y))
	var long := (part.end - part.begin) / 2.0 + 3.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LAYERS:
		var up := lerpf(GAP_FLOOR + 0.5, -0.15, i / (LAYERS - 1.0))
		tool.set_color(Color(SKY.lerp(SKY_LIGHT, i / (LAYERS - 1.0)), 1.0 if i == 0 else 0.26))
		for k in EDGE:
			for a: float in [-1.0, TAU * k / EDGE, TAU * (k + 1) / EDGE]:
				var out := Vector3.ZERO if a < 0.0 else Vector3(cos(a) * 3.2, 0, sin(a) * long)
				tool.add_vertex(Vector3(middle.x, up, middle.y) + turn * out)
	if not _haze:
		_haze = StandardMaterial3D.new()
		_haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_haze.cull_mode = BaseMaterial3D.CULL_DISABLED
		_haze.vertex_color_use_as_albedo = true
		_haze.vertex_color_is_srgb = true
	tool.set_material(_haze)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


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
	var flag := _flag(way.kind)
	flag.position = Vector3(at.x, MapWay.LEVEL, at.y)
	add_child(flag)
	flags.append(flag)


# --- stops ---

func _build_stops() -> void:
	for at in _all_stops():
		var stop := MapStop.new(run.kind(at))
		var place := place_of(at)
		stop.position = Vector3(place.x, MapWay.LEVEL, place.y)
		add_child(stop)
		stops[at] = stop
	islet.world = world
	# The northernmost resting spot, because the stops of a row are shifted a bit.
	islet.last_z = INF
	for lane in run.lanes:
		islet.last_z = minf(islet.last_z, place_of(Vector2i(lane, run.rows - 1)).y)
	add_child(islet)
	stops[SPECIAL] = islet.stop


# --- plants and sky ---

func _build_plants() -> void:
	match LandTheme.id_of(world):
		"volcano":
			_build_rocks()
			return
		"canyon":
			_build_canyon()
			return
		"moon":
			_build_moon()
			return
	var trunks: Array = []
	var crowns := {"green": [], "dark": [], "pink": [], "apple": []}
	var taken: Array[Vector3] = []
	var long := _length() / 72.0  # the numbers were chosen for a shorter island
	for i in roundi(520 * long):
		var spot := Vector2(_random.randf_range(-16, 16), _random.randf_range(-_length() - 9.0, 9.0))
		var size := _random.randf_range(0.5, 0.85)
		if trunks.size() > 46 * long or way_distance(spot.x, spot.y) < minf(2.0 + size * 1.4, REACH - 0.1) or shore_distance(spot.x, spot.y) < 4.2:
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
	for i in roundi(400 * long):
		var spot := Vector2(_random.randf_range(-19, 19), _random.randf_range(-_length() - 12.0, 12.0))
		var shore := shore_distance(spot.x, spot.y)
		if absf(spot.x) > 13.6 or shore < -0.8 or shore > 2.3 or taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + 1.5):
			continue
		taken.append(Vector3(spot.x, spot.y, 1.5))
		var at := ground_point(spot.x, spot.y) - Vector3(0, 0.1, 0)
		if shore > 1.0 and absf(spot.x) < 12.6:  # the islet needs the water beside it
			# They lean towards the sea.
			var sea := Vector2(shore_distance(spot.x - 0.5, spot.y) - shore_distance(spot.x + 0.5, spot.y), shore_distance(spot.x, spot.y - 0.5) - shore_distance(spot.x, spot.y + 0.5))
			var turn := Basis(Vector3.UP, -sea.angle()).scaled(Vector3.ONE * _random.randf_range(0.8, 1.05))
			palms.append(Transform3D(turn, at))
			tops.append(Transform3D(turn, at + turn * Vector3(1.0, 3.1, 0)))
		else:
			rocks.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.35, 0.8)), at))
	_add_many(palm_trunk().build(), palms)
	_add_many(palm_leaves().build(MeshPainter.toon(true, 0.03)), tops)
	var rock := MeshPainter.new()
	_rock(rock, Vector3.ZERO, 1.0)
	_rock(rock, Vector3(1.05, -0.2, 0.4), 0.55)
	_add_many(rock.build(), rocks)

	_scatter(_tuft().build(MeshPainter.toon(false, 0.12)), roundi(900 * long), 0.8, 1.5)
	for petals in PETALS:
		_scatter(_flower(petals).build(MeshPainter.toon(true, 0.08, 0.0, 0.09, 0.0014)), roundi(90 * long), 0.8, 1.3)


func _scatter(mesh: Mesh, count: int, smallest: float, biggest: float) -> void:
	var places: Array = []
	for i in count:
		var x := _random.randf_range(-15, 15)
		var z := _random.randf_range(-_length() - 8.0, 8.0)
		if shore_distance(x, z) > 3.9 and way_distance(x, z) > 1.6:
			places.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(smallest, biggest)), ground_point(x, z)))
	for node in _add_along(mesh, places):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Like _add_many(), but in pieces along the island, so that only the ones in the picture are drawn.
func _add_along(mesh: Mesh, places: Array) -> Array[MultiMeshInstance3D]:
	const PIECE := 40.0
	var pieces := {}
	for place: Transform3D in places:
		pieces.get_or_add(floori(place.origin.z / PIECE), []).append(place)
	var nodes: Array[MultiMeshInstance3D] = []
	for piece: Array in pieces.values():
		nodes.append(_add_many(mesh, piece))
	return nodes


## The volcano with black columns, burnt trees and boulders instead of a green forest.
func _build_rocks() -> void:
	var long := _length() / 72.0
	var taken: Array[Vector3] = []
	var free := func(spot: Vector2, size: float) -> bool:
		return not taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + size)
	var columns: Array = []
	var trees: Array = []
	var stones: Array = []
	var pools: Array = []
	for i in roundi(520 * long):
		var spot := Vector2(_random.randf_range(-14, 14), _random.randf_range(-_length() - 7.0, 9.0))
		var size := _random.randf_range(0.6, 1.0)
		if way_distance(spot.x, spot.y) < 3.0 or shore_distance(spot.x, spot.y) < 2.6 or not free.call(spot, 1.5) or taken.size() > 50 * long:
			continue
		taken.append(Vector3(spot.x, spot.y, 1.3))
		var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		var place := Transform3D(turn, ground_point(spot.x, spot.y))
		[columns, trees, stones, columns, pools, trees, stones][taken.size() % 7].append(place)
	# Black rocks stand along the shore too.
	for i in roundi(300 * long):
		var spot := Vector2(_random.randf_range(-13.6, 13.6), _random.randf_range(-_length() - 10.0, 12.0))
		var shore := shore_distance(spot.x, spot.y)
		if shore < -0.6 or shore > 2.4 or way_distance(spot.x, spot.y) < 2.6 or not free.call(spot, 1.3):
			continue
		taken.append(Vector3(spot.x, spot.y, 1.0))
		var place := Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.45, 0.8)), ground_point(spot.x, spot.y) - Vector3(0, 0.1, 0))
		(columns if i % 3 == 0 else stones).append(place)
	_add_many(_basalt().build(), columns)
	_add_many(burnt_tree().build(), trees)
	var rock := MeshPainter.new()
	_rock(rock, Vector3(0, 0.2, 0), 1.0)
	_rock(rock, Vector3(1.0, 0.05, 0.4), 0.55)
	_rock(rock, Vector3(-0.7, 0.0, 0.8), 0.4)
	_add_many(rock.build(), stones)
	# Small lava pools in a ring of stones.
	var ring := MeshPainter.new()
	for i in 11:
		var a := TAU * i / 11.0
		ring.ball(Vector3(cos(a) * 1.02, 0.04, sin(a) * 0.92), Vector3(0.3, 0.24, 0.27) * (1.0 + 0.25 * sin(i * 2.3)), LandTheme.BASALT, LandTheme.BASALT_LIGHT, Basis(Vector3.UP, a), 8)
	_add_many(ring.build(), pools)
	var lava := MeshPainter.new().ball(Vector3(0, 0.05, 0), Vector3(0.95, 0.09, 0.85), LandTheme.LAVA, Color("#ff9a2a"), Basis.IDENTITY, 18)
	_add_many(lava.build(MeshPainter.toon(false, 0.0, 0.9, 0.0)), pools).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scatter(_tuft().build(MeshPainter.toon(false, 0.12)), roundi(300 * long), 0.8, 1.4)
	var pebble := MeshPainter.new().ball(Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.17), LandTheme.BASALT, LandTheme.BASALT_LIGHT, Basis.IDENTITY, 8)
	_scatter(pebble.build(), roundi(420 * long), 0.6, 1.7)
	# The boss waits at the foot of the volcano.
	add_volcano(Vector3(0, 0.6, -_length() - 13.5), 11.0)


## Cacti, stone pillars and arches between the canyon walls, and table mountains in the sea.
func _build_canyon() -> void:
	var long := _length() / 72.0
	var taken: Array[Vector3] = []
	var free := func(spot: Vector2, size: float) -> bool:
		return not taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + size)
	var places := {"arch": [], "hoodoo": [], "saguaro": [], "barrel": [], "pear": [], "stones": [], "skull": []}
	# Big things first, so they find space.
	for thing: Array in [["arch", 6, 3.3, 2.6, 0.95], ["hoodoo", 14, 3.0, 1.4, 0.8], ["saguaro", 22, 2.5, 1.0, 0.85], ["pear", 13, 2.4, 0.9, 0.75], ["barrel", 14, 2.2, 0.7, 0.9], ["stones", 18, 2.3, 1.0, 0.6], ["skull", 5, 2.1, 0.7, 1.1]]:
		var list: Array = places[thing[0]]
		for i in 500:
			if list.size() >= roundi(thing[1] * long):
				break
			var spot := Vector2(_random.randf_range(-13.4, 13.4), _random.randf_range(-_length() - 7.0, 9.5))
			if way_distance(spot.x, spot.y) < thing[2] or shore_distance(spot.x, spot.y) < 0.9 or not free.call(spot, thing[3]):
				continue
			var at := ground_point(spot.x, spot.y)
			# Plants need flat ground, the arch may stand on a step.
			var slope := 0.0
			for near: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
				slope = maxf(slope, absf(height_at(spot.x + near.x, spot.y + near.y) - at.y))
			if slope > (0.9 if thing[0] == "arch" else 0.22) or (thing[0] in ["arch", "hoodoo"] and spot.y > -4.0):
				continue
			taken.append(Vector3(spot.x, spot.y, thing[3]))
			var turn := _random.randf_range(-0.5, 0.5) if thing[0] in ["arch", "saguaro", "pear", "skull"] else _random.randf() * TAU
			list.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * thing[4] * _random.randf_range(0.8, 1.2)), at - Vector3(0, 0.3 if thing[0] == "arch" else 0.03, 0)))
	var rock := MeshPainter.new()
	_rock(rock, Vector3(0, 0.2, 0), 1.0)
	_rock(rock, Vector3(1.0, 0.05, 0.4), 0.55)
	_rock(rock, Vector3(-0.7, 0.0, 0.8), 0.4)
	var models := {"arch": CanyonModels.arch(), "hoodoo": CanyonModels.hoodoo(), "saguaro": CanyonModels.saguaro(), "barrel": CanyonModels.barrel(), "pear": CanyonModels.prickly_pear(), "stones": rock, "skull": CanyonModels.skull()}
	for thing: String in places:
		_add_along(models[thing].build(), places[thing])
	_scatter(_tuft().build(MeshPainter.toon(false, 0.12)), roundi(300 * long), 0.8, 1.6)
	var pebble := MeshPainter.new().ball(Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.17), LandTheme.LAYERS[0], LandTheme.LAYERS[2], Basis.IDENTITY, 8)
	_scatter(pebble.build(), roundi(220 * long), 0.6, 1.6)
	for i in roundi(4 * long):
		var weed := CanyonModels.tumbleweed().add_to(self)
		_weeds.append({"node": weed, "z": -_length() * (i + _random.randf()) / roundi(4 * long) + 3.0, "at": _random.randf(), "speed": _random.randf_range(1.0, 1.7)})
	# The boss waits in front of the big mountains.
	CanyonModels.monument(13.0).add_to(self, Vector3(0, 0.2, -_length() - 12.5))
	for variant in 2:
		var far: Array = []
		for i in range(variant, ceili((_length() + 50.0) / 16.0), 2):
			var side := 1.0 if (i / 2) % 2 else -1.0
			far.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.8, 1.35)), Vector3(side * _random.randf_range(30, 50), -0.3, 14.0 - i * 16.0)))
		var mountain := CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 5.0, 7.5, 0.8, 1.7) if variant == 0 else CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 2.6, 9.0, 1.0, 3.9)
		_add_many(mountain.build(), far)


## Crystals, star plants, stones and what visitors left behind. The Earth rises behind the boss.
func _build_moon() -> void:
	var long := _length() / 72.0
	var taken: Array[Vector3] = []
	var places := {"rocket": [], "cyan": [], "violet": [], "plant": [], "stones": [], "flag": []}
	for thing: Array in [["rocket", 0.8, 3.2, 1.7, 0.85], ["flag", 1.6, 2.4, 0.9, 1.0], ["cyan", 11, 2.4, 0.9, 0.8], ["violet", 11, 2.4, 0.9, 0.8], ["plant", 13, 2.4, 1.0, 0.8], ["stones", 16, 2.3, 1.0, 0.6]]:
		var list: Array = places[thing[0]]
		for i in 500:
			if list.size() >= roundi(thing[1] * long):
				break
			var spot := Vector2(_random.randf_range(-13.2, 13.2), _random.randf_range(-_length() - 7.0, 9.5))
			if way_distance(spot.x, spot.y) < thing[2] or shore_distance(spot.x, spot.y) < 1.0:
				continue
			if taken.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) < other.z + thing[3]):
				continue
			# Not on the rim of a crater.
			var at := ground_point(spot.x, spot.y)
			if absf(height_at(spot.x + 0.5, spot.y) - height_at(spot.x - 0.5, spot.y)) + absf(height_at(spot.x, spot.y + 0.5) - height_at(spot.x, spot.y - 0.5)) > 0.45:
				continue
			taken.append(Vector3(spot.x, spot.y, thing[3]))
			var turn := _random.randf_range(-0.5, 0.5) if thing[0] in ["flag", "rocket", "plant"] else _random.randf() * TAU
			list.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * thing[4] * _random.randf_range(0.8, 1.2)), at))
	var rock := MeshPainter.new()
	_rock(rock, Vector3(0, 0.2, 0), 1.0)
	_rock(rock, Vector3(1.0, 0.05, 0.4), 0.55)
	_rock(rock, Vector3(-0.7, 0.0, 0.8), 0.4)
	var meshes := {"rocket": MoonModels.rocket().build(), "flag": MoonModels.flag().build(), "cyan": MoonModels.crystals(MoonModels.CYAN).build(MoonModels.glow()),
		"violet": MoonModels.crystals(MoonModels.VIOLET).build(MoonModels.glow()), "plant": MoonModels.star_plant().build(), "stones": rock.build()}
	for thing: String in places:
		_add_along(meshes[thing], places[thing])
	_scatter(_tuft().build(MeshPainter.toon(false, 0.12, 0.3)), roundi(220 * long), 0.8, 1.5)
	var pebble := MeshPainter.new().ball(Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.17), LandTheme.MOON.stone[0], LandTheme.MOON.stone[1], Basis.IDENTITY, 8)
	_scatter(pebble.build(), roundi(240 * long), 0.6, 1.7)
	for variant in 2:
		var far: Array = []
		for i in range(variant, ceili((_length() + 40.0) / 11.0), 2):
			var side := 1.0 if (i / 2) % 2 else -1.0
			far.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(1.0, 2.6)), Vector3(side * _random.randf_range(25, 42), _random.randf_range(1.5, 5.0), 14.0 - i * 11.0)))
		_drifting.append(_add_many(MoonModels.asteroid(variant * 2.3).build(), far))
	_add_earth(Vector3(-9, 10, -_length() - 48.0), 21.0)


## Tumbleweeds hop across the island in the wind.
func _roll(weed: Dictionary) -> void:
	const HALF := 13.0
	var x: float = fposmod(weed.at * HALF * 2.0 + _time * weed.speed, HALF * 2.0) - HALF
	var z: float = weed.z + sin(x * 0.4 + weed.at * 9.0)
	var node: Node3D = weed.node
	var hop := absf(sin(x * 1.6 + weed.at * 5.0))
	# Rivers and gaps are jumped over.
	node.position = Vector3(x, maxf(height_at(x, z), MapWay.LEVEL) + 0.42 + 0.45 * hop, z)
	node.rotation.z = -x / 0.5
	node.scale = Vector3.ONE * clampf((HALF - absf(x)) * 1.5, 0.01, 1.0)


## Clouds over the sea, beside the island, so they never cover the monster.
func _build_clouds() -> void:
	var places: Array = []
	for i in ceili((_length() + 40.0) / 7.0):
		var side := 1.0 if i % 2 else -1.0
		places.append(Transform3D(Basis(Vector3.UP, _random.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * _random.randf_range(1.2, 2.4)), Vector3(side * _random.randf_range(24, 40), _random.randf_range(2.5, 5.0), 14.0 - i * 7.0)))
	_add_many(_cloud(1.0).build(MeshPainter.toon(false, 0.0, 0.45, 0.0)), places)
