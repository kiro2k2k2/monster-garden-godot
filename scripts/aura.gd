class_name Aura
extends Node3D
## The light around monsters: from a strong alignment, for Kings, and from hate.

const SHADER := preload("res://shaders/aura.gdshader")

var _parts: Array[MeshInstance3D] = []


func _init() -> void:
	var glow := QuadMesh.new()
	glow.size = Vector2(3.9, 4.0)
	var rays := CylinderMesh.new()
	rays.top_radius = 1.0
	rays.bottom_radius = 0.9
	rays.height = 2.3
	rays.cap_top = false
	rays.cap_bottom = false
	rays.radial_segments = 40
	var ground := PlaneMesh.new()
	ground.size = Vector2(2.7, 2.7)
	var heights: Array[float] = [1.1, 1.15, 0.08]
	for i in 3:
		var part := MeshInstance3D.new()
		part.mesh = [glow, rays, ground][i]
		part.position.y = heights[i]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 2.0
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("mode", i)
		material.render_priority = [-2, 1, -3][i]
		part.material_override = material
		add_child(part)
		_parts.append(part)


## Weak from 40, stronger from 60, and very strong with light rays from 80.
func show_for(align: float, is_king: bool) -> void:
	var amount := absf(align)
	var strong := amount >= 80.0
	var strength := 0.0
	if strong:
		strength = remap(amount, 80.0, 100.0, 0.9, 1.0)
	elif amount >= 60.0:
		strength = 0.72
	elif amount >= 40.0:
		strength = 0.48
	var color := Color("#ffb300")
	var top := Color("#fff3b0")
	if align < 0.0:
		color = Color("#e0261c") if strong else Color("#5a1fa8")
		top = Color("#ff8a1f") if strong else Color("#a45cff")
	if is_king:
		strength = 0.65
		color = Color("#e59a2c")
		top = Color("#ffe08a")
	_show(strength, color, top, strong or is_king, 1.7 if align < 0.0 else 1.0)


## Purple and without light rays. "amount" goes from 0 to 1.
func show_hate(amount: float) -> void:
	_show(0.8 * amount, Color("#6a1fc0"), Color("#c06bff"), false, 1.4)


func _show(strength: float, color: Color, top: Color, rays: bool, speed: float) -> void:
	visible = strength > 0.0
	for i in _parts.size():
		var material: ShaderMaterial = _parts[i].material_override
		material.set_shader_parameter("color", color)
		material.set_shader_parameter("color_top", top)
		material.set_shader_parameter("strength", strength)
		material.set_shader_parameter("speed", speed)
	_parts[1].visible = rays
	_parts[2].visible = rays
