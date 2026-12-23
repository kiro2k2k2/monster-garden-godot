class_name GardenView
extends Scenery
## What can be seen from the garden while the player is on another island than Noob
## Island: far mountains, smoke, clouds and the Earth. The sky and the sea are painted by
## LandTheme. The garden island itself never changes.

## The middle of the view when the game starts, between the hut and the big tree.
const EYE := Vector3(3.3, 0.0, 10.3)
const VIEW_YAW := 0.524
const CLOUDS_END := 80.0
const SMOKE_DARK := Color("#4d3b52")
const SMOKE_LIGHT := Color("#a58793")

var _clouds: Array[Node3D] = []
var _smoke: Array[Node3D] = []
var _crater := Vector3.ZERO
var _asteroids: Array[Node3D] = []
var _time := 0.0


func _init(number: int) -> void:
	world = number
	_random.seed = number * 11


func _ready() -> void:
	match LandTheme.id_of(world):
		"volcano": _build_volcano()
		"canyon": _build_canyon()
		"moon": _build_moon()


func _process(delta: float) -> void:
	_time += delta
	for i in _clouds.size():
		_clouds[i].position.x += delta * (0.25 + 0.05 * (i % 3))
		if _clouds[i].position.x > CLOUDS_END:
			_clouds[i].position.x = -CLOUDS_END
	for i in _smoke.size():
		# Every puff rises, grows, drifts with the wind and dissolves.
		var t := fposmod(_time * 0.045 + float(i) / _smoke.size(), 1.0)
		_smoke[i].position = _crater + Vector3(9.0 * t * t, 15.0 * t, 0.8 * sin(i * 2.4))
		_smoke[i].scale = Vector3.ONE * lerpf(1.1, 3.8, t) * smoothstep(1.0, 0.75, t) * smoothstep(0.0, 0.08, t)
	for i in _asteroids.size():
		_asteroids[i].rotate_y(delta * 0.05 * (1.0 + i % 3))
		_asteroids[i].position.y += delta * 0.25 * cos(_time * 0.3 + i)


## A place in the sea. "side" is the angle from the middle of the first view, positive to the right.
func _far(side: float, distance: float, height := 0.0) -> Vector3:
	var yaw := VIEW_YAW - side
	return EYE + Vector3(-sin(yaw) * distance, height, -cos(yaw) * distance)


func _build_volcano() -> void:
	const SIZE := 17.0
	var at := _far(0.0, 78.0, -0.4)
	add_volcano(at, SIZE)
	_crater = at + Vector3(0, SIZE * 0.6, 0)
	var puff := MeshPainter.new()
	puff.ball(Vector3.ZERO, Vector3(1.1, 0.9, 1.0), SMOKE_DARK, SMOKE_LIGHT, Basis.IDENTITY, 14)
	puff.ball(Vector3(0.8, 0.25, 0.1), Vector3(0.75, 0.65, 0.7), SMOKE_DARK, SMOKE_LIGHT, Basis.IDENTITY, 12)
	for i in 9:
		_smoke.append(_without_shadow(puff.add_to(self, at, MeshPainter.toon(false, 0.0, 0.25, 0.0))))
	add_volcano(_far(2.7, 95.0, -0.4), 13.0)
	# Black rocks in the lava, some with a burnt tree.
	for i in 9:
		var rocks := Node3D.new()
		rocks.position = _far([0.42, -0.5, 1.1, 1.7, 2.2, 3.0, -2.4, -1.7, -1.1][i], _random.randf_range(44, 64), -0.2)
		rocks.rotation.y = _random.randf() * TAU
		rocks.scale = Vector3.ONE * _random.randf_range(1.6, 2.4)
		add_child(rocks)
		var base := MeshPainter.new()
		_rock(base, Vector3.ZERO, 1.9)
		_rock(base, Vector3(1.7, -0.1, 0.5), 1.1)
		base.add_to(rocks)
		_basalt().add_to(rocks, Vector3(-0.4, 0.8, 0))
		if i % 2 == 0:
			burnt_tree().add_to(rocks, Vector3(1.2, 0.8, 0.5))
	_add_clouds(12, SMOKE_DARK, SMOKE_LIGHT, 0.15)


## Table mountains stand in the sea on both sides of the setting sun.
func _build_canyon() -> void:
	# Angle, distance, half width, height.
	for spot: Array in [[-0.25, 78.0, 8.0, 15.0], [0.235, 74.0, 6.0, 13.0], [0.42, 92.0, 10.0, 19.0], [-0.5, 92.0, 10.0, 21.0], [-0.78, 70.0, 6.0, 15.0],
			[0.85, 84.0, 11.0, 18.0], [1.35, 66.0, 6.0, 16.0], [1.75, 90.0, 12.0, 20.0], [2.3, 74.0, 8.0, 15.0], [2.75, 86.0, 7.0, 21.0], [-2.95, 70.0, 9.0, 14.0], [-2.4, 88.0, 11.0, 20.0], [-1.9, 66.0, 5.0, 16.0], [-1.45, 84.0, 11.0, 18.0], [-1.0, 72.0, 7.0, 15.0]]:
		CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, spot[2], spot[3], 0.85, spot[0] * 9.0).add_to(self, _far(spot[0], spot[1], -0.4))
	for spot: Vector3 in [Vector3(0.7, 50.0, 0.2), Vector3(-2.7, 52.0, 1.1), Vector3(2.0, 50.0, -0.6)]:
		var arch := CanyonModels.arch().add_to(self, _far(spot.x, spot.y, -0.5))
		arch.scale = Vector3.ONE * 2.6
		arch.rotation.y = VIEW_YAW - spot.x + spot.z
	_add_clouds(9, Color("#e58a92"), Color("#fff0d0"), 0.45)


func _build_moon() -> void:
	_add_earth(_far(0.0, 130.0, 17.5), 15.5)
	for i in 14:
		var side := TAU * i / 14.0 + 0.24
		var stone := MoonModels.asteroid(i * 1.7).add_to(self, _far(side, _random.randf_range(48, 85), _random.randf_range(9, 32)))
		stone.scale = Vector3.ONE * _random.randf_range(1.0, 3.2)
		stone.rotation = Vector3(_random.randf(), _random.randf(), _random.randf()) * TAU
		_asteroids.append(_without_shadow(stone))
	# Small moon rocks with crystals float in the sea of stars.
	for i in 7:
		var rocks := Node3D.new()
		rocks.position = _far([0.4, -0.45, 1.2, 2.0, 2.8, -2.2, -1.3][i], _random.randf_range(42, 60), -0.3)
		rocks.rotation.y = _random.randf() * TAU
		rocks.scale = Vector3.ONE * _random.randf_range(1.7, 2.4)
		add_child(rocks)
		var base := MeshPainter.new()
		_rock(base, Vector3.ZERO, 1.9)
		_rock(base, Vector3(1.7, -0.1, 0.5), 1.1)
		base.add_to(rocks)
		MoonModels.crystals(MoonModels.CYAN if i % 2 else MoonModels.VIOLET).add_to(rocks, Vector3(-0.2, 1.1, 0), MoonModels.glow())


func _add_clouds(count: int, low: Color, high: Color, glow: float) -> void:
	for i in count:
		var a := TAU * i / count + 0.3
		var distance := _random.randf_range(45, 68)
		var cloud := _cloud(_random.randf_range(2.2, 3.8), low, high).add_to(self, Vector3(cos(a) * distance, _random.randf_range(16, 28), sin(a) * distance), MeshPainter.toon(false, 0.0, glow, 0.0))
		_clouds.append(_without_shadow(cloud))


func _without_shadow(node: MeshInstance3D) -> MeshInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
