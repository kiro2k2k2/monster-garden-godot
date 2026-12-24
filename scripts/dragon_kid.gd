class_name DragonKid
extends Node3D
## The child of the red sky dragon. It stands on two legs in front of its tent at the
## resting spots and keeps a little shop for relics. Looks to +Z, about 1.4 high.

const MIDDLE := Vector3(0, 0.7, 0)
const CLICK_RADIUS := 0.8
const WAVE_SECONDS := 2.2
const RED := SkyDragon.RED
const RED_LIGHT := SkyDragon.RED_LIGHT
const GOLD := SkyDragon.GOLD
const GOLD_LIGHT := SkyDragon.GOLD_LIGHT
const MANE := Color("#ff8a1c")
const DARK := Color("#2a1020")
const BAG := Color("#3a8fd0")
const BAG_LIGHT := Color("#8fd4ff")
const HEAD := Vector3(0, 0.86, 0.03)
const ARM := Vector3(0.27, 0.56, 0.04)

## The same meshes for all of them: part -> mesh.
static var _meshes: Dictionary = {}

var _time := randf() * TAU
var _wave := 0.0
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _arms: Array[Node3D] = []


func _ready() -> void:
	if _meshes.is_empty():
		for part: String in ["body", "head", "tail", "arm_left", "arm_right"]:
			var p := MeshPainter.new()
			call("_paint_" + part.get_slice("_", 0), p, -1.0 if part == "arm_left" else 1.0)
			_meshes[part] = p.build()
	_body = _part("body", Vector3.ZERO, self)
	_tail = _part("tail", Vector3(0, 0.26, -0.2), _body)
	_head = _part("head", HEAD, _body)
	for side: float in [-1.0, 1.0]:
		_arms.append(_part("arm_left" if side < 0.0 else "arm_right", ARM * Vector3(side, 1, 1), _body))
	_pose()


func _part(what: String, at: Vector3, parent: Node3D) -> Node3D:
	var node := MeshInstance3D.new()
	node.mesh = _meshes[what]
	node.position = at
	parent.add_child(node)
	return node


## Greets the player.
func wave() -> void:
	_wave = WAVE_SECONDS


func _process(delta: float) -> void:
	_time += delta
	_wave = maxf(0.0, _wave - delta)
	_pose()


func _pose() -> void:
	var joy := smoothstep(0.0, 0.3, _wave) * smoothstep(0.0, 0.3, WAVE_SECONDS - _wave) if _wave > 0.0 else 0.0
	var breath := sin(_time * 2.6)
	_body.position.y = 0.14 * absf(sin(_time * 6.0)) * joy
	_body.scale = Vector3(1.0 - 0.012 * breath, 1.0 + 0.018 * breath, 1.0 - 0.012 * breath)
	_head.rotation = Vector3(0.04 * sin(_time * 1.3), 0.12 * sin(_time * 0.8), 0.07 * sin(_time * 1.7))
	_tail.rotation.y = 0.35 * sin(_time * 2.4)
	_arms[0].rotation = Vector3(0, 0, -0.1 - 0.05 * breath)
	# The right one waves.
	_arms[1].rotation = Vector3(0, 0, lerpf(0.1 + 0.05 * breath, 2.3 + 0.4 * sin(_time * 13.0), joy))


func _paint_body(p: MeshPainter, _side: float) -> void:
	p.ball(Vector3(0, 0.42, 0), Vector3(0.31, 0.35, 0.27), RED, RED_LIGHT, Basis.IDENTITY, 22)
	p.ball(Vector3(0, 0.39, 0.09), Vector3(0.225, 0.265, 0.205), GOLD, GOLD_LIGHT, Basis.IDENTITY, 20)
	for i in 3:  # fins on the back
		p.ball(Vector3(0, 0.62 - i * 0.15, -0.23 - 0.03 * float(i == 1)), Vector3(0.035, 0.09, 0.08), GOLD, GOLD_LIGHT, Basis(Vector3.RIGHT, -0.5), 10)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.17, 0.17, 0.02), Vector3(0.13, 0.17, 0.14), RED, RED_LIGHT, Basis.IDENTITY, 14)
		p.ball(Vector3(side * 0.18, 0.055, 0.1), Vector3(0.12, 0.065, 0.17), RED, RED_LIGHT, Basis.IDENTITY, 14)
		for i in 3:
			p.ball(Vector3(side * 0.18 + (i - 1) * 0.07, 0.045, 0.25), Vector3(0.028, 0.03, 0.045), GOLD, GOLD_LIGHT, Basis.IDENTITY, 8)
	# A blue bag for the relics, with its strap across the belly.
	p.tube(PackedVector3Array([Vector3(-0.22, 0.66, 0.1), Vector3(-0.1, 0.55, 0.28), Vector3(0.09, 0.4, 0.315), Vector3(0.27, 0.27, 0.17)]), PackedFloat32Array([0.024, 0.026, 0.026, 0.024]), BAG, BAG, 8)
	p.ball(Vector3(0.33, 0.24, 0.07), Vector3(0.1, 0.12, 0.13), BAG, BAG_LIGHT, Basis.IDENTITY, 14)
	p.ball(Vector3(0.41, 0.25, 0.1), Vector3(0.025, 0.03, 0.03), GOLD, GOLD_LIGHT, Basis.IDENTITY, 8)


## A big round head with huge eyes, small antlers and short whiskers, like its parent.
func _paint_head(p: MeshPainter, _side: float) -> void:
	var white := Color.WHITE
	p.ball(Vector3(0, 0.12, 0), Vector3(0.37, 0.33, 0.33), RED, RED_LIGHT, Basis.IDENTITY, 24)
	p.ball(Vector3(0, 0.0, 0.26), Vector3(0.21, 0.13, 0.15), RED, RED_LIGHT, Basis.IDENTITY, 18)
	p.ball(Vector3(0, 0.055, 0.37), Vector3(0.115, 0.065, 0.06), GOLD, GOLD_LIGHT, Basis.IDENTITY, 14)
	# An open smile with a pink tongue.
	p.ball(Vector3(0, -0.055, 0.345), Vector3(0.095, 0.05, 0.05), Color("#7a1428"), Color("#7a1428"), Basis.IDENTITY, 14)
	p.ball(Vector3(0, -0.075, 0.365), Vector3(0.058, 0.026, 0.038), Color("#ff7a9a"), Color("#ffa0b4"), Basis.IDENTITY, 10)
	for side: float in [-1.0, 1.0]:
		p.ball(Vector3(side * 0.055, 0.075, 0.42), Vector3(0.016, 0.014, 0.014), DARK, DARK, Basis.IDENTITY, 8)
		p.ball(Vector3(side * 0.075, -0.03, 0.385), Vector3(0.016, 0.034, 0.016), white, white, Basis.IDENTITY, 8)
		var turn := Basis(Vector3.UP, side * 0.42)
		p.ball(Vector3(side * 0.18, 0.2, 0.235), Vector3(0.115, 0.135, 0.075), white, white, turn, 18)
		p.ball(Vector3(side * 0.18, 0.195, 0.285), Vector3(0.078, 0.1, 0.045), DARK, Color("#6a2a3a"), turn, 16)
		p.ball(Vector3(side * 0.165, 0.24, 0.322), Vector3(0.03, 0.036, 0.016), white, white, turn, 10)
		p.ball(Vector3(side * 0.205, 0.155, 0.318), Vector3(0.014, 0.017, 0.012), white, white, turn, 8)
		p.ball(Vector3(side * 0.18, 0.365, 0.2), Vector3(0.1, 0.03, 0.05), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, -side * 0.12), 10)
		p.ball(Vector3(side * 0.275, 0.045, 0.225), Vector3(0.06, 0.04, 0.035), Color("#ff9a8a"), Color("#ffc0b0"), turn, 10)
		# Little antlers, ears and whiskers
		ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.13, 0.4, -0.02), Vector3(side * 0.19, 0.53, -0.05), Vector3(side * 0.2, 0.62, -0.1)]), PackedFloat32Array([0.045, 0.038, 0.022]), GOLD, GOLD_LIGHT, true)
		ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.185, 0.51, -0.05), Vector3(side * 0.26, 0.55, -0.02), Vector3(side * 0.29, 0.6, -0.02)]), PackedFloat32Array([0.028, 0.024, 0.016]), GOLD, GOLD_LIGHT, true)
		p.ball(Vector3(side * 0.41, 0.24, -0.04), Vector3(0.14, 0.06, 0.045), RED, RED_LIGHT, Basis(Vector3.BACK, side * 0.45), 12)
		ItemModels._curved(p, PackedVector3Array([Vector3(side * 0.13, 0.03, 0.36), Vector3(side * 0.28, 0.08, 0.38), Vector3(side * 0.4, 0.0, 0.32)]), PackedFloat32Array([0.018, 0.015, 0.005]), GOLD, GOLD_LIGHT)
	for i in 9:  # mane
		var a := lerpf(-1.9, 1.9, i / 8.0)
		p.ball(Vector3(sin(a) * 0.31, 0.12 + cos(a) * 0.29, -0.14), Vector3(0.075, 0.14, 0.085), MANE, GOLD_LIGHT, Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, -0.75), 10)


func _paint_arm(p: MeshPainter, side: float) -> void:
	p.tube(PackedVector3Array([Vector3(-side * 0.04, 0.03, 0), Vector3(side * 0.05, -0.06, 0.02), Vector3(side * 0.1, -0.17, 0.05), Vector3(side * 0.105, -0.19, 0.055)]), PackedFloat32Array([0.075, 0.07, 0.058, 0.01]), RED_LIGHT, RED, 10)
	p.ball(Vector3(side * 0.105, -0.19, 0.06), Vector3(0.068, 0.062, 0.068), RED, RED_LIGHT, Basis.IDENTITY, 12)
	for i in 3:
		p.ball(Vector3(side * 0.105 + (i - 1) * 0.04, -0.24, 0.075), Vector3(0.017, 0.03, 0.017), GOLD, GOLD_LIGHT, Basis.IDENTITY, 8)


func _paint_tail(p: MeshPainter, _side: float) -> void:
	ItemModels._curved(p, PackedVector3Array([Vector3(0, 0, 0.05), Vector3(0.04, -0.09, -0.2), Vector3(0.16, -0.06, -0.38), Vector3(0.26, 0.1, -0.44)]), PackedFloat32Array([0.14, 0.11, 0.075, 0.045]), RED, RED_LIGHT, true)
	for i in 3:
		p.ball(Vector3(0.29 + (i - 1) * 0.06, 0.2 - 0.03 * absi(i - 1), -0.45), Vector3(0.05, 0.12, 0.05), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, -(i - 1) * 0.5), 10)
