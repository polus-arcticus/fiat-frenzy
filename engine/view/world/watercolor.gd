## Applies the look: one shared surface material (polished and pearly) for every vertex-coloured mesh
## from the Blender pipeline, and the water's. (The name is from the paper look it replaced.)
class_name Watercolor
extends RefCounted

const SURFACE_SHADER := preload("res://shaders/watercolor_surface.gdshader")
const WATER_SHADER := preload("res://shaders/watercolor_water.gdshader")

static var _water: ShaderMaterial

static var _surface: ShaderMaterial
static var _glow: ShaderMaterial
static var _scenery: ShaderMaterial
static var _textures: Dictionary[String, NoiseTexture2D] = {}


static func noise(key: String, size: int, frequency: float, octaves: int = 4) -> NoiseTexture2D:
	if _textures.has(key):
		return _textures[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = key.hash()
	n.frequency = frequency
	n.fractal_octaves = octaves
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	_textures[key] = t
	return t


static func surface() -> ShaderMaterial:
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = SURFACE_SHADER
	return _surface


## The same for the city itself (its walls, streets and furniture), which the neon night draws unlike the people and things.
static func scenery() -> ShaderMaterial:
	if _scenery == null:
		_scenery = surface().duplicate()
		_scenery.set_shader_parameter("scenery", 1.0)
	return _scenery


## The river's: rippling (WaterBuilder).
static func water() -> ShaderMaterial:
	if _water == null:
		_water = ShaderMaterial.new()
		_water.shader = WATER_SHADER
		_water.set_shader_parameter("pigment_noise", noise("pigment", 256, 0.02))
	return _water


## Same look but self-lit, for lamps, embers, and anything that should read as glowing.
static func glowing() -> ShaderMaterial:
	if _glow == null:
		_glow = scenery().duplicate()
		_glow.set_shader_parameter("emission_strength", 1.6)
	return _glow


static func apply(root: Node, material: Material = null) -> void:
	var mat: Material = material if material else surface()
	if root is MeshInstance3D:
		root.material_override = mat
	for c in root.get_children():
		apply(c, mat)
