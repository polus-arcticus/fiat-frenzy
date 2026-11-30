## VIEW (helper). Head-and-shoulders pictures of the town's people, taken of their own 3D models in their own clothes
## (Outfits): one small studio a look, rendered once and shared by every card that shows it.
class_name HeadPortraits
extends Node

const PIXELS := 192
const FRAME := 0.9     # metres of the model the picture is high
const MIDDLE := 1.55   # ...and how far up it the middle of the picture is (the tallest hat still in)
const GREY := "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); float l = dot(c.rgb, vec3(0.3, 0.59, 0.11)); COLOR = vec4(vec3(l * 0.6 + 0.3), c.a * 0.75); }"

var _studios := {}  # look (Outfits.key) -> SubViewport
var _grey: ShaderMaterial


## A picture of someone dressed in `outfit` (Outfits), with the skin and colours of `uid` ("" for anyone's), `px` across.
## `waiting`: greyed, for someone not here yet.
func picture(outfit: String, uid: String, px: float, waiting := false) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = _studio(outfit, uid).get_texture()
	if waiting:
		if _grey == null:
			var shader := Shader.new()
			shader.code = GREY
			_grey = ShaderMaterial.new()
			_grey.shader = shader
		r.material = _grey
	return r


func _studio(outfit: String, uid: String) -> SubViewport:
	var key := Outfits.key(outfit, uid)
	if _studios.has(key):
		return _studios[key]
	var v := SubViewport.new()
	v.size = Vector2i(PIXELS, PIXELS)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	add_child(v)
	var model := Outfits.model(outfit, uid)
	v.add_child(model)
	var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	if anim and anim.has_animation("Idle"):
		anim.play("Idle")
		anim.advance(0.0)
		anim.pause()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FRAME
	v.add_child(camera)
	var middle := Vector3(0, MIDDLE, 0)
	camera.look_at_from_position(middle + Vector3(0.55, 0.12, 2.0), middle)  # (the models face +z)
	camera.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0.0)
	sun.light_energy = 1.1
	v.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.85, 0.84, 0.9)
	air.environment.ambient_light_energy = 0.7
	v.add_child(air)
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	_studios[key] = v
	return v
