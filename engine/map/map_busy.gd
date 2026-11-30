## How busy a tile's streets are, read off its map, and where people passing through come and go. Busy is how much floor is
## built on it (its buildings' storeys), how many tram and bus stops and stations it has, and how much of it is pedestrian
## street. A guess from what is mapped, the same for everyone: a city centre comes out several times a village.
class_name MapBusy
extends RefCounted

const LEAST := 0.15      # a tile with nothing mapped still sees someone pass now and then
const MOST := 3.0
const BASE := 0.15
const A_FLOOR := 1.0     # for each tile's worth of floor area (storeys over the tile's ground)
const A_STOP := 0.08     # for each tram or bus stop, and station
const A_PEDESTRIAN := 0.4  # for each kilometre of pedestrian street
const BUSY_FROM := 1.5
const QUIET_BELOW := 0.6
const STOPS := 6         # gates at stops, at most
const WAYS := 6          # and where streets run off the tile
const GATES_APART := 40.0


## {factor: how many pass, against an ordinary street's 1; word: "busy" | "steady" | "quiet"; gates: [{at, kind: "station" |
## "stop" | "street"}]}.
static func of(district: Dictionary, tile_key: String) -> Dictionary:
	var square := TileKey.rect(tile_key)
	var floor_area := 0.0
	for b in district.get("buildings", []):
		floor_area += _area(MapSites.pts(b.poly)) * maxf(1.0, float(b.get("levels", 1)))
	var pedestrian := 0.0
	var gates: Array = []
	var ends: Array = []  # [rank, at]: where a street crosses the tile's edge
	for r in district.get("roads", []):
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			var inside := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([pts[k], pts[k + 1]]), _polygon(square.grow(-6.0)))
			for piece in inside:
				if str(r.get("class", "")) == "pedestrian":
					pedestrian += piece[0].distance_to(piece[piece.size() - 1])
				for end in [piece[0], piece[piece.size() - 1]]:
					if end != pts[k] and end != pts[k + 1] and str(r.get("class", "")) in ["pedestrian", "living_street", "residential", "tertiary", "secondary", "primary"]:
						ends.append([0 if str(r.class) == "pedestrian" else 1, end])
	var stops := 0
	var seen: Array = []
	for p in district.get("street", {}).get("points", []):
		if p.kind in ["tram_stop", "bus_stop"] and square.has_point(p.at):
			stops += 1
			if seen.size() < STOPS and _apart(seen, p.at):
				seen.append(p.at)
				gates.append({"at": p.at, "kind": "stop"})
	for s in district.get("rail", {}).get("stops", []):
		var at: Vector2 = s.at
		if square.has_point(at):
			stops += 1
			if _apart(seen, at):
				seen.append(at)
				gates.append({"at": at, "kind": "station"})
	ends.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and ((a[1] as Vector2).x < (b[1] as Vector2).x or ((a[1] as Vector2).x == (b[1] as Vector2).x and (a[1] as Vector2).y < (b[1] as Vector2).y))))
	var ways := 0
	for e in ends:
		if ways < WAYS and _apart(seen, e[1]):
			seen.append(e[1])
			gates.append({"at": e[1], "kind": "street"})
			ways += 1
	var factor := clampf(BASE + A_FLOOR * floor_area / square.get_area() + A_STOP * stops + A_PEDESTRIAN * pedestrian / 1000.0, LEAST, MOST)
	var word := "busy" if factor >= BUSY_FROM else ("quiet" if factor < QUIET_BELOW else "steady")
	return {"factor": factor, "word": word, "gates": gates}


static func _apart(seen: Array, at: Vector2) -> bool:
	return not seen.any(func(p): return (p as Vector2).distance_to(at) < GATES_APART)


static func _polygon(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5
