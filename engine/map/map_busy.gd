## Where people passing through a tile come and go, read off its map: its stations (and their doors, where the map has been told
## of them), its tram and bus stops, and where its streets run off it. (How many pass, and which way they walk, is MapTraffic's
## estimate.)
class_name MapBusy
extends RefCounted

const STOPS := 6         # gates at stops, at most
const WAYS := 6          # and where streets run off the tile
const GATES_APART := 40.0


## [{at, kind: "station" | "stop" | "street"}].
static func gates(district: Dictionary, tile_key: String) -> Array:
	var square := TileKey.rect(tile_key)
	var out: Array = []
	var ends: Array = []  # [rank, at]: where a street crosses the tile's edge
	for r in district.get("roads", []):
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			var inside := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([pts[k], pts[k + 1]]), Geo.rect_poly(square.grow(-6.0)))
			for piece in inside:
				for end in [piece[0], piece[piece.size() - 1]]:
					if end != pts[k] and end != pts[k + 1] and str(r.get("class", "")) in ["pedestrian", "living_street", "residential", "tertiary", "secondary", "primary"]:
						ends.append([0 if str(r.class) == "pedestrian" else 1, end])
	var seen: Array = []
	for at in district.get("doors", []):
		if square.has_point(at):
			out.append({"at": at, "kind": "station"})
			seen.append(at)
	for p in district.get("street", {}).get("points", []):
		if p.kind in ["tram_stop", "bus_stop"] and square.has_point(p.at) and seen.size() < STOPS and _apart(seen, p.at):
			seen.append(p.at)
			out.append({"at": p.at, "kind": "stop"})
	for s in district.get("rail", {}).get("stops", []):
		var at: Vector2 = s.at
		if square.has_point(at) and _apart(seen, at):
			seen.append(at)
			out.append({"at": at, "kind": "station"})
	ends.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and ((a[1] as Vector2).x < (b[1] as Vector2).x or ((a[1] as Vector2).x == (b[1] as Vector2).x and (a[1] as Vector2).y < (b[1] as Vector2).y))))
	var ways := 0
	for e in ends:
		if ways < WAYS and _apart(seen, e[1]):
			seen.append(e[1])
			out.append({"at": e[1], "kind": "street"})
			ways += 1
	return out


static func _apart(seen: Array, at: Vector2) -> bool:
	return not seen.any(func(p): return (p as Vector2).distance_to(at) < GATES_APART)
