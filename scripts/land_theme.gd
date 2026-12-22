class_name LandTheme
extends RefCounted
## Colours of the islands. Noob Island has the ones that are written in the shaders.

const VOLCANO_GROUND := {
	"grass_a": Color("#5a5260"), "grass_b": Color("#47404e"), "grass_c": Color("#716872"),
	"sand_a": Color("#4a424c"), "sand_b": Color("#332c38"), "earth": Color("#6b3d33"), "cracks": 1.0,
}
const VOLCANO_SEA := {
	"shallow": Color("#ffd23a"), "middle": Color("#ff8a1f"), "deep": Color("#ee4a14"), "horizon": Color("#ffb070"),
	"glint": Color("#ffe066"), "foam": Color("#fff3a0"), "clearness": 0.0, "speed": 0.45,
}
const VOLCANO_SKY := {"top": Color("#6a5a9a"), "middle": Color("#f0906a"), "horizon": Color("#ffd8a0")}
const BASALT := Color("#2c2734")
const BASALT_LIGHT := Color("#6b6276")
const ROCK := Color("#4a4450")
const ROCK_LIGHT := Color("#978c98")
const LAVA := Color("#ff5a14")
const LAVA_LIGHT := Color("#ffd23a")


static func is_volcano(world: int) -> bool:
	# The garden is also shown in the editor, where there are no Rules.
	return world > 1 and Rules.world(world).id == "volcano"


static func paint(material: ShaderMaterial, colors: Dictionary) -> void:
	for key: String in colors:
		material.set_shader_parameter(key, colors[key])


## The sky belongs to the garden scene, so 1 brings its own colours back.
static func paint_sky(viewport: Viewport, world: int) -> void:
	var environment := viewport.find_world_3d().environment
	if not environment or not environment.sky:
		return
	var material: ShaderMaterial = environment.sky.sky_material
	for key: String in VOLCANO_SKY:
		material.set_shader_parameter(key, VOLCANO_SKY[key] if is_volcano(world) else null)


## Where lava is, nothing splashes white.
static func splash_colors(world: int) -> Array[Color]:
	return [LAVA_LIGHT, LAVA] if is_volcano(world) else [Color.WHITE, Color("#a8f0f8")]
