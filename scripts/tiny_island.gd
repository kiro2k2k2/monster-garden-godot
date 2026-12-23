class_name TinyIsland
extends Scenery
## A small version of a world, seen from high above. About 9 metres to each side.

const RADIUS := 7.0


func _init(number: int) -> void:
	world = number
	_random.seed = number


func _ready() -> void:
	var theme := LandTheme.of(world)
	var tones: Array = theme.islet
	var ground := MeshPainter.new()
	for part: Array in [[Vector3(-1.5, 0, 0), 1.0], [Vector3(3.6, -0.08, 1.0), 0.72], [Vector3(-0.2, -0.05, -2.2), 0.8]]:
		var size: float = RADIUS * part[1]
		ground.lathe(part[0], PackedVector2Array([Vector2(size + 1.6, -1.6), Vector2(size + 0.8, -0.3), Vector2(size, 0.15), Vector2(size - 0.6, 0.55), Vector2(size - 1.0, 0.62), Vector2(0, 0.7)]),
			PackedColorArray([tones[0], tones[1], tones[2], tones[2], tones[3], tones[3]]), Basis.IDENTITY, 32)
	ground.add_to(self)
	var foam := MeshPainter.new()
	for part: Array in [[Vector3(-1.5, 0, 0), 1.0], [Vector3(3.6, 0, 1.0), 0.72], [Vector3(-0.2, 0, -2.2), 0.8]]:
		var size: float = RADIUS * part[1]
		foam.lathe(part[0], PackedVector2Array([Vector2(size + 1.5, 0), Vector2(size + 1.3, 0.05), Vector2(size, 0.05)]), PackedColorArray([theme.islet_foam, theme.islet_foam, theme.islet_foam]), Basis.IDENTITY, 32)
	foam.add_to(self, Vector3(0, 0.02, 0), MeshPainter.toon(false, 0.0, 0.5, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rocks := MeshPainter.new()
	for i in 7:
		var a := _random.randf() * TAU
		_rock(rocks, Vector3(cos(a) * 5.5 - 0.8, 0.6, sin(a) * 4.6 + 0.4), _random.randf_range(0.6, 1.1))
	rocks.add_to(self)
	match LandTheme.id_of(world):
		"moon":
			_put(MoonModels.rocket(), Vector3(-0.8, 0.7, -1.2), 1.5)
			_put(MoonModels.star_plant(), Vector3(3.8, 0.6, 1.8), 1.2)
			_put(MoonModels.flag(), Vector3(1.9, 0.6, 3.0), 1.3)
			for spot: Vector3 in [Vector3(-5.4, 0.6, 0.8), Vector3(5.8, 0.5, -0.5), Vector3(0.6, 0.6, -4.8)]:
				MoonModels.crystals(MoonModels.CYAN if spot.x < 1.0 else MoonModels.VIOLET).add_to(self, spot, MoonModels.glow()).scale = Vector3.ONE * 1.7
			for spot: Vector4 in [Vector4(-3.4, 0.62, 3.2, 1.5), Vector4(2.4, 0.64, 0.2, 1.0), Vector4(-3.6, 0.62, -2.6, 0.9)]:
				_put(_ring(), Vector3(spot.x, spot.y, spot.z), spot.w)
		"canyon":
			CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 2.6, 5.0, 0.8, 1.7).add_to(self, Vector3(-3.2, 0.4, -1.4))
			CanyonModels.butte(MeshPainter.new(), Vector3.ZERO, 1.5, 6.4, 1.0, 3.9).add_to(self, Vector3(3.2, 0.4, -1.8))
			_put(CanyonModels.arch(), Vector3(0.6, 0.5, 2.6), 0.9)
			_put(CanyonModels.saguaro(), Vector3(5.6, 0.4, 2.2), 1.2)
			_put(CanyonModels.saguaro(), Vector3(-6.0, 0.4, 2.6), 1.0)
		"volcano":
			add_volcano(Vector3(-0.8, 0.3, -0.8), 8.5)
			_put(burnt_tree(), Vector3(5.6, 0.5, 1.8), 1.0)
			_put(_basalt(), Vector3(-6.4, 0.4, 2.6), 0.9)
		_:
			for spot: Vector4 in [Vector4(-3.6, 0.6, -1.8, 1.1), Vector4(2.2, 0.6, -2.6, 0.9)]:
				_put(_tree_trunk(), Vector3(spot.x, spot.y, spot.z), spot.w)
				_put(_tree_crown(LEAF_DARK, LEAF_LIGHT, 5), Vector3(spot.x, spot.y + 2.95 * spot.w, spot.z), spot.w)
			for spot: Vector4 in [Vector4(5.2, 0.4, 1.6, 1.1), Vector4(-6.0, 0.4, 2.0, 0.9)]:
				_put(palm_trunk(), Vector3(spot.x, spot.y, spot.z), spot.w)
				_put(palm_leaves(), Vector3(spot.x, spot.y, spot.z) + Vector3(1.0, 3.1, 0) * spot.w, spot.w)
			for i in 9:
				_put(_flower(PETALS[i % 4]), Vector3(_random.randf_range(-4, 4), 0.65, _random.randf_range(1.0, 3.6)), 1.6)


func _put(model: MeshPainter, at: Vector3, size: float) -> void:
	model.add_to(self, at).scale = Vector3.ONE * size


func _ring() -> MeshPainter:
	var stone: Array = LandTheme.of(world).stone
	return MeshPainter.new().lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.2, -0.05), Vector2(1.0, 0.2), Vector2(0.8, 0.2), Vector2(0.6, 0.04), Vector2(0, 0.03)]),
		PackedColorArray([stone[0], stone[1], stone[1], stone[0], stone[0].darkened(0.15)]), Basis.IDENTITY, 20)
