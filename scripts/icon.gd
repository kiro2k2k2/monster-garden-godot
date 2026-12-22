@tool
class_name GameIcon
extends Control
## Draws a small icon, so no picture files are needed.

@export_enum("apple", "heart") var kind := "apple":
	set(value):
		kind = value
		queue_redraw()

const LINE := Color(0.24, 0.13, 0.33)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var unit := minf(size.x, size.y) / 2.0
	draw_set_transform(size / 2.0, 0.0, Vector2(unit, unit))
	if kind == "heart":
		_shape(_heart(), Color("#ff6f9c"))
		_shape(_oval(Vector2(-0.36, -0.3), Vector2(0.14, 0.1)), Color(1, 1, 1, 0.75), false)
	else:
		draw_polyline(PackedVector2Array([Vector2(0, -0.42), Vector2(0.03, -0.7), Vector2(0.14, -0.88)]), LINE, 0.14)
		_shape(_oval(Vector2(0.4, -0.68), Vector2(0.28, 0.14)), Color("#5cc46a"))
		_shape(_apple(), Color("#e8445a"))
		_shape(_oval(Vector2(-0.36, -0.12), Vector2(0.13, 0.2)), Color(1, 1, 1, 0.6), false)


func _shape(points: PackedVector2Array, color: Color, line := true) -> void:
	draw_colored_polygon(points, color)
	if line:
		points.append(points[0])
		draw_polyline(points, LINE, 0.1, true)


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 20:
		points.append(center + Vector2.from_angle(TAU * i / 20) * radius)
	return points


func _heart() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 36:
		var t := TAU * i / 36
		points.append(Vector2(pow(sin(t), 3) * 16.0, -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 18.5)
	return points


func _apple() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 36:
		var way := Vector2.from_angle(TAU * i / 36)
		var dent := 0.22 * exp(-10.0 * way.x * way.x)
		points.append(Vector2(way.x * 0.78, way.y * (0.7 - dent) + 0.2))
	return points
