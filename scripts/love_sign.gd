class_name LoveSign
extends Node3D
## See-through heart over the head of a loved monster, or a broken one over a
## monster that hates you. It grows softly when the love changes.

const PINK := [Color(0.95, 0.22, 0.45), Color(1.0, 0.62, 0.74)]
const PURPLE := [Color(0.38, 0.14, 0.68), Color(0.74, 0.50, 1.0)]
const SMALL := 1.2
const BIG := 2.0

var _time := randf() * 10.0
var _heart: MeshInstance3D
var _broken: MeshInstance3D
var _loved := 0.0  # 0 nothing, 0.5 small, 1 big
var _hated := 0.0


func _init() -> void:
	_heart = _sign(ItemModels.heart(PINK[0], PINK[1]))
	_broken = _sign(ItemModels.broken_heart(PURPLE[0], PURPLE[1]))


func show_love(love: float, delta: float) -> void:
	var rule: Dictionary = Rules.data.love
	_time += delta
	_loved = move_toward(_loved, _step(love, rule), delta * 0.9)
	_hated = move_toward(_hated, _step(-love, rule), delta * 0.9)
	_place(_heart, _loved)
	_place(_broken, _hated)
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_rotation = Vector3(0, camera.global_rotation.y, sin(_time * 1.7) * 0.12)


## True if a heart (or a broken one) is on its way or shown.
func shows(broken: bool) -> bool:
	return _broken.visible if broken else _heart.visible


func _step(amount: float, rule: Dictionary) -> float:
	return 1.0 if amount >= rule.big_sign_from else (0.5 if amount >= rule.small_sign_from else 0.0)


func _place(sign: MeshInstance3D, step: float) -> void:
	sign.visible = step > 0.02
	if sign.visible:
		var size := step * 2.0 * SMALL if step <= 0.5 else lerpf(SMALL, BIG, step * 2.0 - 1.0)
		sign.scale = Vector3.ONE * size * (1.0 + 0.05 * maxf(0.0, sin(_time * 4.2)))
		sign.position.y = 0.16 * size + sin(_time * 2.1) * 0.04
		sign.transparency = lerpf(0.5, 0.25, step)


func _sign(painter: MeshPainter) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.render_priority = 3
	var node := painter.add_to(self, Vector3.ZERO, material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
