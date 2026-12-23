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
const MOON := {
	"ground": {
		"grass_a": Color("#a6a8bc"), "grass_b": Color("#9092aa"), "grass_c": Color("#c2c4d4"),
		"sand_a": Color("#8c8eaa"), "sand_b": Color("#6c6e8c"), "earth": Color("#7c7e9c"),
	},
	# A dark sea full of stars, as if the island floats in space.
	"sea": {
		"shallow": Color("#6fc8ff"), "middle": Color("#2c3f9a"), "deep": Color("#12184a"), "horizon": Color("#2a2f72"),
		"glint": Color("#4a5fc8"), "foam": Color("#d0f0ff"), "clearness": 0.0, "speed": 0.5, "stars": 1.0,
	},
	"sky": {"top": Color("#060922"), "middle": Color("#121848"), "horizon": Color("#3a3f8a"), "stars": 1.0},
	"stone": [Color("#74768e"), Color("#c0c2d2")],
	"tuft": [Color("#3f6ad0"), Color("#b0e8ff")],
	"splash": [Color.WHITE, Color("#8fd0ff")],
	"cover": Color("#1c2260"),
	"islet": [Color("#5c5e7c"), Color("#7c7e9c"), Color("#c0c2d2"), Color("#a6a8bc")], "islet_foam": Color("#a8e4ff"),
	"edge": Color("#b4b6c8"),
	"earth": [Color("#9a9cb4"), Color("#83859f"), Color("#a2a4ba"), Color("#74768f"), Color("#64668a"), Color("#4c4e78")],
	"rubble": [Color("#64668a"), Color("#a2a4ba"), Color("#83859f"), Color("#c0c2d2")],
}
## What is around the garden during a map on these islands. The rest comes from the map.
const GARDEN_SKIES := {
	"volcano": {
		"top": Color("#2f4a9c"), "middle": Color("#7a4f9e"), "horizon": Color("#ff7a5c"),
		"veil": 0.65, "veil_color": Color("#4a3a5c"), "sun_strength": 0.0,
	},
	"canyon": {
		"top": Color("#4a5cb4"), "middle": Color("#e8788c"), "horizon": Color("#ffc46a"),
		"veil": 0.5, "veil_color": Color("#ffb08a"), "low_sun": Vector3(-0.499, 0.085, -0.864),
	},
}
## The water stays normal at the canyons, only the far part shines like the evening sky.
const GARDEN_SEAS := {"canyon": {"horizon": Color("#ffc890"), "glint": Color("#ffe2b8")}}
const SKY_KEYS: Array[String] = ["top", "middle", "horizon", "stars", "veil", "veil_color", "low_sun", "sun_strength"]
const SEA_KEYS: Array[String] = ["shallow", "middle", "deep", "horizon", "glint", "foam", "clearness", "speed", "stars"]
const THEMES := {"noob": NOOB, "volcano": VOLCANO, "canyon": CANYON, "moon": MOON}
## The colours that are written in the shaders, for changes from night to day.
const DAY_SKY := {"top": Color(0.25, 0.60, 0.91), "middle": Color(0.50, 0.81, 0.96), "horizon": Color(0.86, 0.96, 0.95), "stars": 0.0}
const DAY_SEA := {"shallow": Color(0.50, 0.92, 0.88), "middle": Color(0.20, 0.74, 0.86), "deep": Color(0.13, 0.55, 0.80), "horizon": Color(0.66, 0.90, 0.95), "glint": Color(0.80, 0.97, 0.98), "foam": Color.WHITE, "stars": 0.0}


## "noob", "volcano", "canyon" or "moon".
static func id_of(world: int) -> String:
	# The garden is also shown in the editor, where there are no Rules.
	return Rules.world(world).id if world > 1 else "noob"


static func of(world: int) -> Dictionary:
	return THEMES[id_of(world)]


static func paint(material: ShaderMaterial, colors: Dictionary) -> void:
	for key: String in colors:
		material.set_shader_parameter(key, PackedColorArray(colors[key]) if colors[key] is Array else colors[key])


## The sky of a map.
static func paint_sky(viewport: Viewport, world: int) -> void:
	_repaint(_sky_material(viewport), SKY_KEYS, of(world).sky)


## Sky and sea around the garden.
static func paint_garden(viewport: Viewport, sea: ShaderMaterial, world: int) -> void:
	var id := id_of(world)
	_repaint(_sky_material(viewport), SKY_KEYS, GARDEN_SKIES.get(id, THEMES[id].sky))
	_repaint(sea, SEA_KEYS, GARDEN_SEAS.get(id, THEMES[id].sea))


## Colours that are missing go back to the ones in the shader.
static func _repaint(material: ShaderMaterial, keys: Array[String], colors: Dictionary) -> void:
	if material:
		for key in keys:
			material.set_shader_parameter(key, colors.get(key))


## 0 is the night on the moon, 1 is the day at home.
static func paint_morning(viewport: Viewport, sea: ShaderMaterial, day: float) -> void:
	var material := _sky_material(viewport)
	for pair: Array in [[material, MOON.sky, DAY_SKY], [sea, MOON.sea, DAY_SEA]]:
		for key: String in pair[2] if pair[0] else {}:
			pair[0].set_shader_parameter(key, lerp(pair[1][key], pair[2][key], day))


static func _sky_material(viewport: Viewport) -> ShaderMaterial:
	var environment := viewport.find_world_3d().environment
	return environment.sky.sky_material if environment and environment.sky else null
