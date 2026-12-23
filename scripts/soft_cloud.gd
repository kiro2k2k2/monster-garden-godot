class_name SoftCloud
extends MeshInstance3D
## A soft, see-through cloud in the air of the flying parts.

static var _quad: QuadMesh


func _init(at: Vector3, width: float) -> void:
	if not _quad:
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/soft_cloud.gdshader")
		material.render_priority = 1  # after the water
		_quad = QuadMesh.new()
		_quad.size = Vector2(1.0, 0.62)
		_quad.material = material
	mesh = _quad
	position = at
	scale = Vector3.ONE * width
	# It turns to the camera, so it can be anywhere around its middle.
	extra_cull_margin = width
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
