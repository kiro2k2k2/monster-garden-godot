class_name AlignBar
extends Control
## Shows the alignment from devilish (left) to angelic (right).

const LINE := Color(0.24, 0.13, 0.33)

var value := 0.0:
	set(new_value):
		value = new_value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(0, 26)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var bar := Rect2(2, 9, size.x - 4, 10)
	var middle := bar.get_center().x
	draw_rect(bar.grow(2), LINE)
	var dark := Color("#6a3bb0")
	var calm := Color("#fff6e0")
	var bright := Color("#ffc83a")
	draw_polygon([bar.position, Vector2(middle, bar.position.y), Vector2(middle, bar.end.y), Vector2(bar.position.x, bar.end.y)], [dark, calm, calm, dark])
	draw_polygon([Vector2(middle, bar.position.y), Vector2(bar.end.x, bar.position.y), bar.end, Vector2(middle, bar.end.y)], [calm, bright, bright, calm])
	var x := remap(clampf(value, -100.0, 100.0), -100.0, 100.0, bar.position.x + 5, bar.end.x - 5)
	draw_circle(Vector2(x, 14), 9.5, LINE, true, -1.0, true)
	draw_circle(Vector2(x, 14), 6.5, Color.WHITE, true, -1.0, true)
