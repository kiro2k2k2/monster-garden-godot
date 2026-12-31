class_name Flag
extends Control
## Small picture of a language's flag.

var language := "en"


func _init(which: String, wide: float) -> void:
	language = which
	custom_minimum_size = Vector2(wide, wide * 0.6)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	if language == "de":
		var colors: Array[Color] = [Color("#1a1a1a"), Color("#dd0000"), Color("#ffce00")]
		for i in 3:
			draw_rect(Rect2(0, size.y * i / 3.0, size.x, size.y / 3.0 + 0.5), colors[i])
	elif language == "ja":
		draw_rect(all, Color.WHITE)
		draw_circle(size / 2.0, size.y * 0.3, Color("#bc002d"), true, -1.0, true)
	else:
		var red := Color("#c8102e")
		draw_rect(all, Color("#012169"))
		for wide: Array in [[Color.WHITE, 0.2], [red, 0.08]]:
			draw_line(Vector2.ZERO, size, wide[0], size.y * wide[1], true)
			draw_line(Vector2(size.x, 0), Vector2(0, size.y), wide[0], size.y * wide[1], true)
		for wide: Array in [[Color.WHITE, 0.34], [red, 0.2]]:
			draw_line(Vector2(size.x / 2, 0), Vector2(size.x / 2, size.y), wide[0], size.y * wide[1])
			draw_line(Vector2(0, size.y / 2), Vector2(size.x, size.y / 2), wide[0], size.y * wide[1])
	draw_rect(all.grow(-1.0), AlignBar.LINE, false, 2.0)
