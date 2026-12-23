class_name Ending
extends Node3D
## The end of the game: the monster flies home on the red dragon. The four islands pass
## below while the night of the moon becomes day, then the game says congratulations.
## The times fit the music of the intro.

signal finished

const MONSTER := preload("res://scenes/monster.tscn")
const THEME := preload("res://scenes/ui_theme.tres")
const BEAT := Intro.BEAT
const TITLE_AT := Intro.OPEN
const BUTTON_AT := TITLE_AT + 1.6
const SPEED := 9.0
const SEA := -13.0
## From one island to the next. Behind the last one comes the first one again.
const ISLANDS := 26.0
const CLOUDS_END := 60.0
const SEAT := 6.6  # behind the dragon's head
const MONSTER_SIZE := 1.5

## Seconds since the music began.
var time := 0.0

var _data: MonsterData
## Everything that flies: camera, dragon, monster, title, clouds and the middle of the sea.
var _flight := Node3D.new()
var _camera := Camera3D.new()
var _dragon := SkyDragon.new()
var _monster: Monster
var _title: SkyTitle
var _water: ShaderMaterial
var _islands: Array[TinyIsland] = []
var _clouds: Array[Node3D] = []
var _next_burst := TITLE_AT + 0.2
var _next_cheer := TITLE_AT + 0.3
var _closing := false
var _screen := CanvasLayer.new()
var _root := Control.new()
var _hint := Label.new()
var _end := VBoxContainer.new()
var _flash := ColorRect.new()


func _init(monster: MonsterData) -> void:
	_data = monster


func _ready() -> void:
	add_child(_flight)
	_camera.fov = 40.0
	_camera.far = 260.0
	_flight.add_child(_camera)
	_camera.make_current()
	_build_dragon()
	_build_world()
	_build_screen()
	_place_camera()
	Sound.play_intro()
	create_tween().tween_property(_flash, "color:a", 0.0, 0.7)


## Goes to the moment just before the congratulations.
func skip() -> void:
	if time < TITLE_AT - 0.3:
		time = TITLE_AT - 0.3
		Sound.seek(time)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.pressed and not event.is_echo()
	if not pressed or _closing or time < 0.6:
		return
	if time < TITLE_AT:
		skip()
	elif _end.visible and event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		leave()


func _process(delta: float) -> void:
	time += delta
	_flight.position.x += SPEED * delta
	LandTheme.paint_morning(get_viewport(), _water, smoothstep(3.0, 9.5, time))
	_place_camera()
	for island in _islands:
		if island.position.x < _flight.position.x - ISLANDS * 1.6:
			island.position.x += ISLANDS * _islands.size()
	for i in _clouds.size():
		_clouds[i].position.x -= delta * (3.0 + 2.0 * (i % 4))
		if _clouds[i].position.x < -CLOUDS_END:
			_clouds[i].position.x = CLOUDS_END
	_dragon.position.y = 0.25 * sin(time * 1.3)
	var seat := _dragon.seat(SEAT)
	_monster.position = _dragon.position + seat.origin
	_monster.rotation.z = -0.35 * atan2(seat.basis.z.y, seat.basis.z.x)
	if not _monster.body.is_playing():
		_monster.perform("wave" if time < TITLE_AT else "cheer")
	if randf() < delta * 7.0:
		Effects.streak(_flight, Vector3(16, randf_range(-5, 6), randf_range(-8, 5)), Vector3(-34, 0, 0), 0.9)
	if time < TITLE_AT:
		return
	if not _title:
		_congratulate()
	_title.move(delta, time / BEAT)
	if time >= _next_burst:
		_next_burst = time + randf_range(0.35, 0.8)
		var main: Color = SkyTitle.COLORS.pick_random()
		var firework := Node3D.new()
		firework.position = Vector3(randf_range(-11, 11), randf_range(1.5, 7.5), -5)
		firework.scale = Vector3.ONE * 3.5
		_flight.add_child(firework)
		get_tree().create_timer(1.5).timeout.connect(firework.queue_free)
		Effects.burst(firework, Vector3.ZERO, [main, main.lightened(0.5), Color.WHITE], 30, 1.3)
	if time >= BUTTON_AT and not _end.visible:
		_show_end()


func _congratulate() -> void:
	_title = SkyTitle.new(Rules.text("ending_title"), 19.5)
	_title.position = Vector3(0, 5.0, 0)
	_flight.add_child(_title)
	_hint.hide()
	Sound.play("hatch", -12.0)
	_monster.perform("cheer")
	Effects.burst(_flight, _monster.position + Vector3(0, 1.2, 0), [Color("#ffd93a"), Color.WHITE, Color("#ff6a4a"), Color("#8fd0ff")], 34, 3.0)


## Close to the monster first, then further away and at the side.
func _place_camera() -> void:
	var far := smoothstep(1.0, 6.0, time)
	var sway := Vector3(sin(time * 0.35) * 0.5, sin(time * 0.5) * 0.2, 0)
	_camera.position = Vector3(7.0, 2.4, 9.5).lerp(Vector3(0, 3.6, 19.0), far) + sway
	_camera.look_at(_flight.position + Vector3(1.0, 0.5, 0).lerp(Vector3(0, 1.3, 0), far))


func _build_dragon() -> void:
	# A long wave that stays in the picture. The world moves, not the dragon.
	var points: Array[Vector3] = [Vector3(-26, 3.5, -9), Vector3(-18, 1.6, -6), Vector3(-11, -0.4, -2.5), Vector3(-5, -1.3, 0), Vector3(1.5, -1.3, 0.6), Vector3(7.2, 0.3, 0.4)]
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_dragon.path.add_point(points[i], -along, along)
	_dragon.travelled = _dragon.length()
	_dragon.look_at_player = 0.35
	_flight.add_child(_dragon)
	_monster = MONSTER.instantiate()
	_flight.add_child(_monster)
	_monster.setup(_data, null)
	_monster.home_turn = 0.25
	_monster.appear_at(_dragon.seat(SEAT).origin, true, MONSTER_SIZE)
	_monster.perform("cheer")


func _build_world() -> void:
	var worlds := Rules.worlds.size()
	for i in worlds:
		var island := TinyIsland.new(worlds - i)
		island.position = Vector3(14.0 + i * ISLANDS, SEA, -15.0 - 5.0 * (i % 2))
		add_child(island)
		_islands.append(island)
	var plane := PlaneMesh.new()
	plane.size = Vector2(640, 640)
	var red := PackedColorArray([Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0)])
	var arrays := plane.get_mesh_arrays()
	arrays[Mesh.ARRAY_COLOR] = red  # the colour says how deep the water is
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_water = ShaderMaterial.new()
	_water.shader = preload("res://shaders/water.gdshader")
	_water.set_shader_parameter("foam_width", 0.05)
	mesh.surface_set_material(0, _water)
	var sea := MeshInstance3D.new()
	sea.mesh = mesh
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position.y = SEA
	_flight.add_child(sea)
	var cloud := MeshPainter.new()
	MapModels._cloud(cloud, Vector3.ZERO, 1.0, Color(0.80, 0.88, 0.98), Color.WHITE)
	var fluff := cloud.build(MeshPainter.toon(false, 0.0, 0.45, 0.0))
	for i in 18:
		var node := MeshInstance3D.new()
		node.mesh = fluff
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.scale = Vector3.ONE * randf_range(1.6, 3.4)
		node.position = Vector3(-CLOUDS_END + i * CLOUDS_END / 9.0, [-9.0, 5.0, -5.5, 12.0][i % 4] + randf_range(-1.5, 1.5), randf_range(-50, -30))
		_flight.add_child(node)
		_clouds.append(node)


# --- texts and button ---

func _build_screen() -> void:
	add_child(_screen)
	_root.theme = THEME
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style(_hint, Rules.text("intro_skip"), 16)
	_hint.modulate.a = 0.75
	_root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -60
	_hint.offset_bottom = -20
	var words := Label.new()
	_style(words, Rules.text("ending_text", {"name": _data.name}), 26)
	_end.add_child(words)
	var back := Button.new()
	back.text = Rules.text("ending_back")
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 30)
	back.custom_minimum_size = Vector2(340, 66)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(leave)
	_end.add_child(back)
	_end.add_theme_constant_override("separation", 14)
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end.hide()
	_root.add_child(_end)
	_flash.color = Color.WHITE
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _style(label: Label, text: String, size: int) -> void:
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", AlignBar.LINE)
	label.add_theme_constant_override("outline_size", 10)


func _show_end() -> void:
	_end.show()
	_end.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)
	_end.pivot_offset = _end.size / 2.0
	_end.scale = Vector2.ONE * 0.01
	create_tween().tween_property(_end, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func leave() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("chime")
	var tween := create_tween()
	tween.tween_property(_flash, "color:a", 1.0, 0.35)
	tween.tween_callback(finished.emit)
