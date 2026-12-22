class_name Effects
extends RefCounted
## Short visual effects: hearts and bursts of small balls.

static var _heart_mesh: ArrayMesh


static func heart(parent: Node, at: Vector3, size := 1.0) -> void:
	if not _heart_mesh:
		_heart_mesh = MeshPainter.new().ball(Vector3.ZERO, Vector3(0.15, 0.14, 0.07), Color(0.95, 0.30, 0.50), Color(1.0, 0.55, 0.68),
			Basis.IDENTITY, 18, func(p: Vector3) -> Vector3: return Vector3(p.x, p.y * 0.95 + absf(p.x) * 0.75 - 0.25, p.z)) \
			.build(MeshPainter.toon(true, 0.0, 0.25, 0.0))
	var node := MeshInstance3D.new()
	node.mesh = _heart_mesh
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


static func burst(parent: Node, at: Vector3, colors: Array[Color], count := 14) -> void:
	for i in count:
		var color := colors[i % colors.size()]
		var node := MeshPainter.new().ball(Vector3.ZERO, Vector3.ONE * randf_range(0.03, 0.06), color, Color(0, 0, 0, 0), Basis.IDENTITY, 8) \
			.add_to(parent, at, MeshPainter.toon(false, 0.0, 0.3, 0.0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var push := Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)) * 0.9
		var time := randf_range(0.5, 0.85)
		var fly := func(t: float) -> void: node.position = at + push * t + Vector3(0, -1.5 * t * t, 0)
		var tween := node.create_tween()
		tween.tween_method(fly, 0.0, 1.0, time)
		tween.parallel().tween_property(node, "scale", Vector3.ONE * 0.01, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(node.queue_free)


static func apple() -> MeshInstance3D:
	var red := Color("#e8445a")
	var node := MeshInstance3D.new()
	node.mesh = MeshPainter.new() \
		.ball(Vector3.ZERO, Vector3(0.17, 0.155, 0.17), red.darkened(0.15), red.lightened(0.18), Basis.IDENTITY, 16,
			func(p: Vector3) -> Vector3: return Vector3(p.x, p.y - 0.28 * exp(-6.0 * (p.x * p.x + p.z * p.z)) * signf(p.y), p.z)) \
		.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0.01, 0.17, 0), Vector3(0.04, 0.23, 0)]), PackedFloat32Array([0.014, 0.014, 0.018]), Color(0.45, 0.27, 0.22), Color(0.45, 0.27, 0.22), 6) \
		.ball(Vector3(0.1, 0.19, 0), Vector3(0.08, 0.02, 0.045), Color(0.25, 0.65, 0.35), Color(0.5, 0.85, 0.4), Basis(Vector3.BACK, 0.35), 8) \
		.build()
	return node
