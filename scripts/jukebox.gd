class_name Jukebox
extends Node3D
## Stands in the garden and bobs to the music. A click changes the song.

const RED := Color(0.86, 0.20, 0.27)
const RED_LIGHT := Color(1.0, 0.45, 0.42)
const GOLD := Color(1.0, 0.72, 0.18)
const GOLD_LIGHT := Color(1.0, 0.91, 0.52)
const DARK := Color(0.17, 0.12, 0.24)
const NOTE_COLORS: Array[Color] = [Color("#ff6f9c"), Color("#6fb8ff"), Color("#ffd24a"), Color("#6fe0a0")]
const SIZE := 1.12
## For mouse clicks.
const MIDDLE := Vector3(0, 0.95, 0)
const CLICK_RADIUS := 0.95

var _time := 0.0
var _bump := 0.0
var _next_note := 1.0
var _star: Node3D
var _lights: Array[MeshInstance3D] = []
var _note_meshes: Array[ArrayMesh] = []


func _ready() -> void:
	var p := MeshPainter.new()
	var wood := Color(0.50, 0.30, 0.25)
	p.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.80, 0.0), Vector2(0.84, 0.08), Vector2(0.78, 0.17), Vector2(0, 0.17)]), PackedColorArray([wood, wood, wood.lightened(0.2)]), Basis.from_scale(Vector3(1, 1, 0.62)), 24)
	# Body with a round top.
	p.ball(Vector3(0, 0.88, 0), Vector3(0.66, 0.92, 0.42), RED, RED_LIGHT, Basis.IDENTITY, 30, func(v: Vector3) -> Vector3:
		var up := v.y
		var wide := 1.0
		if up < 0.12:  # straight sides below the arch
			var out := Vector2(v.x, v.z)
			var edge := sqrt(maxf(1.0 - up * up, 0.0001))
			wide = 1.0 / edge if up > -0.72 else 1.0 / maxf(edge, sqrt(1.0 - 0.72 * 0.72)) * (1.0 if up > -0.95 else out.length() / maxf(edge, 0.0001))
		return Vector3(v.x * wide, maxf(up, -0.80), v.z * wide))
	for side: float in [-1.0, 1.0]:  # golden pillars
		p.tube(PackedVector3Array([Vector3(side * 0.60, 0.16, 0.26), Vector3(side * 0.60, 0.6, 0.27), Vector3(side * 0.60, 1.0, 0.25)]), PackedFloat32Array([0.075, 0.06, 0.07]), GOLD, GOLD_LIGHT, 12)
		p.ball(Vector3(side * 0.60, 1.04, 0.25), Vector3.ONE * 0.09, GOLD, GOLD_LIGHT, Basis.IDENTITY, 12)
	# Speaker.
	p.ball(Vector3(0, 0.50, 0.37), Vector3(0.33, 0.29, 0.075), GOLD, GOLD_LIGHT, Basis.IDENTITY, 24)
	p.ball(Vector3(0, 0.50, 0.40), Vector3(0.275, 0.24, 0.075), DARK, DARK.lightened(0.12), Basis.IDENTITY, 24)
	for i in 5:
		var x := (i - 2) * 0.095
		var tall := 0.20 * sqrt(1.0 - pow(x / 0.27, 2))
		p.tube(PackedVector3Array([Vector3(x, 0.50 - tall, 0.45), Vector3(x, 0.50, 0.485), Vector3(x, 0.50 + tall, 0.45)]), PackedFloat32Array([0.012, 0.016, 0.012]), GOLD, GOLD_LIGHT, 8)
	# Buttons.
	for i in 4:
		p.ball(Vector3((i - 1.5) * 0.14, 0.86, 0.435), Vector3(0.048, 0.034, 0.03), NOTE_COLORS[i], NOTE_COLORS[i].lightened(0.35), Basis.IDENTITY, 10)
	p.add_to(self)

	var glass := MeshPainter.new()
	glass.ball(Vector3(0, 1.13, 0.17), Vector3(0.36, 0.37, 0.24), Color(1.0, 0.86, 0.48), Color(1.0, 0.97, 0.80), Basis.IDENTITY, 24, func(v: Vector3) -> Vector3: return Vector3(v.x, maxf(v.y, -0.38), v.z))
	glass.add_to(self, Vector3.ZERO, MeshPainter.toon(true, 0.0, 0.45, 0.0))
	# A record behind the glass.
	var record := MeshPainter.new()
	record.ball(Vector3(0, 1.16, 0.40), Vector3(0.20, 0.20, 0.022), DARK, DARK.lightened(0.15), Basis.IDENTITY, 24)
	record.ball(Vector3(0, 1.16, 0.418), Vector3(0.075, 0.075, 0.016), RED_LIGHT, RED_LIGHT, Basis.IDENTITY, 14)
	record.add_to(self)
	for i in 3:  # colourful arches
		var arch := MeshPainter.new()
		var path := PackedVector3Array()
		var radii := PackedFloat32Array()
		var r := 0.56 - 0.075 * i
		for k in 21:
			var a := PI * k / 20.0
			path.append(Vector3(cos(a) * r, 1.05 + sin(a) * r * 1.10, 0.27 + 0.045 * i))
			radii.append(0.036)
		arch.tube(path, radii, NOTE_COLORS[[0, 2, 1][i]], NOTE_COLORS[[0, 2, 1][i]], 10)
		var material: ShaderMaterial = MeshPainter.toon(false, 0.0, 0.3, 0.0).duplicate()
		_lights.append(arch.add_to(self, Vector3.ZERO, material))
	var star := MeshPainter.new()
	for i in 5:
		var a := TAU * i / 5.0
		star.ball(Vector3(sin(a), cos(a), 0) * 0.075, Vector3(0.045, 0.10, 0.04), GOLD, GOLD_LIGHT, Basis(Vector3.BACK, -a), 10,
			func(v: Vector3) -> Vector3: return Vector3(v.x * (0.7 - 0.55 * v.y), v.y, v.z * (0.7 - 0.5 * v.y)))
	_star = star.add_to(self, Vector3(0, 1.98, 0))

	for color in NOTE_COLORS:
		var note := MeshPainter.new()
		note.ball(Vector3(-0.05, 0, 0), Vector3(0.085, 0.065, 0.05), color, color.lightened(0.3), Basis(Vector3.BACK, 0.35), 12)
		note.tube(PackedVector3Array([Vector3(0.022, 0.02, 0), Vector3(0.022, 0.27, 0), Vector3(0.06, 0.235, 0), Vector3(0.115, 0.17, 0)]), PackedFloat32Array([0.017, 0.02, 0.028, 0.006]), color, color.lightened(0.2), 8)
		_note_meshes.append(note.build())


func next_song() -> void:
	_bump = 1.0
	Effects.burst(get_parent(), to_global(Vector3(0, 1.5, 0.4)), NOTE_COLORS, 20)
	for i in 4:
		_fly_note()


func _process(delta: float) -> void:
	_time += delta
	_bump = move_toward(_bump, 0.0, delta * 2.5)
	var beat := 0.0
	if Rules.songs.has(Sound.song):
		beat = sin(_time * Rules.songs[Sound.song].bpm / 60.0 * PI) * 0.022
	scale = Vector3(1.0 + _bump * 0.15 - beat * 0.5, 1.0 + _bump * 0.25 + beat, 1.0 + _bump * 0.15 - beat * 0.5) * SIZE
	_star.rotation.y = _time * 1.5
	for i in _lights.size():
		(_lights[i].mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("glow", 0.1 + 0.6 * maxf(0.0, sin(_time * 3.2 + i * 1.3)))
	_next_note -= delta
	if _next_note <= 0.0:
		_next_note = randf_range(0.7, 1.2)
		if Game.settings.music > 0.0:
			_fly_note()


func _fly_note() -> void:
	var node := MeshInstance3D.new()
	node.mesh = _note_meshes.pick_random()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(node)
	var from := to_global(Vector3(randf_range(-0.45, 0.45), 1.75, randf_range(0.0, 0.35)))
	var phase := randf() * TAU
	var fly := func(t: float) -> void:
		node.position = from + Vector3(sin(t * 7.0 + phase) * 0.17, t * 1.5, 0)
		node.rotation = Vector3(0, get_viewport().get_camera_3d().global_rotation.y, sin(t * 9.0 + phase) * 0.3)
		node.scale = Vector3.ONE * maxf(0.01, minf(t * 6.0, 1.0) * (1.0 - pow(t, 4)))
	fly.call(0.0)
	var tween := node.create_tween()
	tween.tween_method(fly, 0.0, 1.0, 1.9)
	tween.tween_callback(node.queue_free)
