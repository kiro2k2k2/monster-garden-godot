class_name RaceLand
extends Scenery
## The world of a race: floating islands in a row, over the sea. Running parts are
## paths, swimming parts are rivers. Flying parts are gaps with clouds, and the wall of
## a climbing part is the front of the next, higher island. Racers go towards -z.

const HALF := 9.4  # half width of an island
const ROAD := 4.7  # half width of the path and the river
const BEFORE := 17.0
const BEHIND := 26.0
const CELL := 0.55
const WATER := -0.3
const RIVER_BED := -1.7
const SEA := -27.0
const HOLDS: Array[Color] = [Color("#f0506a"), Color("#3aa8e8"), Color("#ffc83d"), Color("#6fd86a"), Color("#b070f0")]

var track: RaceTrack
## The sea and the far clouds stay below the racers while the track goes up.
var sea := Node3D.new()

var _islands: Array[Isle] = []
var _start_arch: Node3D
var _fishes: Array[Dictionary] = []
var _drifting: Array[Node3D] = []
var _time := 0.0

class Isle:
	var from := 0.0
	var to := 0.0
	var level := 0.0
	var has_wall := false  # its front is a climbing wall
	var ends_at_wall := false
	var rivers: Array[Vector2] = []

	## How much of the river is there: 0 on land, 1 in the middle.
	func river(along: float) -> float:
		var most := 0.0
		for part in rivers:
			most = maxf(most, smoothstep(part.x, part.x + 1.6, along) * smoothstep(part.y, part.y - 1.6, along))
		return most


func _init(race_track: RaceTrack, number := 1) -> void:
	track = race_track
	world = number
	_random.randomize()


func _ready() -> void:
	_find_islands()
	for isle in _islands:
		_build_ground(isle)
		_build_cliff(isle)
		_build_plants(isle)
		for river in isle.rivers:
			_build_river(isle, river)
		if isle.has_wall:
			_build_holds(isle)
	for i in track.parts.size():
		if track.parts[i] == "run":
			_build_path(i)
		elif track.parts[i] == "fly":
			_build_clouds(i)
		if i == 0 or track.parts[i] != track.parts[i - 1]:
			for side: float in [-1.0, 1.0]:
				var flag := _flag(track.parts[i])
				# A gap has no ground, so its flag stands on the last piece of land.
				flag.position = Vector3(side * (ROAD + 1.7), track.levels[i], -track.starts[i] + (0.8 if track.parts[i] == "fly" else -0.6))
				add_child(flag)
	_start_arch = _build_arch(0.0, 0.0, "race_start_sign", Color("#ffc83d"))
	_build_line(0.0, 0.0)
	# The finish sign stands behind the line, so it never hides the racers there.
	_build_arch(track.starts.back() + 6.0, track.levels.back(), "race_finish_sign", Color("#ff7a8a"))
	_build_line(track.starts.back(), track.levels.back())
	_build_sea()


func _process(delta: float) -> void:
	_time += delta
	for fish in _fishes:
		_swim(fish)
	for i in _drifting.size():
		_drifting[i].position.y = 0.2 * sin(_time * 0.8 + i * 1.7)


func _find_islands() -> void:
	var now := Isle.new()
	now.from = -BEFORE
	for i in track.parts.size():
		match track.parts[i]:
			"swim":
				if not now.rivers.is_empty() and is_equal_approx(now.rivers[-1].y, track.starts[i]):
					now.rivers[-1].y = track.starts[i + 1]
				else:
					now.rivers.append(Vector2(track.starts[i], track.starts[i + 1]))
			"fly":
				_close(now, track.starts[i])
				now = Isle.new()
				now.from = track.starts[i + 1]
				now.level = track.levels[i + 1]
			"climb":
				now.ends_at_wall = true
				_close(now, track.wall_at(i))
				now = Isle.new()
				now.has_wall = true
				now.from = track.wall_at(i)
				now.level = track.levels[i + 1]
	_close(now, track.starts.back() + BEHIND)


func _close(isle: Isle, to: float) -> void:
	isle.to = to
	if to - isle.from > 0.5:
		_islands.append(isle)


## Half width of the island here. Free ends are round.
func _width(isle: Isle, along: float) -> float:
	var wide := HALF + 0.5 * sin(along * 0.42) + 0.3 * sin(along * 1.13 + 2.0)
	for end: Array in [[along - isle.from, isle.has_wall], [isle.to - along, isle.ends_at_wall]]:
		if not end[1] and end[0] < 4.0:
			var t := 1.0 - maxf(end[0], 0.0) / 4.0
			wide *= lerpf(0.72, 1.0, sqrt(maxf(0.0, 1.0 - t * t)))
	return wide


func _height(isle: Isle, x: float, along: float) -> float:
	var out := absf(x)
	var land := smoothstep(ROAD + 0.4, ROAD + 2.2, out) * (0.12 + 0.16 * sin(x * 0.7) * cos(along * 0.55))
	return isle.level + lerpf(land, RIVER_BED, isle.river(along) * smoothstep(ROAD + 1.3, ROAD + 0.2, out))


func _build_ground(isle: Isle) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var columns := ceili(HALF * 2.0 / CELL) + 1
	var rows := ceili((isle.to - isle.from) / CELL) + 1
	for r in rows:
		var along := lerpf(isle.from, isle.to, float(r) / (rows - 1))
		var wide := _width(isle, along)
		var river := isle.river(along)
		for c in columns:
			var x := lerpf(-wide, wide, float(c) / (columns - 1))
			verts.append(Vector3(x, _height(isle, x, along), -along))
			norms.append(Vector3(_height(isle, x - 0.2, along) - _height(isle, x + 0.2, along), 0.4, _height(isle, x, along + 0.2) - _height(isle, x, along - 0.2)).normalized())
			var beach := river * smoothstep(ROAD + 1.9, ROAD + 1.2, absf(x))
			cols.append(Color(1.0 - beach, (1.0 - river) * smoothstep(ROAD + 0.55, ROAD - 0.3, absf(x)), 0.0, 1.0))
	for r in rows - 1:
		for c in columns - 1:
			var a := r * columns + c
			index.append_array([a, a + columns, a + 1, a + 1, a + columns, a + columns + 1])
	_add_surface(verts, norms, cols, index, _ground_material())


## Earth and stone below the grass. It gets narrower further down.
func _build_cliff(isle: Isle) -> void:
	var around := PackedVector2Array()  # x and distance
	var steps := maxi(4, ceili((isle.to - isle.from) / 1.1))
	const ACROSS := 18
	for i in steps:
		var along := lerpf(isle.from, isle.to, float(i) / steps)
		around.append(Vector2(-_width(isle, along), along))
	for i in ACROSS:
		around.append(Vector2(lerpf(-1.0, 1.0, float(i) / ACROSS) * _width(isle, isle.to), isle.to))
	for i in steps:
		var along := lerpf(isle.to, isle.from, float(i) / steps)
		around.append(Vector2(_width(isle, along), along))
	for i in ACROSS + 1:
		around.append(Vector2(lerpf(1.0, -1.0, float(i) / ACROSS) * _width(isle, isle.from), isle.from))
	var depths := [0.03, -0.45, -0.6, -2.4, -5.0, -8.5, -12.0, -15.5]
	var sizes := [1.0, 1.02, 0.985, 0.97, 0.88, 0.68, 0.42, 0.12]
	if isle.has_wall:
		depths = [0.03, -0.45, -0.6, -4.0, -8.0, -12.0, -16.4, -20.0, -24.0, -28.0]
		sizes = [1.0, 1.02, 0.99, 1.0, 1.01, 1.0, 1.02, 0.8, 0.5, 0.12]
	var grass: Color = LandTheme.of(world).edge
	var bands: Array = LandTheme.of(world).earth
	var is_layered := bands.is_empty()
	if is_layered:
		_add_layers(depths, sizes)
	var middle := (isle.from + isle.to) / 2.0
	var rows: Array[PackedVector3Array] = []
	var colors: Array[PackedColorArray] = []
	for r in depths.size():
		var row := PackedVector3Array()
		var tints := PackedColorArray()
		for i in around.size():
			var at := around[i if i < around.size() - 1 else 0]
			var wave: float = depths[r] * 0.2 if is_layered else float(r)
			var bump := 1.0 if r < 3 else 1.0 + 0.035 * sin(at.y * 1.7 + wave * 2.1 + at.x) + 0.02 * sin(at.y * 4.1 + wave + at.x * 2.0)
			var along := lerpf(middle, at.y, sizes[r])
			if (isle.has_wall and at.y - isle.from < 0.01) or (isle.ends_at_wall and isle.to - at.y < 0.01):
				along = at.y  # walls are straight
			row.append(Vector3(at.x * sizes[r] * bump, isle.level + depths[r] + (0.1 * sin(at.y * 2.3 + at.x * 1.9) if r == 2 else 0.0), -along))
			if r < 2:
				tints.append(grass)
			else:
				tints.append(CanyonModels.stone([5, 3, 2, 1, 4, 0, 2, 3][((r - 2) / 2) % 8]) if is_layered else bands[mini(r - 2, bands.size() - 1)])
		rows.append(row)
		colors.append(tints)
	MeshPainter.new().sheet(rows, colors).add_to(self)


## Many thin layers with sharp edges: every layer has its own two rows.
func _add_layers(depths: Array, sizes: Array) -> void:
	var old_depths := depths.duplicate()
	var old_sizes := sizes.duplicate()
	depths.resize(2)
	sizes.resize(2)
	var now: float = old_depths[2]
	var k := 2
	var count := 0
	while now > old_depths.back():
		var next := maxf(now - [1.3, 0.6, 1.0, 1.6, 0.5][count % 5], old_depths.back())
		for depth: float in [now, next]:
			while k < old_depths.size() - 2 and depth < old_depths[k + 1]:
				k += 1
			depths.append(depth)
			sizes.append(lerpf(old_sizes[k], old_sizes[k + 1], (depth - old_depths[k]) / (old_depths[k + 1] - old_depths[k])) - 0.006 * (count % 2))
		now = next
		count += 1


## Coloured grips, like in a climbing hall, and some stones that stick out.
func _build_holds(isle: Isle) -> void:
	var places: Array[Array] = [[], [], [], [], []]
	var height: float = Rules.data.race.wall.height
	var i := 0
	var y := 0.8
	while y < height - 0.3:
		for lane in 9:
			i += 1
			if _random.randf() < 0.3:
				continue
			var at := Vector3((lane - 4) * 1.12 + _random.randf_range(-0.3, 0.3), isle.level - height + y + _random.randf_range(-0.25, 0.25), -isle.from + 0.05)
			places[i % 5].append(Transform3D(Basis(Vector3.BACK, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.75, 1.25)), at))
		y += 1.05
	for k in HOLDS.size():
		var hold := MeshPainter.new().ball(Vector3.ZERO, Vector3(0.19, 0.13, 0.13), HOLDS[k].darkened(0.1), HOLDS[k].lightened(0.2), Basis.IDENTITY, 10)
		_add_many(hold.build(), places[k])
	var rocks := MeshPainter.new()
	for k in 14:
		var side := -1.0 if k % 2 else 1.0
		var size := _random.randf_range(0.5, 1.1)
		_rock(rocks, Vector3(side * _random.randf_range(ROAD + 1.0, HALF - 0.6), isle.level - height + (0.1 if k < 5 else _random.randf_range(1.0, height - 1.5)), -isle.from + (0.5 if k < 5 else 0.0)), size)
	rocks.add_to(self)


func _build_path(part: int) -> void:
	var at := track.starts[part]
	var level := track.levels[part]
	var fences: Array = []
	var slabs: Array = []
	var along := at + 1.6
	while along < track.starts[part + 1] - 0.6:
		for side: float in [-1.0, 1.0]:
			fences.append(Transform3D(Basis.IDENTITY, Vector3(side * (ROAD + 0.75), level, -along)))
		along += 2.6
	for i in 16:
		slabs.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.9, 1.4)),
			Vector3(_random.randf_range(-ROAD + 0.6, ROAD - 0.6), level + 0.02, -_random.randf_range(at, track.starts[part + 1]))))
	_add_many(_prop("fence").build(), fences)
	_add_many(_prop("slab").build(), slabs)


func _build_river(isle: Isle, river: Vector2) -> void:
	const ACROSS: Array[float] = [-1.35, -1.1, -0.9, -0.5, 0.0, 0.5, 0.9, 1.1, 1.35]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	var steps := ceili((river.y - river.x) / 0.6)
	for i in steps + 1:
		var along := lerpf(river.x, river.y, float(i) / steps)
		for side in ACROSS:
			verts.append(Vector3(side * ROAD, isle.level + WATER, -along))
			norms.append(Vector3.UP)
			cols.append(Color(clampf((isle.level + WATER - _height(isle, side * ROAD, along)) / 1.4, 0.0, 1.0), 0, 0))
	for i in steps:
		for k in ACROSS.size() - 1:
			var a := i * ACROSS.size() + k
			index.append_array([a, a + ACROSS.size(), a + 1, a + 1, a + ACROSS.size(), a + ACROSS.size() + 1])
	_add_water(verts, norms, cols, index, 0.09)
	var pads: Array = []
	for i in ceili((river.y - river.x) / 2.2):
		pads.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(1.1, 1.9)),
			Vector3((1.0 if i % 2 else -1.0) * _random.randf_range(4.3, 4.9), isle.level + WATER + 0.03, -_random.randf_range(river.x + 2.0, river.y - 2.0))))
	_add_many(MeshPainter.new().ball(Vector3.ZERO, Vector3(0.27, 0.03, 0.25), LEAF_DARK, LEAF_LIGHT, Basis.IDENTITY, 12).build(), pads)
	for i in ceili((river.y - river.x) / 6.0):
		var colors: Array = MapLand.FISH.pick_random()
		var node := MapModels.fish(colors[0], colors[1]).add_to(self)
		_fishes.append({"node": node, "x": _random.randf_range(-4.2, 4.2), "from": river.x + 2.5, "to": river.y - 2.5, "at": _random.randf(), "level": isle.level})


## Fishes swim up the river and jump out of the water now and then.
func _swim(fish: Dictionary) -> void:
	var long: float = fish.to - fish.from
	var t := fposmod(fish.at + _time * 1.3 / long, 1.0)
	var jump := clampf((fposmod(t * long / 6.0 + fish.at, 1.0) - 0.7) / 0.25, 0.0, 1.0)
	var node: Node3D = fish.node
	node.position = Vector3(fish.x, fish.level + WATER - 0.1 + 0.95 * sin(jump * PI), -(fish.from + t * long))
	node.rotation = Vector3(-cos(jump * PI) * 0.9 if jump > 0.0 and jump < 1.0 else 0.0, PI + 0.2 * sin(_time * 9.0 + fish.at * 7.0), 0)
	node.scale = Vector3.ONE * 1.4 * clampf(minf(t, 1.0 - t) * 12.0, 0.01, 1.0)


## Clouds below the flying racers, and small islands beside the way.
func _build_clouds(part: int) -> void:
	var from := track.starts[part]
	var level := track.levels[part]
	for layer in 2:
		var places: Array = []
		for i in 13:
			var side := _random.randf_range(-8.5, 8.5)
			var along := from + 2.5 + (i + _random.randf_range(-0.4, 0.4)) * 2.05
			places.append(Transform3D(Basis(Vector3.UP, _random.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * _random.randf_range(0.7, 1.35)), Vector3(side, level + (_random.randf_range(-4.5, -2.4) if layer else _random.randf_range(-2.0, -0.7)), -along)))
		var node := _add_many(_cloud(1.0).build(MeshPainter.toon(false, 0.0, 0.3, 0.0)), places)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drifting.append(node)
	for i in 3:
		var side := -1.0 if i % 2 else 1.0
		var isle := Node3D.new()
		isle.position = Vector3(side * _random.randf_range(8.5, 12.0), level - _random.randf_range(0.5, 3.0), -(from + 6.0 + i * 9.0))
		isle.scale = Vector3.ONE * _random.randf_range(0.8, 1.15)
		add_child(isle)
		var p := MeshPainter.new()
		var tones: Array = LandTheme.of(world).rubble
		p.ball(Vector3(0, -1.1, 0), Vector3(1.9, 1.5, 1.7), tones[0], tones[1], Basis.IDENTITY, 16, func(v: Vector3) -> Vector3: return Vector3(v.x * (0.75 + 0.35 * v.y), v.y, v.z * (0.75 + 0.35 * v.y)))
		p.ball(Vector3(0, 0.1, 0), Vector3(2.1, 0.42, 1.9), tones[2], tones[3], Basis.IDENTITY, 18)
		p.add_to(isle)
		if world > 1:
			var thing: MeshPainter
			match LandTheme.id_of(world):
				"volcano":
					thing = _basalt()
				"canyon":
					thing = [CanyonModels.saguaro(), CanyonModels.hoodoo()][i % 2]
				"moon":
					thing = [MoonModels.star_plant(), MoonModels.rocket()][i % 2]
			thing.add_to(isle, Vector3(0.2, 0.3, 0)).scale = Vector3.ONE * 0.6
			continue
		var trunk := _tree_trunk().add_to(isle, Vector3(0.2, 0.3, 0))
		var crown := _tree_crown(LEAF_DARK if i else Color(0.86, 0.33, 0.50), LEAF_LIGHT if i else Color(1.0, 0.68, 0.74), 0, true).add_to(isle, Vector3(0.2, 0.3 + 2.95 * 0.5, 0), MeshPainter.toon(true, 0.012))
		trunk.scale = Vector3.ONE * 0.5
		crown.scale = Vector3.ONE * 0.5


func _build_plants(isle: Isle) -> void:
	var trunks: Array = []
	var crowns: Array[Array] = [[], [], []]
	var tufts: Array = []
	var flowers: Array[Array] = [[], [], [], []]
	var long := isle.to - isle.from
	for i in ceili(long / 3.6):
		var side := -1.0 if i % 2 else 1.0
		var along := isle.from + 1.8 + (i + _random.randf_range(-0.2, 0.2)) * 3.6
		var size := _random.randf_range(0.42, 0.62)
		if along > isle.to - 1.6 or (isle.ends_at_wall and along > isle.to - 3.0):
			continue
		var at := Vector3(side * _random.randf_range(ROAD + 2.6, _width(isle, along) - 1.1), 0, -along)
		at.y = _height(isle, at.x, along) - 0.05
		var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		trunks.append(Transform3D(turn, at))
		crowns[i % 3].append(Transform3D(turn, at + Vector3(0, 2.95 * size, 0)))
	for i in ceili(long * 3.4):
		var along := _random.randf_range(isle.from + 0.5, isle.to - 0.5)
		var x := (-1.0 if i % 2 else 1.0) * _random.randf_range(ROAD + 1.0, _width(isle, along) - 0.3)
		if isle.river(along) > 0.0 and absf(x) < ROAD + 1.7:
			continue
		var place := Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.8, 1.5)), Vector3(x, _height(isle, x, along), -along))
		if i % 5 < 3:
			tufts.append(place)
		else:
			flowers[i % 4].append(place)
	if world > 1:
		# Every third plant is a tree or cactus, the others are pillars and boulders.
		var is_canyon := LandTheme.id_of(world) == "canyon"
		var is_moon := LandTheme.id_of(world) == "moon"
		var kinds: Array[Array] = [[], [], []]
		for i in trunks.size():
			kinds[i % 3].append(trunks[i])
		if is_moon:
			_add_many(MoonModels.star_plant().build(), kinds[0])
			_add_many(MoonModels.crystals(MoonModels.CYAN).build(MoonModels.glow()), kinds[1])
		else:
			_add_many((CanyonModels.saguaro() if is_canyon else burnt_tree()).build(), kinds[0])
			_add_many((CanyonModels.hoodoo() if is_canyon else _basalt()).build(), kinds[1])
		var rock := MeshPainter.new()
		_rock(rock, Vector3(0, 0.3, 0), 1.5)
		_rock(rock, Vector3(1.4, 0.1, 0.5), 0.8)
		_add_many(rock.build(), kinds[2])
		_add_many(_tuft().build(MeshPainter.toon(false, 0.12)), tufts.slice(0, tufts.size() / 2)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pebble := MeshPainter.new().ball(Vector3(0, 0.05, 0), Vector3(0.2, 0.13, 0.17), LandTheme.of(world).rubble[0], LandTheme.of(world).rubble[3], Basis.IDENTITY, 8)
		_add_many(pebble.build(), flowers[0] + flowers[1])
		if is_canyon:
			_add_many(CanyonModels.barrel().build(), flowers[2].slice(0, flowers[2].size() / 3))
			_add_many(CanyonModels.prickly_pear().build(), flowers[3].slice(0, flowers[3].size() / 4))
		if is_moon:
			_add_many(MoonModels.crystals(MoonModels.VIOLET).build(MoonModels.glow()), flowers[2].slice(0, flowers[2].size() / 4).map(func(place: Transform3D) -> Transform3D: return place.scaled_local(Vector3.ONE * 0.55)))
			_add_many(_crater().build(), flowers[3])
		return
	_add_many(_tree_trunk().build(), trunks)
	var leaves := MeshPainter.toon(true, 0.012)
	_add_many(_tree_crown(LEAF_DARK, LEAF_LIGHT, 0, true).build(leaves), crowns[0])
	_add_many(_tree_crown(MapLand.DARK_CROWN, MapLand.LIGHT_CROWN, 0, true).build(leaves), crowns[1])
	_add_many(_tree_crown(Color(0.86, 0.33, 0.50), Color(1.0, 0.68, 0.74), 0, true).build(leaves), crowns[2])
	_add_many(_tuft().build(MeshPainter.toon(false, 0.12)), tufts).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in PETALS.size():
		_add_many(_flower(PETALS[i]).build(MeshPainter.toon(true, 0.08, 0.0, 0.09, 0.0014)), flowers[i]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A small flat crater for the edge of the track.
func _crater() -> MeshPainter:
	var stone: Array = LandTheme.of(world).stone
	return MeshPainter.new().lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.62, -0.05), Vector2(0.52, 0.12), Vector2(0.42, 0.13), Vector2(0.3, 0.03), Vector2(0, 0.02)]),
		PackedColorArray([stone[0], stone[1], stone[1], stone[0], stone[0].darkened(0.15)]), Basis.IDENTITY, 16)


## The start sign flies away, so it doesn't hide the racers below it.
func lift_start_sign() -> void:
	var tween := create_tween()
	tween.tween_property(_start_arch, "position:y", 16.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(_start_arch.queue_free)


## Two posts with a banner.
func _build_arch(along: float, level: float, key: String, color: Color) -> Node3D:
	var arch := Node3D.new()
	arch.position = Vector3(0, level, -along)
	add_child(arch)
	var p := MeshPainter.new()
	for side: float in [-1.0, 1.0]:
		var x := side * (ROAD + 0.9)
		p.tube(PackedVector3Array([Vector3(x, -0.2, 0), Vector3(x, 5.6, 0), Vector3(x, 5.7, 0)]), PackedFloat32Array([0.26, 0.2, 0.05]), WOOD_DARK, WOOD_LIGHT, 12)
		p.ball(Vector3(x, 5.9, 0), Vector3.ONE * 0.32, MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 14)
	p.ball(Vector3(0, 4.9, 0), Vector3(ROAD + 1.0, 0.75, 0.16), color.darkened(0.1), color.lightened(0.15), Basis.IDENTITY, 32, func(v: Vector3) -> Vector3: return MapModels._boxy(v))
	p.add_to(arch)
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/Fredoka.ttf")
	font.variation_opentype = {2003265652: 700}
	for side: float in [-1.0, 1.0]:
		var sign := Label3D.new()
		sign.text = Rules.text(key)
		sign.font = font
		sign.font_size = 120
		sign.pixel_size = 0.0095
		sign.outline_size = 30
		sign.outline_modulate = AlignBar.LINE
		sign.position = Vector3(0, 4.9, side * 0.24)
		sign.rotation.y = 0.0 if side > 0.0 else PI
		sign.double_sided = false
		arch.add_child(sign)
	return arch


## A line of black and white fields on the ground.
func _build_line(along: float, level: float) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var index := PackedInt32Array()
	const TILE := 0.47
	for r in 3:
		for c in 20:
			var a := verts.size()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				verts.append(Vector3((c - 10 + corner.x) * TILE, 0.03, (r - 1.5 + corner.y) * TILE))
				norms.append(Vector3.UP)
				cols.append(Color.WHITE if (r + c) % 2 else Color("#3a2050"))
			index.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var line := _add_surface(verts, norms, cols, index, MeshPainter.toon(false))
	line.position = Vector3(0, level, -along)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_sea() -> void:
	add_child(sea)
	sea.position.y = SEA
	const WIDE := 320.0
	var water := _add_water(PackedVector3Array([Vector3(-WIDE, 0, -WIDE), Vector3(WIDE, 0, -WIDE), Vector3(-WIDE, 0, WIDE), Vector3(WIDE, 0, WIDE)]),
		PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]), PackedColorArray([Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0)]), PackedInt32Array([0, 1, 2, 1, 3, 2]), 0.05, true)
	water.reparent(sea, false)
	if LandTheme.id_of(world) == "canyon":
		# The race goes through a wide canyon of table mountains.
		for variant in 2:
			var walls: Array = []
			for i in range(variant, ceili((track.starts.back() + 170.0) / 26.0) * 2, 2):
				var side := 1.0 if (i / 2) % 2 else -1.0
				walls.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.85, 1.2)), Vector3(side * _random.randf_range(48, 85), -2, 30.0 - i * 13.0)))
			var mountain := CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 17.0, 40.0, 0.8, 1.7) if variant == 0 else CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 9.0, 46.0, 1.0, 3.9)
			_add_many(mountain.build(), walls).reparent(sea, false)
	if LandTheme.id_of(world) == "moon":
		for variant in 2:
			var stones: Array = []
			for i in range(variant, ceili((track.starts.back() + 150.0) / 12.0), 2):
				var side := 1.0 if (i / 2) % 2 else -1.0
				stones.append(Transform3D(Basis(Vector3(1, 1, 0).normalized(), _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(1.5, 5.0)), Vector3(side * _random.randf_range(24, 60), _random.randf_range(8, 42), 20.0 - i * 12.0)))
			_drifting.append(_add_many(MoonModels.asteroid(variant * 2.3).build(), stones))
			_drifting[-1].reparent(sea, false)
		_add_earth(Vector3(-44, 34, -track.starts.back() - 110.0), 34.0).reparent(sea, false)
	if LandTheme.id_of(world) == "volcano":
		# Behind the finish, beside the way.
		add_volcano(Vector3(-34, -2, -track.starts.back() - 95.0), 52.0).reparent(sea, false)
	# Far clouds and islands lie beside the whole track.
	var clouds: Array = []
	for i in ceili((track.starts.back() + 120.0) / 9.0):
		var side := -1.0 if i % 2 else 1.0
		clouds.append(Transform3D(Basis(Vector3.UP, _random.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * _random.randf_range(1.6, 3.6)), Vector3(side * _random.randf_range(19, 55), _random.randf_range(4, 17), 30.0 - i * 9.0)))
	var node := _add_many(_cloud(1.0).build(MeshPainter.toon(false, 0.0, 0.45, 0.0)), clouds)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.reparent(sea, false)
