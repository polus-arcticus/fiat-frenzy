## VIEW. Jewel windows: round the places a game starts (TileLanding.starting_areas) a building's upper windows are cut gems, one stone to a building. Each
## stands off its wall as an eight-sided pane with sloped facets, so the sun picks out a different one as you walk by. By day
## they also give a little light of their own, most at a slant. Some are lit from behind, and so are the crowns of the trees
## there (cut crystal): a bright heart that shows, and blooms, at night, when each crystal street tree also throws a pool of
## its colour on the ground.
## A vertex's alpha says how much light is behind it (1: none).
class_name Jewels
extends RefCounted

const RUBY := Color(0.62, 0.0, 0.07)
const TOPAZ := Color(0.94, 0.46, 0.0)
const SAPPHIRE := Color(0.01, 0.13, 0.72)
const EMERALD := Color(0.0, 0.46, 0.27)
const AMETHYST := Color(0.36, 0.03, 0.62)
const SETTING := Color(0.13, 0.07, 0.18)
const STONES: Array[Color] = [RUBY, TOPAZ, SAPPHIRE, EMERALD, AMETHYST]
const RADIUS := 170.0
const RIM := 0.05    # how far a pane's rim stands off the wall...
const TABLE := 0.17  # ...and its flat middle
const CORNER := 0.3  # how much of the half width each corner is cut back by
const BEHIND := 3    # one window in so many is lit from behind
const POOL_REACH := 6.5   # a tree's pool of light: how far it carries...
const POOL_SEEN := 55.0   # ...and how near the camera must be for it to be lit at all

## The middles of the jewel quarters, on the map (set before the city is baked); none: no jewels.
static var quarters := PackedVector2Array()
static var _material: ShaderMaterial


static func has(p: Vector2) -> bool:
	for at in quarters:
		if p.distance_to(at) < RADIUS:
			return true
	return false


static func stone(id: int) -> Color:
	return STONES[absi(hash(id)) % STONES.size()]


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/jewel.gdshader")
	return _material


## `col` with `light` (0 to 1) behind it.
static func behind(col: Color, light: float) -> Color:
	return Color(col.r, col.g, col.b, 1.0 - light)


## One window: `centre` on the wall at its foot's height 0, `along` the wall, `out` from it, `half` its half width, from `y0`
## up to `y1`. `lit`: lit from behind, brightest at its heart.
static func pane(buf: CityBuilder.Buf, centre: Vector3, along: Vector3, out: Vector3, half: float, y0: float, y1: float, col: Color, lit := false) -> void:
	var middle := (y0 + y1) * 0.5
	var tall := (y1 - y0) * 0.5
	var cut := half * CORNER
	var inset := half * 0.38
	var ring := func(w: float, h: float, c: float, deep: float) -> Array:
		return [Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c), Vector2(w, h - c),
			Vector2(w - c, h), Vector2(-w + c, h), Vector2(-w, h - c), Vector2(-w, -h + c)].map(
				func(p: Vector2) -> Vector3: return centre + along * p.x + Vector3(0, middle + p.y, 0) + out * deep)
	var rim: Array = ring.call(half, tall, cut, RIM)
	var table: Array = ring.call(half - inset, tall - inset, cut * 0.5, TABLE)
	for i in 8:
		var j := (i + 1) % 8
		var nrm: Vector3 = (rim[j] - rim[i]).cross(table[i] - rim[i]).normalized()
		if nrm.dot(out) < 0.0:
			nrm = -nrm
		var turn := nrm.y + 0.7 * nrm.dot(along)  # (cut even out of the sun: each facet its own depth of the colour)
		var shade := col.lightened(clampf(turn, 0.0, 1.0) * 0.75).darkened(clampf(-turn, 0.0, 1.0) * 0.8)
		var from := buf.c.size()
		buf.quad(rim[i], rim[j], table[j], table[i], nrm, shade)
		if lit:  # (more of it comes through where the stone is deeper: toward the middle)
			for k in range(from, buf.c.size()):
				var deep := (buf.v[k] - centre).dot(out) > (RIM + TABLE) * 0.5
				buf.c[k] = behind(buf.c[k], 0.45 if deep else 0.1)
	var heart := centre + Vector3(0, middle, 0) + out * TABLE
	for i in 8:
		_facet(buf, heart, table[i], table[(i + 1) % 8], out, col, lit)


## `col` as a stone's: the same hue, nearly pure.
static func pure(col: Color) -> Color:
	return Color.from_hsv(col.h, maxf(col.s, 0.92), col.v, col.a)


## The pool of light under a crystal tree standing at `at`: on at night (DayNight), and only near the camera.
static func pool(at: Vector3, col: Color) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 3.4, 0)
	light.light_color = pure(col)
	light.light_energy = 0.8
	light.omni_range = POOL_REACH
	light.distance_fade_enabled = true
	light.distance_fade_begin = POOL_SEEN
	light.distance_fade_length = 15.0
	light.visible = false
	light.add_to_group("night_lights")
	return light


## A tree's crown of cut crystal: one of the Solids, each face lit from inside.
static func crown(buf: CityBuilder.Buf, name: String, at: Vector3, radius: float, col: Color) -> void:
	for f in Solids.faces(name):
		var heart := Vector3.ZERO
		for p: Vector3 in f:
			heart += p / f.size()
		var nrm := heart.normalized()
		var shade := pure(col).darkened(0.25 + 0.3 * maxf(-nrm.y, 0.0) - 0.2 * maxf(nrm.y, 0.0))
		for i in f.size():
			_facet(buf, at + heart * radius, at + f[i] * radius, at + f[(i + 1) % f.size()] * radius, nrm, shade, true)


# A triangle of a stone from its `heart` out to an edge: lit from behind, the heart is bright and the edge deep.
static func _facet(buf: CityBuilder.Buf, heart: Vector3, a: Vector3, b: Vector3, nrm: Vector3, col: Color, lit: bool) -> void:
	var from := buf.c.size()
	buf.tri(heart, a, b, nrm, behind(col, 0.12) if lit else col)
	if lit:
		buf.c[from] = behind(col.lightened(0.15), 0.85)  # (Buf.tri keeps the first corner first)
