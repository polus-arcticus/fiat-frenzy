## MODEL. The Hauptbahnhof's inside, behind its three doors (StoryPlaces.STATION_ENTRANCE): the squarish entrance hall, and
## past it the concourse across the heads of the platform halls (the map leaves just that space between them). Where they are,
## what nobody walks through there (the station's outline with them taken out of it, and the walls, counters, kiosks, desk and
## columns put back), and that they are warm. Positions are `a` metres along the front from the middle door and `o` metres out
## from the front (so inside is negative). Drawn by StationFrontView, StationHallView and StationConcourseView.
class_name StationHall
extends RefCounted

const BUILDING := 154495112   # the station, in the map
const HALF := 12.2            # half the hall's width
const DEPTH := 28.0           # ...and how far back it goes
const DOORS: Array[float] = [-8.0, 0.0, 8.0]  # three doorways in the front wall, and again in the hall's far wall
const DOOR_HALF := 2.75
const FRONT_IN := -0.6        # the front wall between the doors, from here...
const FRONT_OUT := 0.5        # ...to here

const CONC_HALF := 20.0       # half the concourse's width (the map's low block on the left stands just outside it)
const CONC_TO := -56.5        # it runs from the hall's far wall to here, where the platform halls begin
const BAY_HALF := 3.0         # half the width of a shop: the shops stand side by side down the walls
const COUNTER := 2.8          # how far out from the wall a shop reaches
const HALL_BAYS: Array[float] = [-5.0, -11.0, -17.0, -23.0]        # the shops down each side of the hall, by `o`
const CONC_BAYS: Array[float] = [-32.0, -38.5, -45.0, -51.5]       # ...and of the concourse
const ISLANDS: Array[Vector2] = [Vector2(-7.5, -46.0), Vector2(7.5, -46.0)]  # kiosks with glass all round, as in the photos
const ISLAND_HALF := Vector2(3.5, 1.8)
const DESK := Vector2(0.0, -38.5)  # the round information desk, in the way from the middle door
const DESK_R := 2.4
const COLUMNS: Array[Vector2] = [Vector2(-14.3, -34.0), Vector2(14.3, -34.0), Vector2(-14.3, -50.0), Vector2(14.3, -50.0)]
const COLUMN_HALF := 0.4


## The point `a` along the front and `o` out from it.
static func point(a: float, o: float) -> Vector2:
	var out := StoryPlaces.STATION_FACES.normalized()
	return StoryPlaces.STATION_ENTRANCE + Vector2(-out.y, out.x) * a + out * o


## A rectangle of the ground, from `a0` to `a1` and from `o0` to `o1`.
static func rect(a0: float, a1: float, o0: float, o1: float) -> PackedVector2Array:
	return PackedVector2Array([point(a0, o0), point(a1, o0), point(a1, o1), point(a0, o1)])


## The hall (warm).
static func room() -> PackedVector2Array:
	return rect(-HALF, HALF, -DEPTH, FRONT_IN)


## The concourse (warm).
static func concourse() -> PackedVector2Array:
	return rect(-CONC_HALF, CONC_HALF, CONC_TO, -DEPTH)


## Every warm space inside.
static func rooms() -> Array:
	return [room(), concourse()]


## The shops: each `{side, o, wall}`, `side` -1 left of the way in and 1 right, `wall` the `a` of the wall it stands against.
static func shops() -> Array:
	var all: Array = []
	for side in [-1.0, 1.0]:
		for o in HALL_BAYS:
			all.append({"side": side, "o": o, "wall": side * HALF})
		for o in CONC_BAYS:
			all.append({"side": side, "o": o, "wall": side * CONC_HALF})
	return all


## What nobody walks through of the station, whose outline is `outline`: it without the hall and the concourse, then the walls
## between the doorways, the shops' counters, the kiosks, the desk and the columns put back.
static func solid(outline: PackedVector2Array) -> Array:
	var out: Array = [outline]
	for hole in [rect(-HALF, HALF, -DEPTH, 6.0), rect(-CONC_HALF, CONC_HALF, CONC_TO, -DEPTH + 1.0)]:  # (overlapping: one room)
		var cut: Array = []
		for p in out:
			cut.append_array(Geometry2D.clip_polygons(p, hole).filter(func(q): return not Geometry2D.is_polygon_clockwise(q)))
		out = cut
	var from := -HALF
	for c in DOORS + [HALF + DOOR_HALF]:  # the front wall (the last stretch of it runs to the hall's side)
		out.append(rect(from, minf(c - DOOR_HALF, HALF), FRONT_IN, FRONT_OUT))
		from = c + DOOR_HALF
	from = -CONC_HALF
	for c in DOORS + [CONC_HALF + DOOR_HALF]:  # the hall's far wall, with its doorways, and the concourse's wall each side of it
		out.append(rect(from, minf(c - DOOR_HALF, CONC_HALF), -DEPTH - 0.5, -DEPTH + 0.5))
		from = c + DOOR_HALF
	for shop in shops():
		var wall: float = shop.wall
		out.append(rect(minf(wall, wall - shop.side * COUNTER), maxf(wall, wall - shop.side * COUNTER), shop.o - BAY_HALF, shop.o + BAY_HALF))
	for island in ISLANDS:
		out.append(rect(island.x - ISLAND_HALF.x, island.x + ISLAND_HALF.x, island.y - ISLAND_HALF.y, island.y + ISLAND_HALF.y))
	for column in COLUMNS:
		out.append(rect(column.x - COLUMN_HALF, column.x + COLUMN_HALF, column.y - COLUMN_HALF, column.y + COLUMN_HALF))
	var desk := PackedVector2Array()
	for k in 12:
		desk.append(point(DESK.x + cos(TAU * k / 12.0) * DESK_R, DESK.y + sin(TAU * k / 12.0) * DESK_R))
	out.append(desk)
	return out
