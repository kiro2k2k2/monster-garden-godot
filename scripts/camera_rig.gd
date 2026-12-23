class_name CameraRig
extends Node3D
## Flying camera: rotates around a point that you can fly across the garden.
## It can't leave the garden area or go through the ground or water.

signal follow_changed(on: bool)
## The camera button: free from the garden, or locked on it again.
signal free_changed(on: bool)

const MIN_DISTANCE := 2.6
const MAX_DISTANCE := 34.0
const MIN_PITCH := -1.45
const MAX_PITCH := 0.12
const FLY_RADIUS := 15.0
const MAX_HEIGHT := 9.0
const FLY_SPEED := 6.0
const SMOOTH := 9.0

const START_POINT := Vector3(0.0, 1.9, 0.4)
const START_YAW := 0.32
const START_PITCH := -0.34
const START_DISTANCE := 11.0

var island: Island
var follow_target: Node3D
var following := false
## False while a window with text or buttons is open.
var keys_enabled := true
var flight := FreeFlight.new()

var _point := START_POINT
var _yaw := START_YAW
var _pitch := START_PITCH
var _distance := START_DISTANCE
# What is shown. It glides towards the values above.
var _now_point := START_POINT
var _now_yaw := START_YAW
var _now_pitch := START_PITCH
var _now_distance := START_DISTANCE
var _dragging := false

@onready var camera: Camera3D = $Camera


func _process(delta: float) -> void:
	if flight.is_on:
		flight.update(camera, delta, keys_enabled)
		return
	_fly(delta)
	if following and follow_target:
		_point = follow_target.global_position + Vector3(0, 0.8, 0)
	var ease := 1.0 - exp(-SMOOTH * delta)
	_now_point = _now_point.lerp(_point, ease)
	_now_yaw = lerpf(_now_yaw, _yaw, ease)
	_now_pitch = lerpf(_now_pitch, _pitch, ease)
	_now_distance = lerpf(_now_distance, _distance, ease)
	var back := Basis.from_euler(Vector3(_now_pitch, _now_yaw, 0)) * Vector3.BACK
	var eye := _now_point + back * _now_distance
	eye.y = maxf(eye.y, maxf(island.height_at(eye.x, eye.z), 0.0) + 0.45)
	camera.look_at_from_position(eye, _now_point)


func _unhandled_input(event: InputEvent) -> void:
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
		return
	_yaw -= pixels.x * 0.006
	_pitch = clampf(_pitch - pixels.y * 0.005, MIN_PITCH, MAX_PITCH)


func zoom(factor: float) -> void:
	if flight.is_on:
		flight.glide((1.0 - factor) * 10.0)
		return
	_distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)


## Frees the camera from every lock, or brings it back to the monster in the middle.
func set_free(on: bool) -> void:
	if on == flight.is_on:
		return
	if on:
		set_following(false)
		flight.ground = func(x: float, z: float) -> float: return maxf(island.height_at(x, z), 0.0)
		flight.begin(camera)
		free_changed.emit(true)
	else:
		reset()


## Glides back from the place where the free camera is.
func _end_free() -> void:
	if not flight.is_on:
		return
	flight.is_on = false
	_now_yaw = camera.global_rotation.y
	_now_pitch = camera.global_rotation.x
	_now_point = camera.global_position - camera.global_basis.z * _now_distance
	_yaw = _now_yaw + wrapf(_yaw - _now_yaw, -PI, PI)
	free_changed.emit(false)


func reset() -> void:
	_end_free()
	set_following(false)
	_point = START_POINT
	_yaw = _now_yaw + wrapf(START_YAW - _now_yaw, -PI, PI)
	_pitch = START_PITCH
	_distance = START_DISTANCE


## Brings the middle of the garden back into view, for example for hatching.
func look_at_middle() -> void:
	_end_free()
	set_following(false)
	_point = START_POINT
	_distance = clampf(_distance, 4.0, 11.0)


## Comes near to something, for example the mystery chest while it opens.
func look_at_place(place: Vector3, near: float) -> void:
	_end_free()
	set_following(false)
	_point = place
	_distance = minf(_distance, near)


func set_following(on: bool) -> void:
	if following == on:
		return
	following = on
	if on:
		_end_free()
		_distance = minf(_distance, 6.0)
	follow_changed.emit(on)


## Moves the view by a direction: x right, y up, z back.
func fly(way: Vector3, delta: float, fast := false) -> void:
	set_following(false)
	var speed := FLY_SPEED * (2.2 if fast else 1.0) * clampf(_distance / 12.0, 0.6, 1.6)
	_point += Basis(Vector3.UP, _yaw) * way.limit_length() * speed * delta
	var flat := Vector2(_point.x, _point.z).limit_length(FLY_RADIUS)
	var ground := maxf(island.height_at(flat.x, flat.y), 0.0)
	_point = Vector3(flat.x, clampf(_point.y, ground + 0.3, MAX_HEIGHT), flat.y)


func _fly(delta: float) -> void:
	if not keys_enabled:
		return
	var way := FreeFlight.pressed_way()
	if way != Vector3.ZERO:
		fly(way, delta, Input.is_key_pressed(KEY_SHIFT))

