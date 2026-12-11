## VIEW. The Hauptbahnhof's entrance hall (StationHall), from photographs: a dark tiled floor, stone walls, a ribbed dark
## vault, the great half-round window in its coffered arch with a clock, three doorways at the far end into the concourse
## (StationConcourseView, which builds on this class's drawing tools), and down both sides a row of shopfronts (coffee stands
## and book shops), an arched poster over each and clusters of narrow windows high up. A departures board and banners hang in
## it. The shops are dressing: nobody keeps them and they sell nothing.
class_name StationHallView
extends Node3D

const SPRING := 13.0          # where the vault begins
const LUNETTE_Y := 4.4        # the foot of the poster over a shop...
const LUNETTE_R := 2.3        # ...and its radius
const POSTERS: Array[Color] = [Color(0.36, 0.60, 0.80), Color(0.82, 0.78, 0.68), Color(0.16, 0.52, 0.50), Color(0.78, 0.46, 0.24)]
const POSTER_WORDS: Array[String] = ["Zoo Frankfurt", "Apfelwein", "Ab ans Meer", "Messe 2026"]
const FRONT := -0.1           # the inside of the front wall
const WINDOW_Y := 13.6        # the great window, as outside (StationFrontView)
const WINDOW_R := 11.0
const STEP := 0.5

const OCHRE := Color(0.54, 0.43, 0.27)
const OCHRE_DARK := Color(0.34, 0.27, 0.18)
const TRIM := Color(0.72, 0.61, 0.42)
const VAULT := Color(0.13, 0.17, 0.16)
const FLOOR := Color(0.12, 0.12, 0.14)
const JOINT := Color(0.24, 0.24, 0.26)
const SKY := Color(0.46, 0.56, 0.70)
const NIGHT_PANE := Color(0.02, 0.03, 0.07)
const FRAME := Color(0.26, 0.24, 0.22)
const WOOD := Color(0.42, 0.28, 0.17)
const STEEL := Color(0.70, 0.72, 0.74)
const CUP := Color(0.95, 0.93, 0.88)
const BOARD := Color(0.07, 0.08, 0.12)
const COFFEE := Color(0.20, 0.34, 0.28)
const BOOKS := Color(0.42, 0.18, 0.20)
const BAKERY := Color(0.62, 0.34, 0.14)
const LOAF := Color(0.80, 0.58, 0.30)
const SPINES: Array[Color] = [Color(0.70, 0.22, 0.18), Color(0.20, 0.34, 0.56), Color(0.86, 0.72, 0.30), Color(0.24, 0.48, 0.32),
	Color(0.88, 0.84, 0.74), Color(0.46, 0.24, 0.50)]
## The shops by side (left of the way in, then right), from the doors back: [kind, sign].
const SHOPS: Array = [
	[["coffee", "KAFFEE ECK"], ["books", "BUCHLADEN"], ["coffee", "BREZEL & KAFFEE"], ["books", "ANTIQUARIAT"]],
	[["books", "REISEBÜCHER"], ["coffee", "ESPRESSO"], ["books", "BÜCHERWURM"], ["coffee", "TEESTUBE"]],
]

var _base := 0.0
var _solid := CityBuilder.Buf.new()    # walls and counters: walked into
var _soft := CityBuilder.Buf.new()     # everything else
var _glow := CityBuilder.Buf.new()     # the windows' daylight
var _dice := RandomNumberGenerator.new()


func setup() -> StationHallView:
	name = "StationHall"
	_base = Ground.at(StoryPlaces.STATION_ENTRANCE).y
	_dice.seed = 6  # (the same books on the same shelves every time)
	_build()
	_assemble()
	return self


# What this room is made of (the concourse overrides it).
func _build() -> void:
	_tiles(StationHall.HALF, 0.4, -StationHall.DEPTH)
	_side_walls()
	_front_wall()
	_far_wall()
	_vault()
	for side in 2:
		for k in StationHall.HALL_BAYS.size():
			var shop := {"side": -1.0 if side == 0 else 1.0, "o": StationHall.HALL_BAYS[k]}
			shop.wall = shop.side * StationHall.HALF
			_shop(shop, SHOPS[side][k][0], SHOPS[side][k][1])
	_departures()
	_banners()
	_lamps()


func _at(a: float, y: float, o: float) -> Vector3:
	var p := StationHall.point(a, o)
	return Vector3(p.x, _base + y, p.y)


# The way, in the world, from one local point to another.
func _way(a: float, y: float, o: float) -> Vector3:
	return (_at(a, y, o) - _at(0.0, 0.0, 0.0)).normalized()


# A box: `a0`..`a1` along, `y0`..`y1` up, `o0`..`o1` out, all six sides.
func _box(buf: CityBuilder.Buf, a0: float, a1: float, y0: float, y1: float, o0: float, o1: float, col: Color) -> void:
	var c := func(a: float, y: float, o: float) -> Vector3: return _at(a, y, o)
	buf.quad(c.call(a0, y0, o1), c.call(a1, y0, o1), c.call(a1, y1, o1), c.call(a0, y1, o1), _way(0, 0, 1), col)
	buf.quad(c.call(a0, y0, o0), c.call(a1, y0, o0), c.call(a1, y1, o0), c.call(a0, y1, o0), _way(0, 0, -1), col)
	buf.quad(c.call(a0, y0, o0), c.call(a0, y0, o1), c.call(a0, y1, o1), c.call(a0, y1, o0), _way(-1, 0, 0), col.darkened(0.08))
	buf.quad(c.call(a1, y0, o0), c.call(a1, y0, o1), c.call(a1, y1, o1), c.call(a1, y1, o0), _way(1, 0, 0), col.darkened(0.08))
	buf.quad(c.call(a0, y1, o0), c.call(a1, y1, o0), c.call(a1, y1, o1), c.call(a0, y1, o1), Vector3.UP, col.lightened(0.05))
	buf.quad(c.call(a0, y0, o0), c.call(a1, y0, o0), c.call(a1, y0, o1), c.call(a0, y0, o1), Vector3.DOWN, col.darkened(0.2))


# Dark floor tiles from `o0` to `o1`, `half` either side.
func _tiles(half: float, o0: float, o1: float) -> void:
	_soft.quad(_at(-half, 0.03, o0), _at(half, 0.03, o0), _at(half, 0.03, o1), _at(-half, 0.03, o1), Vector3.UP, FLOOR)
	var a := -half + 1.5
	while a < half - 0.5:
		_soft.quad(_at(a, 0.035, o0), _at(a + 0.04, 0.035, o0), _at(a + 0.04, 0.035, o1), _at(a, 0.035, o1), Vector3.UP, JOINT)
		a += 1.5
	var o := o0 - 1.5
	while o > o1 + 0.5:
		_soft.quad(_at(-half, 0.035, o), _at(half, 0.035, o), _at(half, 0.035, o - 0.04), _at(-half, 0.035, o - 0.04), Vector3.UP, JOINT)
		o -= 1.5


func _side_walls() -> void:
	var back := -StationHall.DEPTH
	for side in [-1.0, 1.0]:
		var a: float = side * StationHall.HALF
		var in_ := _way(-side, 0, 0)
		_solid.quad(_at(a, 0.0, FRONT), _at(a, 0.0, back), _at(a, SPRING, back), _at(a, SPRING, FRONT), in_, OCHRE)
		for band in [[0.0, 1.1, OCHRE_DARK], [7.4, 8.0, TRIM], [SPRING - 0.7, SPRING, TRIM]]:
			_box(_soft, a - side * 0.2, a, band[0], band[1], back, FRONT, band[2])
		for k in StationHall.HALL_BAYS.size():
			var o := StationHall.HALL_BAYS[k]
			_lunette(side, o, (k + (0 if side < 0.0 else 2)) % POSTERS.size())
			_box(_soft, a - side * 0.06, a, 8.4, 12.1, o - 2.3, o + 2.3, FRAME)  # three narrow windows, close together
			for x in [-1.45, 0.0, 1.45]:
				_arch_on_side(_glow, side, 0.08, o + x, 0.5, 8.7, 11.2, SKY.darkened(0.2))
			_box(_soft, a - side * 0.35, a, 8.0, SPRING - 0.7, o - 3.2, o - 2.8, TRIM.darkened(0.2))


# A round-headed shape on the side wall on `side`, `proud` of it: `half` wide either side of `o`, from `low`, its arch
# springing at `spring`.
func _arch_on_side(buf: CityBuilder.Buf, side: float, proud: float, o: float, half: float, low: float, spring: float, col: Color,
		wall := StationHall.HALF) -> void:
	var a := side * (wall - proud)
	var in_ := _way(-side, 0, 0)
	buf.quad(_at(a, low, o - half), _at(a, low, o + half), _at(a, spring, o + half), _at(a, spring, o - half), in_, col)
	for k in 10:
		var one := PI * k / 10.0
		var two := PI * (k + 1) / 10.0
		buf.tri(_at(a, spring, o), _at(a, spring + sin(one) * half, o + cos(one) * half), _at(a, spring + sin(two) * half, o + cos(two) * half), in_, col)


# The half-round poster over a shop, in a stone frame.
func _lunette(side: float, o: float, which: int, wall := StationHall.HALF) -> void:
	_arch_on_side(_soft, side, 0.05, o, LUNETTE_R + 0.4, LUNETTE_Y, LUNETTE_Y + 0.5, TRIM, wall)
	_arch_on_side(_soft, side, 0.09, o, LUNETTE_R, LUNETTE_Y + 0.2, LUNETTE_Y + 0.6, POSTERS[which], wall)
	_text(POSTER_WORDS[which], side * (wall - 0.12), LUNETTE_Y + 1.4, o, _way(-side, 0, 0), 0.0048,
		Color(0.12, 0.12, 0.14) if POSTERS[which].v > 0.7 else Color.WHITE)


# Words on a flat thing facing `faces`.
func _text(words: String, a: float, y: float, o: float, faces: Vector3, size: float, col := Color.WHITE) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = 96
	label.pixel_size = size
	label.outline_size = 0
	label.modulate = col
	label.double_sided = false
	label.position = _at(a, y, o)
	label.rotation.y = atan2(faces.x, faces.z)
	add_child(label)


# The front wall's inside: the three doorways through it, and the great window over them.
func _front_wall() -> void:
	var half := StationHall.HALF
	var in_ := _way(0, 0, -1)
	var a := -half
	while a < half - 0.01:
		var b := minf(a + STEP * 0.5, half)
		_solid.quad(_at(a, _door_top(a, (a + b) * 0.5), FRONT), _at(b, _door_top(b, (a + b) * 0.5), FRONT), _at(b, SPRING, FRONT), _at(a, SPRING, FRONT), in_, OCHRE)
		a = b
	for c in StationHall.DOORS:  # the fanlights' daylight
		var x := -StationHall.DOOR_HALF
		while x < StationHall.DOOR_HALF - 0.01:
			var y := minf(x + STEP, StationHall.DOOR_HALF)
			_glow.quad(_at(c + x, 3.65, FRONT + 0.05), _at(c + y, 3.65, FRONT + 0.05), _at(c + y, _door_arch(y), FRONT + 0.05), _at(c + x, _door_arch(x), FRONT + 0.05), in_, SKY)
			x = y
	_box(_soft, -half, half, SPRING - 0.4, WINDOW_Y, FRONT - 0.6, FRONT, TRIM)
	var x := -WINDOW_R
	while x < WINDOW_R - 0.01:
		var y := minf(x + STEP, WINDOW_R)
		_glow.quad(_at(x, WINDOW_Y, FRONT), _at(y, WINDOW_Y, FRONT), _at(y, _window_arch(y), FRONT), _at(x, _window_arch(x), FRONT), in_, SKY)
		x = y
	var rib := -9.9
	while rib <= 9.91:
		var heavy := absf(absf(rib) - 3.3) < 0.1 or absf(absf(rib) - 6.6) < 0.1
		var w := 0.25 if heavy else 0.06
		_box(_soft, rib - w, rib + w, WINDOW_Y, _window_arch(rib), FRONT - (0.4 if heavy else 0.1), FRONT, OCHRE_DARK if heavy else FRAME)
		rib += 1.1
	var level := WINDOW_Y + 2.2
	while level < WINDOW_Y + WINDOW_R - 0.5:
		var wide := sqrt(maxf(WINDOW_R * WINDOW_R - (level - WINDOW_Y) * (level - WINDOW_Y), 0.0))
		_box(_soft, -wide, wide, level, level + 0.12, FRONT - 0.1, FRONT, FRAME)
		level += 2.2
	for k in 36:  # the coffered stone round the window, out to the vault
		var one := PI * k / 36.0
		var two := PI * (k + 1) / 36.0
		var p := func(r: float, angle: float, o: float) -> Vector3: return _at(cos(angle) * r, WINDOW_Y + sin(angle) * r, o)
		_soft.quad(p.call(WINDOW_R, one, FRONT - 0.05), p.call(half, one, FRONT - 0.05), p.call(half, two, FRONT - 0.05), p.call(WINDOW_R, two, FRONT - 0.05), in_, TRIM.lightened(0.15))
		var mid := (one + two) * 0.5  # (a coffer sunk in each)
		var at := Vector2(cos(mid), sin(mid)) * (WINDOW_R + half) * 0.5
		_box(_soft, at.x - 0.3, at.x + 0.3, WINDOW_Y + at.y - 0.3, WINDOW_Y + at.y + 0.3, FRONT - 0.12, FRONT - 0.06, OCHRE_DARK)
	_clock(WINDOW_Y + 1.7, FRONT - 0.5)


func _door_arch(x: float) -> float:
	return 6.0 + sqrt(maxf(StationHall.DOOR_HALF * StationHall.DOOR_HALF - x * x, 0.0))


func _door_top(a: float, inside: float) -> float:
	for c in StationHall.DOORS:
		if absf(inside - c) < StationHall.DOOR_HALF:
			return _door_arch(clampf(a - c, -StationHall.DOOR_HALF, StationHall.DOOR_HALF))
	return 0.0


func _window_arch(x: float) -> float:
	return WINDOW_Y + sqrt(maxf(WINDOW_R * WINDOW_R - x * x, 0.0))


# A clock facing into the hall, its middle `y` up and its face at `o`.
func _clock(y: float, o: float) -> void:
	_box(_soft, -1.5, 1.5, y - 1.5, y + 1.5, o, o + 0.4, WOOD)
	for k in 20:
		var a := TAU * k / 20.0
		var b := TAU * (k + 1) / 20.0
		_soft.tri(_at(0.0, y, o - 0.02), _at(cos(a) * 1.2, y + sin(a) * 1.2, o - 0.02), _at(cos(b) * 1.2, y + sin(b) * 1.2, o - 0.02), _way(0, 0, -1), CUP)
	_box(_soft, -0.05, 0.05, y, y + 0.9, o - 0.08, o - 0.03, FRAME)
	_box(_soft, -0.65, 0.0, y - 0.06, y + 0.06, o - 0.08, o - 0.03, FRAME)


# The far end, toward the concourse: three doorways like the front's, and an arch of glass over them.
func _far_wall() -> void:
	var half := StationHall.HALF
	var o := -StationHall.DEPTH
	var in_ := _way(0, 0, 1)
	var a := -half
	while a < half - 0.01:
		var b := minf(a + STEP * 0.5, half)
		_solid.quad(_at(a, _door_top(a, (a + b) * 0.5), o), _at(b, _door_top(b, (a + b) * 0.5), o), _at(b, SPRING, o), _at(a, SPRING, o), in_, OCHRE)
		a = b
	_box(_soft, -half, half, SPRING - 4.5, SPRING - 4.0, o, o + 0.4, TRIM)
	_glow.quad(_at(-half + 1.2, SPRING - 4.0, o + 0.04), _at(half - 1.2, SPRING - 4.0, o + 0.04), _at(half - 1.2, SPRING, o + 0.04), _at(-half + 1.2, SPRING, o + 0.04), in_, SKY.darkened(0.1))
	for k in 36:
		var one := PI * k / 36.0
		var two := PI * (k + 1) / 36.0
		_glow.tri(_at(0.0, SPRING, o + 0.04), _at(cos(one) * (half - 1.2), SPRING + sin(one) * (half - 1.2), o + 0.04), _at(cos(two) * (half - 1.2), SPRING + sin(two) * (half - 1.2), o + 0.04), in_, SKY.darkened(0.1))
		_soft.quad(_at(cos(one) * (half - 1.2), SPRING + sin(one) * (half - 1.2), o), _at(cos(one) * half, SPRING + sin(one) * half, o),
			_at(cos(two) * half, SPRING + sin(two) * half, o), _at(cos(two) * (half - 1.2), SPRING + sin(two) * (half - 1.2), o), in_, TRIM)
	var rib := -9.0
	while rib <= 9.01:
		_box(_soft, rib - 0.08, rib + 0.08, SPRING - 4.0, SPRING + sqrt(maxf((half - 1.2) * (half - 1.2) - rib * rib, 0.0)), o, o + 0.12, FRAME)
		rib += 2.25


func _vault() -> void:
	var half := StationHall.HALF
	var back := -StationHall.DEPTH
	for k in 24:
		var one := PI * k / 24.0
		var two := PI * (k + 1) / 24.0
		var down := _way(-cos((one + two) * 0.5), -sin((one + two) * 0.5), 0)
		var p := func(angle: float, r: float, o: float) -> Vector3: return _at(cos(angle) * r, SPRING + sin(angle) * r, o)
		_soft.quad(p.call(one, half, FRONT), p.call(two, half, FRONT), p.call(two, half, back), p.call(one, half, back), down, VAULT.lightened(0.06 if k % 2 == 0 else 0.0))
		for o in StationHall.HALL_BAYS:  # a great rib over each pilaster
			var at: float = o - 3.0
			_soft.quad(p.call(one, half - 0.35, at + 0.45), p.call(two, half - 0.35, at + 0.45), p.call(two, half - 0.35, at - 0.45), p.call(one, half - 0.35, at - 0.45), down, OCHRE_DARK)
			_soft.quad(p.call(one, half - 0.38, at + 0.1), p.call(two, half - 0.38, at + 0.1), p.call(two, half - 0.38, at - 0.1), p.call(one, half - 0.38, at - 0.1), down, TRIM)


# A shop against the wall on `side` (-1 or 1), its middle `o` back: a counter, shelves behind it, a sign over.
func _shop(shop: Dictionary, kind: String, sign: String) -> void:
	var side: float = shop.side
	var o: float = shop.o
	var wall: float = shop.wall
	var BAY_HALF := StationHall.BAY_HALF
	var from := func(d: float) -> float: return wall - side * d  # (`d` metres out from the wall)
	var span := func(buf: CityBuilder.Buf, d0: float, d1: float, y0: float, y1: float, o0: float, o1: float, col: Color) -> void:
		_box(buf, minf(from.call(d0), from.call(d1)), maxf(from.call(d0), from.call(d1)), y0, y1, o0, o1, col)
	var colour := COFFEE if kind == "coffee" else (BOOKS if kind == "books" else BAKERY)
	span.call(_solid, 2.0, 2.7, 0.0, 1.05, o - BAY_HALF + 0.3, o + BAY_HALF - 0.3, WOOD)
	span.call(_soft, 1.9, 2.85, 1.05, 1.15, o - BAY_HALF + 0.2, o + BAY_HALF - 0.2, TRIM)
	for end in [-BAY_HALF, BAY_HALF - 0.15]:
		span.call(_solid, 0.0, 2.8, 0.0, 3.2, o + end, o + end + 0.15, colour.darkened(0.15))
	span.call(_soft, 0.0, 3.0, 3.2, 4.2, o - BAY_HALF, o + BAY_HALF, colour)
	for shelf in [0.9, 1.65, 2.4]:
		span.call(_soft, 0.2, 0.6, shelf, shelf + 0.07, o - BAY_HALF + 0.2, o + BAY_HALF - 0.2, WOOD.darkened(0.2))
		var at := o - BAY_HALF + 0.35
		while at < o + BAY_HALF - 0.4:
			if kind == "books":
				var thick := _dice.randf_range(0.07, 0.18)
				span.call(_soft, 0.25, 0.55, shelf + 0.07, shelf + 0.07 + _dice.randf_range(0.38, 0.6), at, at + thick, SPINES[_dice.randi() % SPINES.size()])
				at += thick + 0.02
			elif kind == "bakery":  # loaves
				var wide := _dice.randf_range(0.3, 0.5)
				span.call(_soft, 0.25, 0.55, shelf + 0.07, shelf + 0.07 + _dice.randf_range(0.16, 0.26), at, at + wide, LOAF.darkened(_dice.randf_range(0.0, 0.25)))
				at += wide + 0.06
			else:
				span.call(_soft, 0.3, 0.48, shelf + 0.07, shelf + 0.27, at, at + 0.18, CUP if shelf < 2.0 else WOOD.lightened(0.2))
				at += 0.42
	if kind == "coffee":
		span.call(_soft, 2.1, 2.65, 1.15, 1.75, o - 1.5, o - 0.6, STEEL)
		span.call(_soft, 2.2, 2.55, 1.75, 1.9, o - 1.35, o - 0.75, FRAME)
		for k in 4:
			span.call(_soft, 2.3, 2.5, 1.15, 1.35, o + 0.2 + k * 0.35, o + 0.4 + k * 0.35, CUP)
	elif kind == "bakery":
		for k in 4:  # trays of rolls and pretzels on the counter
			span.call(_soft, 2.1, 2.6, 1.15, 1.2, o - 1.8 + k * 0.9, o - 1.0 + k * 0.9, STEEL)
			for n in 3:
				span.call(_soft, 2.2 + n * 0.1, 2.35 + n * 0.1, 1.2, 1.32, o - 1.7 + k * 0.9 + n * 0.22, o - 1.5 + k * 0.9 + n * 0.22, LOAF)
	else:
		for k in 5:
			var stack := _dice.randi_range(2, 5)
			for n in stack:
				span.call(_soft, 2.1, 2.6, 1.15 + n * 0.08, 1.22 + n * 0.08, o - 1.7 + k * 0.75, o - 1.25 + k * 0.75, SPINES[_dice.randi() % SPINES.size()])
	var label := Label3D.new()
	label.text = sign
	label.font_size = 96
	label.pixel_size = 0.0055
	label.outline_size = 12
	label.outline_modulate = colour.darkened(0.4)
	label.position = _at(from.call(3.04), 3.7, o)
	var faces := _way(-side, 0, 0)
	label.rotation.y = atan2(faces.x, faces.z)
	add_child(label)


# Banners hung down from the vault, to one side and the other, read from either side.
func _banners() -> void:
	for banner in [[-6.5, -7.0, Color(0.10, 0.18, 0.34), "HOTEL\nAM MAIN"], [6.5, -9.0, Color(0.12, 0.46, 0.46), "WILLKOMMEN\nIN FRANKFURT"]]:
		var a: float = banner[0]
		var o: float = banner[1]
		_box(_soft, a - 1.8, a + 1.8, 8.6, 12.8, o - 0.08, o, banner[2])
		_box(_soft, a - 0.03, a + 0.03, 12.8, SPRING + 9.0, o - 0.06, o - 0.02, FRAME)
		_text(banner[3], a, 10.7, o + 0.03, _way(0, 0, 1), 0.0038)
		_text(banner[3], a, 10.7, o - 0.11, _way(0, 0, -1), 0.0038)


# A departures board hung over the middle of the floor, read from either side.
func _departures() -> void:
	var o := -16.0
	_box(_soft, -2.6, 2.6, 6.0, 8.1, o - 0.2, o, BOARD)
	for a in [-2.2, 2.2]:
		_box(_soft, a - 0.04, a + 0.04, 8.1, SPRING + 10.0, o - 0.12, o - 0.08, FRAME)
	for face in [[1.0, o + 0.03], [-1.0, o - 0.23]]:
		var label := Label3D.new()
		label.text = "ABFAHRT\n06:52   Köln          ausgefallen\n07:04   München    ausgefallen\n07:18   Berlin         ausgefallen"
		label.font_size = 72
		label.pixel_size = 0.0043
		label.outline_size = 6
		label.modulate = Color(1.0, 0.82, 0.35)
		label.double_sided = false
		label.position = _at(0.0, 7.05, face[1])
		var out := _way(0, 0, face[0])
		label.rotation.y = atan2(out.x, out.z)
		add_child(label)


func _lamps() -> void:
	for spot in [[0.0, 9.0, -6.0, 20.0], [0.0, 9.0, -21.0, 20.0], [-7.0, 3.0, -8.0, 8.0], [7.0, 3.0, -8.0, 8.0], [-7.0, 3.0, -20.0, 8.0], [7.0, 3.0, -20.0, 8.0]]:
		var lamp := OmniLight3D.new()
		lamp.position = _at(spot[0], spot[1], spot[2])
		lamp.light_color = CityBuilder.LIT
		lamp.light_energy = 0.9
		lamp.omni_range = spot[3]
		add_child(lamp)


func _assemble() -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_solid.faces())
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	for part in [["Walls", _solid, Watercolor.scenery()], ["Fittings", _soft, Watercolor.surface()], ["Daylight", _glow, Watercolor.glowing()]]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = (part[1] as CityBuilder.Buf).to_mesh()
		mi.material_override = part[2]
		if part[0] == "Daylight":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_to_group("day_lights")
			var dark := StandardMaterial3D.new()  # (the same panes after dark)
			dark.albedo_color = NIGHT_PANE
			dark.cull_mode = BaseMaterial3D.CULL_DISABLED
			var night := MeshInstance3D.new()
			night.name = "Night"
			night.mesh = mi.mesh
			night.material_override = dark
			night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			night.visible = false
			night.add_to_group("night_lights")
			add_child(night)
		add_child(mi)
