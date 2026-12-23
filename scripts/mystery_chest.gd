class_name MysteryChest
extends Node3D
## An old pirate chest in the garden. Something inside shakes it now and then, so that
## players see they can click it. The garden decides what comes out.

const WOOD := Color("#7a4426")
const WOOD_LIGHT := Color("#b87644")
const WOOD_DARK := Color("#55301e")
const GOLD := Color("#f2a81e")
const GOLD_LIGHT := Color("#ffe78a")
const SIZE := 1.15
const HINGE := Vector3(0, 0.56, -0.36)
## For mouse clicks.
const MIDDLE := Vector3(0, 0.5, 0)
const CLICK_RADIUS := 0.85
## Seconds from one small shake to the next.
const PAUSE := 1.7
const SHAKE := 0.9

var _time := 0.0
var _lid := Node3D.new()
var _body := Node3D.new()
var _light: MeshInstance3D
var _open := 0.0
var _excited := 0.0
var _spark_wait := 0.0


func _ready() -> void:
	scale = Vector3.ONE * SIZE
	add_child(_body)
	var p := MeshPainter.new()
	# Planks, with a dark inside.
	for i in 3:
		p.ball(Vector3(0, 0.11 + 0.17 * i, 0), Vector3(0.58 + 0.008 * i, 0.105, 0.37 + 0.008 * i), WOOD if i % 2 else WOOD.lightened(0.07), WOOD_LIGHT if i % 2 else WOOD_LIGHT.lightened(0.07), Basis.IDENTITY, 28, MapModels._boxy)
	p.ball(Vector3(0, 0.54, 0), Vector3(0.52, 0.03, 0.31), Color("#1c0f20"), Color("#2c1830"), Basis.IDENTITY, 28, MapModels._boxy)
	for x: float in [-0.36, 0.36]:
		p.ball(Vector3(x, 0.28, 0), Vector3(0.065, 0.30, 0.40), GOLD, GOLD_LIGHT, Basis.IDENTITY, 24, MapModels._boxy)
		for y: float in [0.12, 0.44]:
			p.ball(Vector3(x, y, 0.40), Vector3.ONE * 0.03, GOLD_LIGHT, Color.WHITE, Basis.IDENTITY, 8)
	for side: float in [-1.0, 1.0]:
		for front: float in [-1.0, 1.0]:
			p.ball(Vector3(side * 0.55, 0.06, front * 0.34), Vector3(0.085, 0.08, 0.085), GOLD, GOLD_LIGHT, Basis.IDENTITY, 12)
		# Rings to carry it.
		var ring := PackedVector3Array()
		var thick := PackedFloat32Array()
		for i in 13:
			var a := PI * i / 12.0
			ring.append(Vector3(side * (0.61 + 0.05 * sin(a)), 0.36 - 0.13 * sin(a), 0.12 * cos(a)))
			thick.append(0.022)
		p.tube(ring, thick, GOLD, GOLD_LIGHT, 8)
	# Coins and a pearl beside it.
	for spot: Vector3 in [Vector3(0.50, 0.025, 0.56), Vector3(0.63, 0.025, 0.48), Vector3(0.56, 0.06, 0.52), Vector3(-0.60, 0.025, 0.52)]:
		p.ball(spot, Vector3(0.09, 0.022, 0.09), GOLD, GOLD_LIGHT, Basis(Vector3.RIGHT, spot.x * 0.3), 14)
	p.ball(Vector3(-0.44, 0.06, 0.55), Vector3.ONE * 0.06, Color("#ffd8ec"), Color.WHITE, Basis.IDENTITY, 12)
	p.add_to(_body)

	# The light inside leaks out when the lid opens.
	var gold := MeshPainter.new().ball(Vector3(0, 0.58, 0), Vector3(0.48, 0.02, 0.28), Color("#b8651a"), Color("#e09a2c"), Basis.IDENTITY, 20, MapModels._boxy)
	for i in 21:
		var tilt := Basis(Vector3(sin(i * 2.4), 0, cos(i * 1.7)).normalized(), 0.35)
		gold.ball(Vector3((i % 7 - 3) * 0.135, 0.60 + 0.03 * (i % 3), (i / 7 - 1) * 0.16 + 0.03 * sin(i * 1.9)), Vector3(0.095, 0.024, 0.095), Color("#c98216"), Color("#f0b83a"), tilt, 12)
	_light = gold.add_to(_body, Vector3.ZERO, MeshPainter.toon(false, 0.0, 1.0, 0.0))
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_lid.position = HINGE
	_body.add_child(_lid)
	_build_lid()


## A round lid with a skull on the lock. It turns around its back edge.
func _build_lid() -> void:
	var p := MeshPainter.new()
	var arch := func(v: Vector3) -> Vector3:
		var round := sqrt(maxf(0.0, 1.0 - pow(clampf(v.z, -1.0, 1.0), 2)))
		var box := MapModels._boxy(v)
		return Vector3(box.x, maxf(v.y, 0.0) * 1.0 if v.y < 0.0 else v.y * lerpf(1.0, 1.25, round * 0.4), v.z)
	var middle := -HINGE + Vector3(0, 0.585, 0)
	p.ball(middle, Vector3(0.60, 0.33, 0.385), WOOD, WOOD_LIGHT, Basis.IDENTITY, 30, arch)
	for x: float in [-0.36, 0.36]:
		var path := PackedVector3Array()
		var thick := PackedFloat32Array()
		for i in 17:
			var a := PI * i / 16.0
			path.append(middle + Vector3(x, 0.335 * sin(a), 0.385 * cos(a)))
			thick.append(0.055)
		p.tube(path, thick, GOLD, GOLD_LIGHT, 10)
	for z: float in [-0.375, 0.375]:
		p.tube(PackedVector3Array([middle + Vector3(-0.60, 0.015, z), middle + Vector3(0.60, 0.015, z)]), PackedFloat32Array([0.042, 0.042]), GOLD, GOLD_LIGHT, 10)
	# Lock and skull.
	var lock := middle + Vector3(0, -0.035, 0.42)
	p.ball(lock, Vector3(0.135, 0.15, 0.045), GOLD, GOLD_LIGHT, Basis.IDENTITY, 18, MapModels._boxy)
	var bone := Color("#f2ead8")
	for side: float in [-1.0, 1.0]:
		p.tube(PackedVector3Array([lock + Vector3(-side * 0.10, -0.085, 0.045), lock + Vector3(side * 0.10, 0.045, 0.045)]), PackedFloat32Array([0.018, 0.018]), bone, Color.WHITE, 8)
	p.ball(lock + Vector3(0, 0.02, 0.055), Vector3(0.078, 0.07, 0.04), bone, Color.WHITE, Basis.IDENTITY, 14)
	p.ball(lock + Vector3(0, -0.045, 0.055), Vector3(0.045, 0.035, 0.032), bone, Color.WHITE, Basis.IDENTITY, 10)
	for side: float in [-1.0, 1.0]:
		p.ball(lock + Vector3(side * 0.03, 0.015, 0.088), Vector3(0.019, 0.022, 0.012), Color("#2a1428"), Color("#2a1428"), Basis.IDENTITY, 8)
	p.add_to(_lid)


func _process(delta: float) -> void:
	_time += delta
	# A short shake, then a pause.
	var t := fposmod(_time, PAUSE + SHAKE) / SHAKE
	var small := sin(PI * minf(t, 1.0)) * (1.0 - _open)
	var strength := maxf(small, _excited * 2.4)
	var fast := sin(_time * 34.0)
	_body.rotation = Vector3(0, sin(_time * 27.0) * 0.012 * strength, fast * 0.030 * strength)
	_body.position = Vector3(fast * 0.010 * strength, absf(sin(_time * 17.0)) * 0.035 * strength, 0)
	_lid.rotation.x = -(0.05 + 0.05 * sin(_time * 30.0)) * strength - 1.9 * _open
	_light.visible = strength > 0.15 or _open > 0.0
	_spark_wait -= delta
	if strength > 0.3 and _spark_wait <= 0.0 and is_visible_in_tree():
		_spark_wait = 0.22 if _excited == 0.0 else 0.07
		Effects.spark(get_parent(), to_global(Vector3(randf_range(-0.5, 0.5), randf_range(0.6, 0.95), randf_range(0.1, 0.45))), [GOLD_LIGHT, Color.WHITE, Color("#d9a8ff")].pick_random())


## Shakes hard, then the lid flies open. Returns when it is open.
func open_up() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_excited", 1.0, 0.8)
	for i in 2:
		Sound.play("crack", -16.0)
		await get_tree().create_timer(0.45).timeout
	_excited = 0.0
	Sound.play("hatch")
	create_tween().tween_property(self, "_open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effects.burst(get_parent(), to_global(Vector3(0, 0.8, 0)), [GOLD, GOLD_LIGHT, Color.WHITE], 34, 2.2)
	await get_tree().create_timer(0.35).timeout


func close_again() -> void:
	create_tween().tween_property(self, "_open", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
