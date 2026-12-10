## Where a district's shopfronts are, and what stands before them, read off its map: a wall that faces a busy enough street may
## be a row of shops under awnings, with a café on the pavement where there is room for one, and a stack of crates to climb
## from. All of it is something to play on: the crates step up to the awnings, the awnings are walked along, the café's rail
## is ground (Kerbs.grindable) and its tables jumped on. The same for everyone, every time. Drawn by FrontageBuilder, which
## takes its places from here, so what is seen and what is ground cannot differ.
## Heights are over the pavement (a front's `base`), and are set by what the hero can do: a jump clears about 1.05 m.
class_name MapFrontages
extends RefCounted

## How likely a wall on such a street is to be shops. (The map names few shops; the street says where they would be.)
const CHANCE := {"pedestrian": 0.8, "primary": 0.6, "secondary": 0.55, "tertiary": 0.4, "living_street": 0.35, "residential": 0.15}
const SHORTEST := 6.0     # metres of wall
const LONGEST := 24.0
const END := 0.4          # clear of the wall's corners
const REACH := 14.0       # the most pavement between a wall and the street it faces
const GRID := 24.0

const CRATE := 0.9        # a crate's side: the low one this high, the tall one twice it
const CRATE_CHANCE := 0.45
const BAY := 4.2          # a shop's width, about
const AWNING_OUT := 1.4   # how far an awning reaches
const AWNING_LOW := 2.45  # its front edge
const AWNING_HIGH := 2.85 # and where it meets the wall

const CAFE_CHANCE := 0.4    # against the wall
const TERRACE_ROOM := 5.2  # pavement a terrace out by the kerb needs: a way past it by the wall, and the trees' strip
const TERRACE_CHANCE := 0.75
const TREE_STRIP := 1.2    # what a terrace leaves at the kerb (MapAvenues stands its trees in it)
const BOULEVARD := 4.5     # a quiet street with this much pavement is not quiet: shops and cafés
const BOULEVARD_CHANCE := 0.75
const UMBRELLA := 1.1      # half an umbrella's width
const UMBRELLA_TOP := 2.5  # stood on, from an awning
const CAFE_ROOM := 3.4    # pavement a café needs (its rail stands RAIL_OUT from the wall, and people still pass)
const RAIL_OUT := 2.0      # a wall café's; a terrace's is TREE_STRIP in from the kerb
const RAIL_TOP := 0.5
const RAIL_PIECE := 3.2
const RAIL_GAP := 0.8     # the way in, and under Skating.GRIND_LINK, so a grind carries over it
const TABLE_OUT := 0.95    # likewise; a terrace's tables are 1.1 m in from its rail
const TABLE_TOP := 0.75
const TABLE_EVERY := 3.0
const ACCENTS := 5        # (FrontageBuilder.ACCENTS)

## Buildings drawn their own way (Landmarks.use): no shops on them. id -> anything.
static var spoken_for := {}


## [{id, edge (of its footprint), a (where the front starts), dir, out, length, base, crates, cafe, terrace (out by the kerb),
## rail_out, table_out, accent}]. `hollow` holds
## the ids of buildings with a door cut in them, which have their own front.
static func of(district: Dictionary, hollow := {}) -> Array:
	var roads := _roads(district.get("roads", []))
	var walls := _buildings(district.get("buildings", []))
	var things: Array = district.get("street", {}).get("points", [])
	var tracks: Array = district.get("rail", {}).get("tracks", [])
	var out: Array = []
	for b in district.get("buildings", []):
		var id := int(b.id)
		if hollow.has(id) or spoken_for.has(id) or str(b.get("civic", "")) != "" or b.has("parts") or str(b.get("kind", "")) == "roof" \
				or float(b.get("h", 0.0)) < 4.5:
			continue
		var pts := MapSites.pts(b.poly)
		for k in pts.size():
			var p := pts[k]
			var q := pts[(k + 1) % pts.size()]
			var length := p.distance_to(q)
			if length < SHORTEST:
				continue
			var dir := (q - p) / length
			var face := dir.orthogonal()
			var mid := (p + q) * 0.5
			if Geometry2D.is_point_in_polygon(mid + face * 0.3, pts):
				face = -face
			var street := _faced(roads, mid, face)
			if street.is_empty():
				continue
			var dice := RandomNumberGenerator.new()
			dice.seed = hash([id, k])
			var chance: float = CHANCE[street.kind]
			if float(street.room) >= BOULEVARD and street.kind in ["residential", "living_street", "tertiary"]:
				chance = BOULEVARD_CHANCE
			if dice.randf() >= chance or _built(walls, mid + face * 1.5):
				continue
			var span := minf(length - 2.0 * END, LONGEST)
			var a := mid - dir * span * 0.5
			var crates := dice.randf() < CRATE_CHANCE and span >= 8.0
			# (the pavement at its two ends: a wall at an angle to its street keeps its terrace off the road)
			var room: float = street.room
			for end: Vector2 in [a, a + dir * span]:
				var there := _faced(roads, end, face)
				room = minf(room, float(there.room) if not there.is_empty() else 0.0)
			# (nothing may run between the wall and what stands out from it: a lane or a tram would put the tables on its far side)
			var terrace := room >= TERRACE_ROOM and dice.randf() < TERRACE_CHANCE and _open(roads, tracks, a, dir, face, span, room - TREE_STRIP)
			var cafe := terrace or (float(street.room) >= CAFE_ROOM and dice.randf() < CAFE_CHANCE)
			var rail_out := room - TREE_STRIP if terrace else RAIL_OUT
			var table_out := rail_out - 1.1 if terrace else TABLE_OUT
			if cafe and not terrace and not _open(roads, tracks, a, dir, face, span, rail_out):
				cafe = false
			if cafe and things.any(func(t): return Geometry2D.get_closest_point_to_segment(t.at, a + face * table_out, a + dir * span + face * table_out).distance_to(t.at) < 2.0):
				cafe = false
				terrace = false
			out.append({"id": id, "edge": k, "a": a, "dir": dir, "out": face, "length": span,
				"base": 0.0 if street.kind in Kerbs.LEVEL else Kerbs.HEIGHT, "crates": crates, "cafe": cafe, "terrace": terrace, "rail_out": rail_out, "table_out": table_out, "accent": dice.randi() % ACCENTS})
	return out


## Where the shops begin and end along a front, after its crates.
static func shop_span(f: Dictionary) -> Vector2:
	return Vector2(2.0 * CRATE + 0.15 if f.crates else 0.0, f.length)


## The shops of a front: [Vector2(from, to)] metres along it, with a gap between one awning and the next to hop.
static func bays(f: Dictionary) -> Array:
	var span := shop_span(f)
	var n := maxi(1, floori((span.y - span.x) / BAY))
	var wide := (span.y - span.x) / n
	var out: Array = []
	for i in n:
		out.append(Vector2(span.x + i * wide + 0.15, span.x + (i + 1) * wide - 0.15))
	return out


## The crates of a front: [{at (their middle), top (over the base)}], the low one first, the tall one by the awnings.
static func crates(f: Dictionary) -> Array:
	if not f.crates:
		return []
	var out: Array = []
	for i in 2:
		out.append({"at": f.a + f.dir * (CRATE * (i + 0.5) + i * 0.05) + f.out * (CRATE * 0.5 + 0.05), "top": CRATE * (i + 1)})
	return out


## The café's rail, in pieces: [[from, to]].
static func rails(f: Dictionary) -> Array:
	var out: Array = []
	if not f.cafe:
		return out
	var span := shop_span(f)
	var s := span.x
	while span.y - s >= 1.5:
		var e := minf(s + RAIL_PIECE, span.y)
		out.append([f.a + f.dir * s + f.out * float(f.rail_out), f.a + f.dir * e + f.out * float(f.rail_out)])
		s = e + RAIL_GAP
	return out


## Where its tables stand.
static func tables(f: Dictionary) -> Array:
	var out: Array = []
	if not f.cafe:
		return out
	var span := shop_span(f)
	var s := span.x + 1.2
	while s <= span.y - 1.0:
		out.append(f.a + f.dir * s + f.out * float(f.table_out))
		s += TABLE_EVERY
	return out


## What a board can grind of them, as Kerbs.grindable has it.
static func grinds(fronts: Array) -> Array:
	var out: Array = []
	for f in fronts:
		for r in rails(f):
			out.append({"a": r[0], "b": r[1], "side": f.out, "road": -1, "top": float(f.base) + RAIL_TOP, "kind": "ledge"})
	return out


## Does `at` fall where something of the street's stands: a café, a stack of crates, or against one of `trees` (MapAvenues)?
static func occupied(at: Vector2, fronts: Array, trees: Array) -> bool:
	for f in fronts:
		var off: Vector2 = at - f.a
		var along := off.dot(f.dir)
		if along < -0.4 or along > float(f.length) + 0.4:
			continue
		var deep := off.dot(f.out)
		if (f.cafe and deep > float(f.table_out) - 1.2 and deep < float(f.rail_out) + 0.5) or (f.crates and along < 2.0 * CRATE + 0.5 and deep > -0.2 and deep < CRATE + 0.4):
			return true
	return trees.any(func(t): return (t.at as Vector2).distance_to(at) < 1.0)


## Each of `spots` ([{at, ...}]: a tile's bins), moved where it must be to stand clear of the street's furniture: to the
## nearest free place that is off the carriageway, out of the buildings and apart from the others. One with nowhere stays.
static func shift_clear(spots: Array, district: Dictionary, tile_key: String, hollow := {}) -> void:
	var fronts := of(district, hollow)
	var trees := MapAvenues.of(district, TileKey.rect(tile_key))
	var walls := _buildings(district.get("buildings", []))
	var roads := _roads(district.get("roads", []))
	for s in spots:
		if not occupied(s.at, fronts, trees):
			continue
		for step in range(2, 13):
			var to := Vector2.INF
			for i in 16:
				var at: Vector2 = s.at + Vector2.from_angle(TAU * i / 16.0) * (step * 0.5)
				if occupied(at, fronts, trees) or _built(walls, at) or OsmWater.wet(district.get("water", {}), at) or spots.any(func(o): return o != s and (o.at as Vector2).distance_to(at) < 1.0):
					continue
				if roads.get(Vector2i((at / GRID).floor()), []).any(func(seg): return seg.kind not in Kerbs.LEVEL and Geometry2D.get_closest_point_to_segment(at, seg.a, seg.b).distance_to(at) < float(seg.w) * 0.5 + 0.4):
					continue
				to = at
				break
			if to.is_finite():
				s.at = to
				break


# Is the ground before a wall free of carriageways and tracks, from the wall out to `deep`?
static func _open(roads: Dictionary, tracks: Array, a: Vector2, dir: Vector2, face: Vector2, span: float, deep: float) -> bool:
	for i in ceili(span) + 1:
		for j in ceili(deep) + 1:
			var at := a + dir * minf(i, span) + face * minf(j, deep)
			if roads.get(Vector2i((at / GRID).floor()), []).any(func(seg): return seg.kind not in Kerbs.LEVEL and Geometry2D.get_closest_point_to_segment(at, seg.a, seg.b).distance_to(at) < float(seg.w) * 0.5) \
					or MapAvenues.on_a_track(tracks, at):
				return false
	return true


# The street a wall at `at`, facing `face`, looks out on: {kind, room (pavement between them)}, or {}.
static func _faced(roads: Dictionary, at: Vector2, face: Vector2) -> Dictionary:
	var best := {}
	for seg in roads.get(Vector2i((at / GRID).floor()), []):
		var near := Geometry2D.get_closest_point_to_segment(at, seg.a, seg.b)
		var away := near - at
		var d := away.length()
		var room: float = d if seg.kind in Kerbs.LEVEL else d - float(seg.w) * 0.5
		if d < 0.1 or room < 0.8 or room > REACH or away.dot(face) < d * 0.7:
			continue
		if best.is_empty() or room < float(best.room):
			best = {"kind": seg.kind, "room": room}
	return best if CHANCE.has(best.get("kind", "")) else {}


static func _built(walls: Dictionary, at: Vector2) -> bool:
	return walls.get(Vector2i((at / GRID).floor()), []).any(func(poly): return Geometry2D.is_point_in_polygon(at, poly))


# cell -> the street segments within REACH of it.
static func _roads(roads: Array) -> Dictionary:
	var out := {}
	for r in roads:
		var pts := MapSites.pts(r.pts)
		for s in pts.size() - 1:
			var seg := {"a": pts[s], "b": pts[s + 1], "w": float(r.get("w", 6)), "kind": str(r.get("class", ""))}
			_put(out, Rect2(pts[s], Vector2.ZERO).expand(pts[s + 1]).grow(REACH + float(seg.w)), seg)
	return out


static func _buildings(buildings: Array) -> Dictionary:
	var out := {}
	for b in buildings:
		var poly := MapSites.pts(b.poly)
		_put(out, Geo.bounds(poly), poly)
	return out


static func _put(cells: Dictionary, box: Rect2, what: Variant) -> void:
	for x in range(floori(box.position.x / GRID), floori(box.end.x / GRID) + 1):
		for y in range(floori(box.position.y / GRID), floori(box.end.y / GRID) + 1):
			var c := Vector2i(x, y)
			if not cells.has(c):
				cells[c] = []
			cells[c].append(what)
