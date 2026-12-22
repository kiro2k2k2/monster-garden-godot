class_name Intro
extends Node3D
## The first thing the player sees: a red dragon flies around the name of the game
## with three eggs on its back. When it stops, the eggs hatch, and Start appears.
## The times fit the music, see tools/make_intro_music.py.

signal finished

const MONSTER := preload("res://scenes/monster.tscn")
const THEME := preload("res://scenes/ui_theme.tres")
const TITLE := "Monster Garden"
const TITLE_COLORS: Array[Color] = [Color("#ff5a4a"), Color("#ff9a2a"), Color("#ffd02a"), Color("#5fcf4a"), Color("#3fb4f0"), Color("#9a6cf0"), Color("#ff6fa8")]
const BAR := 1.875
## The dragon slows down, stops, and the eggs open.
const SLOW := BAR * 3.6
const STOP := BAR * 5.0
const OPEN := BAR * 6.0
const BEAT := BAR / 4.0
const CRACKS: Array[float] = [STOP + BEAT * 1.0, STOP + BEAT * 2.5]
const SEATS: Array[float] = [-3.1, 0.0, 3.1]
## The clouds are so far away that the dragon throws no shadow on them.
const CLOUDS_END := 52.0
const EGG_SIZE := 1.45
const MONSTER_SIZE := 1.15

## Seconds since the music began, or -1 before.
var time := -1.0

var _camera := Camera3D.new()
var _dragon := SkyDragon.new()
var _letters: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _eggs: Array[Node3D] = []
var _monsters: Array[Monster] = []
var _behind: Array[float] = []  # how far the seats are behind the dragon's head
var _data: Array[MonsterData] = []
var _cracks := 0
var _opened := 0
var _closing := false
var _clock := 0.0
var _screen := CanvasLayer.new()
var _root := Control.new()
var _hint := Label.new()
var _start := Button.new()
var _flash := ColorRect.new()


func _ready() -> void:
	_camera.fov = 40.0
	_camera.position = Vector3(0, 0.6, 19)
	add_child(_camera)
	_camera.make_current()
	_build_title()
	_build_clouds()
	_build_dragon()
	_build_eggs()
	_build_screen()
	# Browsers allow sound only after the first click. Then the show waits for it,
	# so that it always begins together with the music.
	for i in 5:
		if _is_sound_allowed():
			begin()
			return
		await get_tree().create_timer(0.1).timeout
	if time < 0.0:
		_hint.show()


func begin() -> void:
	if time >= 0.0:
		return
	time = 0.0
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window._introSound&&window._introSound.close();window._introSound=null", true)
	_hint.text = Rules.text("intro_skip")
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.modulate.a = 0.75
	_hint.show()
	Sound.play_intro()


## Goes to the moment just before the eggs open.
func skip() -> void:
	if time < OPEN - 0.3:
		time = OPEN - 0.3
		Sound.seek(time)


func _is_sound_allowed() -> bool:
	if not OS.has_feature("web"):
		return true
	return JavaScriptBridge.eval("(function(){try{window._introSound=window._introSound||new (window.AudioContext||window.webkitAudioContext)();return window._introSound.state}catch(e){return 'running'}})()", true) == "running"


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.pressed and not event.is_echo()
	if not pressed or _closing:
		return
	if time < 0.0:
		begin()
	elif time < OPEN:
		skip()
	elif _start.visible and event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_leave()


func _process(delta: float) -> void:
	_clock += delta
	if time >= 0.0:
		time += delta
		# On a slow device the picture catches up with the music.
		if time < OPEN and Sound.song_position() > time + 0.12:
			time = Sound.song_position()
	else:
		_hint.modulate.a = 0.75 + 0.25 * sin(_clock * 4.0)
	_move_title(delta)
	for i in _clouds.size():
		_clouds[i].position.x += delta * (0.6 + 0.2 * (i % 4))
		if _clouds[i].position.x > CLOUDS_END:
			_clouds[i].position.x = -CLOUDS_END
	_camera.position.x = sin(_clock * 0.35) * 0.5
	_camera.look_at(Vector3(0, 0.6, 0))
	_dragon.visible = time >= 0.0
	_dragon.travelled = _dragon.length() * _flown(time)
	_dragon.calm = smoothstep(SLOW, STOP, time)
	_dragon.look_at_player = 0.92 * smoothstep(STOP - 0.9, STOP + 0.3, time)
	_shake_eggs()
	if _cracks < CRACKS.size() and time >= CRACKS[_cracks]:
		_cracks += 1
		Sound.play("crack")
		for egg: Node3D in _eggs.filter(func(e: Node3D) -> bool: return e != null):
			ItemModels.add_crack(egg)
			Effects.burst(self, egg.position + Vector3(0, 0.8, 0), [Color.WHITE, Color("#ffe27a")], 5)
	while _opened < SEATS.size() and time >= OPEN + _opened * BEAT:
		_open(_opened)
		_opened += 1
		if _opened == SEATS.size():
			_show_start()
	for i in _monsters.size():
		var seat := _dragon.seat(_behind[i])
		_monsters[i].position = seat.origin
		if not _monsters[i].body.is_playing():
			_monsters[i].greet()


## 0 to 1: even speed first, then slower until it stops.
func _flown(at: float) -> float:
	var full := SLOW + (STOP - SLOW) / 2.0
	if at < SLOW:
		return maxf(at, 0.0) / full
	var late := minf(at, STOP) - SLOW
	return (SLOW + late - late * late / (2.0 * (STOP - SLOW))) / full


# --- eggs and monsters ---

func _shake_eggs() -> void:
	for i in _eggs.size():
		if not _eggs[i]:
			continue
		var strength := 0.10 + 0.30 * smoothstep(STOP - 0.5, OPEN, time)
		var speed := 9.0 if time < STOP else 24.0
		# In small groups of shakes, not all the time.
		strength *= maxf(smoothstep(STOP - 0.5, STOP, time), maxf(0.0, sin(_clock * 3.0 + i * 1.9)))
		var seat := _dragon.seat(_behind[i])
		seat.basis = seat.basis * Basis.from_euler(Vector3(cos(_clock * speed * 0.7 + i) * strength * 0.4, i * 1.3, sin(_clock * speed + i * 2.0) * strength))
		_eggs[i].transform = seat.scaled_local(Vector3.ONE * EGG_SIZE)


func _open(i: int) -> void:
	var egg := _eggs[i]
	_eggs[i] = null
	var colors: Array[Color] = [Color.WHITE, Color("#ffe27a"), ItemModels.egg_colors_for(_data[i])[2]]
	Sound.play("hatch", -12.0)
	Effects.burst(self, egg.position + Vector3(0, 0.9, 0), colors, 30, 2.6)
	var top: Node3D = egg.get_node("Top")
	var bottom: Node3D = egg.get_node("Bottom")
	var push := Vector3(randf_range(-1.5, 1.5), 4.2, 1.5)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		top.position = push * t + Vector3(0, -5.0 * t * t, 0)
		top.rotation = Vector3(t * 5.0, 0, t * 4.0)
		top.scale = Vector3.ONE * clampf(2.0 - t * 2.0, 0.01, 1.0)
		bottom.scale = Vector3.ONE * clampf(1.2 - t * 2.4, 0.01, 1.0), 0.0, 1.0, 0.9)
	tween.tween_callback(egg.queue_free)
	var monster: Monster = MONSTER.instantiate()
	add_child(monster)
	monster.setup(_data[i], null)
	monster.home_turn = 0.0
	monster.appear_at(_dragon.seat(_behind[i]).origin, true, MONSTER_SIZE)
	_monsters.append(monster)
	monster.perform("cheer")


func _build_eggs() -> void:
	# Three new monsters every time, with clearly different colours.
	while _data.size() < SEATS.size():
		var monster := MonsterData.hatch("basic")
		var hue := monster.look().hue
		if _data.all(func(other: MonsterData) -> bool: return absf(wrapf(other.look().hue - hue, -0.5, 0.5)) > 0.17):
			_data.append(monster)
	for i in SEATS.size():
		var egg := ItemModels.egg("basic", ItemModels.egg_colors_for(_data[i]))
		add_child(egg)
		_eggs.append(egg)


# --- dragon ---

func _build_dragon() -> void:
	var points: Array[Vector3] = [Vector3(24, 4, -12), Vector3(10, 5.0, -6), Vector3(0, 5.2, -5.5), Vector3(-7.5, 3.8, -4),
		Vector3(-10.2, 0.6, 0), Vector3(-6, -1.9, 4), Vector3(0, -2.4, 5), Vector3(6, -1.9, 4), Vector3(10.2, 0.6, 0), Vector3(6.5, 4.6, -4.5),
		Vector3(0, 5.2, -5.5), Vector3(-7.5, 4.0, -4), Vector3(-10.6, 1.0, -0.5), Vector3(-8.2, -1.4, 2.4), Vector3(-4.2, -2.35, 3.8), Vector3(0, -2.15, 4.2), Vector3(4.2, -2.35, 3.8), Vector3(6.9, -1.0, 3.6)]
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_dragon.path.add_point(points[i], -along, along)
	add_child(_dragon)
	# The seats are where the body will be in the middle of the picture at the end.
	var all := _dragon.length()
	for seat in SEATS:
		var behind := 0.0
		while _dragon.path.sample_baked(all - behind).x > seat:
			behind += 0.02
		_behind.append(behind)


# --- name of the game ---

func _build_title() -> void:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/Fredoka.ttf")
	font.variation_opentype = {"wght": 700}
	const SIZE := 200
	const PIXEL := 0.0094
	var widths: Array[float] = []
	var all := 0.0
	for letter in TITLE:
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x * PIXEL + (0.2 if letter != " " else 0.0)
		widths.append(wide)
		all += wide
	var x := -all / 2.0
	for i in TITLE.length():
		var at := x + widths[i] / 2.0
		x += widths[i]
		if TITLE[i] == " ":
			continue
		var letter := Node3D.new()
		var bend := at / (all / 2.0)
		letter.position = Vector3(at, 2.15 - 0.55 * bend * bend, 0)
		letter.rotation.z = -bend * 0.11
		letter.set_meta("home", letter.position)
		add_child(letter)
		_letters.append(letter)
		# A stack of dark letters makes it look thick, then a light one, then the colour.
		for layer in 8:
			var color := Color("#3a1d52") if layer < 6 else (Color("#fff8e8") if layer == 6 else TITLE_COLORS[i % TITLE_COLORS.size()])
			var sign := Label3D.new()
			sign.text = TITLE[i]
			sign.font = font
			sign.font_size = SIZE
			sign.pixel_size = PIXEL
			sign.outline_size = 62 if layer < 6 else (42 if layer == 6 else 20)
			sign.modulate = color
			sign.outline_modulate = color
			sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
			sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sign.position.z = (layer - 7) * 0.06
			letter.add_child(sign)


func _move_title(delta: float) -> void:
	for i in _letters.size():
		var home: Vector3 = _letters[i].get_meta("home")
		var beat := absf(sin(PI * (time / BEAT / 2.0 - i * 0.09))) if time > OPEN else 0.0
		var pop := clampf(_clock * 3.0 - i * 0.16, 0.0, 1.0)
		_letters[i].position = home + Vector3(0, 0.08 * sin(_clock * 2.0 - i * 0.5) + 0.22 * beat, 0)
		_letters[i].scale = Vector3.ONE * maxf(0.01, pop + 0.35 * sin(pop * PI))
		_letters[i].rotation.y = lerp_angle(_letters[i].rotation.y, 0.12 * sin(_clock * 1.3 - i * 0.3), minf(delta * 5.0, 1.0))


func _build_clouds() -> void:
	var cloud := MeshPainter.new()
	MapModels._cloud(cloud, Vector3.ZERO, 1.0, Color(0.80, 0.88, 0.98), Color.WHITE)
	var mesh := cloud.build(MeshPainter.toon(false, 0.0, 0.45, 0.0))
	for i in 16:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.scale = Vector3.ONE * randf_range(2.2, 4.6)
		node.position = Vector3(-CLOUDS_END + i * CLOUDS_END / 8.0, [-14.0, 11.0, -7.5, 17.0][i % 4] + randf_range(-2, 2), randf_range(-50, -44))
		add_child(node)
		_clouds.append(node)


# --- buttons ---

func _build_screen() -> void:
	add_child(_screen)
	_root.theme = THEME
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint.text = Rules.text("intro_begin") if Game.settings.language != "" else "Click to begin  ·  Klick zum Anfangen"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 30)
	_hint.add_theme_color_override("font_color", Color.WHITE)
	_hint.add_theme_color_override("font_outline_color", AlignBar.LINE)
	_hint.add_theme_constant_override("outline_size", 10)
	_hint.hide()
	_root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -70
	_hint.offset_bottom = -20
	_start.text = Rules.text("start")
	_start.focus_mode = Control.FOCUS_NONE
	_start.add_theme_font_size_override("font_size", 36)
	_start.custom_minimum_size = Vector2(240, 72)
	_start.pressed.connect(_leave)
	_start.hide()
	_root.add_child(_start)
	_start.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _show_start() -> void:
	_hint.hide()
	_start.show()
	_start.pivot_offset = _start.size / 2.0
	_start.scale = Vector2.ONE * 0.01
	create_tween().tween_property(_start, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _leave() -> void:
	if _closing:
		return
	_closing = true
	Sound.play("chime")
	var tween := create_tween()
	tween.tween_property(_flash, "color:a", 1.0, 0.35)
	tween.tween_callback(finished.emit)
