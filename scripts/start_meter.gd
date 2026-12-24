class_name StartMeter
extends Control
## The upright bar beside the monster during the countdown. It fills up, and the best
## moment to press dash is when it reaches the red part at the top.

const EMPTY := Color("#a99cc0")
const YELLOW := Color("#ffd21f")
const RED := Color("#ff3b2e")
const EDGE := 5.0

## 0 to 1.
var level := 0.0:
	set(value):
		if not _is_held:
			level = value
			queue_redraw()

## Pressed: it stops where it was.
var _is_held := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func hold() -> void:
	_is_held = true
	queue_redraw()


func _draw() -> void:
	var rule: Dictionary = Rules.data.race.start
	var red: float = 1.0 - rule.perfect_share
	var yellow := RaceSim.start_level(rule.dash_from)
	var frame := StyleBoxFlat.new()
	frame.bg_color = AlignBar.LINE
	frame.set_corner_radius_all(12)
	if _is_held:
		frame.set_border_width_all(3)
		frame.border_color = Color.WHITE
	draw_style_box(frame, Rect2(Vector2.ZERO, size).grow(3.0 if _is_held else 0.0))
	# Pale: what a press is worth there.
	_field(0.0, yellow, EMPTY)
	_field(yellow, red, YELLOW.lightened(0.62))
	_field(red, 1.0, RED.lightened(0.55))
	# Strong: how far it is.
	_field(0.0, minf(level, red), YELLOW)
	if level > red:
		_field(red, level, RED)
	for border: float in [yellow, red]:
		draw_rect(Rect2(EDGE, _high(border) - 1.5, size.x - 2.0 * EDGE, 3.0), AlignBar.LINE)
	var at := _high(level)
	var arrow := PackedVector2Array([Vector2(-4, at), Vector2(-24, at - 13), Vector2(-24, at + 13)])
	draw_colored_polygon(arrow, RED if level > red else YELLOW)
	draw_polyline(arrow + PackedVector2Array([arrow[0]]), AlignBar.LINE, 4.0, true)


func _high(share: float) -> float:
	return size.y - EDGE - share * (size.y - 2.0 * EDGE)


func _field(from: float, to: float, color: Color) -> void:
	draw_rect(Rect2(EDGE, _high(to), size.x - 2.0 * EDGE, _high(from) - _high(to)), color)
