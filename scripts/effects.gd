class_name Effects
extends RefCounted
## Short visual effects: hearts and bursts of small balls.

static var _heart_meshes: Dictionary = {}


static func heart(parent: Node, at: Vector3, size := 1.0, broken := false) -> void:
	if not _heart_meshes.has(broken):
		var painter := ItemModels.broken_heart(Color("#6a2fb0"), Color("#b27bff")) if broken else ItemModels.heart(Color(0.95, 0.30, 0.50), Color(1.0, 0.55, 0.68))
		_heart_meshes[broken] = painter.build(MeshPainter.toon(true, 0.0, 0.25, 0.0))
	var node := MeshInstance3D.new()
	node.mesh = _heart_meshes[broken]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.scale = Vector3.ONE * 0.01
	var camera := parent.get_viewport().get_camera_3d()
	if camera:
		node.rotation.y = camera.global_rotation.y
	parent.add_child(node)
	var tween := node.create_tween()
	var time := randf_range(1.2, 1.7)
	tween.tween_property(node, "scale", Vector3.ONE * size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(node, "position", at + Vector3(randf_range(-0.2, 0.2), 1.1, 0), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.01, 0.3).set_delay(time - 0.3)
	tween.tween_callback(node.queue_free)


static var _spark_meshes: Dictionary = {}


## A small glowing dot that floats up and fades.
static func spark(parent: Node, at: Vector3, color: Color, size := 1.0) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _dot(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.scale = Vector3.ONE * 0.01
	parent.add_child(node)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * size * randf_range(0.6, 1.1), 0.25)
	tween.parallel().tween_property(node, "position", at + Vector3(randf_range(-0.15, 0.15), 0.8, randf_range(-0.15, 0.15)), 1.3)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.01, 0.6).set_delay(0.7)
	tween.tween_callback(node.queue_free)


## A small glowing ball that flies in one direction and shrinks.
static func puff(parent: Node, at: Vector3, color: Color, push: Vector3, seconds: float, size: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _dot(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.scale = Vector3.ONE * size * randf_range(0.7, 1.1)
	parent.add_child(node)
	var tween := node.create_tween()
	tween.tween_property(node, "position", at + push * seconds, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.01, seconds * 0.6).set_delay(seconds * 0.4)
	tween.tween_callback(node.queue_free)


static var _streak_mesh: ArrayMesh


## A thin white line that flies past, for speed.
static func streak(parent: Node, at: Vector3, push: Vector3, seconds: float) -> void:
	if not _streak_mesh:
		_streak_mesh = MeshPainter.new().ball(Vector3.ZERO, Vector3(0.028, 0.028, 0.75), Color.WHITE, Color.WHITE, Basis.IDENTITY, 6).build(MeshPainter.toon(false, 0.0, 0.6, 0.0))
	var node := MeshInstance3D.new()
	node.mesh = _streak_mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.look_at_from_position(at, at + push, Vector3.UP if absf(push.normalized().y) < 0.9 else Vector3.BACK)
	var tween := node.create_tween()
	tween.tween_property(node, "position", at + push * seconds, seconds)
	tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.05, seconds * 0.4).set_delay(seconds * 0.6)
	tween.tween_callback(node.queue_free)


static func _dot(color: Color) -> ArrayMesh:
	if not _spark_meshes.has(color):
		_spark_meshes[color] = MeshPainter.new().ball(Vector3.ZERO, Vector3.ONE * 0.05, color, Color(0, 0, 0, 0), Basis.IDENTITY, 8) \
			.build(MeshPainter.toon(false, 0.0, 0.4, 0.0))
	return _spark_meshes[color]


static func burst(parent: Node, at: Vector3, colors: Array[Color], count := 14, power := 1.0) -> void:
	for i in count:
		var color := colors[i % colors.size()]
		var node := MeshInstance3D.new()
		node.mesh = _dot(color)
		node.position = at
		node.scale = Vector3.ONE * randf_range(0.6, 1.2)
		parent.add_child(node)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var push := Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)) * 0.9 * power
		var time := randf_range(0.5, 0.85)
		var fly := func(t: float) -> void: node.position = at + push * t + Vector3(0, -1.5 * t * t, 0)
		var tween := node.create_tween()
		tween.tween_method(fly, 0.0, 1.0, time)
		tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.01, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(node.queue_free)
