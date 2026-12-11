## VIEW. The night's retro neon look: one pass over the finished picture (neon.gdshader), faded in at dusk and out at dawn by
## DayNight. The city's edges are traced pink and violet over a grid, the people and things keep their own colours inside
## cyan lines, and the sky is a banded sun among stars. What the lamps, fires and flashlight light still shows. By day it is
## not drawn at all.
class_name NeonNight
extends MeshInstance3D

var _material: ShaderMaterial


func _init() -> void:
	name = "NeonNight"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/neon.gdshader")
	_material.render_priority = -128  # (before the see-through things: names and signs stay over it)
	material_override = _material
	custom_aabb = AABB(Vector3.ONE * -1.0e6, Vector3.ONE * 2.0e6)  # (never culled, however far the map lies from the origin)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Which way the banded sun stands: the way a yaw looks.
func face(yaw: float) -> void:
	_material.set_shader_parameter("sun_dir", Vector3(-sin(yaw), 0.12, -cos(yaw)))


## `amount`: 0 by day, 1 at night.
func fade(amount: float) -> void:
	visible = amount > 0.001
	_material.set_shader_parameter("amount", amount)
	RenderingServer.global_shader_parameter_set("neon", amount)  # (the things light up in their own colours)
