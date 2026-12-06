## VIEW. The Hauptbahnhof's concourse (StationHall), from photographs: the wide room across the heads of the platforms, past the
## hall's three doorways. A glass and steel barrel roof on iron ribs, steel columns, shops down both sides (the same bays as
## the hall's: this is where the stalls will move to), two kiosks open all round with vents on their flat roofs, the round
## information desk in the way, hanging signs, and at the far end the gates to the platforms (shut for now). Dressing: nobody
## keeps the shops and they sell nothing. Builds on StationHallView's drawing tools.
class_name StationConcourseView
extends StationHallView

const O0 := -StationHall.DEPTH     # the hall's far wall, where it begins...
const O1 := StationHall.CONC_TO    # ...and the gates, where it ends
const WALL_TOP := 12.0             # the walls, then the glass begins (and the roof's springing)
const CROWN := 19.0                # the roof's highest point
const GATES: Array[float] = [-12.0, 0.0, 12.0]
const GATE_HALF := 3.6
const GATE_SPRING := 5.5
const GLASS_PANEL := Color(0.50, 0.62, 0.70)
const GLASS_TOP := Color(0.38, 0.50, 0.54)
const IRON := Color(0.24, 0.27, 0.32)
const WHITE := Color(0.90, 0.90, 0.88)
const BLUE := Color(0.10, 0.22, 0.52)
const GREEN := Color(0.10, 0.52, 0.28)
const SLATE := Color(0.20, 0.21, 0.24)
const FLOORS := 1.6               # the column's bands are this far apart
## The shops by side, as the hall's: [kind, sign].
const SHOPS_C: Array = [
	[["bakery", "BROTZEIT"], ["books", "BAHNHOFSBUCH"], ["coffee", "KAFFEEHAUS"], ["bakery", "BREZELBÄCKER"]],
	[["coffee", "LATTE LUNA"], ["bakery", "STOLLENECK"], ["books", "LESEZEICHEN"], ["coffee", "TEEHAUS"]],
]
const ISLAND_SHOPS: Array = [["coffee", "KAFFEE-INSEL"], ["bakery", "BROT & ZEIT"]]


# How high the roof is over `o`: a half-ellipse across the concourse from wall top to crown.
func _roof_y(o: float) -> float:
	var mid := (O0 + O1) * 0.5
	var t := (o - mid) / ((O0 - O1) * 0.5)
	return WALL_TOP + (CROWN - WALL_TOP) * sqrt(maxf(1.0 - t * t, 0.0))


func _build() -> void:
	name = "StationConcourse"
	_tiles(StationHall.CONC_HALF, O0, O1)
	_side_walls_c()
	_hall_end()
	_gates()
	_roof()
	for side in 2:
		for k in StationHall.CONC_BAYS.size():
			var shop := {"side": -1.0 if side == 0 else 1.0, "o": StationHall.CONC_BAYS[k]}
			shop.wall = shop.side * StationHall.CONC_HALF
			_shop(shop, SHOPS_C[side][k][0], SHOPS_C[side][k][1])
	for k in StationHall.ISLANDS.size():
		_island(StationHall.ISLANDS[k], ISLAND_SHOPS[k][0], ISLAND_SHOPS[k][1])
	_desk()
	for column in StationHall.COLUMNS:
		_column(column)
	_hangers()
	_lights()


func _side_walls_c() -> void:
	var half := StationHall.CONC_HALF
	for side in [-1.0, 1.0]:
		var a: float = side * half
		var in_ := _way(-side, 0, 0)
		_solid.quad(_at(a, 0.0, O0), _at(a, 0.0, O1), _at(a, WALL_TOP, O1), _at(a, WALL_TOP, O0), in_, OCHRE)
		for band in [[0.0, 1.1, OCHRE_DARK], [WALL_TOP - 0.7, WALL_TOP, TRIM]]:
			_box(_soft, a - side * 0.2, a, band[0], band[1], O1, O0, band[2])
		for k in StationHall.CONC_BAYS.size():
			var o := StationHall.CONC_BAYS[k]
			_lunette(side, o, (k + (1 if side < 0.0 else 3)) % POSTERS.size(), half)
			_box(_soft, a - side * 0.06, a, 8.0, 11.2, o - 2.3, o + 2.3, FRAME)  # three narrow windows, close together
			for x in [-1.45, 0.0, 1.45]:
				_arch_on_side(_glow, side, 0.08, o + x, 0.5, 8.3, 10.4, SKY.darkened(0.2), half)
			_box(_soft, a - side * 0.35, a, 4.2, WALL_TOP - 0.7, o - 3.4, o - 3.1, TRIM.darkened(0.2))
		var o := O0  # the glazed gable above, to the roof's curve
		while o > O1 + 0.01:
			var next := maxf(o - 1.5, O1)
			_glow.quad(_at(a, WALL_TOP, o), _at(a, WALL_TOP, next), _at(a, _roof_y(next), next), _at(a, _roof_y(o), o), in_, SKY)
			_box(_soft, a - side * 0.1, a, WALL_TOP, _roof_y(next), next - 0.05, next + 0.05, FRAME)
			o = next


# The wall at the hall's end, seen from this side: the three doorways through it.
func _hall_end() -> void:
	var half := StationHall.CONC_HALF
	var in_ := _way(0, 0, -1)
	var a := -half
	while a < half - 0.01:
		var b := minf(a + STEP * 0.5, half)
		_solid.quad(_at(a, _door_top(a, (a + b) * 0.5), O0), _at(b, _door_top(b, (a + b) * 0.5), O0), _at(b, WALL_TOP, O0), _at(a, WALL_TOP, O0), in_, OCHRE)
		a = b
	_box(_soft, -half, half, 0.0, 1.1, O0 - 0.2, O0, OCHRE_DARK)
	_box(_soft, -half, half, WALL_TOP - 0.7, WALL_TOP, O0 - 0.2, O0, TRIM)
	# a great board of departures over the middle doorway, with the day's trains
	_box(_soft, -8.0, 8.0, 9.2, 11.4, O0 - 0.2, O0 - 0.02, BOARD)
	_text("ABFAHRT                                          GLEIS\n06:52   Köln Hbf                                  14    ausgefallen\n07:04   München Hbf                                 9    ausgefallen\n07:18   Berlin Ostbahnhof                         12    ausgefallen",
		0.0, 10.3, O0 - 0.24, in_, 0.0052, Color(1.0, 0.82, 0.35))


func _gate_arch(x: float) -> float:
	return GATE_SPRING + sqrt(maxf(GATE_HALF * GATE_HALF - x * x, 0.0))


func _gate_top(a: float, inside: float) -> float:
	for g in GATES:
		if absf(inside - g) < GATE_HALF:
			return _gate_arch(clampf(a - g, -GATE_HALF, GATE_HALF))
	return 0.0


# The far end: three arched gates to the platforms, shut (glass), a blue board over each, a board of trains between.
func _gates() -> void:
	var half := StationHall.CONC_HALF
	var in_ := _way(0, 0, 1)
	var a := -half
	while a < half - 0.01:
		var b := minf(a + STEP * 0.5, half)
		var mid := (a + b) * 0.5
		_solid.quad(_at(a, _gate_top(a, mid), O1), _at(b, _gate_top(b, mid), O1), _at(b, WALL_TOP, O1), _at(a, WALL_TOP, O1), in_, OCHRE)
		if _gate_top(a, mid) > 0.0:  # (the glass, as hard to walk through as the wall)
			_solid.quad(_at(a, 0.0, O1 + 0.05), _at(b, 0.0, O1 + 0.05), _at(b, _gate_top(b, mid), O1 + 0.05), _at(a, _gate_top(a, mid), O1 + 0.05), in_, GLASS_PANEL)
		a = b
	var numbers := ["11 - 12", "13 - 14", "15 - 16"]
	for k in GATES.size():
		var g := GATES[k]
		for rib in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			_box(_soft, g + rib - 0.06, g + rib + 0.06, 0.0, _gate_arch(rib), O1 + 0.05, O1 + 0.2, FRAME)
		_box(_soft, g - GATE_HALF, g + GATE_HALF, 3.1, 3.3, O1 + 0.05, O1 + 0.22, FRAME)
		_box(_soft, g - 2.4, g + 2.4, 9.7, 11.3, O1, O1 + 0.12, BLUE)
		_text("GLEIS " + numbers[k], g, 10.5, O1 + 0.14, in_, 0.0065)
	_box(_soft, -half, half, 0.0, 1.1, O1, O1 + 0.2, OCHRE_DARK)
	_box(_soft, -half, half, WALL_TOP - 0.7, WALL_TOP, O1, O1 + 0.2, TRIM)
	for g in [-6.0, 6.0]:  # what each platform has next
		_box(_soft, g - 1.7, g + 1.7, 3.6, 6.4, O1, O1 + 0.12, BOARD)
		_text("GLEIS %d\n07:12  Hanau\n07:31  Fulda\nausgefallen" % (12 if g < 0.0 else 14), g, 5.0, O1 + 0.14, in_, 0.0042, Color(1.0, 0.82, 0.35))


# The glass and steel roof: panes all across, iron ribs and a web under each, purlins across them. Glass on top too.
func _roof() -> void:
	var half := StationHall.CONC_HALF
	var steps := 16
	for k in steps:
		var o0 := O0 + (O1 - O0) * k / steps
		var o1 := O0 + (O1 - O0) * (k + 1) / steps
		var y0 := _roof_y(o0)
		var y1 := _roof_y(o1)
		_glow.quad(_at(-half, y0, o0), _at(half, y0, o0), _at(half, y1, o1), _at(-half, y1, o1), Vector3.DOWN, SKY)
		_soft.quad(_at(-half, y0 + 0.15, o0), _at(half, y0 + 0.15, o0), _at(half, y1 + 0.15, o1), _at(-half, y1 + 0.15, o1), Vector3.UP, GLASS_TOP)
		var rib := -half
		while rib <= half + 0.01:
			_soft.quad(_at(rib - 0.25, y0 - 0.02, o0), _at(rib + 0.25, y0 - 0.02, o0), _at(rib + 0.25, y1 - 0.02, o1), _at(rib - 0.25, y1 - 0.02, o1), Vector3.DOWN, IRON)
			_soft.quad(_at(rib - 0.25, y0 - 0.9, o0), _at(rib - 0.25, y0 - 0.02, o0), _at(rib - 0.25, y1 - 0.02, o1), _at(rib - 0.25, y1 - 0.9, o1), _way(-1, 0, 0), IRON.lightened(0.1))
			_soft.quad(_at(rib + 0.25, y0 - 0.9, o0), _at(rib + 0.25, y0 - 0.02, o0), _at(rib + 0.25, y1 - 0.02, o1), _at(rib + 0.25, y1 - 0.9, o1), _way(1, 0, 0), IRON.lightened(0.1))
			rib += half * 0.25
		if k % 4 == 0 and k > 0:
			_box(_soft, -half, half, y0 - 0.35, y0 - 0.02, o0 - 0.12, o0 + 0.12, IRON)


# A steel column to the roof: four corner posts and bands round it.
func _column(at: Vector2) -> void:
	var top := _roof_y(at.y) - 0.5
	var h := StationHall.COLUMN_HALF
	_box(_solid, at.x - h, at.x + h, 0.0, top, at.y - h, at.y + h, IRON.lightened(0.05))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c: Vector2 = at + corner * h
		_box(_soft, c.x - 0.06, c.x + 0.06, 0.0, top, c.y - 0.06, c.y + 0.06, IRON.darkened(0.3))
	var y := FLOORS
	while y < top - 0.5:
		_box(_soft, at.x - h - 0.06, at.x + h + 0.06, y, y + 0.1, at.y - h - 0.06, at.y + h + 0.06, IRON.darkened(0.15))
		y += FLOORS
	_box(_soft, at.x - h - 0.2, at.x + h + 0.2, 0.0, 0.5, at.y - h - 0.2, at.y + h + 0.2, OCHRE_DARK)


# A kiosk with open counters all round, a flat roof with vents on it, its name on a band round the top.
func _island(at: Vector2, kind: String, sign: String) -> void:
	var hx := StationHall.ISLAND_HALF.x
	var hy := StationHall.ISLAND_HALF.y
	var colour := COFFEE if kind == "coffee" else BAKERY
	_box(_solid, at.x - hx, at.x + hx, 0.0, 1.1, at.y - hy, at.y + hy, WOOD)
	_box(_soft, at.x - hx - 0.1, at.x + hx + 0.1, 1.1, 1.2, at.y - hy - 0.1, at.y + hy + 0.1, TRIM)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c: Vector2 = at + Vector2(corner.x * (hx - 0.1), corner.y * (hy - 0.1))
		_box(_solid, c.x - 0.1, c.x + 0.1, 1.1, 3.0, c.y - 0.1, c.y + 0.1, FRAME)
	_box(_soft, at.x - hx - 0.1, at.x + hx + 0.1, 3.0, 3.9, at.y - hy - 0.1, at.y + hy + 0.1, colour)
	_box(_soft, at.x - 1.9, at.x - 0.3, 3.9, 4.8, at.y - 0.8, at.y + 0.8, SLATE)  # the vents
	_box(_soft, at.x + 0.3, at.x + 1.9, 3.9, 4.8, at.y - 0.8, at.y + 0.8, SLATE)
	for k in 7:  # the goods, along the counter
		var x := at.x - hx + 0.6 + k * 0.95
		for side in [-1.0, 1.0]:
			if kind == "coffee":
				_box(_soft, x, x + 0.18, 1.2, 1.42, at.y + side * (hy - 0.5) - 0.09, at.y + side * (hy - 0.5) + 0.09, CUP)
			else:
				_box(_soft, x, x + 0.5, 1.2, 1.38, at.y + side * (hy - 0.5) - 0.2, at.y + side * (hy - 0.5) + 0.2, LOAF)
	_box(_soft, at.x - 1.2, at.x + 1.2, 1.2, 2.2, at.y - 0.3, at.y + 0.3, STEEL)  # a machine in the middle
	for side in [-1.0, 1.0]:
		_text(sign, at.x, 3.45, at.y + side * (hy + 0.12), _way(0, 0, side), 0.0058)
		_text(sign, at.x + side * (hx + 0.12), 3.45, at.y, _way(side, 0, 0), 0.0058)


# The information desk: a white ring on a glazed booth, a big blue screen on top, front and back.
func _desk() -> void:
	var c := StationHall.DESK
	var r := StationHall.DESK_R
	_prism(_solid, c, r, 0.0, 1.1, WHITE)
	_prism(_soft, c, r - 0.25, 1.1, 2.9, GLASS_PANEL)
	_prism(_soft, c, r + 0.2, 2.9, 3.2, WHITE)
	for side in [-1.0, 1.0]:
		_box(_soft, c.x - 1.2, c.x + 1.2, 3.2, 4.4, c.y + side * 0.9 - 0.05, c.y + side * 0.9 + 0.05, BLUE)
		_text("INFO", c.x, 3.8, c.y + side * 0.97, _way(0, 0, side), 0.0075)


# A round thing, `n` sided, standing on the ground at `c` (a, o): sides, and a top.
func _prism(buf: CityBuilder.Buf, c: Vector2, r: float, y0: float, y1: float, col: Color, n := 12) -> void:
	for k in n:
		var one := TAU * k / n
		var two := TAU * (k + 1) / n
		var p := Vector2(c.x + cos(one) * r, c.y + sin(one) * r)
		var q := Vector2(c.x + cos(two) * r, c.y + sin(two) * r)
		var mid := (one + two) * 0.5
		buf.quad(_at(p.x, y0, p.y), _at(q.x, y0, q.y), _at(q.x, y1, q.y), _at(p.x, y1, p.y), _way(cos(mid), 0, sin(mid)), col)
		buf.tri(_at(c.x, y1, c.y), _at(p.x, y1, p.y), _at(q.x, y1, q.y), Vector3.UP, col.lightened(0.05))


# Signs hung from the roof, read from either side.
func _hangers() -> void:
	var d := StationHall.DESK
	for sign in [[d.x, d.y, 5.4, 1.1, 6.2, BLUE, "i   INFORMATION"], [-10.0, -34.0, 1.7, 1.7, 7.2, GREEN, "S"],
			[10.0, -34.0, 1.7, 1.7, 7.2, GREEN, "S"], [7.0, -50.0, 3.6, 1.0, 8.0, BLUE, "BAHNSTEIG 11 - 16"]]:
		var a: float = sign[0]
		var o: float = sign[1]
		var w: float = sign[2]
		var h: float = sign[3]
		var low: float = sign[4]
		_box(_soft, a - w * 0.5, a + w * 0.5, low, low + h, o - 0.06, o + 0.06, sign[5])
		for pole in [-0.36, 0.36]:
			_box(_soft, a + w * pole - 0.03, a + w * pole + 0.03, low + h, _roof_y(o) - 0.3, o - 0.03, o + 0.03, FRAME)
		var size := 0.0075 if sign[6] == "S" else 0.0062
		_text(sign[6], a, low + h * 0.5, o + 0.08, _way(0, 0, 1), size)
		_text(sign[6], a, low + h * 0.5, o - 0.08, _way(0, 0, -1), size)


func _lights() -> void:
	for spot in [[-9.0, -35.0], [9.0, -35.0], [-9.0, -50.0], [9.0, -50.0]]:
		var lamp := OmniLight3D.new()
		lamp.position = _at(spot[0], 11.0, spot[1])
		lamp.light_color = CityBuilder.LIT
		lamp.light_energy = 0.9
		lamp.omni_range = 22.0
		add_child(lamp)
