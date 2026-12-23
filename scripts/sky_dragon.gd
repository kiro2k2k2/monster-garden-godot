class_name SkyDragon
extends Node3D
## A long red dragon for the intro and the ending. Its body follows its head along a path, and things
## can sit on its back.

const SEGMENTS := 100
const CLOSE := 0.37  # distance of two segments, compared with their size
const NECK := 0.75  # from the middle of the head to the first segment
const RED := Color("#d8202c")
const RED_LIGHT := Color("#ff5a40")
const GOLD := Color("#f5a51c")
const GOLD_LIGHT := Color("#ffe27a")
const LEGS: Array[int] = [13, 17, 48, 52]

var path := Curve3D.new()
## How far the head has flown.
var travelled := 0.0
## 0 = the body waves strongly, 1 = it only breathes.
var calm := 0.0
## 0 = looks ahead, 1 = looks at the player.
var look_at_player := 0.0

var _time := 0.0
var _body := MultiMesh.new()
var _places: Array[float] = []  # how far each segment is behind the head
var _head := Node3D.new()
var _jaw: Node3D
var _whiskers: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _tail: Node3D


func _ready() -> void:
	var behind := NECK
	for i in SEGMENTS:
		_places.append(behind)
		behind += _radius(i) * CLOSE
	_build_body()
	_build_head()
	for i in LEGS.size():
		_legs.append(_build_leg())
	var tuft := MeshPainter.new()
	for i in 5:
		var side := (i - 2) * 0.32
		tuft.ball(Vector3(sin(side) * 0.45, 0.1 * (1 - absi(i - 2)), -0.35 - 0.25 * cos(side)), Vector3(0.13, 0.09, 0.45 - 0.07 * absi(i - 2)), GOLD, GOLD_LIGHT, Basis(Vector3.UP, -side), 12)
	_tail = tuft.add_to(self)
	_place()


func _process(delta: float) -> void:
	_time += delta
	_place()


func length() -> float:
	return path.get_baked_length()


## Middle of the body this far behind the head, looking along the way.
func spine(behind: float) -> Transform3D:
	var at := travelled - behind
	var now := _point(at)
	var ahead := (_point(at + 0.3) - _point(at - 0.3)).normalized()
	var side := Vector3.UP.cross(ahead).normalized()
	return Transform3D(Basis(side, ahead.cross(side), ahead), now)


## Where something can sit on the back.
func seat(behind: float) -> Transform3D:
	var place := spine(behind)
	place.origin += place.basis.y * (_radius(clampi(_places.bsearch(behind), 0, SEGMENTS - 1)) - 0.04)
	return place


func _point(at: float) -> Vector3:
	# Before the path begins, the body lies straight behind it.
	var now := path.sample_baked(maxf(at, 0.0), true)
	if at < 0.0:
		now += (path.sample_baked(0.0) - path.sample_baked(0.5)) * -at * 2.0
	now.y += sin(at * 0.85 - _time * 2.2) * lerpf(0.32, 0.07, calm)
	return now


func _radius(segment: int) -> float:
	var t := float(segment) / SEGMENTS
	return lerpf(0.46, 0.66, smoothstep(0.0, 0.2, t)) * (1.0 - 0.82 * smoothstep(0.45, 1.0, t))


func _place() -> void:
	for i in SEGMENTS:
		var place := spine(_places[i])
		_body.set_instance_transform(i, place.scaled_local(Vector3.ONE * _radius(i)))
	var head := spine(0.0)
	var camera := get_viewport().get_camera_3d()
	if camera and look_at_player > 0.0:
		var way := (to_local(camera.global_position) + Vector3(-3, 0, 0) - head.origin).normalized()
		var side := Vector3.UP.cross(way).normalized()
		head.basis = Basis(head.basis.get_rotation_quaternion().slerp(Basis(side, way.cross(side), way).get_rotation_quaternion(), look_at_player))
	head.basis = head.basis * Basis(Vector3.BACK, sin(_time * 1.7) * 0.08)
	_head.transform = head
	_jaw.rotation.x = 0.22 + 0.12 * sin(_time * 3.0)
	for i in _whiskers.size():
		_whiskers[i].rotation = Vector3(0.12 * sin(_time * 2.6 + i), 0.18 * sin(_time * 2.0 + i * 2.0), 0)
	for i in _legs.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var place := spine(_places[LEGS[i]])
		place.origin += place.basis * Vector3(side * 0.42, -0.35, 0)
		place.basis = place.basis * Basis(Vector3.RIGHT, 0.35 * sin(_time * 4.0 + i * 1.7) * (1.0 - 0.7 * calm)) * Basis(Vector3.BACK, side * 0.45)
		_legs[i].transform = place
	var last := spine(_places[-1])
	last.basis = last.basis * Basis(Vector3.UP, 0.25 * sin(_time * 3.0))
	_tail.transform = last


func _build_body() -> void:
	var p := MeshPainter.new()
	p.ball(Vector3.ZERO, Vector3(1.0, 1.0, 0.72), RED, RED_LIGHT, Basis.IDENTITY, 16)
	p.ball(Vector3(0, -0.2, 0.06), Vector3(0.72, 0.86, 0.52), GOLD, GOLD_LIGHT, Basis.IDENTITY, 14)
	# Fins at both sides of the back, so the middle is free to sit on.
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.62, 0.78, -0.1), Vector3(0.1, 0.34, 0.2), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, -side * 0.55) * Basis(Vector3.RIGHT, -0.4), 8)
	_body.transform_format = MultiMesh.TRANSFORM_3D
	_body.mesh = p.build()
	_body.instance_count = SEGMENTS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _body
	# It moves all the time, so its real borders are never known.
	node.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	add_child(node)


func _build_leg() -> Node3D:
	var p := MeshPainter.new()
	p.tube(PackedVector3Array([Vector3(0, 0.15, 0), Vector3(0, -0.2, -0.12), Vector3(0, -0.5, 0.02), Vector3(0, -0.56, 0.05)]), PackedFloat32Array([0.24, 0.19, 0.13, 0.02]), RED_LIGHT, RED, 10)
	p.ball(Vector3(0, -0.55, 0.1), Vector3(0.18, 0.12, 0.2), RED, RED_LIGHT, Basis.IDENTITY, 10)
	for i in 3:
		p.ball(Vector3((i - 1) * 0.13, -0.6, 0.3), Vector3(0.05, 0.05, 0.12), GOLD, GOLD_LIGHT, Basis(Vector3.RIGHT, 0.4), 8)
	return p.add_to(self)


## Big round eyes, a golden snout, antlers, a mane and long whiskers. Looks to +Z.
func _build_head() -> void:
	add_child(_head)
	var white := Color.WHITE
	var dark := Color("#2a1020")
	var mane := Color("#ff8a1c")
	var p := MeshPainter.new()
	p.ball(Vector3(0, 0.12, 0), Vector3(0.78, 0.7, 0.78), RED, RED_LIGHT, Basis.IDENTITY, 24)
	p.ball(Vector3(0, 0.0, 0.78), Vector3(0.52, 0.32, 0.55), RED, RED_LIGHT, Basis.IDENTITY, 20)
	p.ball(Vector3(0, 0.16, 1.16), Vector3(0.36, 0.2, 0.2), GOLD, GOLD_LIGHT, Basis.IDENTITY, 16)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.18, 0.2, 1.3), Vector3(0.06, 0.05, 0.05), dark, dark, Basis.IDENTITY, 8)
		p.ball(Vector3(side * 0.36, 0.5, 0.5), Vector3(0.27, 0.3, 0.2), white, white, Basis(Vector3.UP, side * 0.35), 18)
		p.ball(Vector3(side * 0.37, 0.5, 0.65), Vector3(0.15, 0.19, 0.1), dark, dark, Basis(Vector3.UP, side * 0.3), 14)
		p.ball(Vector3(side * 0.33, 0.59, 0.74), Vector3(0.055, 0.065, 0.03), white, white, Basis.IDENTITY, 8)
		p.ball(Vector3(side * 0.38, 0.84, 0.5), Vector3(0.28, 0.09, 0.13), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, side * 0.35), 12)
		p.ball(Vector3(side * 0.62, 0.05, 0.55), Vector3(0.15, 0.1, 0.1), Color("#ff9a8a"), Color("#ffc0b0"), Basis.IDENTITY, 10)
		# Antlers
		ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.3, 0.7, -0.1), Vector3(side * 0.5, 1.15, -0.35), Vector3(side * 0.55, 1.6, -0.75)]), PackedFloat32Array([0.12, 0.09, 0.03]), GOLD, GOLD_LIGHT, true)
		ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.48, 1.12, -0.32), Vector3(side * 0.72, 1.3, -0.2), Vector3(side * 0.85, 1.55, -0.2)]), PackedFloat32Array([0.075, 0.06, 0.025]), GOLD, GOLD_LIGHT, true)
		# Ears
		p.ball(Vector3(side * 0.82, 0.55, -0.15), Vector3(0.32, 0.13, 0.1), RED, RED_LIGHT, Basis(Vector3.BACK, side * 0.45), 12)
		# Fangs
		p.ball(Vector3(side * 0.27, -0.24, 1.12), Vector3(0.055, 0.13, 0.055), white, white, Basis.IDENTITY, 8)
	for i in 11:  # mane
		var a := lerpf(-2.3, 2.3, i / 10.0)
		var out := Vector3(sin(a), cos(a), 0)
		p.ball(out * 0.72 + Vector3(0, 0.1, -0.35), Vector3(0.17, 0.36, 0.2), mane, GOLD_LIGHT, Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, -0.75), 12)
	p.add_to(_head)
	var jaw := MeshPainter.new()
	jaw.ball(Vector3(0, -0.05, 0.5), Vector3(0.42, 0.14, 0.5), RED, RED_LIGHT, Basis.IDENTITY, 16)
	jaw.ball(Vector3(0, 0.04, 0.5), Vector3(0.32, 0.08, 0.4), Color("#ff7a9a"), Color("#ffa0b4"), Basis.IDENTITY, 14)
	for i in 3:
		jaw.ball(Vector3((i - 1) * 0.16, -0.25, 0.75), Vector3(0.09, 0.26 - 0.05 * absi(i - 1), 0.09), mane, GOLD_LIGHT, Basis(Vector3.RIGHT, 0.35), 10)
	_jaw = jaw.add_to(_head, Vector3(0, -0.24, 0.42))
	for side: float in [-1.0, 1.0]:
		var whisker := MeshPainter.new()
		ItemModels._curved(whisker, PackedVector3Array([Vector3.ZERO, Vector3(side * 0.5, 0.18, 0.1), Vector3(side * 1.0, -0.05, -0.35), Vector3(side * 1.5, 0.15, -0.9)]), PackedFloat32Array([0.055, 0.05, 0.035, 0.01]), GOLD, GOLD_LIGHT)
		_whiskers.append(whisker.add_to(_head, Vector3(side * 0.3, 0.1, 1.2)))
