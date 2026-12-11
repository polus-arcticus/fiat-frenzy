## VIEW. Draws the shopfronts, awnings, crates and cafés MapFrontages places, into one mesh, and what of them is solid (to be
## stood on, jumped to and run into) into another. A shop is a dozen triangles, a table with its chairs about eighty.
class_name FrontageBuilder
extends RefCounted

const ACCENTS: Array[Color] = [  # one to a front: its awnings, door and sign
	Color(0.88, 0.22, 0.28), Color(0.10, 0.55, 0.56), Color(0.97, 0.66, 0.14), Color(0.45, 0.24, 0.66), Color(0.14, 0.40, 0.80),
]
const FRAME := Color(0.96, 0.91, 0.80)
const PANE := Color(0.12, 0.22, 0.40)
const WOOD := Color(0.62, 0.40, 0.22)
const IRON := Color(0.14, 0.12, 0.20)
const OFF := 0.06  # proud of the wall
const LEAVES: Array[Color] = [  # a street's trees, all one of these (MapAvenues.COLOURS)
	Color(0.96, 0.50, 0.64), Color(0.98, 0.70, 0.16), Color(0.14, 0.60, 0.46), Color(0.38, 0.68, 0.24), Color(0.92, 0.36, 0.20),
]
const BARK := Color(0.30, 0.20, 0.24)
const TRUNK_H := 3.6
const VARIANTS := 7  # different heads a street's trees come in


## A front is not cut to a tile: it is its building's, drawn whole with it.
static func build(drape: Drape, seen: CityBuilder.Buf, lit: CityBuilder.Buf, solid: CityBuilder.Buf, fronts: Array) -> void:
	for f in fronts:
		var level := NAN if drape.flat else drape.height(f.a + f.dir * float(f.length) * 0.5, "surface")
		for buf in [seen, lit, solid]:
			buf.level = level
		_shops(seen, lit, solid, f)
		for c in MapFrontages.crates(f):
			var h: float = float(f.base) + float(c.top)
			_box(seen, c.at, f.dir, MapFrontages.CRATE * 0.5, MapFrontages.CRATE * 0.5, 0.0, h, WOOD.darkened(0.12 if c.top > MapFrontages.CRATE else 0.0))
			_box(seen, c.at, f.dir, MapFrontages.CRATE * 0.5 + 0.02, MapFrontages.CRATE * 0.5 + 0.02, h - 0.1, h, WOOD.lightened(0.25))
			_box(solid, c.at, f.dir, MapFrontages.CRATE * 0.5, MapFrontages.CRATE * 0.5, 0.0, h, WOOD)
		_cafe(seen, solid, f)
	for buf in [seen, lit, solid]:
		buf.level = NAN


static func _shops(seen: CityBuilder.Buf, lit: CityBuilder.Buf, solid: CityBuilder.Buf, f: Dictionary) -> void:
	var accent: Color = ACCENTS[int(f.accent) % ACCENTS.size()]
	var base: float = f.base
	var bays := MapFrontages.bays(f)
	for i in bays.size():
		var s: Vector2 = bays[i]
		var door := s.x + 1.2
		_panel(seen, f, s.x + 0.1, s.y - 0.1, 0.0, base + 2.5, OFF * 0.5, FRAME)
		_panel(seen, f, s.x + 0.25, door - 0.1, 0.0, base + 2.2, OFF, accent.darkened(0.35))
		_panel(seen, f, door + 0.1, s.y - 0.3, base + 0.55, base + 2.35, OFF, PANE)
		_panel(lit, f, door + 0.2, s.y - 0.4, base + 0.65, base + 2.25, OFF + 0.01, CityBuilder.LIT)
		_panel(seen, f, s.x + 0.2, s.y - 0.2, base + 3.15, base + 3.75, OFF * 2.0, accent.darkened(0.15))  # the sign board
		_panel(seen, f, s.x + 0.6, s.y - 0.6, base + 3.37, base + 3.53, OFF * 2.5, FRAME)
		# the awning: its top, the same from below, and a hanging edge
		var back_a := _at(f, s.x, 0.0, base + MapFrontages.AWNING_HIGH)
		var back_b := _at(f, s.y, 0.0, base + MapFrontages.AWNING_HIGH)
		var front_a := _at(f, s.x, MapFrontages.AWNING_OUT, base + MapFrontages.AWNING_LOW)
		var front_b := _at(f, s.y, MapFrontages.AWNING_OUT, base + MapFrontages.AWNING_LOW)
		var up := Vector3(f.out.x * 0.27, 0.96, f.out.y * 0.27)
		seen.quad(back_a, back_b, front_b, front_a, up, accent)
		seen.quad(back_a, back_b, front_b, front_a, -up, accent.darkened(0.3))
		_panel(seen, f, s.x, s.y, base + MapFrontages.AWNING_LOW - 0.22, base + MapFrontages.AWNING_LOW, MapFrontages.AWNING_OUT, accent.lightened(0.12))
		solid.quad(back_a, back_b, front_b, front_a, up, accent)


static func _cafe(seen: CityBuilder.Buf, solid: CityBuilder.Buf, f: Dictionary) -> void:
	var base: float = f.base
	var accent: Color = ACCENTS[(int(f.accent) + 2) % ACCENTS.size()]
	for r in MapFrontages.rails(f):
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var mid := (a + b) * 0.5
		var half := a.distance_to(b) * 0.5
		var top := base + MapFrontages.RAIL_TOP
		if f.terrace:  # a low plank fence with a pale ledge on it
			_box(seen, mid, f.dir, half, 0.14, 0.0, top - 0.09, WOOD.darkened(0.3))
			_box(seen, mid, f.dir, half, 0.17, top - 0.09, top, FRAME)
			_box(solid, mid, f.dir, half, 0.16, 0.0, top, FRAME)
			continue
		_box(seen, mid, f.dir, half, 0.06, top - 0.09, top, FRAME)
		for end in [a + f.dir * 0.05, b - f.dir * 0.05, mid]:
			_box(seen, end, f.dir, 0.04, 0.04, 0.0, top - 0.09, IRON)
		_box(solid, mid, f.dir, half, 0.07, 0.0, top, FRAME)
	for t: Vector2 in MapFrontages.tables(f):
		var top := base + MapFrontages.TABLE_TOP
		_box(seen, t, f.dir, 0.4, 0.4, top - 0.06, top, accent.lightened(0.35))
		_box(seen, t, f.dir, 0.05, 0.05, 0.0, top - 0.06, IRON)
		_box(solid, t, f.dir, 0.4, 0.4, 0.0, top, accent)
		if f.terrace:
			_umbrella(seen, solid, f, t, ACCENTS[int(f.accent) % ACCENTS.size()])
		for side in [-1.0, 1.0]:
			var seat: Vector2 = t + f.dir * side * 0.68
			_box(seen, seat, f.dir, 0.2, 0.2, base + 0.4, base + 0.47, accent)
			_box(seen, seat + f.dir * side * 0.18, f.dir, 0.03, 0.2, base + 0.47, base + 0.95, accent)
			_box(seen, seat, f.dir, 0.04, 0.04, 0.0, base + 0.4, IRON)


# A big square umbrella over a table: a low pyramid on a pole, with a level top to land on.
static func _umbrella(seen: CityBuilder.Buf, solid: CityBuilder.Buf, f: Dictionary, at: Vector2, col: Color) -> void:
	var half := MapFrontages.UMBRELLA
	var edge: float = float(f.base) + MapFrontages.UMBRELLA_TOP - 0.12
	var peak := Vector3(at.x, edge + 0.42, at.y)
	var rim: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(func(c):
		var p: Vector2 = at + (f.dir * c.x + f.out * c.y) * half
		return Vector3(p.x, edge, p.y))
	for i in 4:
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 4]
		var nrm := (b - a).cross(peak - a).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		seen.tri(a, b, peak, nrm, col)
		seen.tri(a, b, peak, -nrm, col.darkened(0.35))
	_box(seen, at, f.dir, 0.035, 0.035, float(f.base) + MapFrontages.TABLE_TOP, edge + 0.4, IRON)
	var lift := Vector3(0, 0.12, 0)
	solid.quad(rim[0] + lift, rim[1] + lift, rim[2] + lift, rim[3] + lift, Vector3.UP, col)


## Which of the VARIANTS of head the tree standing at `at` has: the same each time.
static func variant_at(at: Vector3) -> int:
	return absi(hash(Vector3i(roundi(at.x * 2.0), 7, roundi(at.z * 2.0)))) % VARIANTS


## The three solids (Solids.NAMES) of a variant's head, the big one first: each its own pick (the big one takes each in turn,
## so every solid is seen as often).
static func shapes(variant: int) -> Array:
	var count := Solids.NAMES.size()
	return [Solids.NAMES[variant % count], Solids.NAMES[absi(hash(Vector2i(variant, 1))) % count], Solids.NAMES[absi(hash(Vector2i(variant, 2))) % count]]


## One street tree at the origin, of the colour: a trunk and a head of three solids, one big and two smaller, evened out in
## bulk (DressingBuilder.CROWN_RADIUS).
static func tree(colour: int, variant: int, crystal := false) -> CityBuilder.Buf:
	var b := CityBuilder.Buf.new()
	var leaf: Color = LEAVES[colour % LEAVES.size()]
	_box(b, Vector2.ZERO, Vector2.RIGHT, 0.15, 0.15, 0.0, TRUNK_H, BARK)
	var head: Callable = Jewels.crown if crystal else Solids.add
	var solids := shapes(variant)
	var lumps := [[Vector3(0.0, 4.9, 0.0), 1.65, leaf], [Vector3(0.9, 4.0, 0.4), 1.05, leaf.darkened(0.12)],
		[Vector3(-0.85, 4.3, -0.5), 1.0, leaf.lightened(0.12)]]
	for k in lumps.size():
		var bulk: float = float(DressingBuilder.CROWN_RADIUS[solids[k]]) / float(DressingBuilder.CROWN_RADIUS.icosahedron)
		head.call(b, solids[k], lumps[k][0], float(lumps[k][1]) * bulk, lumps[k][2])
	return b


## Stands the rows (MapAvenues): where each tree goes, by colour, and its trunk solid.
static func plant(drape: Drape, solid: CityBuilder.Buf, trees: Array, kerbs: Kerbs) -> Dictionary:
	var out := {}  # colour -> [Transform3D]
	for t in trees:
		var at: Vector2 = t.at
		var y := kerbs.height_at(at) if drape.flat else drape.height(at, "surface") + kerbs.height_at(at)
		var dice := absi(hash(at.snappedf(0.5)))
		var size := 0.9 + float(dice % 100) / 400.0
		out.get_or_add(int(t.colour), []).append(Transform3D(Basis(Vector3.UP, float(dice % 628) / 100.0).scaled(Vector3(size, size, size)), Vector3(at.x, y, at.y)))
		solid.level = y
		_box(solid, at, Vector2.RIGHT, 0.16, 0.16, 0.0, TRUNK_H * 0.8, BARK)
	solid.level = NAN
	return out


# A point `along` the front, `deep` out from its wall, `y` up.
static func _at(f: Dictionary, along: float, deep: float, y: float) -> Vector3:
	var p: Vector2 = f.a + f.dir * along + f.out * deep
	return Vector3(p.x, y, p.y)


# A flat upright piece facing the street.
static func _panel(buf: CityBuilder.Buf, f: Dictionary, from: float, to: float, y0: float, y1: float, deep: float, col: Color) -> void:
	if to - from < 0.1:
		return
	buf.quad(_at(f, from, deep, y0), _at(f, to, deep, y0), _at(f, to, deep, y1), _at(f, from, deep, y1), Vector3(f.out.x, 0.0, f.out.y), col)


# A box standing along `dir`, without a bottom.
static func _box(buf: CityBuilder.Buf, at: Vector2, dir: Vector2, half_along: float, half_deep: float, y0: float, y1: float, col: Color) -> void:
	var across := dir.orthogonal()
	var corners := [at - dir * half_along - across * half_deep, at + dir * half_along - across * half_deep,
		at + dir * half_along + across * half_deep, at - dir * half_along + across * half_deep]
	var low: Array = corners.map(func(p): return Vector3(p.x, y0, p.y))
	var high: Array = corners.map(func(p): return Vector3(p.x, y1, p.y))
	var faces := [-across, dir, across, -dir]
	for i in 4:
		var j := (i + 1) % 4
		buf.quad(low[i], low[j], high[j], high[i], Vector3(faces[i].x, 0.0, faces[i].y), col)
	buf.quad(high[0], high[1], high[2], high[3], Vector3.UP, col)
