class_name Monster
extends Node3D
## One monster. In the garden the selected one stands in the middle, the others
## wander around, a little smaller, and play. On the world map WorldMap moves it.

enum Mood { IDLE, WALK, WAIT_FOR_FOOD, CHEW, CELEBRATE, TRAVEL }

const SPEED := 1.0
const TURN_SPEED := 5.0
const WANDER_SIZE := 0.72
## Higher and lower voices sound like different monsters. Other sounds must fit the
## timing of the animation.
const VOICES: Array[String] = ["yawn", "evillaugh", "hop", "wave", "cheer", "laugh", "sleepy", "shy", "flex"]
const PLAY_EMOTES: Array[String] = ["dance", "dance", "cheer", "spin", "laugh", "backflip"]

## Set by the garden before the monster is used.
var island: Island
var data: MonsterData
## Where the selected monster looks when nothing happens.
var home_turn := 0.0
var selected := false

var _mood := Mood.IDLE
var _mood_time := 0.0
var _mood_length := 2.0
var _target := Vector3.ZERO
var _heart_wait := 0.0
var _spark_wait := 0.0
var _hate := 0.0
var _hate_wait := 0.0
var _last_emote := ""
## The idle animations of the alignment run one after another.
var _idle_label := ""
var _idle_next := 0
var _idle_wait := 0.0
var _greeting := false
var _shown_look := ""
var _size := 1.0
var _size_tween: Tween

@onready var body: MonsterBody = $Body
@onready var _aura := Aura.new()
@onready var _hate_aura := Aura.new()
@onready var _sign := LoveSign.new()
@onready var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_aura)
	add_child(_hate_aura)
	_hate_aura.show_hate(0.0)
	add_child(_sign)
	_voice.bus = "Sounds"
	add_child(_voice)
	body.emote_started.connect(_make_sound)
	body.stepped.connect(func() -> void: Sound.step(-15.0 + _quieter()))


func setup(monster_data: MonsterData, garden_island: Island) -> void:
	data = monster_data
	island = garden_island
	refresh_look()


## Builds the model again if the monster looks different now.
func refresh_look() -> void:
	# Small alignment steps don't show, so skip the work.
	var key := "%s %s %d %s %s" % [data.seed_number, data.brush, roundi(data.align / 4.0), Rules.alignment_of(data).id, data.equip]
	if key != _shown_look:
		_shown_look = key
		body.show_look(data.look())
		_aura.show_for(data.align, Rules.alignment_of(data).id == "king")


func _process(delta: float) -> void:
	_mood_time += delta
	var walking := 0.0
	var joy := 0.0
	match _mood:
		Mood.IDLE:
			if selected:
				_run_idles(delta)
				rotation.y = rotate_toward(rotation.y, home_turn, TURN_SPEED * 0.5 * delta)
			elif _greeting or not body.is_playing():
				_face(_camera_position(), delta)
			if _mood_time > _mood_length and not body.is_playing():
				_next_idle()
		Mood.WALK:
			walking = 1.0
			_walk(delta)
		Mood.WAIT_FOR_FOOD:
			_face(_camera_position(), delta)
		Mood.CHEW:
			body.munching = _mood_time < _mood_length
		Mood.CELEBRATE:
			joy = 1.0
			if _mood_time > _mood_length:
				_set_mood(Mood.IDLE)
		Mood.TRAVEL:
			walking = 1.0 if body.travel == "run" else 1.0 - body.travel_amount
	body.walk = move_toward(body.walk, walking, delta * 5.0)
	body.joy = move_toward(body.joy, joy, delta * 5.0)
	_float_hearts(delta)
	_show_hate(delta)
	_sign.position.y = body.top_height()
	_sign.show_love(data.love, delta)
	_alignment_sparks(delta)


func is_eating() -> bool:
	return _mood in [Mood.WAIT_FOR_FOOD, Mood.CHEW, Mood.CELEBRATE]


func is_walking() -> bool:
	return _mood == Mood.WALK


# --- moving in and out ---

func appear_at(place: Vector3, as_selected: bool, size := 1.0) -> void:
	selected = as_selected
	position = place
	_size = size if selected else WANDER_SIZE
	rotation.y = home_turn if selected else randf() * TAU
	_set_mood(Mood.IDLE)
	_idle_label = ""
	scale = Vector3.ONE * 0.01
	_resize(Vector3.ONE * _size, 0.7, Tween.TRANS_ELASTIC)


func vanish() -> void:
	_resize(Vector3.ONE * 0.01, 0.3, Tween.TRANS_QUAD)
	await _size_tween.finished


func _resize(to: Vector3, seconds: float, style: Tween.TransitionType) -> void:
	if _size_tween:
		_size_tween.kill()
	_size_tween = create_tween()
	_size_tween.tween_property(self, "scale", to, seconds).set_trans(style).set_ease(Tween.EASE_OUT)


## Moves its body like this until it arrives, see MonsterBody.travel. Someone else
## changes the position.
func start_travel(style: String) -> void:
	_set_mood(Mood.TRAVEL)
	body.travel = style


func arrive() -> void:
	body.travel_amount = 0.0
	_set_mood(Mood.IDLE)


# --- tricks and food ---

## Does a trick when the player clicks the monster. Never the same one twice in a row.
func greet() -> void:
	if is_eating() or _mood == Mood.TRAVEL or body.playing() in MonsterBody.EMOTES:
		return
	var tricks := MonsterBody.EMOTES.filter(func(emote: String) -> bool: return emote != _last_emote)
	_last_emote = tricks.pick_random()
	perform(_last_emote)


## Plays one animation by its name, see MonsterBody.
func perform(emote: String) -> void:
	if is_eating():
		return
	_set_mood(Mood.IDLE)
	_greeting = true
	body.play(emote)


## Falls on its bottom and sees stars.
func fall_down() -> void:
	_set_mood(Mood.IDLE)
	_mood_length = MonsterBody.LENGTH.slapped
	body.play("slapped")


## Looks at the player and opens the mouth.
func wait_for_food() -> void:
	_set_mood(Mood.WAIT_FOR_FOOD)
	create_tween().tween_property(body, "mouth_open", 1.0, 0.4)


func chew(seconds: float) -> void:
	body.mouth_open = 0.0
	_set_mood(Mood.CHEW)
	_mood_length = seconds


func celebrate(seconds: float) -> void:
	body.mouth_open = 0.0
	_set_mood(Mood.CELEBRATE)
	_mood_length = seconds


func calm_down() -> void:
	body.mouth_open = 0.0
	_set_mood(Mood.IDLE)


# --- sounds ---

func _make_sound(emote: String) -> void:
	_voice.stop()
	_voice.stream = Sound.move(emote)
	if _voice.stream:
		_voice.pitch_scale = 0.9 + 0.22 * fposmod(data.seed_number * 0.618, 1.0) if emote in VOICES else 1.0
		_voice.volume_db = -7.0 + _quieter()
		_voice.play()


## Decibels to take away: monsters far away and the ones in the background.
func _quieter() -> float:
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_to(global_position) if camera else 10.0
	return -clampf((far - 6.0) * 0.8, 0.0, 26.0) - (0.0 if selected else 6.0)


# --- behaviour ---

func _set_mood(mood: Mood) -> void:
	_mood = mood
	_mood_time = 0.0
	_mood_length = randf_range(1.5, 4.0)
	body.munching = false
	_greeting = false
	if mood in [Mood.WAIT_FOR_FOOD, Mood.CHEW, Mood.WALK, Mood.TRAVEL]:
		body.stop()


## Plays the animations of the alignment in turn, like the browser game.
func _run_idles(delta: float) -> void:
	var label := Rules.alignment_of(data)
	if label.id != _idle_label:
		_idle_label = label.id
		_idle_next = 0
		_idle_wait = Rules.data.idle_seconds
	if body.is_playing() and body.playing() not in MonsterBody.SMALL_IDLES:
		return
	_idle_wait -= delta
	if _idle_wait <= 0.0 and not body.is_playing():
		_idle_wait = Rules.data.idle_seconds
		body.play(label.idle[_idle_next % label.idle.size()])
		_idle_next += 1


func _next_idle() -> void:
	_set_mood(Mood.IDLE)
	if selected:
		if _idle_wait > 3.0:
			body.play(MonsterBody.SMALL_IDLES.pick_random())
		return
	var dice := randf()
	if dice < 0.55:
		_choose_target()
	elif dice < 0.8:
		body.play(PLAY_EMOTES.pick_random())
		_mood_length = randf_range(2.8, 4.3)
	elif dice < 0.9:
		body.play("wave")
	else:
		body.play(Rules.alignment_of(data).idle.pick_random())


func _choose_target() -> void:
	for i in 24:
		var away := Vector2.from_angle(randf() * TAU) * randf_range(1.5, 5.0)
		var spot := island.ground_point(position.x + away.x, position.z + away.y)
		if Vector2(spot.x, spot.z).length() < 9.0 and is_free(spot) and island.is_way_clear(position, spot, true):
			_target = spot
			_set_mood(Mood.WALK)
			return


## No other monster stands on or walks to this spot.
func is_free(spot: Vector3) -> bool:
	for other: Monster in get_tree().get_nodes_in_group("monsters"):
		if other != self and minf(other.position.distance_to(spot), other._target.distance_to(spot)) < 1.3:
			return false
	return true


func _walk(delta: float) -> void:
	var way := Vector3(_target.x - position.x, 0, _target.z - position.z)
	if way.length() < 0.12:
		_set_mood(Mood.IDLE)
		return
	# Turn first, then walk straight, so it never leaves the checked line.
	if _face(_target, delta) < 0.6:
		position += way.normalized() * minf(SPEED * delta, way.length())
		position.y = island.height_at(position.x, position.z)


## Turns towards a point and returns how far it still has to turn.
func _face(point: Vector3, delta: float) -> float:
	var wanted := atan2(point.x - position.x, point.z - position.z)
	rotation.y = rotate_toward(rotation.y, wanted, TURN_SPEED * delta)
	return absf(angle_difference(rotation.y, wanted))


func _camera_position() -> Vector3:
	return get_viewport().get_camera_3d().global_position


func _float_hearts(delta: float) -> void:
	var from: float = Rules.data.love.hearts_float_from
	if data.love < from:
		return
	_heart_wait -= delta
	if _heart_wait <= 0.0:
		_heart_wait = lerpf(2.4, 0.3, (data.love - from) / 50.0) * randf_range(0.7, 1.3)
		Effects.heart(get_parent(), body.head_position() + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.4), randf_range(-0.4, 0.4)), 0.6 * _size)


## Purple light and dots around a monster that hates you.
func _show_hate(delta: float) -> void:
	var rule: Dictionary = Rules.data.love
	var wanted := smoothstep(rule.hate_aura_from, rule.hate_aura_full, -data.love) if data.love <= -rule.hate_aura_from else 0.0
	if data.love <= -rule.hate_aura_from:
		wanted = maxf(wanted, 0.35)
	if not is_equal_approx(wanted, _hate):
		_hate = move_toward(_hate, wanted, delta)
		_hate_aura.show_hate(_hate)
	if wanted <= 0.0:
		return
	_hate_wait -= delta
	if _hate_wait <= 0.0:
		_hate_wait = lerpf(0.3, 0.12, (-data.love - rule.hate_aura_from) / 50.0) * (1.0 if selected else 2.0)
		var a := randf() * TAU
		Effects.spark(get_parent(), global_position + Vector3(cos(a) * 0.8, randf_range(0.2, 1.4), sin(a) * 0.8) * _size, Color("#4a1f7a") if randf() < 0.5 else Color("#9b59e6"), _size * 1.2)


## Golden light around good monsters, dark smoke or fire around bad ones.
func _alignment_sparks(delta: float) -> void:
	var strength := absf(data.align)
	if strength < 40.0:
		return
	_spark_wait -= delta
	if _spark_wait <= 0.0:
		_spark_wait = (0.16 if strength >= 80.0 else 0.32) * (1.0 if selected else 2.0)
		var color := Color("#ffe27a") if randf() < 0.6 else Color.WHITE
		if data.align < 0.0:
			color = Color("#7a2cff") if randf() < 0.5 else Color("#3a1d66")
			if data.align <= -80.0 and randf() < 0.6:
				color = Color("#ff6a1a") if randf() < 0.5 else Color("#ffb347")
		var a := randf() * TAU
		Effects.spark(get_parent(), global_position + Vector3(cos(a) * 0.75, randf_range(0.1, 1.5), sin(a) * 0.75) * _size, color, _size)
