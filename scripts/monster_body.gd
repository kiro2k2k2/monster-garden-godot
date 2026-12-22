@tool
class_name MonsterBody
extends Node3D
## Shows a monster and moves its parts. MonsterBuilder makes the parts.
## Phase 5 replaces the parts with .glb models. The rest of the game only uses
## the variables and functions in the "Interface" part.

# --- Interface ---
## An animation begins, or "" when it was cut off.
signal emote_started(emote: String)
## A foot touches the ground while walking.
signal stepped

## Tricks when the player clicks the monster. The browser game has the same names.
const EMOTES: Array[String] = ["hop", "wave", "spin", "dance", "cheer", "laugh", "sleepy", "shy", "flex", "backflip"]
## Longer things it does by itself. rules.json says which alignment does which.
const IDLES: Array[String] = ["yawn", "scratch", "praise", "float", "stepdance", "fire", "evillaugh", "laser", "cloud", "staff"]
## Small moves between the longer ones.
const SMALL_IDLES: Array[String] = ["look", "look", "wiggle", "tap"]

## 0 = standing still, 1 = walking.
var walk := 0.0
## 0 = calm, 1 = happy dance.
var joy := 0.0
## True while it is chewing.
var munching := false
## How it moves between two places: "run", "climb", "swim" or "fly".
var travel := "run"
## 0 = not travelling, 1 = the full travel pose.
var travel_amount := 0.0
## How fast it moves its legs and arms while travelling.
var pace := 1.0
## Races: 1 = the dash pose with small flames on the feet.
var dash := 0.0
## Races: 1 = a long flame behind it.
var nitro := 0.0
## Races: 1 = lightning all around.
var thunder := 0.0
## Opens the mouth, 0 to 1.
var mouth_open := 0.0


func show_look(look: MonsterLook) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_props = MonsterProps.new()
	add_child(_props)
	_parts = MonsterBuilder.new()
	_parts.build(self, look)
	stop()
	_ear_turns.clear()
	for ear in _parts.animal.ears:
		_ear_turns.append(ear.rotation.z)
	_top_height = _parts.hips.position.y + _parts.head.position.y + _parts.highest_point() + 0.12
	_halo_height = _parts.halo.position.y if _parts.halo else 0.0


func play(emote: String) -> void:
	_emote = emote
	_emote_time = 0.0
	_landed = false
	emote_started.emit(emote)


func stop() -> void:
	_emote = ""
	emote_started.emit("")


func is_playing() -> bool:
	return _emote != ""


## Name of the running animation, or "".
func playing() -> String:
	return _emote


func mouth_position() -> Vector3:
	return _parts.head.to_global(_parts.mouth_point + Vector3(0, 0, 0.05))


func head_position() -> Vector3:
	return _parts.head.to_global(Vector3(0, _parts.head_top + 0.1, 0))


## Free height over everything on the head, for signs. Doesn't move with the animations.
func top_height() -> float:
	return _top_height + _fly
# --- end of interface ---


const LENGTH := {"slapped": 3.4, "hop": 0.7, "wave": 1.8, "spin": 0.9, "dance": 2.4, "cheer": 1.6, "laugh": 1.7,
	"sleepy": 2.8, "shy": 2.2, "flex": 2.0, "backflip": 1.0, "look": 2.8, "wiggle": 1.0, "tap": 1.8,
	"yawn": 3.0, "scratch": 2.4, "praise": 4.0, "float": 4.0, "stepdance": 3.2, "fire": 4.6,
	"evillaugh": 3.0, "laser": 4.4, "cloud": 4.6, "staff": 4.6}
const MIDDLE := Vector3(0, 0.75, 0)

var _parts: MonsterBuilder
var _props: MonsterProps
## Height over the ground while it floats.
var _fly := 0.0
var _landed := false
var _top_height := 2.0
var _time := 0.0
var _step := 0.0
var _emote := ""
var _halo_height := 0.0
var _ear_turns: Array[float] = []
var _emote_time := 0.0
var _travel_time := 0.0
var _blink := 2.0


func _ready() -> void:
	if not _parts:
		show_look(MonsterLook.from_seed(1))


func _process(delta: float) -> void:
	_time += delta
	var steps := floori(_step / PI + 0.5)
	_step += delta * 9.0 * walk * (1.0 + 0.7 * travel_amount) * pace
	if walk > 0.4 and floori(_step / PI + 0.5) != steps:
		stepped.emit()
	var swing := sin(_step) * walk
	var breath := sin(_time * 2.2)

	# Everything starts from a relaxed pose. Walking and emotes add to it.
	var jump := 0.0
	var squash := 0.0
	var turn := Vector3.ZERO  # whole body
	var sway := swing * 0.05
	var head_turn := Vector3(0.03 * breath * (1.0 - walk) - 0.05 * walk, 0, -swing * 0.05)
	var arm_up := Vector2.ONE * (0.12 + 0.04 * breath)  # left, right
	var arm_front := Vector2(swing, -swing) * 0.6
	var leg_lift := Vector2.ZERO
	var open := mouth_open
	var eyes_open := 1.0
	var fly := 0.0
	var arm_size := 1.0
	var blush := false
	var sit := 0.0
	var dizzy := false
	head_turn.y = sin(_time * 0.6) * 0.1 * (1.0 - walk)

	if _emote != "":
		_emote_time += delta
		var t: float = _emote_time / LENGTH[_emote]
		var on := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.85, 1.0, t))
		var s := _emote_time
		match _emote:
			"hop":
				jump = sin(clampf((t - 0.15) / 0.65, 0, 1) * PI) * 0.55
				squash = _landing(t)
				arm_up += Vector2.ONE * 1.3 * on
			"wave":
				arm_up.y += (2.2 + 0.35 * sin(s * 13.0)) * on
				head_turn.z += 0.14 * on
				open = maxf(open, 0.5 * on)
			"spin":
				turn.y = smoothstep(0.1, 0.9, t) * TAU
				jump = sin(clampf((t - 0.1) / 0.8, 0, 1) * PI) * 0.22
				arm_up += Vector2.ONE * 1.2 * on
			"dance":
				sway += sin(s * 8.0) * 0.16 * on
				jump = absf(sin(s * 8.0)) * 0.08 * on
				arm_up += Vector2(1.1 + 0.9 * sin(s * 8.0), 1.1 - 0.9 * sin(s * 8.0)) * on
				head_turn.z -= sin(s * 8.0) * 0.14 * on
				open = maxf(open, 0.45 * on)
			"cheer":
				jump = absf(sin(s * 8.0)) * 0.2 * on
				arm_up += Vector2.ONE * (2.3 + 0.2 * sin(s * 16.0)) * on
				open = maxf(open, 0.8 * on)
			"laugh":
				head_turn.x -= (0.22 + 0.05 * sin(s * 22.0)) * on
				squash = 0.03 * sin(s * 22.0) * on
				open = maxf(open, (0.6 + 0.3 * sin(s * 22.0)) * on)
				arm_front -= Vector2.ONE * 0.6 * on
				eyes_open = lerpf(1.0, 0.18, on)
			"sleepy":
				var yawn := smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(0.55, 0.75, t))
				open = maxf(open, yawn)
				head_turn.x += -0.18 * yawn + 0.2 * smoothstep(0.6, 0.8, t) * on
				arm_up += Vector2.ONE * 1.9 * yawn
				eyes_open = lerpf(1.0, 0.12, on)
			"backflip":
				jump = sin(clampf((t - 0.15) / 0.65, 0, 1) * PI) * 0.95
				turn.x = -smoothstep(0.18, 0.78, t) * TAU
				squash = _landing(t)
			"look":
				head_turn.y += (smoothstep(0.05, 0.2, t) - 2.0 * smoothstep(0.4, 0.6, t) + smoothstep(0.8, 0.95, t)) * 0.55
			"wiggle":
				turn.y = sin(s * 18.0) * 0.14 * on
			"tap":
				leg_lift.y = maxf(0.0, sin(s * 12.0)) * 0.5 * on
				head_turn.z += sin(s * 6.0) * 0.07 * on
				arm_front -= Vector2.ONE * 0.35 * on
			"shy":
				head_turn += Vector3(0.22, 0.25, 0.28) * on
				arm_front -= Vector2.ONE * (1.45 + 0.06 * sin(s * 9.0)) * on
				arm_up -= Vector2.ONE * 0.5 * on
				turn.y = sin(s * 5.0) * 0.12 * on
				eyes_open = lerpf(1.0, 0.55, on)
				blush = on > 0.3
			"flex":
				arm_up += Vector2.ONE * (1.35 + 0.18 * sin(s * 9.0)) * on
				arm_size = 1.0 + (0.22 + 0.08 * sin(s * 9.0)) * on
				squash = -0.04 * sin(s * 9.0) * on
				head_turn.x -= 0.12 * on
				_sparkle(delta * 6.0, Vector3(0, 1.3, 0), Vector3(1.8, 0.8, 0.8), [Color("#ffe27a")], Vector3(0, 0.7, 0))
			"slapped":  # by the magic glove
				sit = smoothstep(0.0, 0.28, s) * (1.0 - smoothstep(2.6, 3.1, s))
				turn.x = -0.34 * sit - 0.35 * _pulse(s, 0.0, 0.16, 0.2, 0.35)
				turn.z = sin(s * 3.0) * 0.07 * sit
				jump = 0.22 * sin(PI * clampf(s / 0.3, 0.0, 1.0)) + 0.18 * sin(PI * clampf((s - 2.65) / 0.45, 0.0, 1.0))
				squash = 0.16 * _pulse(s, 0.26, 0.05, 0.32, 0.25)
				head_turn += Vector3(0.12 + 0.08 * cos(s * 4.0), 0, 0.16 * sin(s * 4.0)) * sit
				arm_up += Vector2.ONE * (0.75 + 0.12 * sin(s * 6.0)) * sit
				arm_front += Vector2.ONE * 0.35 * sit
				leg_lift = Vector2.ONE * 1.45 * sit
				open = maxf(open, 0.35 * sit + 0.4 * _pulse(s, 0.0, 0.05, 0.5, 0.3))
				dizzy = s < 2.7
			"yawn":
				var gape := _pulse(s, 0.0, 0.5, 2.1, 0.4)
				var scratch := _pulse(s, 0.6, 0.35, 2.4, 0.35)
				open = maxf(open, gape)
				eyes_open = lerpf(1.0, 0.1, gape)
				head_turn += Vector3(-0.30 * gape, 0, -0.12 * scratch)
				arm_up.y += (1.6 + 0.16 * sin(s * 24.0)) * scratch
				if gape > 0.9:
					_sparkle(delta * 3.0, _in_body(_parts.mouth_point), Vector3.ONE * 0.1, [Color.WHITE], Vector3(0, 0.5, 0.4))
			"scratch":
				turn.y = -0.6 * on
				turn.z = sin(s * 7.0) * 0.06 * on
				head_turn += Vector3(0.12, 0, 0.18) * on
				arm_up.x -= 0.75 * on
				arm_front.x -= (0.75 + 0.32 * sin(s * 22.0)) * on
				eyes_open = lerpf(1.0, 0.55, on)
			"praise":
				var up := _pulse(s, 0.0, 0.6, 3.5, 0.5)
				arm_up += Vector2.ONE * 1.63 * up
				head_turn.x -= 0.45 * up
				eyes_open = lerpf(1.0, 0.3, up)
				if s > 1.1 and s < 3.4:
					_sparkle(delta * 14.0, Vector3(0, 1.6, 0), Vector3(1.6, 1.8, 1.6), [Color("#fff6c8"), Color("#ffdf6a")], Vector3(0, -0.8, 0))
			"float":
				fly = 0.75 * sin(PI * clampf(t, 0.0, 1.0))
				arm_up += Vector2.ONE * (1.25 + 0.1 * sin(s * 4.0)) * on
				eyes_open = lerpf(1.0, 0.1, on)
				head_turn.x -= 0.14 * on
				blush = on > 0.3
				_sparkle(delta * 9.0 * on, Vector3(0, 0.9, 0), Vector3(2.0, 1.8, 1.4), [Color.WHITE, Color("#ffe88a")], Vector3(0, 0.6, 0))
			"stepdance":
				# Four steps a second, once to each side.
				var side := clampf(sin(s * TAU * 2.0) * 2.0, -1.0, 1.0)
				turn = Vector3(0, side * 0.42, -side * 0.11) * on
				jump = absf(cos(s * TAU * 2.0)) * 0.11 * on
				head_turn.z += side * 0.17 * on
				arm_up += Vector2.ONE * 0.75 * on
				arm_front += Vector2(side, -side) * 0.85 * on
				leg_lift = Vector2(maxf(0.0, side), maxf(0.0, -side)) * 0.5 * on
				open = maxf(open, 0.35 * on)
			"fire":
				var blow := _pulse(s, 2.6, 0.3, 3.35, 0.3)
				arm_front.y -= 1.25 * on
				arm_up.y -= 0.15 * on
				head_turn += Vector3(0.14, 0.32, 0) * on
				head_turn.x += (0.10 - 0.25 * smoothstep(2.3, 2.6, s) * (1.0 - smoothstep(2.6, 2.8, s))) * on
				open = maxf(open, 0.32 * blow)
				eyes_open = lerpf(1.0, 0.65, on)
			"evillaugh":
				var shake := sin(s * 30.0)
				arm_front -= Vector2.ONE * (1.0 + 0.10 * shake) * on
				arm_up += Vector2.ONE * 0.75 * on
				arm_size = 1.0 + 0.16 * on
				head_turn.x -= (0.30 - 0.05 * shake) * on
				turn.z = shake * 0.035 * on
				squash = -0.025 * shake * on
				open = maxf(open, (1.1 + 0.4 * absf(shake)) * on)
				eyes_open = lerpf(1.0, 0.45, on)
				_sparkle(delta * 9.0 * on, Vector3(0, 1.4, 0), Vector3(1.6, 1.0, 1.0), [Color("#7a2a9a"), Color("#ff4a1a")], Vector3(0, 0.9, 0))
			"laser":
				var up := _pulse(s, 0.0, 0.5, 3.8, 0.6)
				fly = 0.6 * up
				open = maxf(open, 0.75 * _laser_power())
				head_turn.y = (0.5 - 1.05 * smoothstep(0.9, 3.4, s)) * up
				head_turn.x += 0.10 * up
				arm_up += Vector2.ONE * 0.75 * up
				arm_front += Vector2.ONE * 0.45 * up
				eyes_open = lerpf(1.0, 0.45, up)
				_sparkle(delta * 6.0 * up, Vector3(0, -0.05, 0), Vector3(0.9, 0.1, 0.9), [Color("#7a2a9a"), Color("#ff4a1a")], Vector3(0, -0.4, 0))
			"cloud":
				var ride := _pulse(s, 0.1, 0.45, 3.75, 0.45)
				fly = (0.95 + 0.07 * sin(s * 2.6)) * ride
				turn.z = sin(s * 2.0) * 0.09 * ride
				turn.y = sin(s * 1.5) * 0.35 * ride
				arm_up += Vector2(0.95 + 0.15 * sin(s * 3.0), 0.95 - 0.15 * sin(s * 3.0)) * ride
				squash = 0.22 * _pulse(s, 4.15, 0.08, 4.25, 0.3)
				open = maxf(open, 0.5 * ride)
				if ride > 0.5:
					_sparkle(delta * 9.0, Vector3(0, -0.35, -0.5), Vector3(1.0, 0.1, 0.8), [Color("#fff6c8"), Color("#ffe08a")], Vector3(0, -0.25, 0))
			"staff":
				if s < 1.6:  # whirls it in front
					arm_front -= Vector2(1.2 + 0.25 * sin(s * 14.0), 1.2 - 0.25 * sin(s * 14.0)) * on
					sway += sin(s * 7.0) * 0.06 * on
				elif s < 3.1:  # turns around with the staff over the head
					turn.y = smoothstep(1.6, 3.1, s) * TAU
					jump = sin(clampf((s - 1.6) / 0.6, 0.0, 1.0) * PI) * 0.35
					arm_up += Vector2.ONE * 1.63
				else:  # plants it and stands on one leg
					var pose := smoothstep(3.1, 3.3, s) * on
					arm_up += Vector2(1.15 * pose, 0.95 * pose)
					arm_front.y -= 0.35 * pose
					leg_lift.x = 0.75 * pose
					turn.y = -0.22 * pose
					squash = 0.2 * _pulse(s, 3.25, 0.05, 3.32, 0.25)
					if s > 3.3 and not _landed:
						_landed = true
						for i in 20:
							_sparkle(1.0, Vector3(0.82, 0.15, 0.2), Vector3(0.3, 0.1, 0.3), [Color("#ffe27a"), Color.WHITE, Color("#c8202a")], Vector3(randf_range(-1.1, 1.1), randf_range(0.2, 1.1), randf_range(-1.0, 1.0)))
				open = maxf(open, 0.4 * on)
		if t >= 1.0:
			_emote = ""
	_fly = move_toward(_fly, fly, delta * 5.0)

	var stroke := _travel_time * 9.0
	if travel_amount > 0.0:
		_travel_time += delta * pace
		var on := travel_amount
		match travel:
			"run":
				turn.x += 0.30 * on
				head_turn.x -= 0.22 * on
				jump += absf(cos(_step)) * 0.16 * on
				arm_front += Vector2(swing, -swing) * 0.75 * on
				open = maxf(open, 0.3 * on)
			"climb":
				# Reaches up with one hand after the other.
				var pull := sin(stroke)
				turn.x -= 0.12 * on
				turn.z = pull * 0.12 * on
				jump += absf(pull) * 0.07 * on
				arm_front -= Vector2(1.95 + 0.75 * pull, 1.95 - 0.75 * pull) * on
				leg_lift += Vector2(maxf(0.0, -pull), maxf(0.0, pull)) * 0.95 * on
				head_turn.x -= 0.25 * on
			"swim":
				# Lies in the water. The arms go around, the feet kick.
				turn.x += 1.12 * on
				turn.z = sin(stroke * 0.7) * 0.16 * on
				jump += 0.06 * sin(stroke * 0.7) * on
				arm_front -= Vector2(fposmod(stroke * 0.7, TAU), fposmod(stroke * 0.7 + PI, TAU)) * on
				arm_up += Vector2.ONE * 0.25 * on
				leg_lift += Vector2(sin(stroke * 2.0), -sin(stroke * 2.0)) * 0.45 * on
				head_turn.x -= 0.85 * on
			"fly":
				# Flaps with both arms.
				turn.x += 0.95 * on
				turn.z = sin(stroke * 0.25) * 0.14 * on
				jump += 0.10 * sin(stroke * 1.6) * on
				arm_up += Vector2.ONE * (1.15 - 0.55 * sin(stroke * 1.6)) * on
				leg_lift -= Vector2(0.25 + 0.12 * sin(stroke), 0.25 - 0.12 * sin(stroke)) * on
				head_turn.x -= 0.72 * on
				open = maxf(open, 0.45 * on)
		if dash > 0.0 and travel in ["run", "fly"]:
			# Leans far forward with both arms stretched back, like a ninja.
			if travel == "run":
				turn.x += 0.62 * dash
				head_turn.x -= 0.46 * dash
			var shake := 0.08 * sin(_time * 34.0)
			arm_size = lerpf(arm_size, 1.25, dash)
			arm_front = arm_front.lerp(Vector2(1.75 + shake, 1.75 - shake), dash)
			arm_up = arm_up.lerp(Vector2.ONE * 0.42, dash)
	if joy > 0.0:
		var beat := sin(_time * 11.0) * joy
		jump += absf(sin(_time * 7.0)) * 0.16 * joy
		squash += absf(cos(_time * 7.0)) * 0.05 * joy
		sway += beat * 0.13
		head_turn.z -= beat * 0.1
		arm_up += Vector2.ONE * 2.0 * joy * (0.85 + 0.15 * sin(_time * 14.0))
		open = maxf(open, joy * 0.7)
	if munching:
		squash += 0.03 * sin(_time * 28.0)
		arm_front -= Vector2.ONE * 0.9
		open = 0.35 + 0.35 * sin(_time * 28.0)

	var whole := Basis.from_euler(turn).scaled_local(Vector3(1.0 + squash * 0.6, 1.0 - squash + breath * 0.012, 1.0 + squash * 0.6))
	# Flips turn around the middle of the body, not around the feet.
	var around := MIDDLE if turn.x != 0.0 else Vector3.ZERO
	transform = Transform3D(whole, around - whole * around + Vector3(0, jump + _fly - 0.17 * sit, 0))

	_parts.hips.position.y = 0.2 + absf(swing) * 0.05
	_parts.hips.rotation = Vector3(0.06 * walk, swing * 0.06, sway)
	_parts.head.rotation = head_turn
	_parts.wobble.rotation = Vector3(-0.25 * jump, 0, sin(_time * 3.1) * 0.05 - sway * 0.8)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_parts.legs[i].rotation.x = swing * side * 0.7 - leg_lift[i]
		_parts.legs[i].position.y = 0.24 + maxf(0.0, cos(_step) * side) * 0.1 * walk
		_parts.legs[i].position.z = 0.30 * sit  # in front of the belly
		_parts.arms[i].rotation = Vector3(arm_front[i], 0, side * minf(arm_up[i], 1.75 + 0.08 * sin(_time * 14.0)))  # not through the head
		_parts.arms[i].scale = Vector3.ONE * arm_size
	_parts.blush.visible = blush

	if _parts.halo:
		_parts.halo.position.y = _halo_height + sin(_time * 2.4) * 0.03
		_parts.halo.rotation = Vector3(sin(_time * 1.9) * 0.08, 0, sin(_time * 1.6) * 0.1)

	# Animal ears twitch now and then, wings beat slowly and faster in the air.
	var twitch := pow(maxf(0.0, sin(_time * 0.9)), 24) * sin(_time * 24.0) * 0.12
	for i in _parts.animal.ears.size():
		var side := -1.0 if i == 0 else 1.0
		_parts.animal.ears[i].rotation.z = _ear_turns[i] - sway * 0.6 + side * (0.03 * breath + (twitch if i == 1 else 0.0)) + 0.35 * jump * -side
	for i in _parts.animal.wings.size():
		var side := -1.0 if i == 0 else 1.0
		var beat := 0.12 * sin(_time * 2.6) + clampf((jump + _fly) * 2.0 + joy + (travel_amount if travel == "fly" else 0.0), 0.0, 1.0) * 0.45 * sin(_time * 19.0)
		_parts.animal.wings[i].rotation = Vector3(0, side * (0.35 + beat * 0.5), side * beat)

	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.2)
	for eye in _parts.eyes:
		eye.scale.y = minf(eyes_open, 0.12 if _blink < 0.0 else 1.0)
		eye.visible = not dizzy
	_parts.mouth.visible = open > 0.03
	_parts.mouth.scale = Vector3(0.6 + 0.4 * open, maxf(open, 0.05), 1.0)
	_parts.smile.visible = not _parts.mouth.visible
	_show_props(delta)


## Shows the things of the running animation. The pose must be ready before.
func _show_props(delta: float) -> void:
	_props.hide_all()
	_show_race_props(delta)
	var s := _emote_time
	match _emote:
		"slapped":
			if s < 2.7:
				var head := _parts.hips.transform * _parts.head.transform
				var places: Array[Vector3] = []
				for eye in _parts.eyes:
					places.append(eye.position)
				_props.show_dizzy(head, places, _parts.head_top + 0.12, s, _pulse(s, 0.2, 0.2, 2.45, 0.25))
		"praise":
			_props.show_sunbeam(_pulse(s, 0.9, 0.5, 3.2, 0.5), s)
		"cloud":
			_props.show_cloud(_pulse(s, 0.15, 0.3, 3.75, 0.25), s)
		"fire":
			var size := _pulse(s, 0.7, 0.35, 3.3, 0.35)
			var blow := _pulse(s, 2.6, 0.3, 3.35, 0.3)
			var hand := _parts.hips.transform * _parts.arms[1].transform * Vector3(0.125, -0.42, 0.06)
			var at := hand + Vector3(0, 0.16, 0.02)
			_props.show_flame(at, 1.25 * size, s, blow)
			if size > 0.3:
				_sparkle(delta * 10.0, at + Vector3(0, 0.35, 0), Vector3.ONE * 0.15, [Color("#ff7a1a"), Color("#ffd23a")], Vector3(0, 0.8, 0), 0.5)
			if blow > 0.5:
				_sparkle(delta * 16.0, _in_body(_parts.mouth_point + Vector3(0, 0, 0.08)), Vector3.ONE * 0.06, [Color.WHITE], (at - _in_body(_parts.mouth_point)) * 1.3, 0.5)
			if s > 3.35 and s < 3.9:
				_sparkle(delta * 18.0, at + Vector3(0, 0.12, 0), Vector3.ONE * 0.12, [Color("#777777"), Color("#9a9a9a")], Vector3(0, 0.9, 0), 1.2, 1.5)
		"laser":
			var power := _laser_power()
			if power <= 0.0:
				return
			var from := _in_body(_parts.mouth_point + Vector3(0, -0.02, -0.02))
			var way := (_in_body(_parts.mouth_point + Vector3(0, -0.62, 1.0)) - _in_body(_parts.mouth_point)).normalized()
			var long := clampf((from.y + position.y) / maxf(-way.y, 0.1), 0.5, 5.0)
			_props.show_laser(from, way, long, power)
			_sparkle(delta * 34.0, from + way * long, Vector3(0.25, 0.05, 0.25), [Color("#ff4a2a"), Color("#ffe27a")], Vector3(randf_range(-0.6, 0.6), 0.9, randf_range(-0.6, 0.6)), 0.5)
		"staff":
			var over := _parts.hips.position.y + _parts.head.position.y + _parts.head_top + 0.45
			var front := Transform3D(Basis(Vector3.BACK, s * 14.0), Vector3(0, 0.98, 1.0))
			var above := Transform3D(Basis(Vector3.UP, s * 16.0), Vector3(0, over, 0))
			var planted := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.80, 1.02, 0.22))
			var place := front.interpolate_with(above, smoothstep(1.55, 1.75, s)) if s < 2.4 else above.interpolate_with(planted, smoothstep(3.05, 3.28, s))
			_props.show_staff(place, _pulse(s, 0.0, 0.3, 4.3, 0.3))
			if s < 3.1:
				_sparkle(delta * 16.0, place * Vector3([-1.0, 1.0].pick_random(), 0, 0), Vector3.ONE * 0.1, [Color("#ffe27a"), Color.WHITE], Vector3(0, 0.2, 0), 0.4)


func _show_race_props(delta: float) -> void:
	if nitro > 0.02:
		# Behind the monster, or below it on a wall. Its place doesn't follow the pose.
		var place := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.62, -0.55))
		if travel == "climb":
			place = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.12, -0.05))
		elif travel in ["swim", "fly"]:
			place.origin = Vector3(0, 0.75, -0.85)
		_props.show_nitro(transform.affine_inverse() * place, nitro, _time)
	if dash > 0.02:
		var feet: Array[Transform3D] = []
		for leg: Node3D in _parts.legs:
			feet.append(leg.transform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, -0.14, -0.06)))
		_props.show_foot_flames(feet, dash, _time)
		_sparkle(delta * 16.0, feet.pick_random().origin, Vector3.ONE * 0.1, [Color("#ff9a2a"), Color("#ffe24a")], Vector3(0, 0.9, -2.0), 0.45, 0.9)
	if thunder > 0.02:
		_props.show_thunder(thunder)
		_sparkle(delta * 22.0, Vector3(0, 0.9, 0), Vector3(1.6, 1.8, 1.4), [Color("#fff27a"), Color("#9fe8ff")], Vector3(0, 1.4, 0), 0.35)


func _laser_power() -> float:
	return _pulse(_emote_time, 0.9, 0.2, 3.4, 0.2)


## Goes up to 1 after "start" and back to 0 after "stop".
func _pulse(time: float, start: float, rise: float, stop: float, fall: float) -> float:
	return smoothstep(start, start + rise, time) * (1.0 - smoothstep(stop, stop + fall, time))


## A point on the head, relative to the whole body.
func _in_body(on_head: Vector3) -> Vector3:
	return _parts.hips.transform * _parts.head.transform * on_head


## Lets a small glowing ball fly with this chance. "area" is where it can start.
func _sparkle(chance: float, at: Vector3, area: Vector3, colors: Array[Color], push: Vector3, seconds := 0.9, size := 1.0) -> void:
	if randf() >= chance or Engine.is_editor_hint() or not is_inside_tree():
		return
	var start := at + area * Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5)
	var monster_size := global_basis.get_scale().y
	Effects.puff(get_parent().get_parent(), to_global(start), colors.pick_random(), global_basis * push, seconds, size * monster_size)


## Squash before a jump and after landing.
func _landing(t: float) -> float:
	return (smoothstep(0.0, 0.12, t) - smoothstep(0.12, 0.22, t) + smoothstep(0.78, 0.85, t) - smoothstep(0.85, 1.0, t)) * 0.2
