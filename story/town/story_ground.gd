## The story's map: its tiles, read like any world's (TileSource), and what the story changes on them: the paving it lays on
## the forecourt, the lamps and the tram's colour the map leaves out, and the hedges, walls and trees it takes away where it
## needs the ground. Where the story's places are is StoryPlaces'.
class_name StoryGround
extends RefCounted

## The story's tiles, cut from the map extracts in the repo (tools/story_tiles.gd): a file a tile and layer, and their list.
const TILES := "res://data/story_tiles"
## The tile the story begins on: the station forecourt's. It is first in every list of the story's tiles.
const HOME_TILE := "16/34345/22195"

const GATE_CLEAR := Rect2(-27.0, -12.0, 54.0, 29.0)  # in the gate's frame (u, v): out to the road, and in past the barriers
const WAY_CLEAR := 2.5                              # metres either side of the shuttle's way
const TOWN_CLEAR := 3.0                             # metres round a town's strip of street, and round the bank town's camp
const STAND_CLEAR := 12.0                           # metres either way round a taxi stand


## The story's tiles, the station's first.
static func keys() -> Array:
	var out: Array = JSON.parse_string(FileAccess.get_file_as_string(TILES.path_join("tiles.json")))
	out.erase(HOME_TILE)
	out.push_front(HOME_TILE)
	return out


## Each tile's map, by key, as any world reads it (TileSource.district). Read on worker threads: there are many.
static func load_tiles(dir := TILES) -> Dictionary:
	var wanted := keys()
	var read: Array = []
	read.resize(wanted.size())
	var group := WorkerThreadPool.add_group_task(func(i: int): read[i] = TileSource.district(wanted[i], dir), wanted.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	var out := {}
	for i in wanted.size():
		out[wanted[i]] = read[i]
	return out


## Tram line 11 as the story's tiles have it, joined up across them: its routes (OsmRoute), coloured. (The map gives the line
## no colour: the story's choice.)
static func tram_routes(maps: Dictionary) -> Array:
	var answers: Array = maps.values().map(func(d): return d.get("transit", {}))
	var names: Array = []
	for a in answers:
		names.append_array(a.get("elements", []).filter(func(e): return e.get("type", "") == "node"))
	var keys_all: Array = maps.keys()
	var rect := TileKey.rect(keys_all[0])
	for k in keys_all:
		rect = rect.merge(TileKey.rect(k))
	var routes := OsmRoute.of(OsmRoute.merged(answers), {"elements": names},
		func(lat: float, lon: float) -> Vector2: return StoryPlaces.at(lat, lon), rect)  # (the line is whole: no stretch of it lies off these tiles)
	var out: Array = routes.filter(func(r): return str(r.ref) == Scenario.TRAM)
	for r in out:
		r["colour"] = Scenario.TRAM_COLOUR  # (coloured along its track: RailBuilder)
	return out


## Tile `key`'s map with what the story adds to it (the map as read is left as it is).
static func amended(map: Dictionary, key: String, routes: Array) -> Dictionary:
	var out := map.duplicate()
	out["routes"] = routes
	out["lamps_unmapped"] = true  # (it says nothing of lamps: StreetThings lights its streets)
	out["doors"] = StoryPlaces.STATION_GATES  # (the station's doors, for its crowd: MapBusy takes those on a tile)
	var paving := PackedVector2Array()
	for p in StoryPlaces.FORECOURT_PAVING:
		paving.append(StoryPlaces.at(p[0], p[1]))
	var middle := Vector2.ZERO
	for p in paving:
		middle += p / paving.size()
	if TileKey.at(StoryPlaces.REGION, middle) == key:  # (a square belongs to the tile its middle is in, as any: OsmImport)
		var flat: Array = []
		for p in paving:
			flat.append_array([p.x, p.y])
		out["squares"] = map.get("squares", []) + [{"poly": flat, "surface": "paving_stones"}]
	return out


## Where a town laid out on `site` stands: its tent city (first), and the places its workers and bins take along the street,
## the tent row out to a hostel's worth.
static func town_places(site: Dictionary) -> Array:
	var out: Array = []
	for role in ["tent"] + Atom.LAYOUT.keys():
		out.append(StreetFrame.place(site, Atom.LAYOUT[role]))
	var row: Array = Atom.LAYOUT.tent
	out.append(StreetFrame.spot(site, row[0] + Atom.size() * 2 * Residence.TENT_WIDTH, row[1], row[2]))
	return out


## The ground the story needs clear: where its towns stand (`sites`), round the bank town's camp and along the gate's frontage
## (the gate is the story's own barrier there, and the hero walks up to it from the tram) and the shuttle's way (with a
## `gate`: SecurityGate.plan), and round the taxi's `stands`.
static func cuts(sites: Array, gate: Dictionary, stands: Array) -> Array:
	var out: Array = []
	for site in sites:
		var places := town_places(site)
		var along: Vector2 = site.along
		var from := 0.0
		var to := 0.0
		for p in places:
			var a: float = (p - (site.point as Vector2)).dot(along)
			from = minf(from, a)
			to = maxf(to, a)
		var strip := PackedVector2Array()
		for corner in [[from - TOWN_CLEAR, float(site.width) * 0.5 - TOWN_CLEAR], [to + TOWN_CLEAR, float(site.width) * 0.5 - TOWN_CLEAR],
				[to + TOWN_CLEAR, float(site.line) + 1.0], [from - TOWN_CLEAR, float(site.line) + 1.0]]:
			strip.append((site.point as Vector2) + along * corner[0] + (site.out as Vector2) * corner[1])
		out.append(strip)
	if not gate.is_empty():
		out.append(_square(StoryPlaces.BANK_CAMP, TOWN_CLEAR * 2.0))
		_cut_the_banks_way(gate, out)
	if not sites.is_empty():  # (and round the taxi's stands: nothing between the pavement and the car)
		for stand in stands:
			out.append(_square(stand.near, STAND_CLEAR))
	return out


## `map` with what stands on the ground the story needs (`clear`: cuts) taken out: hedges, walls, fences and trees. The map
## as given is left as it is.
static func cleared(map: Dictionary, clear: Array) -> Dictionary:
	var out := map.duplicate()
	var street: Dictionary = map.get("street", {})
	if street.has("lines"):
		var lines: Array = street.lines
		for cut in clear:
			var left: Array = []
			for l in lines:
				for piece in Geometry2D.clip_polyline_with_polygon(l.pts, cut):
					left.append({"kind": l.kind, "pts": piece})
			lines = left
		out["street"] = street.duplicate()
		out.street["lines"] = lines
	var green: Dictionary = out.get("green", {})
	if green.has("trees"):
		var kept := PackedVector2Array()
		for p in green.trees:
			if not clear.any(func(cut): return Geometry2D.is_point_in_polygon(p, cut)):
				kept.append(p)
		out["green"] = green.duplicate()
		out.green["trees"] = kept
	return out


# A square `half` metres either way round `at`.
static func _square(at: Vector2, half: float) -> PackedVector2Array:
	return Transform2D(0.0, at) * PackedVector2Array([Vector2(-1, -1) * half, Vector2(1, -1) * half, Vector2(1, 1) * half, Vector2(-1, 1) * half])


# The ground the gate and the shuttle need, added to `out`.
static func _cut_the_banks_way(gate: Dictionary, out: Array) -> void:
	var frontage := PackedVector2Array()
	for corner in Geo.rect_poly(GATE_CLEAR):
		frontage.append(SecurityGate.world_of(gate, corner))
	out.append(frontage)
	var way := PackedVector2Array([gate.pad]) + (gate.route as PackedVector2Array) + PackedVector2Array([gate.entrance])
	for k in way.size() - 1:
		var d := (way[k + 1] - way[k]).normalized() * WAY_CLEAR
		var n := Vector2(-d.y, d.x)
		out.append(PackedVector2Array([way[k] - d + n, way[k + 1] + d + n, way[k + 1] + d - n, way[k] - d - n]))
