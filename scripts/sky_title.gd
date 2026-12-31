class_name SkyTitle
extends Node3D
## Big colourful letters in the sky. They pop up one after the other and dance.

const COLORS: Array[Color] = [Color("#ff5a4a"), Color("#ff9a2a"), Color("#ffd02a"), Color("#5fcf4a"), Color("#3fb4f0"), Color("#9a6cf0"), Color("#ff6fa8")]
const SIZE := 200
const PIXEL := 0.0094

## Seconds since the first letter.
var clock := 0.0

var _letters: Array[Node3D] = []


## "wide" is the most space it may take.
func _init(text: String, wide := INF) -> void:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/Fredoka.ttf")
	font.fallbacks = [load("res://assets/fonts/MPlusRoundedJapanese.ttf")]
	font.variation_opentype = {"wght": 700}
	var widths: Array[float] = []
	var all := 0.0
	for letter in text:
		var space := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x * PIXEL + (0.2 if letter != " " else 0.0)
		widths.append(space)
		all += space
	scale = Vector3.ONE * minf(1.0, wide / all)
	var x := -all / 2.0
	for i in text.length():
		var at := x + widths[i] / 2.0
		x += widths[i]
		if text[i] != " ":
			_add_letter(text[i], COLORS[i % COLORS.size()], at, at / (all / 2.0), font)


func _add_letter(character: String, main: Color, at: float, bend: float, font: Font) -> void:
	var letter := Node3D.new()
	letter.position = Vector3(at, -0.55 * bend * bend, 0)
	letter.rotation.z = -bend * 0.11
	letter.scale = Vector3.ONE * 0.01
	letter.set_meta("home", letter.position)
	add_child(letter)
	_letters.append(letter)
	# A stack of dark letters makes it look thick, then a light one, then the colour.
	for layer in 8:
		var color := Color("#3a1d52") if layer < 6 else (Color("#fff8e8") if layer == 6 else main)
		var sign := Label3D.new()
		sign.text = character
		sign.font = font
		sign.font_size = SIZE
		sign.pixel_size = PIXEL
		sign.outline_size = 62 if layer < 6 else (42 if layer == 6 else 20)
		sign.modulate = color
		sign.outline_modulate = color
		sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sign.position.z = (layer - 7) * 0.06
		letter.add_child(sign)


## "beats" counts the beats of the music since it began, or is -1 while they don't dance.
func move(delta: float, beats := -1.0) -> void:
	clock += delta
	for i in _letters.size():
		var home: Vector3 = _letters[i].get_meta("home")
		var beat := absf(sin(PI * (beats / 2.0 - i * 0.09))) if beats >= 0.0 else 0.0
		var pop := clampf(clock * 3.0 - i * 0.16, 0.0, 1.0)
		_letters[i].position = home + Vector3(0, 0.08 * sin(clock * 2.0 - i * 0.5) + 0.22 * beat, 0)
		_letters[i].scale = Vector3.ONE * maxf(0.01, pop + 0.35 * sin(pop * PI))
		_letters[i].rotation.y = lerp_angle(_letters[i].rotation.y, 0.12 * sin(clock * 1.3 - i * 0.3), minf(delta * 5.0, 1.0))
