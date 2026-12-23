class_name MapCamera
extends Node3D
## Looks down at the monster and always stays with it. It can spin around the
## monster and zoom, but only flies away while it is free. The races use it too.

## The camera button: free, or locked on the monster again.
signal free_changed(on: bool)

const MIN_DISTANCE := 6.0
const MAX_DISTANCE := 70.0
const START_DISTANCE := 18.5
const SMOOTH := 7.0
const KEY_SPEED := 1.8

var target: Node3D
## False while a window with text or buttons is open.
var keys_enabled := true
var yaw := 0.0
var distance := START_DISTANCE
var start_distance := START_DISTANCE
## How steep it looks down.
var pitch := -0.88
## How far it looks past the monster, compared with the distance.
var look_ahead := 0.15
## This much more when it is far away.
var look_ahead_far := 0.0
var fov := 45.0
## The middle of the picture is this far above the target.
var height := 0.6
var max_distance := MAX_DISTANCE
## Follows without any delay, for a target that already moves smoothly.
var is_stiff := false
var camera := Camera3D.new()
var flight := FreeFlight.new()
var _touch := TouchView.new()

var _now_yaw := 0.0
var _now_distance := START_DISTANCE
var _now_pitch := -0.88
var _now_point := Vector3.ZERO
var _dragging := false


func _ready() -> void:
	camera.fov = fov
	camera.near = 0.3
	camera.far = 260.0
	add_child(camera)


func _process(delta: float) -> void:
	if flight.is_on:
		flight.update(camera, delta, keys_enabled)
		return
	if keys_enabled:
		var turn := int(_pressed(KEY_E, KEY_RIGHT)) - int(_pressed(KEY_Q, KEY_LEFT))
		yaw += turn * KEY_SPEED * delta
	_place(1.0 - exp(-SMOOTH * delta))


func _pressed(key: Key, other: Key) -> bool:
	return Input.is_physical_key_pressed(key) or Input.is_physical_key_pressed(other)


## The way it looks right now, while it still turns.
func shown_yaw() -> float:
	return _now_yaw


## Frees the camera from the monster, or lets it glide back.
func set_free(on: bool) -> void:
	if on == flight.is_on:
		return
	if on:
		flight.begin(camera)
	else:
		flight.is_on = false
		_now_yaw = camera.global_rotation.y
		_now_pitch = camera.global_rotation.x
		_now_point = camera.global_position - camera.global_basis.z * _now_distance - _ahead()
		reset()
	free_changed.emit(on)


## Goes to the monster at once, without gliding.
func jump_to_target() -> void:
	_place(1.0)


func _place(ease: float) -> void:
	if not target:
		return
	_now_point = _now_point.lerp(target.global_position + Vector3(0, height, 0), 1.0 if is_stiff else ease)
	_now_yaw = lerpf(_now_yaw, yaw, ease)
	_now_distance = lerpf(_now_distance, distance, ease)
	_now_pitch = lerpf(_now_pitch, pitch, ease * 0.4 if ease < 1.0 else 1.0)
	camera.fov = lerpf(camera.fov, fov, ease)
	var back := Basis.from_euler(Vector3(_now_pitch, _now_yaw, 0)) * Vector3.BACK
	var ahead := _ahead()
	camera.look_at_from_position(_now_point + ahead + back * _now_distance, _now_point + ahead)


## Far away it looks further ahead, so the whole island fits.
func _ahead() -> Vector3:
	return Vector3(-sin(_now_yaw), 0, -cos(_now_yaw)) * _now_distance * (look_ahead + look_ahead_far * smoothstep(START_DISTANCE, 110.0, _now_distance))


func _unhandled_input(event: InputEvent) -> void:
	if _touch.handle(event, self):
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom(0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom(1.0 / 0.88)
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_dragging = event.pressed
				if event.double_click and not flight.is_on and event.button_index == MOUSE_BUTTON_LEFT:
					reset()
	elif event is InputEventMouseMotion and _dragging:
		if event.button_mask == 0:
			_dragging = false  # button was released outside the window
			return
		rotate_view(event.relative)
	elif event is InputEventMagnifyGesture:
		zoom(1.0 / event.factor)


func rotate_view(pixels: Vector2) -> void:
	if flight.is_on:
		flight.turn(pixels)
	else:
		yaw -= pixels.x * 0.006


func zoom(factor: float) -> void:
	if flight.is_on:
		flight.glide((1.0 - factor) * 10.0)
		return
	distance = clampf(distance * factor, MIN_DISTANCE, max_distance)


func reset() -> void:
	yaw = _now_yaw + wrapf(-_now_yaw, -PI, PI)
	distance = start_distance
