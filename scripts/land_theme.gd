@tool
class_name LandTheme
extends RefCounted
## Colours of the islands. Empty shader colours mean the ones that are written in the
## shaders, which belong to Noob Island.

const BASALT := Color("#2c2734")
const BASALT_LIGHT := Color("#6b6276")
const ROCK := Color("#4a4450")
const ROCK_LIGHT := Color("#978c98")
const LAVA := Color("#ff5a14")
const LAVA_LIGHT := Color("#ffd23a")
## Layers of the canyon walls, from the bottom up. ground.gdshader has the same ones.
const LAYERS: Array[Color] = [Color("#9c4630"), Color("#c9603a"), Color("#e89a62"), Color("#b5502f"), Color("#d97845"), Color("#f2c08a")]

const NOOB := {
	"ground": {}, "sea": {}, "sky": {},
	"stone": [Color(0.50, 0.50, 0.63), Color(0.80, 0.80, 0.85)],
	"tuft": [Color(0.27, 0.62, 0.30), Color(0.66, 0.90, 0.40)],
	"splash": [Color.WHITE, Color("#a8f0f8")],
	"cover": Color("#4db4e8"),
	# Special Boss islet: under the water, side, edge and top.
	"islet": [Color("#c98f5a"), Color("#e8c07a"), Color("#ffe3a0"), Color("#8be05a")], "islet_foam": Color(0.9, 1.0, 1.0),
	# Islands of the races: edge and the earth below it.
	"edge": Color("#4fae4c"),
	"earth": [Color("#b07a52"), Color("#c99468"), Color("#a87a62"), Color("#96705f"), Color("#7e6260"), Color("#6a5560")],
	# Small islands beside the flying parts: bottom and top, each dark and light.
	"rubble": [Color("#7e6260"), Color("#c99468"), Color(0.20, 0.55, 0.31), Color(0.56, 0.84, 0.32)],
}
const VOLCANO := {
	"ground": {
		"grass_a": Color("#5a5260"), "grass_b": Color("#47404e"), "grass_c": Color("#716872"),
		"sand_a": Color("#4a424c"), "sand_b": Color("#332c38"), "earth": Color("#6b3d33"), "cracks": 1.0,
	},
	"sea": {
		"shallow": Color("#ffd23a"), "middle": Color("#ff8a1f"), "deep": Color("#ee4a14"), "horizon": Color("#ffb070"),
		"glint": Color("#ffe066"), "foam": Color("#fff3a0"), "clearness": 0.0, "speed": 0.45,
	},
	"sky": {"top": Color("#6a5a9a"), "middle": Color("#f0906a"), "horizon": Color("#ffd8a0")},
	"stone": [ROCK, ROCK_LIGHT],
	"tuft": [Color("#7a3a2a"), Color("#f0a050")],
	"splash": [LAVA_LIGHT, LAVA],
	"cover": Color("#f0906a"),
	"islet": [BASALT, ROCK, BASALT_LIGHT, ROCK_LIGHT], "islet_foam": LAVA_LIGHT,
	"edge": Color("#3a323e"),
	"earth": [Color("#5a4a50"), Color("#6b5a60"), Color("#4c4048"), Color("#3c333e"), Color("#322a36"), Color("#8a3420")],
	"rubble": [BASALT, ROCK, ROCK, ROCK_LIGHT],
}
const CANYON := {
	"ground": {
		"grass_a": Color("#dd7a48"), "grass_b": Color("#c9623a"), "grass_c": Color("#eb9a63"),
		"sand_a": Color("#d97845"), "sand_b": Color("#b5502f"), "layers": LAYERS,
	},
	"sea": {
		"shallow": Color("#86e6cf"), "middle": Color("#2fb8ae"), "deep": Color("#1c8f9c"), "horizon": Color("#bfe6d8"),
	},
	"sky": {"top": Color("#3a90dc"), "middle": Color("#8fd0f4"), "horizon": Color("#ffe6c4")},
	"stone": [Color("#c06a4a"), Color("#f4bd92")],
	"tuft": [Color("#a8863a"), Color("#f2dc86")],
	"splash": [Color.WHITE, Color("#a8f0f8")],
	"cover": Color("#f0b080"),
	"islet": [Color("#9c4630"), Color("#c9603a"), Color("#f2c08a"), Color("#dd7a48")], "islet_foam": Color(0.9, 1.0, 1.0),
	"edge": Color("#e8a070"),
	"earth": [],  # it has layers instead
	"rubble": [Color("#b86a50"), Color("#ecac80"), Color("#d98a62"), Color("#f8d8b0")],
}
const THEMES := {"noob": NOOB, "volcano": VOLCANO, "canyon": CANYON}


## "noob", "volcano" or "canyon".
static func id_of(world: int) -> String:
	# The garden is also shown in the editor, where there are no Rules.
	return Rules.world(world).id if world > 1 else "noob"


static func of(world: int) -> Dictionary:
	return THEMES[id_of(world)]


static func paint(material: ShaderMaterial, colors: Dictionary) -> void:
	for key: String in colors:
		material.set_shader_parameter(key, PackedColorArray(colors[key]) if colors[key] is Array else colors[key])


## The sky belongs to the garden scene, so 1 brings its own colours back.
static func paint_sky(viewport: Viewport, world: int) -> void:
	var environment := viewport.find_world_3d().environment
	if not environment or not environment.sky:
		return
	var material: ShaderMaterial = environment.sky.sky_material
	var colors: Dictionary = of(world).sky
	for key: String in ["top", "middle", "horizon"]:
		material.set_shader_parameter(key, colors.get(key))
