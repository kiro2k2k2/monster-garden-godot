@tool
class_name MonsterBody
extends Node3D
## Placeholder monster model with procedural animation.
## Phase 5 replaces it with a .glb model. The rest of the game only uses the
## variables and functions in the "Interface" part.

# --- Interface ---
## 0 = standing still, 1 = walking.
var walk := 0.0
## 0 = calm, 1 = happy dance.
var joy := 0.0
## True while it is chewing.
var munching := false
## Opens the mouth, 0 to 1.
var mouth_open := 0.0


func hop() -> void:
	_hop_time = 0.0


func mouth_position() -> Vector3:
	return _head.to_global(Vector3(0, -0.12, 0.62))


func head_position() -> Vector3:
	return _head.to_global(Vector3(0, 0.55, 0))
# --- end of interface ---


const SKIN := Color(0.52, 0.38, 0.88)
const SKIN_LIGHT := Color(0.70, 0.58, 1.0)
const CREAM := Color(0.98, 0.86, 0.72)
const CREAM_LIGHT := Color(1.0, 0.96, 0.86)
const SPIKE := Color(1.0, 0.56, 0.30)
const SPIKE_LIGHT := Color(1.0, 0.80, 0.42)
const DARK := Color(0.15, 0.08, 0.24)

var _hips: Node3D
var _head: Node3D
var _tail: Node3D
var _mouth: Node3D
var _smile: Node3D
var _ears: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _time := 0.0
var _step := 0.0
var _hop_time := 9.0
var _blink := 2.0


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	_time += delta
	_hop_time += delta
	_step += delta * 9.0 * walk
	var swing := sin(_step)
	var breath := sin(_time * 2.2)
	var dance := sin(_time * 11.0) * joy

	# Hop: squash, jump, land.
	var hop_height := 0.0
	var squash := 0.0
	if _hop_time < 0.7:
		var t := _hop_time / 0.7
		hop_height = sin(clampf((t - 0.15) / 0.65, 0, 1) * PI) * 0.55
		squash = (smoothstep(0.0, 0.12, t) - smoothstep(0.12, 0.22, t)) * 0.2 \
			+ (smoothstep(0.78, 0.85, t) - smoothstep(0.85, 1.0, t)) * 0.2
	hop_height += absf(sin(_time * 7.0)) * 0.16 * joy
	squash += absf(cos(_time * 7.0)) * 0.05 * joy
	if munching:
		squash += 0.03 * sin(_time * 28.0)

	_hips.position.y = 0.2 + absf(swing) * 0.05 * walk
	position.y = hop_height
	scale = Vector3(1.0 + squash * 0.6, 1.0 - squash + breath * 0.012, 1.0 + squash * 0.6)
	_hips.rotation = Vector3(0.06 * walk, swing * 0.06 * walk, swing * 0.05 * walk + dance * 0.13)

	_head.rotation = Vector3(0.03 * breath * (1.0 - walk) - 0.05 * walk, 0, -swing * 0.05 * walk - dance * 0.1)
	_head.rotation.y = sin(_time * 0.6) * 0.16 * (1.0 - walk) * (1.0 - joy)
	_tail.rotation.y = sin(_time * 2.4) * 0.2 + swing * 0.25 * walk + dance * 0.5
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leg_swing := swing * side
		_legs[i].rotation.x = leg_swing * 0.7 * walk
		_legs[i].position.y = 0.24 + maxf(0.0, cos(_step) * side) * 0.1 * walk
		_arms[i].rotation.x = -leg_swing * 0.6 * walk - 0.9 * float(munching)
		_arms[i].rotation.z = side * (0.12 + 0.04 * breath + 2.0 * joy * (0.85 + 0.15 * sin(_time * 14.0)))
		_ears[i].rotation.z = side * (0.07 * breath - 0.16 * absf(swing) * walk - 0.9 * hop_height + 0.1 * dance)

	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.2)
	var eye_height := 0.12 if _blink < 0.0 else 1.0
	for eye in _eyes:
		eye.scale.y = eye_height

	var open := mouth_open
	if munching:
		open = 0.35 + 0.35 * sin(_time * 28.0)
	open = maxf(open, joy * 0.7)
	_mouth.visible = open > 0.03
	_mouth.scale = Vector3(0.6 + 0.4 * open, maxf(open, 0.05), 1.0)
	_smile.visible = not _mouth.visible


func _build() -> void:
	_hips = _pivot(self, Vector3(0, 0.2, 0))

	var body := MeshPainter.new()
	body.ball(Vector3(0, 0.36, 0), Vector3(0.50, 0.46, 0.44), SKIN, SKIN_LIGHT, Basis.IDENTITY, 24)
	body.ball(Vector3(0, 0.33, 0.13), Vector3(0.37, 0.36, 0.355), CREAM, CREAM_LIGHT, Basis.IDENTITY, 20)
	for i in 2:
		body.ball(Vector3(0, 0.6 - 0.27 * i, -0.38 - 0.05 * i), Vector3(0.085, 0.16, 0.13), SPIKE, SPIKE_LIGHT, Basis(Vector3.RIGHT, -0.6 - 0.35 * i), 12)
	body.add_to(_hips)

	_tail = _pivot(_hips, Vector3(0, 0.14, -0.33))
	var tail := MeshPainter.new()
	tail.tube(PackedVector3Array([Vector3(0, 0, 0.12), Vector3(0, -0.02, -0.12), Vector3(0, 0.03, -0.34), Vector3(0, 0.16, -0.54), Vector3(0, 0.3, -0.62), Vector3(0, 0.32, -0.63)]),
		PackedFloat32Array([0.24, 0.21, 0.16, 0.12, 0.09, 0.01]), SKIN, SKIN_LIGHT, 12)
	for side: float in [-1.0, 0.0, 1.0]:
		tail.ball(Vector3(side * 0.1, 0.42 - absf(side) * 0.05, -0.68), Vector3(0.075, 0.17, 0.06), SPIKE, SPIKE_LIGHT, Basis(Vector3.BACK, -side * 0.7), 10)
	tail.add_to(_tail)

	for side: float in [-1.0, 1.0]:
		var leg := _pivot(self, Vector3(side * 0.25, 0.24, 0))
		var foot := MeshPainter.new()
		foot.ball(Vector3(0, -0.02, 0), Vector3(0.19, 0.2, 0.2), SKIN, SKIN_LIGHT, Basis.IDENTITY, 14)
		foot.ball(Vector3(side * 0.02, -0.13, 0.09), Vector3(0.21, 0.12, 0.27), SKIN, SKIN_LIGHT, Basis.IDENTITY, 16)
		for toe: float in [-1.0, 0.0, 1.0]:
			foot.ball(Vector3(side * 0.02 + toe * 0.115, -0.15, 0.32 - absf(toe) * 0.045), Vector3(0.055, 0.055, 0.075), CREAM, CREAM_LIGHT, Basis.IDENTITY, 8)
		foot.add_to(leg)
		_legs.append(leg)

		var arm := _pivot(_hips, Vector3(side * 0.42, 0.55, 0.04))
		var hand := MeshPainter.new()
		hand.tube(PackedVector3Array([Vector3(-side * 0.08, 0.02, 0), Vector3(side * 0.07, -0.1, 0.03), Vector3(side * 0.12, -0.24, 0.08)]),
			PackedFloat32Array([0.13, 0.12, 0.11]), SKIN_LIGHT, SKIN, 12)
		hand.ball(Vector3(side * 0.125, -0.29, 0.1), Vector3(0.145, 0.135, 0.145), SKIN, SKIN_LIGHT, Basis.IDENTITY, 14)
		hand.add_to(arm)
		_arms.append(arm)

	_head = _pivot(_hips, Vector3(0, 0.98, 0.06))
	var head := MeshPainter.new()
	# Wide head with a heavy jaw.
	head.ball(Vector3(0, 0.02, 0), Vector3(0.60, 0.46, 0.50), SKIN, SKIN_LIGHT, Basis.IDENTITY, 28,
		func(p: Vector3) -> Vector3: return Vector3(p.x * (1.0 - 0.13 * p.y), p.y, p.z))
	head.ball(Vector3(0, -0.14, 0.30), Vector3(0.36, 0.23, 0.27), CREAM, CREAM_LIGHT, Basis.IDENTITY, 20)
	for side: float in [-1.0, 1.0]:
		head.tube(PackedVector3Array([Vector3(side * 0.24, 0.34, 0.08), Vector3(side * 0.31, 0.5, 0.08), Vector3(side * 0.33, 0.62, 0.13), Vector3(side * 0.31, 0.71, 0.2)]),
			PackedFloat32Array([0.12, 0.095, 0.06, 0.008]), Color(0.93, 0.66, 0.34), Color(1.0, 0.92, 0.62), 12)
		head.ball(Vector3(side * 0.43, -0.09, 0.31), Vector3(0.1, 0.065, 0.05), Color(1.0, 0.52, 0.66), Color(0, 0, 0, 0), Basis(Vector3.UP, side * 0.75), 10)
	head.ball(Vector3(0, 0.36, -0.22), Vector3(0.09, 0.17, 0.14), SPIKE, SPIKE_LIGHT, Basis(Vector3.RIGHT, -0.4), 12)
	head.ball(Vector3(0, 0.0, 0.545), Vector3(0.085, 0.055, 0.05), Color(0.36, 0.20, 0.45), Color(0.52, 0.34, 0.60), Basis.IDENTITY, 10)
	head.add_to(_head)

	for side: float in [-1.0, 1.0]:
		var eye := _pivot(_head, Vector3(side * 0.255, 0.1, 0.42))
		eye.rotation.y = side * 0.42
		var ball := MeshPainter.new()
		ball.ball(Vector3.ZERO, Vector3(0.098, 0.135, 0.06), DARK, Color(0.24, 0.12, 0.36), Basis.IDENTITY, 14)
		ball.add_to(eye, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))
		var shine := MeshPainter.new()
		shine.ball(Vector3(-0.03, 0.05, 0.05), Vector3(0.036, 0.042, 0.016), Color.WHITE, Color(0, 0, 0, 0), Basis.IDENTITY, 8)
		shine.ball(Vector3(0.035, -0.055, 0.05), Vector3(0.018, 0.02, 0.012), Color(0.85, 0.8, 1), Color(0, 0, 0, 0), Basis.IDENTITY, 8)
		shine.add_to(eye, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.7, 0.0))
		_eyes.append(eye)

		var ear := _pivot(_head, Vector3(side * 0.5, 0.14, -0.04))
		var flap := MeshPainter.new()
		var tilt := Basis(Vector3.BACK, side * -0.42)
		flap.ball(tilt * Vector3(side * 0.27, 0, 0), Vector3(0.34, 0.19, 0.09), SKIN, SKIN_LIGHT, tilt, 16)
		flap.ball(tilt * Vector3(side * 0.28, -0.01, 0.05), Vector3(0.24, 0.115, 0.06), Color(1.0, 0.60, 0.68), Color(1.0, 0.76, 0.78), tilt, 14)
		flap.add_to(ear)
		_ears.append(ear)

	_smile = _pivot(_head, Vector3(0, -0.15, 0))
	var smile := MeshPainter.new()
	var curve := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 9:
		var t := i / 4.0 - 1.0
		curve.append(Vector3(t * 0.14, 0.045 * t * t - 0.03, 0.572 - 0.035 * t * t))
		radii.append(0.013 if i % 8 else 0.004)
	smile.tube(curve, radii, DARK, DARK, 6)
	smile.ball(Vector3(0.085, -0.045, 0.565), Vector3(0.026, 0.038, 0.02), Color.WHITE, Color(0, 0, 0, 0), Basis.IDENTITY, 8)
	smile.add_to(_smile, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))

	_mouth = _pivot(_head, Vector3(0, -0.17, 0.5))
	var mouth := MeshPainter.new()
	mouth.ball(Vector3.ZERO, Vector3(0.15, 0.12, 0.085), Color(0.35, 0.08, 0.20), Color(0.45, 0.12, 0.25), Basis.IDENTITY, 14)
	mouth.ball(Vector3(0, -0.05, 0.035), Vector3(0.09, 0.05, 0.055), Color(1.0, 0.48, 0.55), Color(0, 0, 0, 0), Basis.IDENTITY, 10)
	mouth.add_to(_mouth, Vector3.ZERO, MeshPainter.toon(false, 0.0, 0.0, 0.0))
	_mouth.visible = false


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node
