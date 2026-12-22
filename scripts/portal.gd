class_name Portal
extends Node3D
## A round magic gate between two worlds. It opens, turns and closes again.

const SIZE := 1.5
const VIOLET := Color("#b08aff")
const BLUE := Color("#9ff0ff")

var _rim: MeshInstance3D
var _arcs: Array[MeshInstance3D] = []
var _time := 0.0
var _open := 0.0
var _wanted := 0.0
var _spark_wait := 0.0


func _ready() -> void:
	var glow := MeshPainter.toon(true, 0.0, 0.9, 0.0)
	_rim = _ring(SIZE, 0.15, 1.0, Color("#7a3aff"), Color("#d08aff"), 40).add_to(self, Vector3.ZERO, glow)
	for i in 8:  # stones that make its turning visible
		var a := TAU * i / 8.0
		var gem := MeshPainter.new().ball(Vector3(cos(a), sin(a), 0) * SIZE, Vector3.ONE * 0.2, Color("#ffc83d"), Color("#fff3a0"), Basis.IDENTITY, 10)
		gem.add_to(_rim, Vector3.ZERO, glow)
	var flat := MeshPainter.toon(false, 0.0, 0.8, 0.0)
	MeshPainter.new().ball(Vector3.ZERO, Vector3(SIZE - 0.05, SIZE - 0.05, 0.03), Color("#2a1060"), Color("#4a1f9a"), Basis.IDENTITY, 32).add_to(self, Vector3(0, 0, -0.06), flat)
	var looks := [[1.2, Color("#6fd0ff")], [0.9, Color("#d08aff")], [0.6, Color.WHITE], [0.33, BLUE]]
	for i in looks.size():
		var arc := _ring(looks[i][0], 0.055, 0.68, looks[i][1], looks[i][1], 24).add_to(self, Vector3(0, 0, 0.02 + 0.02 * i), flat)
		_arcs.append(arc)
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * 0.01


## A part of a circle, "share" of 1 is the whole one.
static func _ring(radius: float, thick: float, share: float, from: Color, to: Color, steps: int) -> MeshPainter:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in steps + 1:
		var a := TAU * share * i / steps
		path.append(Vector3(cos(a), sin(a), 0) * radius)
		radii.append(thick if share == 1.0 else thick * sqrt(sin(PI * clampf(float(i) / steps, 0.02, 0.98))))
	return MeshPainter.new().tube(path, radii, from, to, 10)


func open() -> void:
	_wanted = 1.0


func close() -> void:
	_wanted = 0.0


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, _wanted, delta * 1.25)
	scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 1.0, _open) * (1.0 + 0.03 * sin(_time * 6.0)))
	_rim.rotation.z = _time * 0.5
	for i in _arcs.size():
		_arcs[i].rotation.z = _time * (-3.0 if i % 2 else 4.0) * (1.0 + i * 0.3)
	_spark_wait -= delta
	if _open > 0.3 and _spark_wait <= 0.0:
		_spark_wait = 0.05
		var out := Vector2.from_angle(randf() * TAU) * randf_range(0.6, 1.0) * SIZE
		Effects.spark(get_parent(), position + Vector3(out.x, out.y, 0.25), VIOLET if randf() < 0.5 else BLUE, 1.3)
