class_name Monster
extends Node3D
## One monster: its stats and what it is doing in the garden.

signal fed(fruit_id: String, old_love: float)
signal finished_eating

enum Mood { IDLE, WALK, WAIT_FOR_FRUIT, EAT }

const SPEED := 1.15
const TURN_SPEED := 5.0

## Set by the garden before the monster is used.
var island: Island
var monster_name := ""
var love := 0.0
## The selected monster stands in the middle and doesn't walk away.
var selected := true
## Where the selected monster looks when nothing happens.
var home_turn := 0.0

var _mood := Mood.IDLE
var _mood_time := 0.0
var _idle_for := 2.0
var _target := Vector3.ZERO
var _eating := ""
var _love_added := false
var _heart_wait := 0.0
var _last_emote := ""

@onready var body: MonsterBody = $Body


func _ready() -> void:
	love = Rules.data.love.start


func _process(delta: float) -> void:
	_mood_time += delta
	var walking := 0.0
	var joy := 0.0
	match _mood:
		Mood.IDLE:
			if selected:
				rotation.y = rotate_toward(rotation.y, home_turn, TURN_SPEED * 0.5 * delta)
			if _mood_time > _idle_for:
				_next_idle()
		Mood.WALK:
			walking = 1.0
			_walk(delta)
		Mood.WAIT_FOR_FRUIT:
			_face(get_viewport().get_camera_3d().global_position, delta)
		Mood.EAT:
			joy = _eat()
	body.walk = move_toward(body.walk, walking, delta * 5.0)
	body.joy = move_toward(body.joy, joy, delta * 5.0)
	_float_hearts(delta)


func is_busy() -> bool:
	return _mood == Mood.WAIT_FOR_FRUIT or _mood == Mood.EAT


func is_walking() -> bool:
	return _mood == Mood.WALK


## Turns this into the monster that belongs to the seed.
func become(seed_number: int) -> void:
	monster_name = MonsterLook.name_from_seed(seed_number)
	body.show_look(MonsterLook.from_seed(seed_number))


## Does a trick when the player clicks the monster. Never the same one twice in a row.
func greet() -> void:
	if is_busy() or body.is_playing():
		return
	_set_mood(Mood.IDLE)
	var tricks := MonsterBody.EMOTES.filter(func(emote: String) -> bool: return emote != _last_emote)
	_last_emote = tricks.pick_random()
	body.play(_last_emote)


## Stop, look at the player and open the mouth.
func wait_for_fruit() -> void:
	_set_mood(Mood.WAIT_FOR_FRUIT)
	create_tween().tween_property(body, "mouth_open", 1.0, 0.4)


func eat(fruit_id: String) -> void:
	_eating = fruit_id
	_love_added = false
	body.mouth_open = 0.0
	_set_mood(Mood.EAT)


func _eat() -> float:
	var times: Dictionary = Rules.data.feeding
	body.munching = _mood_time < 0.65
	if not _love_added and _mood_time > times.love_added_after_seconds:
		_love_added = true
		var old := love
		love = Rules.add_love(love, Rules.fruits[_eating].love)
		fed.emit(_eating, old)
	if _mood_time > times.done_after_seconds:
		_set_mood(Mood.IDLE)
		finished_eating.emit()
	return 1.0 if _mood_time > 0.65 else 0.0


func _set_mood(mood: Mood) -> void:
	_mood = mood
	_mood_time = 0.0
	_idle_for = randf_range(1.5, 4.0)


func _next_idle() -> void:
	if selected:
		body.play(MonsterBody.IDLE_EMOTES.pick_random())
		_set_mood(Mood.IDLE)
		_idle_for += 3.0
	else:
		_choose_target()


func _choose_target() -> void:
	for i in 24:
		var away := Vector2.from_angle(randf() * TAU) * randf_range(1.5, 5.5)
		var spot := island.ground_point(position.x + away.x, position.z + away.y)
		# Stay in the inner garden most of the time.
		if Vector2(spot.x, spot.z).length() > 9.5 or not island.is_way_clear(position, spot):
			continue
		_target = spot
		_set_mood(Mood.WALK)
		return
	_set_mood(Mood.IDLE)


func _walk(delta: float) -> void:
	var way := Vector3(_target.x - position.x, 0, _target.z - position.z)
	if way.length() < 0.12:
		_set_mood(Mood.IDLE)
		return
	var facing_error := _face(_target, delta)
	# Turn first, then walk straight, so it never leaves the checked line.
	if facing_error < 0.6:
		position += way.normalized() * minf(SPEED * delta, way.length())
		position.y = island.height_at(position.x, position.z)


## Turns towards a point and returns how far it still has to turn.
func _face(point: Vector3, delta: float) -> float:
	var wanted := atan2(point.x - position.x, point.z - position.z)
	rotation.y = rotate_toward(rotation.y, wanted, TURN_SPEED * delta)
	return absf(angle_difference(rotation.y, wanted))


func _float_hearts(delta: float) -> void:
	var from: float = Rules.data.love.hearts_float_from
	if love < from:
		return
	_heart_wait -= delta
	if _heart_wait <= 0.0:
		_heart_wait = lerpf(2.4, 0.3, (love - from) / 50.0) * randf_range(0.7, 1.3)
		Effects.heart(get_parent(), body.head_position() + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.4), randf_range(-0.4, 0.4)), 0.6)
