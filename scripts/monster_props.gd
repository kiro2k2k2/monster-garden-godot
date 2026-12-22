@tool
class_name MonsterProps
extends Node3D
## Things that monsters use in their animations: flame, laser, sunbeam, cloud,
## staff, and the stars and crossed eyes after a slap. MonsterBody shows what it needs in every frame. All places are relative to
## the body.

const RED := Color(0.86, 0.13, 0.15)
const GOLD := Color(1.0, 0.72, 0.16)
const GOLD_LIGHT := Color(1.0, 0.90, 0.48)

static var _glow: StandardMaterial3D

var _flame: MeshInstance3D
var _laser: MeshInstance3D
var _sunbeam: MeshInstance3D
var _cloud: MeshInstance3D
var _staff: MeshInstance3D
var _dizzy: Node3D
var _stars: Node3D
var _nitro: MeshInstance3D
var _foot_flames: Array[MeshInstance3D] = []
var _thunder: Node3D


func hide_all() -> void:
	for thing: Node3D in [_flame, _laser, _sunbeam, _cloud, _staff, _dizzy, _nitro, _thunder] + _foot_flames:
		if thing:
			thing.visible = false


func show_flame(at: Vector3, size: float, time: float, lean: float) -> void:
	if not _flame:
		var p := MeshPainter.new()
		var drop := func(v: Vector3) -> Vector3:
			var thin := 1.0 - 0.75 * maxf(v.y, 0.0)
			return Vector3(v.x * thin, v.y if v.y < 0.0 else v.y * 1.9, v.z * thin)
		for layer: Array in [[0.17, Color(1.0, 0.23, 0.06, 0.92), Color(1.0, 0.42, 0.08, 0.85)], [0.125, Color(1.0, 0.60, 0.10), Color(1.0, 0.70, 0.18)], [0.075, Color(1.0, 0.92, 0.55), Color(1.0, 0.96, 0.75)]]:
			p.ball(Vector3(0, layer[0], 0), Vector3.ONE * layer[0], layer[1], layer[2], Basis.IDENTITY, 14, drop)
		_flame = _add(p, _glow_material())
	_flame.visible = size > 0.02
	_flame.transform = Transform3D(Basis.from_euler(Vector3(lean * 0.6, time * 3.0, 0)).scaled_local(
		Vector3(1.0 + sin(time * 25.0) * 0.08, 1.0 + sin(time * 31.0) * 0.18, 1.0 + sin(time * 25.0) * 0.08) * maxf(size, 0.02)), at)


## A long orange and yellow flame that goes up from "place".
func show_nitro(place: Transform3D, power: float, time: float) -> void:
	if not _nitro:
		_nitro = _add(_jet(2.5, 0.42), _glow_material())
	_nitro.visible = true
	var flicker := 1.0 + 0.16 * sin(time * 50.0) + randf_range(-0.08, 0.08)
	_nitro.transform = place.scaled_local(Vector3(power, power * flicker, power))


## Small flames that begin at both feet.
func show_foot_flames(feet: Array[Transform3D], power: float, time: float) -> void:
	while _foot_flames.size() < feet.size():
		_foot_flames.append(_add(_jet(0.75, 0.15), _glow_material()))
	for i in feet.size():
		_foot_flames[i].visible = true
		_foot_flames[i].transform = feet[i].scaled_local(Vector3(power, power * (1.0 + 0.25 * sin(time * 40.0 + i * 2.0)), power))


func _jet(long: float, wide: float) -> MeshPainter:
	var p := MeshPainter.new()
	for layer: Array in [[1.0, Color(1.0, 0.30, 0.06, 0.75)], [0.72, Color(1.0, 0.60, 0.10, 0.9)], [0.42, Color(1.0, 0.94, 0.55)]]:
		var size: float = layer[0]
		var color: Color = layer[1]
		p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.12 * long * size), Vector2(wide * size * 0.8, 0.0), Vector2(wide * size, 0.14 * long * size), Vector2(wide * size * 0.6, 0.5 * long * size), Vector2(0, long * size)]),
			PackedColorArray([color, color, color, Color(color, color.a * 0.85), Color(color, color.a * 0.3)]), Basis.IDENTITY, 14)
	return p


## Yellow light and lightning that jumps around the monster.
func show_thunder(power: float) -> void:
	if not _thunder:
		_thunder = Node3D.new()
		add_child(_thunder)
		MeshPainter.new().ball(Vector3(0, 0.85, 0), Vector3(1.05, 1.3, 1.05), Color(1.0, 0.82, 0.15, 0.22), Color(1.0, 0.95, 0.5, 0.12)).add_to(_thunder, Vector3.ZERO, _glow_material())
		for i in 5:
			var bolt := MeshPainter.new()
			var points := PackedVector3Array()
			var radii := PackedFloat32Array()
			for k in 7:
				points.append(Vector3(1.0 + 0.16 * (1 if k % 2 else -1), k * 0.27 - 0.05, 0.13 * sin(k * 2.4 + i)))
				radii.append(0.004 if k in [0, 6] else 0.032)
			bolt.tube(points, radii, Color("#fff8b0") if i % 2 else Color("#a8ecff"), Color.WHITE, 5)
			bolt.add_to(_thunder, Vector3.ZERO, _glow_material())
	_thunder.visible = true
	_thunder.scale = Vector3.ONE * maxf(power, 0.05) * randf_range(0.96, 1.05)
	for i in range(1, _thunder.get_child_count()):
		var bolt: Node3D = _thunder.get_child(i)
		bolt.visible = randf() < 0.75
		bolt.rotation.y = randf() * TAU
		bolt.position.y = randf_range(-0.1, 0.35)


## Red beam that starts at a point and is so long.
func show_laser(from: Vector3, way: Vector3, long: float, power: float) -> void:
	if not _laser:
		var p := MeshPainter.new()
		for layer: Array in [[0.15, Color(1.0, 0.16, 0.10, 0.40)], [0.09, Color(1.0, 0.25, 0.18, 0.85)], [0.045, Color(1.0, 0.93, 0.86)]]:
			var wide: float = layer[0]
			p.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.03, 0), Vector3.UP]), PackedFloat32Array([wide * 0.4, wide * 0.8, wide * 1.25]), layer[1], layer[1], 14)
		_laser = _add(p, _glow_material())
	_laser.visible = power > 0.02
	var wide := maxf(power, 0.02) * randf_range(0.9, 1.15)
	_laser.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled_local(Vector3(wide, long, wide)), from)


## Light that falls on the monster from above.
func show_sunbeam(power: float, time: float) -> void:
	if not _sunbeam:
		var p := MeshPainter.new()
		for layer in 2:
			var wide := 1.0 - 0.35 * layer
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for step: Vector3 in [Vector3(1.05, 0.02, 0.0), Vector3(1.0, 0.35, 0.20), Vector3(0.82, 1.9, 0.19), Vector3(0.62, 3.6, 0.0)]:
				points.append(Vector2(step.x * wide, step.y))
				colors.append(Color(1.0, 0.90, 0.42, step.z))
			p.lathe(Vector3.ZERO, points, colors, Basis.IDENTITY, 32)
		_sunbeam = _add(p, _glow_material())
	_sunbeam.visible = power > 0.01
	_sunbeam.transparency = 1.0 - power * (0.9 + 0.1 * sin(time * 9.0))
	var wide := 0.7 + 0.3 * power
	_sunbeam.scale = Vector3(wide, 1.0, wide)


func show_cloud(size: float, time: float) -> void:
	if not _cloud:
		var p := MeshPainter.new()
		var low := Color(1.0, 0.84, 0.42)
		var high := Color(1.0, 0.98, 0.86)
		for puff: Vector4 in [Vector4(0, 0, 0, 0.55), Vector4(0.5, 0.0, 0.08, 0.38), Vector4(-0.5, 0.0, 0.08, 0.38), Vector4(0.26, 0.03, -0.34, 0.38), Vector4(-0.26, 0.02, -0.32, 0.36),
				Vector4(0.18, 0.0, 0.42, 0.36), Vector4(-0.24, -0.02, 0.38, 0.33), Vector4(0.02, -0.02, -0.72, 0.24), Vector4(0.10, 0.0, -0.98, 0.14)]:
			p.ball(Vector3(puff.x, puff.y, puff.z), Vector3(puff.w, puff.w * 0.58, puff.w), low, high, Basis.IDENTITY, 16)
		# A curl at each side, like clouds in old Chinese paintings.
		for side: float in [-1.0, 1.0]:
			var curl := PackedVector3Array()
			var radii := PackedFloat32Array()
			for i in 17:
				var t := i / 16.0
				var a := t * TAU * 1.1
				curl.append(Vector3(side * (0.70 + cos(a) * 0.17 * (1.0 - 0.7 * t)), 0.03 + sin(a) * 0.17 * (1.0 - 0.7 * t), 0.24))
				radii.append(0.05 * (1.0 - 0.45 * t))
			p.tube(curl, radii, low, GOLD_LIGHT, 8)
		_cloud = _add(p, MeshPainter.toon(true, 0.0, 0.25, 0.0))
	_cloud.visible = size > 0.02
	_cloud.scale = Vector3.ONE * maxf(size, 0.02)
	_cloud.position.y = -0.27 + sin(time * 3.0) * 0.03


## Red staff with golden ends. It lies along the x axis.
func show_staff(place: Transform3D, size: float) -> void:
	if not _staff:
		var turn := Basis(Vector3.BACK, PI / 2)
		var p := MeshPainter.new()
		p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -1.0), Vector2(0.05, -1.0), Vector2(0.05, 1.0), Vector2(0, 1.0)]), PackedColorArray([RED]), turn, 12)
		for side: float in [-1.0, 1.0]:
			var middle := side * 0.93
			p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, middle - 0.14), Vector2(0.066, middle - 0.14), Vector2(0.066, middle + 0.12), Vector2(0.045, middle + 0.15), Vector2(0, middle + 0.15)]), PackedColorArray([GOLD, GOLD, GOLD_LIGHT]), turn, 12)
			p.ball(turn * Vector3(0, side * 0.72, 0), Vector3(0.022, 0.066, 0.066), GOLD, GOLD_LIGHT, Basis.IDENTITY, 12)
		_staff = _add(p, null)
	_staff.visible = size > 0.02
	_staff.transform = place.scaled_local(Vector3.ONE * maxf(size, 0.02))


## Crosses instead of eyes, and stars that circle over the head.
func show_dizzy(head: Transform3D, eyes: Array[Vector3], top: float, time: float, stars: float) -> void:
	if not _dizzy:
		_dizzy = Node3D.new()
		add_child(_dizzy)
		_stars = Node3D.new()
		_dizzy.add_child(_stars)
		var dark := Color(0.13, 0.07, 0.2)
		var cross := MeshPainter.new()
		for at in eyes:
			for side: float in [-1.0, 1.0]:
				cross.tube(PackedVector3Array([Vector3(-0.075 * side, -0.075, 0.02), Vector3(-0.07 * side, -0.07, 0.03), Vector3(0, 0, 0.045), Vector3(0.07 * side, 0.07, 0.03), Vector3(0.075 * side, 0.075, 0.02)]),
					PackedFloat32Array([0.004, 0.02, 0.022, 0.02, 0.004]), dark, dark, 8)
			var node := cross.add_to(_dizzy, at, MeshPainter.toon(false, 0.0, 0.0, 0.0))
			node.rotation.y = atan2(at.x, at.z) * 0.6
			cross = MeshPainter.new()
		for i in 4:
			var star := MeshPainter.new()
			for k in 5:
				var a := TAU * k / 5.0
				star.ball(Vector3(sin(a), cos(a), 0) * 0.04, Vector3(0.03, 0.06, 0.025), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, -a), 8,
					func(v: Vector3) -> Vector3: return Vector3(v.x * (0.7 - 0.55 * v.y), v.y, v.z * (0.7 - 0.5 * v.y)))
			_add_star(star, i)
	_dizzy.visible = true
	_dizzy.transform = head
	_stars.position.y = top + 0.08
	_stars.rotation.y = time * 4.0
	_stars.scale = Vector3.ONE * maxf(stars, 0.01)
	for i in _stars.get_child_count():
		var star: Node3D = _stars.get_child(i)
		star.position.y = sin(time * 6.0 + i * 1.7) * 0.05
		star.rotation.y = time * 3.0


func _add_star(painter: MeshPainter, place: int) -> void:
	var a := TAU * place / 4.0
	painter.add_to(_stars, Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), MeshPainter.toon(true, 0.0, 0.4, 0.0))


func _add(painter: MeshPainter, material: Material) -> MeshInstance3D:
	var node := painter.add_to(self, Vector3.ZERO, material)
	if material == _glow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Shines by itself and can be see-through.
static func _glow_material() -> StandardMaterial3D:
	if not _glow:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glow
