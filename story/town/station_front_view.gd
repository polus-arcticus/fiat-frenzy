## VIEW. The front of the Hauptbahnhof. The map has the station as one building drawn from its parts (the arched halls and a
## few blocks), and none of them is its front: that is drawn here. The wings stand on the building's own outline (what the
## halls don't cover), two tall storeys with round-headed windows; at the middle (StoryPlaces.STATION_ENTRANCE) is the main
## entrance, from photographs: three arched doors, the great half-round window with its clock over them, a tower either side
## and the figure with a globe on top, the hall's roof running back behind. Litter bins by the doors are for the look alone.
## The doors stand open on the entrance hall (StationHall, drawn by StationHallView).
class_name StationFrontView
extends Node3D

const VAULT_FROM := 10.0   # a part rising this much is one of the halls' roofs: the front is what they leave
const WING_H := 14.0
const WING_FLOOR := 7.0    # the cornice between a wing's two storeys
const BAY := 4.8           # a wing's window, and the pier to the next
const NARROW := 3.2        # a stretch of the outline shorter than this has no window
const OUT_FACE := 1.4      # the portal's face stands this far out from the outline...
const GLAZED := 0.05       # ...and its glass this far, back inside the arches
const HALF := 12.5         # half the width of the portal between its towers
const TOWER := 5.5         # a tower's width...
const TOWER_OUT := 3.8     # ...how far it stands out...
const TOWER_H := 22.0      # ...and up
const DOOR_SPRING := 6.0   # where a door's arch begins
const CORNICE := 13.0      # the ledge over the doors
const WINDOW_Y := 13.6     # the middle of the great window's half circle...
const WINDOW_R := 11.0     # ...its radius...
const ARCH_R := 13.5       # ...and the stone arch's round it
const STEP := 0.5          # metres between the points a curve is drawn through

const STONE := Color(0.74, 0.62, 0.46)
const TRIM := Color(0.84, 0.74, 0.57)
const SHADOW := Color(0.58, 0.47, 0.36)
const SLATE := Color(0.27, 0.28, 0.34)
const LEAD := Color(0.55, 0.58, 0.60)
const GLASS := Color(0.04, 0.20, 0.62, 0.8)  # sapphire, a little light behind it (Jewels)
const FRAME := Color(0.46, 0.47, 0.48)
const BRONZE := Color(0.36, 0.52, 0.44)
const BIN := Color(0.20, 0.22, 0.25)

var _middle := Vector2.ZERO
var _along := Vector2.ZERO
var _out := Vector2.ZERO
var _base := 0.0
var _stone := CityBuilder.Buf.new()
var _glass := CityBuilder.Buf.new()
var _lit := CityBuilder.Buf.new()


## `district`: the story's map. Draws nothing if it has no such building.
func setup(district: Dictionary) -> StationFrontView:
	name = "StationFront"
	_middle = StoryPlaces.STATION_ENTRANCE
	_out = StoryPlaces.STATION_FACES.normalized()
	_along = Vector2(-_out.y, _out.x)
	_base = Ground.at(_middle).y
	var found: Array = district.buildings.filter(func(b): return int(b.id) == StationHall.BUILDING)
	if found.is_empty():
		return self
	for piece in front_pieces(found[0]):
		_wing(piece)
	_portal()
	_hall_roof()
	_bins()
	_assemble()
	return self


## What of the station's outline its halls' roofs leave: the front, in one piece or a few.
static func front_pieces(building: Dictionary) -> Array:
	var pieces: Array = [MapSites.pts(building.poly)]
	for part in building.get("parts", []):
		if float(part.get("rise", 0.0)) < VAULT_FROM:
			continue
		var left: Array = []
		for p in pieces:
			left.append_array(Geometry2D.clip_polygons(p, MapSites.pts(part.poly)).filter(func(q): return not Geometry2D.is_polygon_clockwise(q)))
		pieces = left
	return pieces


# A point `a` metres along the front from the entrance's middle, `y` up and `o` out from the outline.
func _at(a: float, y: float, o: float) -> Vector3:
	var p := _middle + _along * a + _out * o
	return Vector3(p.x, _base + y, p.y)


func _facing() -> Vector3:
	return Vector3(_out.x, 0.0, _out.y)


# A flat four-sided piece of the front, `o` out: from `a0` to `a1`, its bottom and top at each end.
func _face(buf: CityBuilder.Buf, a0: float, a1: float, low0: float, low1: float, high0: float, high1: float, o: float, col: Color) -> void:
	buf.quad(_at(a0, low0, o), _at(a1, low1, o), _at(a1, high1, o), _at(a0, high0, o), _facing(), col)


# A block of stone: `a0`..`a1` along, `y0`..`y1` up, `o0`..`o1` out (its front, sides and top).
func _block(a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, col: Color) -> void:
	var side := Vector3(_along.x, 0.0, _along.y)
	_face(_stone, a0, a1, y0, y0, y1, y1, o1, col)
	_stone.quad(_at(a0, y0, o0), _at(a0, y0, o1), _at(a0, y1, o1), _at(a0, y1, o0), -side, col.darkened(0.08))
	_stone.quad(_at(a1, y0, o0), _at(a1, y0, o1), _at(a1, y1, o1), _at(a1, y1, o0), side, col.darkened(0.08))
	_stone.quad(_at(a0, y1, o0), _at(a1, y1, o0), _at(a1, y1, o1), _at(a0, y1, o1), Vector3.UP, col.lightened(0.05))
	_stone.quad(_at(a0, y0, o0), _at(a1, y0, o0), _at(a1, y0, o1), _at(a0, y0, o1), Vector3.DOWN, col.darkened(0.2))


# One stretch of the outline's wall for each of its edges (but the portal's own), windows along the long ones, and a flat roof.
func _wing(pts: PackedVector2Array) -> void:
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		var mid := (p + q) * 0.5 - _middle
		if absf(mid.dot(_along)) < HALF + TOWER and absf(mid.dot(_out)) < TOWER_OUT + 2.0:
			continue
		var d := (q - p).normalized()
		var out := Vector2(d.y, -d.x) * turn
		var nrm := Vector3(out.x, 0.0, out.y)
		var length := p.distance_to(q)
		var on := func(u: float, y: float, proud: float) -> Vector3:
			var s := p + d * u + out * proud
			return Vector3(s.x, _base + y, s.y)
		_stone.quad(on.call(0.0, 0.0, 0.0), on.call(length, 0.0, 0.0), on.call(length, WING_H, 0.0), on.call(0.0, WING_H, 0.0), nrm, STONE)
		for band in [[0.0, 1.0, SHADOW], [WING_FLOOR, WING_FLOOR + 0.45, TRIM], [WING_H - 0.8, WING_H, TRIM]]:
			_stone.quad(on.call(0.0, band[0], 0.12), on.call(length, band[0], 0.12), on.call(length, band[1], 0.12), on.call(0.0, band[1], 0.12), nrm, band[2])
		var bays := maxi(int(length / BAY), 1 if length >= NARROW else 0)
		for k in bays:
			var c := length * (k + 0.5) / bays
			var half := minf(1.8, length / bays * 0.5 - 0.6)
			_arched(on, nrm, c, half, 1.0, 4.4, 0.08)
			_arched(on, nrm, c, half * 0.8, 8.2, 10.6, 0.08)
	var hall := StationHall.rect(-StationHall.HALF - 0.2, StationHall.HALF + 0.2, -StationHall.DEPTH - 0.2, 6.0)  # (no flat roof over it)
	for roof in Geometry2D.clip_polygons(pts, hall).filter(func(p): return not Geometry2D.is_polygon_clockwise(p)):
		var tris := Geometry2D.triangulate_polygon(roof)
		for t in range(0, tris.size(), 3):
			var v: Array = [0, 1, 2].map(func(k): return Vector3(roof[tris[t + k]].x, _base + WING_H, roof[tris[t + k]].y))
			_stone.tri(v[0], v[1], v[2], Vector3.UP, SLATE)


# A round-headed window of a wing: glass `half` wide either side of `c`, from `low`, its arch springing at `spring`, in a
# frame of lighter stone.
func _arched(on: Callable, nrm: Vector3, c: float, half: float, low: float, spring: float, proud: float) -> void:
	for ring in [[half + 0.35, TRIM, proud, _stone], [half, GLASS, proud + 0.03, _glass]]:
		var r: float = ring[0]
		var buf: CityBuilder.Buf = ring[3]
		buf.quad(on.call(c - r, low, ring[2]), on.call(c + r, low, ring[2]), on.call(c + r, spring, ring[2]), on.call(c - r, spring, ring[2]), nrm, ring[1])
		for k in 8:
			var a := PI * k / 8.0
			var b := PI * (k + 1) / 8.0
			buf.tri(on.call(c, spring, ring[2]), on.call(c + cos(a) * r, spring + sin(a) * r, ring[2]), on.call(c + cos(b) * r, spring + sin(b) * r, ring[2]), nrm, ring[1])
	_ring(on, c, spring, half, half + 0.4, 0.0, 0.5, TRIM)
	for side in [-1.0, 1.0]:
		var near: float = c + side * half
		var far: float = c + side * (half + 0.4)
		_stud(on, nrm, minf(near, far), maxf(near, far), low, spring, 0.5, TRIM)
	_stud(on, nrm, c - half - 0.55, c + half + 0.55, low - 0.35, low, 0.65, TRIM)


# A round arch's stonework standing proud: its face from radius `inner` to `outer` about (`c`, `spring`), `front` out, with the
# underside back to `back` and the top back to the wall. `on` gives the point (along, up, out).
func _ring(on: Callable, c: float, spring: float, inner: float, outer: float, back: float, front: float, col: Color) -> void:
	var nrm: Vector3 = (on.call(c, spring, 1.0) - on.call(c, spring, 0.0)).normalized()
	for k in 12:
		var a := PI * k / 12.0
		var b := PI * (k + 1) / 12.0
		var at := func(r: float, angle: float, o: float) -> Vector3: return on.call(c + cos(angle) * r, spring + sin(angle) * r, o)
		var up: Vector3 = (at.call(1.0, (a + b) * 0.5, 0.0) - on.call(c, spring, 0.0)).normalized()
		_stone.quad(at.call(inner, a, front), at.call(outer, a, front), at.call(outer, b, front), at.call(inner, b, front), nrm, col)
		_stone.quad(at.call(inner, a, back), at.call(inner, b, back), at.call(inner, b, front), at.call(inner, a, front), -up, col.darkened(0.3))
		_stone.quad(at.call(outer, a, 0.0), at.call(outer, b, 0.0), at.call(outer, b, front), at.call(outer, a, front), up, col)


# A flat-faced piece of stone standing `deep` off a wing's wall, with its sides (`on`: along the wall, up, out).
func _stud(on: Callable, nrm: Vector3, u0: float, u1: float, y0: float, y1: float, deep: float, col: Color) -> void:
	var along: Vector3 = (on.call(1.0, 0.0, 0.0) - on.call(0.0, 0.0, 0.0)).normalized()
	_stone.quad(on.call(u0, y0, deep), on.call(u1, y0, deep), on.call(u1, y1, deep), on.call(u0, y1, deep), nrm, col)
	_stone.quad(on.call(u0, y1, 0.0), on.call(u1, y1, 0.0), on.call(u1, y1, deep), on.call(u0, y1, deep), Vector3.UP, col)
	_stone.quad(on.call(u0, y0, 0.0), on.call(u1, y0, 0.0), on.call(u1, y0, deep), on.call(u0, y0, deep), Vector3.DOWN, col.darkened(0.3))
	_stone.quad(on.call(u0, y0, 0.0), on.call(u0, y0, deep), on.call(u0, y1, deep), on.call(u0, y1, 0.0), -along, col.darkened(0.15))
	_stone.quad(on.call(u1, y0, 0.0), on.call(u1, y0, deep), on.call(u1, y1, deep), on.call(u1, y1, 0.0), along, col.darkened(0.15))


func _portal() -> void:
	_lower_storey()
	_great_window()
	_great_arch()
	_towers()
	_clock()
	_statue()


# The wall with the three doors in it, each filled with glass doors set a little back, and the ledge over them.
func _lower_storey() -> void:
	var a := -HALF
	while a < HALF - 0.01:
		var b := minf(a + STEP * 0.5, HALF)
		_face(_stone, a, b, _door_top(a, (a + b) * 0.5), _door_top(b, (a + b) * 0.5), CORNICE, CORNICE, OUT_FACE, STONE)
		a = b
	var wide := StationHall.DOOR_HALF
	for c in StationHall.DOORS:  # open below, a glazed fanlight over
		var x := -wide
		while x < wide - 0.01:
			var y := minf(x + STEP, wide)
			_face(_glass, c + x, c + y, 3.65, 3.65, _arch_y(x, DOOR_SPRING, wide), _arch_y(y, DOOR_SPRING, wide), GLAZED, GLASS)
			x = y
		for rib in [-0.95, 0.95]:
			_block(c + rib - 0.07, c + rib + 0.07, 3.65, _arch_y(rib, DOOR_SPRING, wide), 0.0, 0.15, FRAME)
		_block(c - wide, c + wide, 3.4, 3.65, -0.1, 0.18, FRAME)
		for side in [-1.0, 1.0]:  # the doors themselves, swung back into the hall
			var jamb: float = c + side * (wide - 0.08)
			_block(jamb - 0.06, jamb + 0.06, 0.0, 3.4, -2.3, -0.1, FRAME.darkened(0.2))
		var on := func(u: float, y: float, o: float) -> Vector3: return _at(u, y, o)
		_ring(on, c, DOOR_SPRING, wide, wide + 0.45, GLAZED, OUT_FACE + 0.18, SHADOW.lightened(0.12))
		_ring(on, c, DOOR_SPRING, wide + 0.45, wide + 0.85, OUT_FACE, OUT_FACE + 0.42, TRIM)
		for side in [-1.0, 1.0]:  # (the reveal's sides, below where the arch begins)
			var edge: float = c + side * wide
			var inward: Vector3 = Vector3(_along.x, 0.0, _along.y) * -float(side)
			_stone.quad(_at(edge, 0.0, GLAZED), _at(edge, 0.0, OUT_FACE), _at(edge, DOOR_SPRING, OUT_FACE), _at(edge, DOOR_SPRING, GLAZED), inward, SHADOW)
	for pier in [-12.0, -4.0, 4.0, 12.0]:  # rusticated: bands of stone standing out
		var y := 0.0
		while y < 9.5:
			_block(pier - 0.85, pier + 0.85, y, y + 0.7, OUT_FACE, OUT_FACE + 0.35, SHADOW if y == 0.0 else STONE.lightened(0.04))
			y += 0.95
		_block(pier - 1.0, pier + 1.0, 9.5, 10.1, OUT_FACE, OUT_FACE + 0.55, TRIM)
	_block(-HALF, HALF, CORNICE - 0.9, CORNICE - 0.5, OUT_FACE, OUT_FACE + 0.5, TRIM)
	_block(-HALF, HALF, CORNICE, WINDOW_Y, OUT_FACE, OUT_FACE + 0.9, TRIM)


# How high the wall begins at `a` along: over a door (the one `inside` falls in) its arch, else the ground.
func _door_top(a: float, inside: float) -> float:
	for c in StationHall.DOORS:
		if absf(inside - c) < StationHall.DOOR_HALF:
			return _arch_y(clampf(a - c, -StationHall.DOOR_HALF, StationHall.DOOR_HALF), DOOR_SPRING, StationHall.DOOR_HALF)
	return 0.0


# The height of a round arch of radius `r` springing at `spring`, `x` from its middle.
func _arch_y(x: float, spring: float, r: float) -> float:
	return spring + sqrt(maxf(r * r - x * x, 0.0))


func _great_window() -> void:
	var x := -WINDOW_R
	while x < WINDOW_R - 0.01:
		var y := minf(x + STEP, WINDOW_R)
		var h0 := _arch_y(x, WINDOW_Y, WINDOW_R)
		var h1 := _arch_y(y, WINDOW_Y, WINDOW_R)
		_face(_glass, x, y, WINDOW_Y, WINDOW_Y, h0, h1, GLAZED, GLASS)
		_face(_lit, x, y, WINDOW_Y, WINDOW_Y, h0, h1, GLAZED + 0.03, CityBuilder.LIT.darkened(0.15))
		x = y
	var rib := -9.9
	while rib <= 9.91:
		var heavy := absf(absf(rib) - 3.3) < 0.1 or absf(absf(rib) - 6.6) < 0.1
		var w := 0.32 if heavy else 0.07
		_block(rib - w, rib + w, WINDOW_Y, _arch_y(rib, WINDOW_Y, WINDOW_R), GLAZED, GLAZED + (0.55 if heavy else 0.12), TRIM if heavy else FRAME)
		rib += 1.1
	var level := WINDOW_Y + 2.2
	while level < WINDOW_Y + WINDOW_R - 0.5:
		var half := sqrt(maxf(WINDOW_R * WINDOW_R - (level - WINDOW_Y) * (level - WINDOW_Y), 0.0))
		_block(-half, half, level, level + 0.12, GLAZED, GLAZED + 0.1, FRAME)
		level += 2.2


# The stone arch round the window, in three steps, with a row of small blocks round its outer edge.
func _great_arch() -> void:
	var rings: Array = [[WINDOW_R, WINDOW_R + 0.6, 0.7, SHADOW], [WINDOW_R + 0.6, ARCH_R - 0.6, 0.9, STONE], [ARCH_R - 0.6, ARCH_R, 1.5, TRIM]]
	var centre := func(r: float, angle: float, o: float) -> Vector3: return _at(cos(angle) * r, WINDOW_Y + sin(angle) * r, o)
	for ring in rings:
		var o: float = OUT_FACE + ring[2]
		for k in 40:
			var a := PI * k / 40.0
			var b := PI * (k + 1) / 40.0
			_stone.quad(centre.call(ring[0], a, o), centre.call(ring[1], a, o), centre.call(ring[1], b, o), centre.call(ring[0], b, o), _facing(), ring[3])
			var up := (_at(cos(a), sin(a), 0.0) - _at(0.0, 0.0, 0.0)).normalized()
			_stone.quad(centre.call(ring[1], a, OUT_FACE - 0.5), centre.call(ring[1], b, OUT_FACE - 0.5), centre.call(ring[1], b, o), centre.call(ring[1], a, o), up, ring[3].darkened(0.1))
			_stone.quad(centre.call(ring[0], a, GLAZED), centre.call(ring[0], b, GLAZED), centre.call(ring[0], b, o), centre.call(ring[0], a, o), -up, ring[3].darkened(0.25))
	for k in range(1, 28):
		var angle := PI * k / 28.0
		var at := Vector2(cos(angle), sin(angle)) * (ARCH_R - 0.3)
		_block(at.x - 0.22, at.x + 0.22, WINDOW_Y + at.y - 0.22, WINDOW_Y + at.y + 0.22, OUT_FACE + 1.5, OUT_FACE + 1.75, SHADOW)
	_block(-0.9, 0.9, WINDOW_Y + WINDOW_R - 0.4, WINDOW_Y + ARCH_R + 0.4, GLAZED, OUT_FACE + 1.9, TRIM)  # the keystone


func _towers() -> void:
	for side in [-1.0, 1.0]:
		var near: float = side * HALF
		var far: float = side * (HALF + TOWER)
		var a0 := minf(near, far)
		var a1 := maxf(near, far)
		_block(a0, a1, 0.0, TOWER_H, -1.0, TOWER_OUT, STONE)
		var y := 0.0
		while y < 10.0:
			_block(a0 - 0.15, a1 + 0.15, y, y + 0.55, -1.0, TOWER_OUT + 0.15, SHADOW if y == 0.0 else STONE.lightened(0.05))
			y += 0.95
		for ledge in [CORNICE, 18.0, TOWER_H - 0.6]:
			_block(a0 - 0.4, a1 + 0.4, ledge, ledge + 0.6, -1.2, TOWER_OUT + 0.4, TRIM)
		var middle := (a0 + a1) * 0.5
		_face(_glass, middle - 0.8, middle + 0.8, 14.5, 14.5, 17.3, 17.3, TOWER_OUT + 0.02, GLASS)
		_block(middle - 1.8, middle + 1.8, TOWER_H, TOWER_H + 1.6, -0.4, TOWER_OUT - 0.6, STONE)
		var top := _at(middle, TOWER_H + 1.6, (TOWER_OUT - 1.0) * 0.5)
		Look.blob(self, Vector3(3.6, 3.8, 3.6), top, SLATE)
		Look.box(self, Vector3(0.3, 1.6, 0.3), top + Vector3(0, 2.4, 0), TRIM)


func _clock() -> void:
	var y := WINDOW_Y + 3.0
	_block(-3.2, 3.2, WINDOW_Y, WINDOW_Y + 1.1, GLAZED, OUT_FACE + 0.8, TRIM)
	_block(-1.7, 1.7, WINDOW_Y + 1.1, y + 1.6, GLAZED, OUT_FACE + 0.75, STONE)
	_block(-1.1, 1.1, y + 1.6, y + 2.2, GLAZED, OUT_FACE + 0.8, TRIM)
	for k in 20:
		var a := TAU * k / 20.0
		var b := TAU * (k + 1) / 20.0
		_stone.tri(_at(0.0, y, OUT_FACE + 0.82), _at(cos(a) * 1.25, y + sin(a) * 1.25, OUT_FACE + 0.82), _at(cos(b) * 1.25, y + sin(b) * 1.25, OUT_FACE + 0.82), _facing(), Color(0.95, 0.94, 0.88))
	_block(-0.06, 0.06, y, y + 0.95, OUT_FACE + 0.82, OUT_FACE + 0.9, BIN)
	_block(0.0, 0.7, y - 0.07, y + 0.07, OUT_FACE + 0.82, OUT_FACE + 0.9, BIN)
	var sign := Label3D.new()
	sign.text = "HAUPTBAHNHOF"
	sign.font_size = 160
	sign.pixel_size = 0.009
	sign.outline_size = 24
	sign.outline_modulate = SLATE
	sign.position = _at(0.0, WINDOW_Y + 7.0, OUT_FACE + 0.75)
	sign.rotation.y = atan2(_out.x, _out.y)
	add_child(sign)


# The figure on the top of the arch, bent under a globe.
func _statue() -> void:
	var y := WINDOW_Y + ARCH_R + 0.4
	_block(-1.6, 1.6, y - 0.3, y + 0.9, -0.4, OUT_FACE + 1.4, STONE)
	for leg in [-0.5, 0.5]:
		_block(leg - 0.25, leg + 0.25, y + 0.9, y + 2.2, 0.4, 0.9, BRONZE)
	_block(-0.75, 0.75, y + 2.1, y + 3.3, 0.2, 1.1, BRONZE)
	for arm in [-1.0, 1.0]:
		_block(arm - 0.18, arm + 0.18, y + 2.8, y + 4.0, 0.4, 0.8, BRONZE)
	Look.blob(self, Vector3(3.0, 3.0, 3.0), _at(0.0, y + 5.0, 0.6), BRONZE.lightened(0.1))


# The entrance hall's roof, running back from the great arch, closed at its far end.
func _hall_roof() -> void:
	var back := -30.0
	var r := HALF
	for k in 20:
		var a := PI * k / 20.0
		var b := PI * (k + 1) / 20.0
		var up := (_at(cos((a + b) * 0.5), sin((a + b) * 0.5), 0.0) - _at(0.0, 0.0, 0.0)).normalized()
		var p := Vector2(cos(a) * r, WINDOW_Y + sin(a) * r)
		var q := Vector2(cos(b) * r, WINDOW_Y + sin(b) * r)
		_stone.quad(_at(p.x, p.y, OUT_FACE - 0.4), _at(q.x, q.y, OUT_FACE - 0.4), _at(q.x, q.y, back), _at(p.x, p.y, back), up, LEAD)
		_stone.tri(_at(0.0, WINDOW_Y, back), _at(p.x, p.y, back), _at(q.x, q.y, back), -_facing(), STONE)


func _bins() -> void:
	for pier in [-12.0, -4.0, 4.0, 12.0]:
		for x in [-0.45, 0.45]:
			var a: float = pier + x
			_block(a - 0.33, a + 0.33, 0.0, 1.05, OUT_FACE + 0.5, OUT_FACE + 1.15, BIN if x < 0.0 else BRONZE.darkened(0.2))
			_block(a - 0.37, a + 0.37, 1.05, 1.18, OUT_FACE + 0.46, OUT_FACE + 1.19, FRAME)


func _assemble() -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	var shape := ConcavePolygonShape3D.new()
	var faces := _stone.faces()
	faces.append_array(_glass.faces())
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	for part in [["Stone", _stone, Watercolor.scenery()], ["Glass", _glass, Jewels.material()], ["Lit", _lit, Watercolor.glowing()]]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = (part[1] as CityBuilder.Buf).to_mesh()
		mi.material_override = part[2]
		if part[0] == "Lit":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			mi.add_to_group("night_lights")
		add_child(mi)
	for c in StationHall.DOORS:
		var lamp := OmniLight3D.new()
		lamp.position = _at(c, 5.0, OUT_FACE + 2.0)
		lamp.light_color = CityBuilder.LIT
		lamp.light_energy = 1.2
		lamp.omni_range = 11.0
		lamp.visible = false
		lamp.add_to_group("night_lights")
		add_child(lamp)
