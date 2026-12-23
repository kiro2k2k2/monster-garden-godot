class_name FreeFlight
extends RefCounted
## A camera without any lock: it flies where it looks and turns on the spot.
## CameraRig and MapCamera use it while the camera button is on.

const SPEED := 9.0
const FAST := 2.5
const SMOOTH := 10.0
const STEEPEST := 1.5
## Space between the camera and the ground.
const ABOVE_GROUND := 0.5

var is_on := false
## Where it may fly. Wide, but the sea and the sky end somewhere.
var room := AABB(Vector3(-50, 0, -50), Vector3(100, 36, 100))
## Gets x and z and returns the height of the ground there.
var ground := Callable()

# The room, and the place where the flight began if that is further away.
var _space := AABB()
var _eye := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
# What is shown. It glides towards the values above.
var _now_eye := Vector3.ZERO
var _now_yaw := 0.0
var _now_pitch := 0.0


## Starts exactly where the camera is.
func begin(camera: Camera3D) -> void:
	is_on = true
	_eye = camera.global_position
	_space = room.expand(_eye)
	_yaw = camera.global_rotation.y
	_pitch = camera.global_rotation.x
	_now_eye = _eye
	_now_yaw = _yaw
	_now_pitch = _pitch


func turn(pixels: Vector2) -> void:
	_yaw -= pixels.x * 0.005
	_pitch = clampf(_pitch - pixels.y * 0.005, -STEEPEST, STEEPEST)


## Moves by a direction: x right, y up, z back.
func fly(way: Vector3, delta: float, fast := false) -> void:
	var view := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	var step := view * Vector3(way.x, 0, way.z) + Vector3(0, way.y, 0)
	_move(step.limit_length() * SPEED * (FAST if fast else 1.0) * delta)


## The mouse wheel: some metres forward or back.
func glide(metres: float) -> void:
	_move(Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3.FORWARD * metres)


func _move(step: Vector3) -> void:
	_eye = (_eye + step).clamp(_space.position, _space.end)
	_eye.y = maxf(_eye.y, _lowest(_eye))


func _lowest(at: Vector3) -> float:
	return (ground.call(at.x, at.z) if ground.is_valid() else 0.0) + ABOVE_GROUND


func update(camera: Camera3D, delta: float, keys_enabled: bool) -> void:
	if keys_enabled:
		var way := pressed_way() + Phone.way
		if way != Vector3.ZERO:
			fly(way, delta, Input.is_key_pressed(KEY_SHIFT))
	var ease := 1.0 - exp(-SMOOTH * delta)
	_now_eye = _now_eye.lerp(_eye, ease)
	_now_eye.y = maxf(_now_eye.y, _lowest(_now_eye))
	_now_yaw = lerpf(_now_yaw, _yaw, ease)
	_now_pitch = lerpf(_now_pitch, _pitch, ease)
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(_now_pitch, _now_yaw, 0)), _now_eye)


## The direction of the pressed keys: x right, y up, z back.
static func pressed_way() -> Vector3:
	return Vector3(
		_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT),
		_key(KEY_E, KEY_PAGEUP) - _key(KEY_Q, KEY_PAGEDOWN),
		_key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))


static func _key(letter: Key, other: Key) -> float:
	return float(Input.is_physical_key_pressed(letter) or Input.is_key_pressed(other))
