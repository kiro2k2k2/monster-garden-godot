class_name TouchView
extends RefCounted
## Fingers on the 3D picture: one finger turns the camera, two fingers zoom, and two
## quick taps bring it back. Fingers on buttons and on the joystick don't count, so
## all of it works at the same time. CameraRig and MapCamera use it.

const DOUBLE_TAP_MS := 320
const NEAR := 40.0

## The fingers that began on the 3D picture.
var _mine: Dictionary = {}
var _last_tap := -10000
var _last_place := Vector2.ZERO


## Returns true if the event came from a finger, so the mouse code must not use it.
func handle(event: InputEvent, rig: Node) -> bool:
	if Phone.is_from_finger(event):
		return true
	if event is InputEventScreenTouch:
		_forget_lost()
		if not event.pressed:
			_mine.erase(event.index)
			return true
		_mine[event.index] = event.position
		var now := Time.get_ticks_msec()
		if _mine.size() == 1:
			if now - _last_tap < DOUBLE_TAP_MS and event.position.distance_to(_last_place) < NEAR and not rig.flight.is_on:
				rig.reset()
				now = -10000
			_last_tap = now
			_last_place = event.position
		else:
			_last_tap = -10000
		return true
	if event is InputEventScreenDrag:
		if not _mine.has(event.index):
			return true
		_forget_lost()
		var before: Vector2 = _mine.get(event.index, event.position)
		_mine[event.index] = event.position
		if _mine.size() == 1:
			rig.rotate_view(event.position - before)
			return true
		for index: int in _mine:
			if index != event.index:
				var other: Vector2 = _mine[index]
				rig.zoom(clampf(maxf(before.distance_to(other), 20.0) / maxf(event.position.distance_to(other), 20.0), 0.5, 2.0))
				break
		return true
	return false


## A finger can be lifted while the camera rests, for example behind a window.
func _forget_lost() -> void:
	for index: int in _mine.keys():
		if not Phone.fingers.has(index):
			_mine.erase(index)
