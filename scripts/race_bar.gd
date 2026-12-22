class_name RaceBar
extends Control
## The map of a race track: one coloured field for every part, and a dot for every racer.

var sim: RaceSim

var _icons: Dictionary = {}
var _colors: Dictionary = {}  # Racer -> colour


func _init(race: RaceSim) -> void:
	sim = race
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(0, 62)
	for kind in MapRun.RACE_KINDS:
		_icons[kind] = load("res://assets/icons/stop_%s.png" % kind)
	for racer in sim.racers:
		_colors[racer] = color_of(racer)


## The colour of its skin.
static func color_of(racer: RaceSim.Racer) -> Color:
	var skin := racer.data.look().skin_hsl()
	return MonsterLook.from_hsl(skin.x, skin.y, skin.z)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var bar := Rect2(14, 24, size.x - 28, 34)
	draw_style_box(_box(AlignBar.LINE, 12), bar.grow(3))
	var wide := bar.size.x / sim.track.parts.size()
	for i in sim.track.parts.size():
		var kind := sim.track.parts[i]
		var field := Rect2(bar.position.x + i * wide, bar.position.y, wide, bar.size.y)
		draw_rect(field.grow_individual(-1, 0, -1, 0), MapStop.color_of(kind).lightened(0.35))
		draw_texture_rect(_icons[kind], Rect2(field.get_center() - Vector2(13, 13), Vector2(26, 26)), false)
	for racer in sim.racers.slice(1) + [sim.player]:
		var x := bar.position.x + clampf(racer.distance / sim.track.length, 0.0, 1.0) * bar.size.x
		var big: float = 10.0 if racer.is_player else 6.5
		if racer.is_player:
			draw_colored_polygon([Vector2(x - 8, 14), Vector2(x + 8, 14), Vector2(x, 28)], AlignBar.LINE)
		draw_circle(Vector2(x, 12), big + 2.5, AlignBar.LINE, true, -1.0, true)
		draw_circle(Vector2(x, 12), big, Color("#ffd93a") if racer.is_player else _colors[racer], true, -1.0, true)
		if racer.is_player:
			draw_circle(Vector2(x, 12), big - 3.0, _colors[racer], true, -1.0, true)


func _box(color: Color, round: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(round)
	return box
