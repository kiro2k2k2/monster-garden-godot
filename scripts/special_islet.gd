class_name SpecialIslet
extends Node3D
## The small island of the Special Boss. It swims in the sea beside the paths and
## follows the monster, on the side where the monster is nearer to the water. To change
## the side it dives.

const BESIDE := 17.0
## It is this far ahead of the monster, so that the camera sees it.
const AHEAD := 4.5
const SIZE := 2.8
const DEEP := -6.0
const FASTEST := 7.0

var stop := MapStop.new("special")
## Number of the island it belongs to.
var world := 1
## The monster. The islet stays where it is without it.
var target: Node3D
## It doesn't swim further north than this.
var last_z := -INF
## It dives for good when the Special Boss has been tried.
var is_gone := false

var _side := 1.0
var _up := 1.0  # 0 is under the water
var _time := 0.0
var _foam_wait := 0.0


func _ready() -> void:
	var ground := MeshPainter.new()
	var outline := PackedVector2Array([Vector2(SIZE + 0.7, -1.6), Vector2(SIZE + 0.35, -0.55), Vector2(SIZE, -0.2), Vector2(SIZE - 0.3, -0.04), Vector2(SIZE - 0.45, 0.02), Vector2(0, 0.02)])
	var is_black := LandTheme.is_volcano(world)
	var sand := LandTheme.BASALT_LIGHT if is_black else Color("#ffe3a0")
	var grass := LandTheme.ROCK_LIGHT if is_black else Color("#8be05a")
	var low := LandTheme.BASALT if is_black else Color("#c98f5a")
	var side := LandTheme.ROCK if is_black else Color("#e8c07a")
	ground.lathe(Vector3.ZERO, outline, PackedColorArray([low, side, sand, sand, grass, grass]), Basis.IDENTITY, 36)
	ground.add_to(self)
	add_child(stop)
	var rocks := MeshPainter.new()
	for place: Vector3 in [Vector3(-2.35, -0.2, 0.9), Vector3(2.1, -0.2, 1.5), Vector3(-0.6, -0.25, 2.6)]:
		rocks.ball(place, Vector3(0.45, 0.36, 0.4), Scenery.STONE_DARK, Scenery.STONE_LIGHT, Basis(Vector3.UP, place.x), 9)
	rocks.add_to(self)
	var palm := Node3D.new()
	palm.position = Vector3(1.75, -0.1, -1.75)
	palm.rotation.y = 0.8  # it leans away from the star
	palm.scale = Vector3.ONE * 0.62
	add_child(palm)
	if is_black:
		Scenery.burnt_tree().add_to(palm)
	else:
		Scenery.palm_trunk().add_to(palm)
		Scenery.palm_leaves().add_to(palm, Vector3(1.0, 3.1, 0), MeshPainter.toon(true, 0.03))
	var foam := MeshPainter.new()
	var white := LandTheme.LAVA_LIGHT if is_black else Color(0.9, 1.0, 1.0)
	foam.lathe(Vector3.ZERO, PackedVector2Array([Vector2(SIZE + 0.72, 0), Vector2(SIZE + 0.7, 0.03), Vector2(SIZE + 0.1, 0.03)]), PackedColorArray([white, white, white]), Basis.IDENTITY, 36)
	foam.add_to(self, Vector3(0, 0.03 - MapWay.LEVEL, 0), MeshPainter.toon(false, 0.0, 0.6, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Goes to its place without swimming there.
func jump_to_target() -> void:
	_side = _wanted_side()
	_up = 0.0 if is_gone else 1.0
	position = Vector3(BESIDE * _side, 0, _wanted_z())
	_show()


func _wanted_side() -> float:
	# The middle path sees it on the right, where no box covers it.
	return -1.0 if target.position.x < -MapLand.LANE * 0.55 else 1.0


func _wanted_z() -> float:
	return maxf(target.position.z, last_z) - AHEAD


func _process(delta: float) -> void:
	_time += delta
	if not target:
		return
	var is_diving := is_gone or _wanted_side() != _side
	var before := _up
	_up = move_toward(_up, 0.0 if is_diving else 1.0, delta * 1.3)
	if (before > 0.6) != (_up > 0.6):
		_splash()
	if _up == 0.0 and not is_gone:
		_side = _wanted_side()
		position.z = _wanted_z()
	var way := (_wanted_z() - position.z) * (1.0 - exp(-2.5 * delta))
	way = clampf(way, -FASTEST * delta, FASTEST * delta)
	position.x = BESIDE * _side
	position.z += way
	_show()
	_foam_wait -= delta
	if absf(way) > 1.5 * delta and _up == 1.0 and _foam_wait <= 0.0:
		_foam_wait = 0.12
		Effects.puff(get_parent(), Vector3(position.x + randf_range(-2.2, 2.2), 0.1, position.z - signf(way) * (SIZE + 0.5)), LandTheme.splash_colors(world)[0], Vector3(0, 0.5, -signf(way) * 0.8), 0.8, 2.2)


func _show() -> void:
	visible = _up > 0.0
	position.y = lerpf(DEEP, MapWay.LEVEL, smoothstep(0.0, 1.0, _up)) + 0.05 * sin(_time * 1.6)
	rotation.z = 0.02 * sin(_time * 1.1)


func _splash() -> void:
	for i in 14:
		var out := Vector2.from_angle(TAU * i / 14.0)
		Effects.puff(get_parent(), Vector3(position.x + out.x * SIZE, 0.1, position.z + out.y * SIZE), LandTheme.splash_colors(world)[i % 2], Vector3(out.x, randf_range(1.4, 2.4), out.y), 0.8, 2.6)
