@tool
class_name MonsterBody
extends Node3D
## Shows a monster and moves its parts. MonsterBuilder makes the parts.
## Phase 5 replaces the parts with .glb models. The rest of the game only uses
## the variables and functions in the "Interface" part.

# --- Interface ---
## Tricks when the player clicks the monster. The browser game has the same names.
const EMOTES: Array[String] = ["hop", "wave", "spin", "dance", "cheer", "laugh", "sleepy", "backflip"]
## Small things it does by itself while standing.
const IDLE_EMOTES: Array[String] = ["look", "look", "wiggle", "sleepy", "wave", "tap"]

## 0 = standing still, 1 = walking.
var walk := 0.0
## 0 = calm, 1 = happy dance.
var joy := 0.0
## True while it is chewing.
var munching := false
## Opens the mouth, 0 to 1.
var mouth_open := 0.0


func show_look(look: MonsterLook) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_parts = MonsterBuilder.new()
	_parts.build(self, look)
	_emote = ""
	_ear_turns.clear()
	for ear in _parts.animal.ears:
		_ear_turns.append(ear.rotation.z)
	_halo_height = _parts.halo.position.y if _parts.halo else 0.0


func play(emote: String) -> void:
	_emote = emote
	_emote_time = 0.0


func is_playing() -> bool:
	return _emote != ""


func mouth_position() -> Vector3:
	return _parts.head.to_global(_parts.mouth_point + Vector3(0, 0, 0.05))


func head_position() -> Vector3:
	return _parts.head.to_global(Vector3(0, _parts.head_top + 0.1, 0))
# --- end of interface ---


const LENGTH := {"hop": 0.7, "wave": 1.8, "spin": 0.9, "dance": 2.4, "cheer": 1.6, "laugh": 1.7,
	"sleepy": 2.8, "backflip": 1.0, "look": 2.8, "wiggle": 1.0, "tap": 1.8}
const MIDDLE := Vector3(0, 0.75, 0)

var _parts: MonsterBuilder
var _time := 0.0
var _step := 0.0
var _emote := ""
var _halo_height := 0.0
var _ear_turns: Array[float] = []
var _emote_time := 0.0
var _blink := 2.0


func _ready() -> void:
	if not _parts:
		show_look(MonsterLook.from_seed(1))


func _process(delta: float) -> void:
	_time += delta
	_step += delta * 9.0 * walk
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
		if t >= 1.0:
			_emote = ""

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
	transform = Transform3D(whole, around - whole * around + Vector3(0, jump, 0))

	_parts.hips.position.y = 0.2 + absf(swing) * 0.05
	_parts.hips.rotation = Vector3(0.06 * walk, swing * 0.06, sway)
	_parts.head.rotation = head_turn
	_parts.wobble.rotation = Vector3(-0.25 * jump, 0, sin(_time * 3.1) * 0.05 - sway * 0.8)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_parts.legs[i].rotation.x = swing * side * 0.7 - leg_lift[i]
		_parts.legs[i].position.y = 0.24 + maxf(0.0, cos(_step) * side) * 0.1 * walk
		_parts.arms[i].rotation = Vector3(arm_front[i], 0, side * minf(arm_up[i], 1.75 + 0.08 * sin(_time * 14.0)))  # not through the head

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
		var beat := 0.12 * sin(_time * 2.6) + clampf(jump * 2.0 + joy, 0.0, 1.0) * 0.45 * sin(_time * 19.0)
		_parts.animal.wings[i].rotation = Vector3(0, side * (0.35 + beat * 0.5), side * beat)

	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.2)
	for eye in _parts.eyes:
		eye.scale.y = minf(eyes_open, 0.12 if _blink < 0.0 else 1.0)
	_parts.mouth.visible = open > 0.03
	_parts.mouth.scale = Vector3(0.6 + 0.4 * open, maxf(open, 0.05), 1.0)
	_parts.smile.visible = not _parts.mouth.visible


## Squash before a jump and after landing.
func _landing(t: float) -> float:
	return (smoothstep(0.0, 0.12, t) - smoothstep(0.12, 0.22, t) + smoothstep(0.78, 0.85, t) - smoothstep(0.85, 1.0, t)) * 0.2
