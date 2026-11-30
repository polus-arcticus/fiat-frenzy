## The story's map: reading it in (its district, with its land, as a tile gets its), and clearing what it has standing where
## the story needs the ground. Where the story's places are is the scenario's to say (Scenario).
class_name StoryGround
extends RefCounted

## The story's map: its buildings and streets (tools/story_district.gd, from tools/story_map.gd's extract), and its land, as
## Overpass gave it (tools/story_land.gd).
const DISTRICT := "res://data/bahnhofsviertel.json"
const LAND := "res://data/raw/story_land.json"
const LAND_KEY := "story"  # what its frame's dice are named (the trees)
## The station forecourt's paving, between the station's front and the road (x, y pairs).
const FORECOURT_PAVING := [-446, 100, -420, 62, -394, 52, -365, 62, -342, 77, -322, 95, -304, 113, -290, 133, -278, 156, -272, 180,
	-268, 205, -268, 235, -305, 245, -345, 180, -406, 84]

const GATE_CLEAR := Rect2(-27.0, -12.0, 54.0, 29.0)  # in the gate's frame (u, v): out to the road, and in past the barriers
const WAY_CLEAR := 2.5                              # metres either side of the shuttle's way
const TOWN_CLEAR := 3.0                             # metres round a town's strip of street, and round the bank town's camp
const STAND_CLEAR := 12.0                           # metres either way round a taxi stand


## The story's district: its buildings and streets, and, when its land has been fetched, its water (solid), its farm land, its
## green and trees, and its street furniture, brought into the district's metres the way a tile's are (TileSource.district).
static func load_district(path := DISTRICT, land := LAND) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for b in d.buildings:  # (colours are kept as HTML strings in the file: tools/story_district.gd)
		for o in [b] + b.get("parts", []):
			if o.has("colour"):
				o["colour"] = Color.from_string(str(o.colour), Color.WHITE)
	for r in d.get("routes", []):
		if str(r.ref) == Scenario.TRAM:
			r["colour"] = Scenario.TRAM_COLOUR  # (coloured along its track: RailBuilder)
	if not d.has("squares"):
		d["squares"] = []
	d.squares.append({"poly": FORECOURT_PAVING.duplicate(), "surface": "paving_stones"})  # (the map has no area for it)
	d["lamps_unmapped"] = true  # (it says nothing of lamps: StreetThings lights its streets)
	if FileAccess.file_exists(land):
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(land))
		OsmImport.add_land(d, raw, MapFrame.of_district(d, LAND_KEY))  # (no rails until the land is fetched with them: tools/story_land.gd)
	return d


## Where a town laid out on `site` stands: its tent city (first), and the places its workers and bins take along the street,
## the tent row out to a hostel's worth.
static func town_places(site: Dictionary) -> Array:
	var out: Array = []
	for role in ["tent"] + Atom.LAYOUT.keys():
		out.append(StreetFrame.place(site, Atom.LAYOUT[role]))
	var row: Array = Atom.LAYOUT.tent
	out.append(StreetFrame.spot(site, row[0] + Atom.size() * 2 * Residence.TENT_WIDTH, row[1], row[2]))
	return out


## `district` with what the map has standing where the story needs the ground (hedges, walls, fences, trees) taken out: where
## its towns stand (`sites`), round the bank town's camp and along the gate's frontage (the gate is the story's own barrier
## there, and the hero walks up to it from the tram) and the shuttle's way (with a `gate`: SecurityGate.plan), and round the
## taxi's `stands`. The story's own copy: the map as loaded stays as the map has it.
static func cleared(district: Dictionary, sites: Array, gate: Dictionary, stands: Array) -> Dictionary:
	var cuts: Array = []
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
		cuts.append(strip)
	if not gate.is_empty():
		cuts.append(_square(Scenario.BANK_CAMP, TOWN_CLEAR * 2.0))
		_cut_the_banks_way(gate, cuts)
	if not sites.is_empty():  # (and round the taxi's stands: nothing between the pavement and the car)
		for stand in stands:
			cuts.append(_square(stand.near, STAND_CLEAR))
	var street: Dictionary = district.get("street", {})
	var lines: Array = street.get("lines", [])
	for cut in cuts:
		var left: Array = []
		for l in lines:
			for piece in Geometry2D.clip_polyline_with_polygon(l.pts, cut):
				left.append({"kind": l.kind, "pts": piece})
		lines = left
	var out := district.duplicate()
	if street.has("lines"):
		out["street"] = street.duplicate()
		out.street["lines"] = lines
	var green: Dictionary = out.get("green", {})
	if green.has("trees"):
		var kept := PackedVector2Array()
		for p in green.trees:
			if not cuts.any(func(cut): return Geometry2D.is_point_in_polygon(p, cut)):
				kept.append(p)
		out["green"] = green.duplicate()
		out.green["trees"] = kept
	return out


# A square `half` metres either way round `at`.
static func _square(at: Vector2, half: float) -> PackedVector2Array:
	return Transform2D(0.0, at) * PackedVector2Array([Vector2(-1, -1) * half, Vector2(1, -1) * half, Vector2(1, 1) * half, Vector2(-1, 1) * half])


# The ground the gate and the shuttle need, added to `cuts`.
static func _cut_the_banks_way(gate: Dictionary, cuts: Array) -> void:
	var frontage := PackedVector2Array()
	for corner in Geo.rect_poly(GATE_CLEAR):
		frontage.append(SecurityGate.world_of(gate, corner))
	cuts.append(frontage)
	var way := PackedVector2Array([gate.pad]) + (gate.route as PackedVector2Array) + PackedVector2Array([gate.entrance])
	for k in way.size() - 1:
		var d := (way[k + 1] - way[k]).normalized() * WAY_CLEAR
		var n := Vector2(-d.y, d.x)
		cuts.append(PackedVector2Array([way[k] - d + n, way[k + 1] + d + n, way[k + 1] + d - n, way[k] - d - n]))
