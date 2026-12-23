extends Node
## Knows if the game runs on a phone, follows the fingers, and makes the menus big
## enough to read there. On a PC nothing changes. To try it on a PC: godot -- phone

## Menus are this big, compared with the size of a PC screen (in CSS pixels).
const MENU_SCALE := 0.8
## The menus need at least this much room, on the short and on the long side.
const LEAST := Vector2(860, 430)
## The 3D picture has at most this many lines, so that it stays smooth.
const LINES := 800.0
## A finger is less exact than a mouse.
const TAP_MOUSE := 6.0
const TAP_FINGER := 18.0

## A small touch screen: other menus.
var is_phone := false
## The main input is a finger: other words, for example "tap" and not "click".
var is_touch := false
## At least one touch happened. Then the joystick is shown too.
var has_touched := false
## Finger number -> place on the screen.
var fingers: Dictionary = {}
## Where the joystick and its buttons want to fly: x right, y up, z back.
var way := Vector3.ZERO

var _several := false
var _scale := 1.0
var _turn: CanvasLayer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	is_touch = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	is_phone = is_touch
	if OS.has_feature("web"):
		is_touch = is_touch or bool(_ask_page("matchMedia('(pointer: coarse)').matches"))
		is_phone = is_touch and float(_ask_page("Math.min(screen.width, screen.height)")) < 600.0
	if "phone" in OS.get_cmdline_user_args():
		is_touch = true
		is_phone = true
	if is_touch:
		get_tree().node_added.connect(_let_swipe)
	if is_phone:
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		get_window().size_changed.connect(_fit)
		_fit()


func _ask_page(code: String) -> Variant:
	return JavaScriptBridge.eval(code, true)


# --- fingers ---

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		has_touched = true
		if event.pressed:
			if fingers.is_empty():
				_several = false
			fingers[event.index] = event.position
			_several = _several or fingers.size() > 1
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		fingers[event.index] = event.position


## Godot also sends a mouse event for the first finger.
static func is_from_finger(event: InputEvent) -> bool:
	return event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION


## True if the button or finger was let go where it was pressed, without a second finger.
func is_tap(event: InputEventMouseButton, pressed_at: Vector2) -> bool:
	if is_from_finger(event):
		return not _several and event.position.distance_to(pressed_at) < TAP_FINGER
	return event.position.distance_to(pressed_at) < TAP_MOUSE


## Lists can be moved with a finger, even if it starts on a button.
func _let_swipe(node: Node) -> void:
	if node is ScrollContainer:
		node.scroll_deadzone = 12
	elif node is BaseButton or node is PanelContainer or node is Panel or node is TextureRect:
		var above := node.get_parent()
		while above is Control and above is not ScrollContainer:
			above = above.get_parent()
		if above is ScrollContainer and node.mouse_filter == Control.MOUSE_FILTER_STOP:
			node.mouse_filter = Control.MOUSE_FILTER_PASS


# --- size of the screen ---

func _fit() -> void:
	var window := get_window()
	var size := Vector2(window.size)
	if size.x < 1.0 or size.y < 1.0:
		return
	# The keyboard can cover a part of the screen. The menus keep their size then.
	if not get_viewport().gui_get_focus_owner() is LineEdit:
		var long := maxf(size.x, size.y)
		var short := minf(size.x, size.y)
		var ratio := float(_ask_page("window.devicePixelRatio")) if OS.has_feature("web") else DisplayServer.screen_get_scale()
		_scale = minf(MENU_SCALE * ratio, minf(short / LEAST.y, long / LEAST.x))
		window.scaling_3d_scale = clampf(LINES / short, 0.4, 1.0)
	var wanted := Vector2i((size / _scale).round())
	if window.content_scale_size != wanted:
		window.content_scale_size = wanted
	_ask_to_turn(size.y > size.x)


## The game needs a wide screen. Until the phone is turned, everything waits.
func _ask_to_turn(on: bool) -> void:
	if on == (_turn != null):
		return
	get_tree().paused = on
	if on:
		_turn = TurnPhone.new()
		add_child(_turn)
	else:
		_turn.queue_free()
		_turn = null


# --- full screen ---

func can_fill_screen() -> bool:
	return is_touch and OS.has_feature("web") and bool(_ask_page("!!document.fullscreenEnabled"))


## The code is in the page, see head_include in export_presets.cfg.
func switch_full_screen() -> void:
	_ask_page("window.mgFullScreen && window.mgFullScreen(!document.fullscreenElement)")
