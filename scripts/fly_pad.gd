class_name FlyPad
extends Control
## Joystick at the left and two buttons for up and down at the right. They fly the free
## camera on a touch screen, see FreeFlight. Every control follows its own finger.

const STICK := 62.0
const KNOB := 27.0
const BUTTON := 33.0
## Fingers may start this much further away from the middle.
const REACH := 1.35
const LEFT := 86.0
const EDGE := 20.0

## Finger number -> "stick", "up" or "down".
var _held: Dictionary = {}
var _knob := Vector2.ZERO


func _ready() -> void:
	# The free places between the controls still turn the camera.
	mouse_filter = MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _middle(what: String) -> Vector2:
	match what:
		"stick":
			return Vector2(LEFT + STICK + 8.0, size.y - STICK - EDGE)
		"up":
			return Vector2(size.x - BUTTON - EDGE, size.y - EDGE - BUTTON * 3.0 - 14.0)
	return Vector2(size.x - BUTTON - EDGE, size.y - EDGE - BUTTON)


## What is under this place, or "".
func _what_at(place: Vector2) -> String:
	for what: String in ["stick", "up", "down"]:
		if place.distance_to(_middle(what)) < (STICK if what == "stick" else BUTTON) * REACH:
			return what
	return ""


## Everything else belongs to the camera.
func _has_point(point: Vector2) -> bool:
	return _what_at(point) != ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		accept_event()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var what := _what_at(event.position) if event.pressed else ""
		if what != "" and what not in _held.values():
			_held[event.index] = what
			if what == "stick":
				_push(event.position)
		elif not event.pressed:
			if _held.get(event.index, "") == "stick":
				_knob = Vector2.ZERO
			_held.erase(event.index)
		_tell()
	elif event is InputEventScreenDrag and _held.get(event.index, "") == "stick":
		_push(event.position)
		_tell()


func _push(place: Vector2) -> void:
	_knob = ((place - _middle("stick")) / STICK).limit_length()


func _tell() -> void:
	# Small movements around the middle don't count.
	var push := _knob * smoothstep(0.08, 0.35, _knob.length())
	Phone.way = Vector3(push.x, float("up" in _held.values()) - float("down" in _held.values()), push.y)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held.clear()
		_knob = Vector2.ZERO
		_tell()


func _draw() -> void:
	var paper := Color(1, 0.97, 0.89)
	var stick := _middle("stick")
	_disc(stick, STICK, Color(paper, 0.45))
	_disc(stick + _knob * (STICK - KNOB * 0.6), KNOB, Color(paper, 0.95))
	for what: String in ["up", "down"]:
		var middle := _middle(what)
		_disc(middle, BUTTON, Color("#ffd93a", 0.95) if what in _held.values() else Color(paper, 0.75))
		var way := -1.0 if what == "up" else 1.0
		draw_colored_polygon([middle + Vector2(-13, -6 * way), middle + Vector2(13, -6 * way), middle + Vector2(0, 11 * way)], AlignBar.LINE)


func _disc(middle: Vector2, radius: float, color: Color) -> void:
	draw_circle(middle, radius, color, true, -1.0, true)
	draw_circle(middle, radius, AlignBar.LINE, false, 3.5, true)
