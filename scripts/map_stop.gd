class_name MapStop
extends Node3D
## One stop on the world map: a round stone place with its symbol. Stops that the
## monster can reach now glow.

enum State { LOCKED, OPEN, DONE }

const COLORS := {"start": "#e8dcc0", "chest": "#b36cf0", "relic": "#2f8f9b", "rest": "#4aa86a", "boss": "#c93a3a", "special": "#8a4fe0"}
const RADIUS := 1.75

var kind := ""

## The little dragon with its shop, only at resting spots.
var keeper: DragonKid

var _picture: Sprite3D
var _ring: MeshInstance3D
var _arrow: MeshInstance3D
var _closed: Node3D
var _opened: Node3D
var _state := State.LOCKED
var _time := randf() * TAU
var _size := 1.0
## The mouse points at it, or it is the one in the info box.
var is_pointed_at := false
var is_chosen := false


static func color_of(stop_kind: String) -> Color:
	return Color(COLORS[stop_kind]) if COLORS.has(stop_kind) else Color(Rules.data.stats.colors[MapRun.stats_of(stop_kind)[0]])


## A mixed race has the colours of all its stats.
static func colors_of(stop_kind: String) -> Array[Color]:
	var colors: Array[Color] = []
	for stat in MapRun.stats_of(stop_kind):
		colors.append(color_of(stat))
	if colors.is_empty():
		colors.append(color_of(stop_kind))
	return colors


static func _pad_colors(color: Color) -> PackedColorArray:
	return PackedColorArray([color.darkened(0.35), color.darkened(0.1), color.lightened(0.15), color, Color("#d8c8a8"), Color("#f0e4c8")])


static func picture(stop_kind: String, size: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://assets/icons/stop_%s.png" % stop_kind)
	sprite.pixel_size = size / sprite.texture.get_height()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sprite


func _init(stop_kind: String) -> void:
	kind = stop_kind


func _ready() -> void:
	var pad := MeshPainter.new()
	var sectors: Array[PackedColorArray] = []
	for color in colors_of(kind):
		sectors.append(_pad_colors(color))
	pad.lathe(Vector3.ZERO, PackedVector2Array([Vector2(RADIUS + 0.08, -0.15), Vector2(RADIUS + 0.05, 0.05), Vector2(RADIUS - 0.08, 0.13), Vector2(RADIUS - 0.36, 0.12), Vector2(RADIUS - 0.4, 0.06), Vector2(0, 0.06)]),
		sectors[0], Basis.IDENTITY, 36, sectors)
	pad.add_to(self)
	_build_props()
	if kind == "start":
		return
	_picture = picture(kind, 2.4 if kind == "boss" or MapRun.is_mixed(kind) else 1.9)
	_picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_picture)
	var glow := MeshPainter.toon(true, 0.0, 0.5, 0.0)
	var ring := MeshPainter.new()
	ring.lathe(Vector3.ZERO, PackedVector2Array([Vector2(RADIUS + 0.06, 0.05), Vector2(RADIUS + 0.14, 0.2), Vector2(RADIUS + 0.42, 0.2), Vector2(RADIUS + 0.56, 0.0)]), PackedColorArray([Color("#fff7b0"), Color("#ffee58"), Color("#ffd21f"), Color("#ffb300")]), Basis.IDENTITY, 40)
	_ring = ring.add_to(self, Vector3(0, 0.02, 0), glow)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arrow := MeshPainter.new()
	arrow.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.38, 0.42), Vector2(0.17, 0.44), Vector2(0.17, 0.8), Vector2(0, 0.82)]), PackedColorArray([Color("#ffb81f"), Color("#ffd93a"), Color("#ffd93a"), Color("#fff3a0")]), Basis.IDENTITY, 16)
	_arrow = arrow.add_to(self)
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_state(State.LOCKED)


func show_state(state: State) -> void:
	_state = state
	if _picture:
		_picture.visible = state != State.DONE
		_picture.modulate = Color.WHITE if state == State.OPEN else Color(0.78, 0.76, 0.86, 0.9)
		_ring.visible = state == State.OPEN
		_arrow.visible = state == State.OPEN
	if _opened:
		_opened.visible = state == State.DONE
		_closed.visible = state != State.DONE


func _process(delta: float) -> void:
	_time += delta
	if not _picture:
		return
	var is_open := _state == State.OPEN
	_size = move_toward(_size, 1.35 if is_chosen else (1.2 if is_pointed_at else 1.0), delta * 3.0)
	_picture.position.y = 1.35 + (0.12 * sin(_time * 2.4) if is_open else 0.0)
	_picture.scale = Vector3.ONE * (_size + 0.07 * sin(_time * 4.8) if is_open else 0.8 * _size)
	_arrow.position.y = (2.75 if kind != "boss" else 3.0) + 0.22 * absf(sin(_time * 3.2))
	_ring.scale = Vector3.ONE * (0.68 + 0.35 * _size if is_chosen else 1.03) * (1.0 + 0.05 * sin(_time * 4.8))


## Things at the left and right, where no way begins or ends.
func _build_props() -> void:
	var p := MeshPainter.new()
	match kind:
		"start":
			# A low rope with small flags, in front so that it hides nothing.
			for side: float in [-1.0, 1.0]:
				p.tube(PackedVector3Array([Vector3(side * 1.9, -0.1, 1.6), Vector3(side * 1.9, 1.0, 1.6)]), PackedFloat32Array([0.13, 0.1]), Scenery.WOOD_DARK, Scenery.WOOD_LIGHT, 10)
				p.ball(Vector3(side * 1.9, 1.08, 1.6), Vector3.ONE * 0.17, MapModels.GOLD, MapModels.GOLD_LIGHT, Basis.IDENTITY, 12)
			var colors: Array[Color] = []
			for stat in MapRun.RACE_KINDS:
				colors.append(color_of(stat))
			for i in 9:
				var t := (i + 0.5) / 9.0
				var at := Vector3(lerpf(-1.9, 1.9, t), 0.98 - 0.35 * sin(t * PI), 1.6 + 0.75 * sin(t * PI))
				p.lathe(at, PackedVector2Array([Vector2(0, -0.36), Vector2(0.2, 0)]), PackedColorArray([colors[i % 4]]), Basis.from_scale(Vector3(1, 1, 0.15)), 8)
		"chest":
			_closed = Node3D.new()
			_opened = Node3D.new()
			for part: Node3D in [_closed, _opened]:
				add_child(part)
				var chest := MeshPainter.new()
				MapModels.chest(chest, part == _opened)
				var node := chest.add_to(part, Vector3(1.55, 0.55, -0.1))
				node.scale = Vector3.ONE * 3.0
				node.rotation.y = -0.4
		"relic":
			p.lathe(Vector3(1.6, 0, 0), PackedVector2Array([Vector2(0.5, 0), Vector2(0.48, 0.16), Vector2(0.32, 0.24), Vector2(0.28, 0.7), Vector2(0.46, 0.8), Vector2(0.44, 0.94), Vector2(0, 0.95)]), PackedColorArray([Scenery.STONE_DARK, Scenery.STONE_DARK, Scenery.STONE_LIGHT, Scenery.STONE_LIGHT, Scenery.STONE_DARK, Scenery.STONE_LIGHT, Scenery.STONE_LIGHT]), Basis.IDENTITY, 14)
			MapModels._gem(p, Vector3(1.6, 1.5, 0), 0.3, 0.46, Color("#1f8f9b"), Color("#8ff5ea"))
		"rest":
			var cloth := Color("#3f9f6a")
			keeper = DragonKid.new()
			keeper.position = Vector3(1.75, 0.02, 0.95)
			keeper.rotation.y = -0.2
			add_child(keeper)
			p.lathe(Vector3(2.15, -0.05, -0.75), PackedVector2Array([Vector2(1.25, 0), Vector2(0.98, 0.62), Vector2(0.5, 1.45), Vector2(0.1, 2.2), Vector2(0, 2.26)]), PackedColorArray([cloth.darkened(0.2), cloth, cloth.lightened(0.25), Color("#fff3c0"), Color("#fff3c0")]), Basis.IDENTITY, 8)
			p.ball(Vector3(1.85, 0.42, 0.18), Vector3(0.42, 0.62, 0.24), Color("#3a2850"), Color("#5a4080"), Basis(Vector3.UP, -0.5), 12)
			for i in 6:  # campfire
				var a := TAU * i / 6
				p.ball(Vector3(-1.7 + cos(a) * 0.4, 0.03, sin(a) * 0.4), Vector3(0.17, 0.12, 0.15), Scenery.STONE_DARK, Scenery.STONE_LIGHT, Basis.IDENTITY, 8)
			for flame: Vector2 in [Vector2(0.26, 0.5), Vector2(0.15, 0.3)]:
				var low := Color("#ff5a1a") if flame.x > 0.2 else Color("#ffc83a")
				p.ball(Vector3(-1.7, flame.y * 0.85, 0.13 if flame.x < 0.2 else 0.0), Vector3(flame.x, flame.y, flame.x), low, low.lightened(0.35), Basis.IDENTITY, 12, func(v: Vector3) -> Vector3:
					var slim := 1.0 - 0.75 * maxf(v.y, 0.0)
					return Vector3(v.x * slim, v.y, v.z * slim))
		"boss":
			# A dark gate behind the place, with horns.
			var low := Color("#3a2850")
			var high := Color("#7a5aa8")
			for side: float in [-1.0, 1.0]:
				p.tube(PackedVector3Array([Vector3(side * 2.1, -0.1, -1.9), Vector3(side * 2.05, 1.6, -1.9), Vector3(side * 1.9, 3.1, -1.9), Vector3(side * 1.88, 3.2, -1.9)]), PackedFloat32Array([0.55, 0.42, 0.46, 0.05]), low, high, 10)
				ItemModels._curved(p, PackedVector3Array([Vector3(side * 1.6, 3.2, -1.9), Vector3(side * 2.4, 3.6, -1.9), Vector3(side * 2.5, 4.7, -1.8)]), PackedFloat32Array([0.32, 0.25, 0.01]), Color("#7a1020"), Color("#ff6a4a"))
				p.tube(PackedVector3Array([Vector3(side * 2.2, -0.1, 0.3), Vector3(side * 2.2, 0.8, 0.3), Vector3(side * 2.2, 0.85, 0.3)]), PackedFloat32Array([0.2, 0.3, 0.05]), low, high, 10)
				p.ball(Vector3(side * 2.2, 1.2, 0.3), Vector3(0.26, 0.5, 0.26), Color("#ff4a1a"), Color("#ffd23a"), Basis.IDENTITY, 12, func(v: Vector3) -> Vector3:
					var slim := 1.0 - 0.75 * maxf(v.y, 0.0)
					return Vector3(v.x * slim, v.y, v.z * slim))
			p.tube(PackedVector3Array([Vector3(-2.2, 3.0, -1.9), Vector3(0, 3.45, -1.9), Vector3(2.2, 3.0, -1.9)]), PackedFloat32Array([0.36, 0.42, 0.36]), high, high, 10)
	if not p.is_empty():
		p.add_to(self)
