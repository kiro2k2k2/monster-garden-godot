class_name TurnPhone
extends CanvasLayer
## Covers everything while the phone is held upright, and shows how to turn it.

var _picture := Control.new()
var _words := Label.new()
var _time := 0.0


func _init() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS


func _ready() -> void:
	var sky := ColorRect.new()
	sky.color = MapHud.SKY
	sky.theme = load("res://scenes/ui_theme.tres")
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	sky.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 20)
	center.add_child(lines)
	_picture.custom_minimum_size = Vector2(300, 300)
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture.draw.connect(_draw_phone)
	lines.add_child(_picture)
	_words.theme_type_variation = "TitleLabel"
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_theme_color_override("font_color", Color.WHITE)
	_words.add_theme_color_override("font_outline_color", AlignBar.LINE)
	_words.add_theme_constant_override("outline_size", 10)
	_words.add_theme_font_size_override("font_size", 32)
	lines.add_child(_words)


func _process(delta: float) -> void:
	_time += delta
	_words.text = Rules.text("turn_phone")  # the language can still change while the game starts
	_picture.queue_redraw()


func _draw_phone() -> void:
	var turned := smoothstep(0.4, 1.1, fmod(_time, 2.4)) * -PI / 2.0
	_picture.draw_set_transform(_picture.size / 2.0, turned, Vector2.ONE * 1.6)
	var body := StyleBoxFlat.new()
	body.bg_color = Color("#fff8e8")
	body.border_color = AlignBar.LINE
	body.set_border_width_all(7)
	body.set_corner_radius_all(16)
	_picture.draw_style_box(body, Rect2(-45, -80, 90, 160))
	_picture.draw_circle(Vector2(0, 60), 6.0, AlignBar.LINE, true, -1.0, true)
