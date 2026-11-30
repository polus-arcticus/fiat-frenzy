## CONTROLLER. The story's landing: the starting world on top of the story's district. Its first market is an atom on the station
## forecourt (Atom), found as any is: a tent city and its keeper, its bins and a fire. The town comes as the hero puts up tents, choosing
## who comes to each (Workers), every stand wrecked and every owner broke: nothing runs until the player funds it (the
## tutorial walks them through it). On top: the story's own (the medical tent and its ambulance, the bike and skate shops, Mr.
## Nobody, tram 11 to the bank, the bank's gate, golf cart, market and lift). It only builds the model; the game
## controller makes views for what it finds.
class_name Scenario
extends Landing  # (the story's landing: see Landing)

const STREET := "Kaiserstraße"

## The building the bike shop is in: a four-cornered block 15 m back from the street, just past the start.
const BIKE_SHOP_BUILDING := 174326357
## Mr. Nobody's house: a building on Battonnstraße, a little way along from the museum (which is left alone).
const SAGE_STREET := "Battonnstraße"
const SAGE_BUILDING := 249389854
## The story begins on the station forecourt (Emilie-und-Oskar-Schindler-Platz): the market's middle, and the way it runs, in
## front of the arched train halls, between them and the road. Distances along it (`_fore`) are from the middle that way.
const FORECOURT_NAME := "Emilie-und-Oskar-Schindler-Platz"
const FORECOURT := Vector2(-355.0, 101.0)
const FORECOURT_DIR := Vector2(0.8, 0.6)
const START_ALONG := -24.0
const WRECK_ALONG := 34.0
const WRECK_OFF := 4.0     # (toward the road)
const HOSPITAL_ALONG := -4.0
const HOSPITAL_OFF := 11.0  # (toward the road)
## The station's doors onto the square, where its passersby come out and go in (Passersby): just clear of its front.
const STATION_GATES := [Vector2(-386.0, 105.0), Vector2(-374.0, 125.0)]
## Its paving, between the station's front and the road (x, y pairs).
const FORECOURT_PAVING := [-446, 100, -420, 62, -394, 52, -365, 62, -342, 77, -322, 95, -304, 113, -290, 133, -278, 156, -272, 180,
	-268, 205, -268, 235, -305, 245, -345, 180, -406, 84]
## The market's site (Atom.seed): the square taken as a street this wide, with its far edge this far across it, toward the station.
const SITE_WIDTH := 8.0
const SITE_LINE := 12.0
const ECB_STREET := "Sonnemannstraße"
const ECB_BUILDING := 156432555  # the European Central Bank
const ECB_ZONE := "ecb"          # the market at the bank is a zone of its own, so the first market's people do not trek 2 km to it
const ECB_REGION_MARGIN := 90.0  # the zone reaches this far round the stop, the gate, the market, the shuttle's way and the door
const LIFT_ZONE := Quests.LIFT_ZONE     # the room the bank's lift goes up to: a zone of its own, built far off the map
const LIFT_ROOM_CENTRE := Vector2(-3000.0, -3000.0)
const LIFT_ROOM_HALF := Vector2(8.0, 7.0)  # half its width (x) and depth (y)
## The bank's gate: where the guard stands, by the road across from the tram's stop, and the way into the grounds.
const ECB_GATE := Vector2(2598.0, -287.0)
const ECB_GATE_INTO := Vector2(0.26, 0.97)
## The bank's town (Atom.seed): in the grounds just east of the shuttle's pad, a short walk from the tram's stop through the
## gate. The map has no street there, so the story lays one out (a place clear of its buildings, the gate and the shuttle's
## way). Its scrap camp is kept apart from the rest, right beside the pad (BANK_CAMP), where the hero steps off the cart.
const BANK_SITE := {"point": Vector2(2636.0, -258.0), "along": Vector2(-0.5, -0.866), "out": Vector2(0.866, -0.5),
	"width": SITE_WIDTH, "line": SITE_LINE, "street": "the bank's forecourt"}
const BANK_CAMP := Vector2(2616.0, -272.0)
const BANK_CAMP_FRONT := Vector2(-0.970143, -0.242536)  # (its counter toward the pad)
## The farm town: by the road through the allotments and glasshouses of Im Bärengarten, over the Main from the bank (by the
## Osthafen's bridge), with farm land on every side within a farmer's walk.
const FARM_ZONE := "gardens"
const FARM_SITE := {"point": Vector2(3363.7, 421.6), "along": Vector2(0.99998, -0.006329), "out": Vector2(0.006329, 0.99998),
	"width": 12.0, "line": 12.0, "street": "Im Bärengarten"}
const TOWN_MARGIN := 60.0       # the farm town's zone reaches this far round its places and the farms in reach
## The taxi's two stands (Taxis), each at the kerb of the street nearest the point, on the side toward the other: on the road
## by the bank's gate, and on the farm town's road just short of its tents. It waits at the first.
const TAXI_BANK := {"name": "the bank's gate", "near": Vector2(2634.0, -300.0), "side": Vector2(2608.0, -274.0)}
const TAXI_FARM := {"name": "Im Bärengarten", "near": Vector2(3312.0, 422.0), "side": Vector2(3312.0, 440.0)}
const ROUTE_ZONE := "cast.road" # the story's fires along the ways to the towns: nobody's town, but they warm whoever passes
## The harbour town: on Lindleystraße by the city's recycling centre, among the recycling firms and steel traders at the east end of the harbour, where the
## works will be. A works town needs more people than most, so its tent city holds HARBOUR_ROOM tents.
const HARBOUR_ZONE := "harbour"
const HARBOUR_SITE := {"point": Vector2(4107.9, -704.8), "along": Vector2(0.891301, -0.453412), "out": Vector2(0.453412, 0.891301),
	"width": 6.0, "line": 12.0, "street": "Lindleystraße"}
const HARBOUR_ROOM := 12
const HARBOUR_STOP := "Riederhöfe" # the tram's stop nearest it, the line's last on this map
## The harbour's streets run long and straight, with no point on them for hundreds of metres, and a way joins the streets at
## its nearest point: east of HARBOUR_ROADS_FROM they get one every HARBOUR_ROAD_STEP metres (RoadGraph.add_polyline).
const HARBOUR_ROADS_FROM := 3600.0
const HARBOUR_ROAD_STEP := 20.0
const HARBOUR_MARGIN := 180.0   # its zone reaches this far round its places: out to the yards round it
const TAXI_HARBOUR := {"name": "the harbour", "near": Vector2(4075.0, -826.0), "side": Vector2(4090.0, -800.0)}
const ROUTE_FIRE_APART := 14.0  # two ways share a stretch: no second fire where one already stands
## Metres between warm places along the way from the bank to the farms: the hero's walk in an old coat before the cold takes
## them (Cold), and less than a camp bike covers in a bare coat-less spell.
const ROUTE_FIRE_GAP := 300.0
## The story's map: its buildings and streets (tools/story_district.gd, from tools/story_map.gd's extract), and its land, as
## Overpass gave it (tools/story_land.gd).
const DISTRICT := "res://data/bahnhofsviertel.json"
const LAND := "res://data/raw/story_land.json"
const LAND_KEY := "story"  # what its frame's dice are named (the trees)


## The story's district: its buildings and streets, and, when its land has been fetched, its water (solid), its farm land, its
## green and trees, and its street furniture, brought into the district's metres the way a tile's are (TileSource.district).
static func load_district(path := DISTRICT, land := LAND) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for b in d.buildings:  # (colours are kept as HTML strings in the file: tools/story_district.gd)
		for o in [b] + b.get("parts", []):
			if o.has("colour"):
				o["colour"] = Color.from_string(str(o.colour), Color.WHITE)
	for r in d.get("routes", []):
		if str(r.ref) == TRAM:
			r["colour"] = TRAM_COLOUR  # (coloured along its track: RailBuilder)
	if not d.has("squares"):
		d["squares"] = []
	d.squares.append({"poly": FORECOURT_PAVING.duplicate(), "surface": "paving_stones"})  # (the map has no area for it)
	if FileAccess.file_exists(land):
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(land))
		var frame := MapFrame.of_district(d, LAND_KEY)
		d["water"] = OsmWater.of(raw, frame, d)
		d["green"] = OsmDressing.of(raw, frame, d)
		d["farms"] = OsmFarms.of(raw, frame, d)
		OsmFarms.lower_huts(d, d.farms)
		d["street"] = StreetThings.points_in(raw, frame)
		d["rail"] = OsmRail.of(raw, frame)  # (empty until the land is fetched again with railways in it: tools/story_land.gd)
	return d

## Who is who, by role: the story's own people ("bike_shop", "skate_shop", "sage", "doorman", "receptionist", "technician"), the
## market's tent keeper ("tent"), and whichever workers have come so far (WORKER_CAST: "depot", "medic", "runners" (a
## list), "lemonade", "bakery", "thrift", "camp", "farmer"; the first of each), and the same of the bank's town ("ecb_") and
## the farm town ("farm_").
## Looked up afresh each time: the market grows in play, a tent at a time (Atom, Workers).
var cast: Dictionary:
	get:
		return _cast_now()
## The workers' roles (Workers), by the name the story calls them.
const WORKER_CAST := {"bottle_depot": "depot", "first_aid": "medic", "runner": "runners", "lemonade_stand": "lemonade",
	"bakery": "bakery", "thrift_stall": "thrift", "scrap_camp": "camp", "farmer": "farmer"}
var market: Machine     # the tent city of the first market (the atom on the station forecourt)
var ecb_market: Machine  # and of the town at the bank (null if there is none)
var farm_market: Machine # and of the farm town (null if the map has no farm land)
var farm_region := Rect2()  # the patch of map that is the farm town's zone
var harbour_market: Machine # and of the harbour town (null if the map stops short of it)
var harbour_region := Rect2()  # the patch of map that is the harbour town's zone
var hospital: Hospital   # the medical tent, the story's own (its ambulance brings the hero in: Rescue)
var _own := {}           # the story's own people, by role
var _world: World
var wreck_pos := Vector2.ZERO  # where the helicopter ends up, in the street beyond the market
var wreck_yaw := 0.0
var gun_rest := Vector2.ZERO   # where the money gun lands: just ahead of where the player begins

## Where the bike shop's door is, from the building's footprint: {id, edge, t, door, out, inward, along,
## depth, poly}. `edge` is which wall of the footprint (CityBuilder's order) and `t` how far along it the door's
## middle is; `out` points from the wall out to the street. Empty if the building isn't in the data.
var bike_shop := {}
var skate_shop := {}  # and the skate shop's, in the building next door
var sage_house := {}  # the same, for Mr. Nobody's house
var ecb := {}          # and for the European Central Bank (no door is cut in it: the doorman stands outside)
## Where the tram lets the hero off for the European Central Bank, and its doorman: {at: the tram's stop, doorman: pos,
## doorman_faces: pos}. The bank's grounds begin across the road from the stop, and the gate is on that side. Empty if the map
## has no bank or no such stop.
var ecb_stop := {}
## The security gate at the bank's frontage, and the shuttle's way to the door (see SecurityGate.plan). Empty if there is no stop.
var ecb_gate := {}
var ecb_region := Rect2()  # the patch of map that is the bank's market's zone
var lift := {}  # the lift in the plaza ({pos, facing}) and the room it goes up to ({centre, half}); empty if the map has no bank
var roads: RoadGraph  # the streets (also the world's road graph, see build())


func _init(data: Dictionary) -> void:
	district = data
	roads = RoadGraph.new()
	for r in district.roads:
		var pts := MapSites.pts(r.pts)
		var east := Array(pts).any(func(p): return (p as Vector2).x > HARBOUR_ROADS_FROM)
		roads.add_polyline(pts, HARBOUR_ROAD_STEP if east else 0.0)
	bike_shop = MapSites.plan_door(district, BIKE_SHOP_BUILDING, STREET)
	sage_house = MapSites.plan_door(district, SAGE_BUILDING, SAGE_STREET)
	var next_door := MapSites.neighbour(district, bike_shop, STREET)
	skate_shop = MapSites.plan_door(district, next_door, STREET) if next_door >= 0 else {}
	ecb = MapSites.plan_door(district, ECB_BUILDING, ECB_STREET)
	ecb_stop = _plan_ecb_stop()
	ecb_gate = SecurityGate.plan(ecb_stop, ecb)
	if not ecb_gate.is_empty():  # the bank's zone: the stop, the gate, the market, the shuttle's whole way and the door, and a margin
		var r := Rect2(ecb_stop.at, Vector2.ZERO)
		for p in [ecb.door, ecb_gate.pad, ecb_gate.entrance, BANK_CAMP] + _town_places(BANK_SITE) + Array(ecb_gate.route):
			r = r.expand(p)
		ecb_region = r.grow(ECB_REGION_MARGIN)
	var farms: Array = district.get("farms", [])
	if not farms.is_empty():
		var places := _town_places(FARM_SITE)
		var tent: Vector2 = places[0]
		var r := Rect2(tent, Vector2.ZERO)
		for p in places + farms.filter(func(f): return tent.distance_to(f.post) <= Lodging.FARM_REACH).map(func(f): return f.post):
			r = r.expand(p)
		farm_region = r.grow(TOWN_MARGIN)
	if district.has("bounds") and float(district.bounds[2]) > (HARBOUR_SITE.point as Vector2).x:
		var places := _town_places(HARBOUR_SITE)
		var r := Rect2(places[0], Vector2.ZERO)
		for p in places + [TAXI_HARBOUR.near]:
			r = r.expand(p)
		harbour_region = r.grow(HARBOUR_MARGIN)
	_clear_the_ground()


## Where a town laid out on `site` stands: its tent city (first), and the places its workers and bins take along the street,
## the tent row out to a hostel's worth.
func _town_places(site: Dictionary) -> Array:
	var out: Array = []
	for role in ["tent"] + Atom.LAYOUT.keys():
		var l: Array = Atom.LAYOUT[role]
		out.append(Cluster.spot(site, l[0], l[1], l[2]))
	var row: Array = Atom.LAYOUT.tent
	out.append(Cluster.spot(site, row[0] + Atom.size() * 2 * Residence.TENT_WIDTH, row[1], row[2]))
	return out


## What the map has standing where the story needs the ground (hedges, walls, fences, trees) is taken out: across the gate's
## frontage (the gate is the story's own barrier there, and the hero walks up to it from the tram), along the shuttle's way,
## and where its towns stand.
const GATE_CLEAR := Rect2(-27.0, -12.0, 54.0, 29.0)  # in the gate's frame (u, v): out to the road, and in past the barriers
const WAY_CLEAR := 2.5                              # metres either side of the shuttle's way
const TOWN_CLEAR := 3.0                             # metres round a town's strip of street, and round the bank town's camp
const STAND_CLEAR := 12.0                           # metres either way round a taxi stand


func _clear_the_ground() -> void:
	var cuts: Array = []
	var sites: Array = ([BANK_SITE] if ecb_region.has_area() else []) + ([FARM_SITE] if farm_region.has_area() else []) \
		+ ([HARBOUR_SITE] if harbour_region.has_area() else [])
	for site in sites:
		var places := _town_places(site)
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
	if ecb_region.has_area():
		cuts.append(Transform2D(0.0, BANK_CAMP) * PackedVector2Array([Vector2(-1, -1) * TOWN_CLEAR * 2.0, Vector2(1, -1) * TOWN_CLEAR * 2.0,
			Vector2(1, 1) * TOWN_CLEAR * 2.0, Vector2(-1, 1) * TOWN_CLEAR * 2.0]))
		_cut_the_banks_way(cuts)
	if not sites.is_empty():  # (and round the taxi's stands: nothing between the pavement and the car)
		for stand in _taxi_rows():
			cuts.append(Transform2D(0.0, stand.near) * PackedVector2Array([Vector2(-1, -1) * STAND_CLEAR, Vector2(1, -1) * STAND_CLEAR,
				Vector2(1, 1) * STAND_CLEAR, Vector2(-1, 1) * STAND_CLEAR]))
	var street: Dictionary = district.get("street", {})
	var lines: Array = street.get("lines", [])
	for cut in cuts:
		var left: Array = []
		for l in lines:
			for piece in Geometry2D.clip_polyline_with_polygon(l.pts, cut):
				left.append({"kind": l.kind, "pts": piece})
		lines = left
	district = district.duplicate()  # (the story's own copy: the map as loaded stays as the map has it)
	if street.has("lines"):
		district["street"] = street.duplicate()
		district.street["lines"] = lines
	var green: Dictionary = district.get("green", {})
	if green.has("trees"):
		var kept := PackedVector2Array()
		for p in green.trees:
			if not cuts.any(func(cut): return Geometry2D.is_point_in_polygon(p, cut)):
				kept.append(p)
		district["green"] = green.duplicate()
		district.green["trees"] = kept


# The ground the gate and the shuttle need, added to `cuts`.
func _cut_the_banks_way(cuts: Array) -> void:
	var frontage := PackedVector2Array()
	for corner in [GATE_CLEAR.position, Vector2(GATE_CLEAR.end.x, GATE_CLEAR.position.y), GATE_CLEAR.end, Vector2(GATE_CLEAR.position.x, GATE_CLEAR.end.y)]:
		frontage.append(SecurityGate.world_of(ecb_gate, corner))
	cuts.append(frontage)
	var way := PackedVector2Array([ecb_gate.pad]) + (ecb_gate.route as PackedVector2Array) + PackedVector2Array([ecb_gate.entrance])
	for k in way.size() - 1:
		var d := (way[k + 1] - way[k]).normalized() * WAY_CLEAR
		var n := Vector2(-d.y, d.x)
		cuts.append(PackedVector2Array([way[k] - d + n, way[k + 1] + d + n, way[k + 1] + d - n, way[k] - d - n]))


## The bank's end of the tram ride: the eastbound line's stop for it (TRAM_BANK_AT), and the doorman at the gate across the road.
func _plan_ecb_stop() -> Dictionary:
	if ecb.is_empty():
		return {}
	for route in district.get("routes", []):
		if str(route.ref) != TRAM or not _eastbound(route):
			continue
		for s in route.stops:
			if str(s.name) == TRAM_BANK_AT:
				var into := ECB_GATE_INTO.normalized()
				return {"at": Vector2(s.at[0], s.at[1]), "doorman": ECB_GATE, "doorman_faces": ECB_GATE - into * 20.0}
	return {}


static func _eastbound(route: Dictionary) -> bool:
	return float(route.pts[route.pts.size() - 2]) > float(route.pts[0])


## Which buildings get a door cut into them, for CityBuilder: {building id: {edge, t, width, height}}.
func openings() -> Dictionary:
	var out := {}
	for layout in [bike_shop, skate_shop, sage_house]:
		if not layout.is_empty():
			out[layout.id] = {"edge": layout.edge, "t": layout.t, "width": MapSites.DOOR_WIDTH, "height": MapSites.DOOR_HEIGHT}
	return out


func build() -> World:
	var w := World.new()
	_world = w
	w.roads = roads
	w.farms = district.get("farms", [])
	w.clock.time = 0.033 * Clock.DAY_SECONDS  # 6:47 in the morning, the time the intro names

	# The first market: an atom (Atom) on the station forecourt, along the square in front of the train halls, as found: its tent
	# city and keeper, its bins and a fire. The town comes a tent at a time as the hero puts tents up, choosing who
	# comes to each (the tutorial walks them through it).
	var dir := _forecourt_dir()
	var station := _toward_station()
	market = Atom.seed(w, Zones.HOME, FORECOURT, market_site())
	# The medical tent on the forecourt's road side, a little back toward where the hero begins, its open end to the square:
	# where the hero is brought when they collapse (the story's own: an atom's is a first aid post).
	var clinic := _fore(HOSPITAL_ALONG, -HOSPITAL_OFF)
	hospital = w.add_hospital(clinic, station)
	facing[hospital] = atan2(-station.x, -station.y)
	facing[w.ambulances[0]] = dir.angle() * -1.0 + PI / 2.0
	_add_bike_shop(w)
	_add_sage(w)
	_add_doorman(w)
	_add_skate_shop(w)
	_add_shuttle_and_reception(w)
	_add_towns(w)
	_add_lift(w)
	_add_plaza_fire(w)
	_add_route_fires(w)
	start = _fore(START_ALONG, 0.0)  # across the square from the tent city: a real first walk
	start_yaw = atan2(-dir.x, -dir.y)
	_add_trams(w)
	_add_taxi(w)
	for layout in [bike_shop, skate_shop, sage_house]:  # the shops and the sage's house are warm inside
		if not layout.is_empty():
			w.heating.add_building(layout.poly)
	# Walkers keep out of the buildings (the shops with a door cut in them are hollow: people stand inside those)
	var hollow := openings()
	for bd in district.buildings:
		if not hollow.has(int(bd.id)):
			var outline := MapSites.pts(bd.poly)
			_add_wall(w, outline)
	for prop in LandmarkStyles.PROPS:  # nor through a fountain
		var ground := Landmarks.footprint(prop)
		if not ground.is_empty():
			w.nav.add_static("district", ground)
	for piece in district.get("water", {}).get("pieces", []):  # nor into the Main (over its bridges, streets cut out of it)
		_add_wall(w, piece)
	for area in district.get("green", {}).get("areas", []):  # the parks: cold for the hero (Cold), and where a camp may go
		if area.kind == "green":
			w.parks.append(area.poly)
	var regions := _town_regions()
	for zone in regions:
		w.zones.regions[zone] = regions[zone]
	for city in [market, ecb_market, farm_market, harbour_market]:  # where a better rig can fetch from, further out than anyone walks
		if city != null:
			w.rounds.append_array(SiteFinder.rounds(district, city.zone, city.pos, WasteBin.far_kinds(), WasteBin.FAR_MOST))
	for gate in STATION_GATES:  # the station's traffic: through its doors, across the square, to and from the tram's stops
		w.passersby.gates.append({"zone": Zones.HOME, "at": gate, "kind": "station"})
	for called in [TRAM_QUEST, "tram_west"]:
		for r in district.get("routes", []):
			if str(r.ref) != TRAM or _eastbound(r) != (called == TRAM_QUEST):
				continue
			for s in r.stops:
				if str(s.name) == TRAM_WAITS[TRAM_QUEST]:
					w.passersby.gates.append({"zone": Zones.HOME, "at": Vector2(s.at[0], s.at[1]), "kind": "stop"})
	wreck_pos = _fore(WRECK_ALONG, -WRECK_OFF)  # on the square, under the arched halls
	wreck_yaw = start_yaw + 0.5
	gun_rest = start + dir * 3.4
	# (Nobody of the story's own is housed in the tent city: the shop owners live in their shops, Mr. Nobody in his house, the
	# bank's people at the bank, and the bankers come later, by helicopter. Its tents are the town's workers'.)
	return w


## The zones of the towns away from the station, by name: each a patch of the map.
func _town_regions() -> Dictionary:
	var out := {}
	if ecb_region.has_area():
		out[ECB_ZONE] = ecb_region
	if farm_region.has_area():
		out[FARM_ZONE] = farm_region
	if harbour_region.has_area():
		out[HARBOUR_ZONE] = harbour_region
	return out


## A wall (or water) for the walkers: in the station's zone, and in each town's whose patch it reaches.
func _add_wall(w: World, outline: PackedVector2Array) -> void:
	w.nav.add_static("district", outline)
	var regions := _town_regions()
	for zone in regions:
		if _bounds(outline).intersects(regions[zone]):
			w.nav.add_static(zone, outline)


## The first market's site (Atom.seed): the forecourt, taken as a street along it, the stalls with their backs to the station.
## Not read off a street of the map, so it is the story's to say (FORECOURT, SITE_WIDTH, SITE_LINE).
func market_site() -> Dictionary:
	return {"point": FORECOURT, "along": _forecourt_dir(), "out": _toward_station(), "width": SITE_WIDTH, "line": SITE_LINE, "street": FORECOURT_NAME}


## Who is who now: the story's own, the tent keepers, and the founders who have come (`cast`).
func _cast_now() -> Dictionary:
	var out := _own.duplicate()
	if _world == null:
		return out
	for pair in [["", market], ["ecb_", ecb_market], ["farm_", farm_market], ["harbour_", harbour_market]]:
		var city: Machine = pair[1]
		if city == null:
			continue
		out[pair[0] + "tent"] = _world.drone(city.owner)
		var runners: Array[Drone] = []
		for d in _world.lodging.housed(city):
			var role := _world.lodging.role_of(d)
			if role == "runner":
				runners.append(d)
			elif WORKER_CAST.has(role) and not out.has(pair[0] + WORKER_CAST[role]):
				out[pair[0] + WORKER_CAST[role]] = d
		if not runners.is_empty():
			out[pair[0] + "runners"] = runners
	return out


## Tram line 11, both ways, along its own tracks (the district's `routes`): a car each way, waiting at the station and at the
## bank's end. Each goes round: off one edge of the map, on at the other. The eastbound one is the letter quest's first (`held`):
## it takes the hero to TRAM_BREAKS_AT, breaks down outside Mr. Nobody's house, and, mended, goes on to TRAM_BANK_AT.
const TRAM := "11"
const TRAM_COLOUR := Color(0.80, 0.14, 0.50)  # (the story's choice: the map gives the line none)
const TRAM_QUEST := "tram_east"
const TRAM_BREAKS_AT := "Börneplatz"
const TRAM_BANK_AT := "Ostbahnhof/Sonnemannstraße"
const TRAM_WAITS := {"tram_east": "Hauptbahnhof", "tram_west": TRAM_BANK_AT}
const TRAM_STOP_REACH := 5.0


func _add_trams(w: World) -> void:
	for r in district.get("routes", []):
		if str(r.ref) != TRAM:
			continue
		var way := MapSites.pts(r.pts)
		var places: Array = r.stops.map(func(s): return {"name": str(s.name), "at": Vector2(s.at[0], s.at[1])})
		var line := Line.through(way, places, "%s %s" % [TRAM, str(r.to).get_slice(" ", 0)], TRAM_STOP_REACH, 30.0)
		if line == null:
			continue
		line.number = TRAM
		line.colour = TRAM_COLOUR
		var called := TRAM_QUEST if _eastbound(r) else "tram_west"
		w.transit.add_on(called, "tram", line, maxi(0, line.stop_called(TRAM_WAITS[called])))


## The bike shop: its owner behind a counter inside the building, facing the door. Added last, so the
## drifters and the other vendors keep the drone numbers they always had.
func _add_bike_shop(w: World) -> void:
	if bike_shop.is_empty():
		return
	var inward: Vector2 = bike_shop.inward
	var counter: Vector2 = (bike_shop.door as Vector2) + inward * minf(bike_shop.depth * 0.55, 9.0)
	var owner := w.add_vendor("bike_shop", counter, 800.0, true, true)
	owner.profession = "Bike shop owner"
	var m := w.machine_of(owner)
	m.front = -inward  # the customers are on the door side of the counter
	facing[m] = atan2(inward.x, inward.y)  # the yaw that faces `front`
	owner.pos = m.post()
	_own["bike_shop"] = owner


## The skate shop, next to the bike shop: its owner behind a counter, like the bike shop's. Added after everyone else, so no
## earlier drone changes its number.
func _add_skate_shop(w: World) -> void:
	if skate_shop.is_empty():
		return
	var inward: Vector2 = skate_shop.inward
	var counter: Vector2 = (skate_shop.door as Vector2) + inward * minf(skate_shop.depth * 0.55, 9.0)
	var owner := w.add_vendor("skate_shop", counter, 600.0, true, true)
	owner.profession = "Skate shop owner"
	var m := w.machine_of(owner)
	m.front = -inward
	facing[m] = atan2(inward.x, inward.y)
	owner.pos = m.post()
	_own["skate_shop"] = owner


## Mr. Nobody, standing on the pavement outside his door, looking along the street. Added last of all.
func _add_sage(w: World) -> void:
	if sage_house.is_empty():
		return
	var out: Vector2 = sage_house.out
	var sage := w.cast.add_sage(w,(sage_house.door as Vector2) + out * 2.6)
	sage.face_to = sage.pos + out * 20.0
	_own["sage"] = sage
	# He waits for a guest in the middle of his room, on the line in from his door (so the way there is straight).
	w.sage.set_house(sage_house.poly, (sage_house.door as Vector2) + (sage_house.inward as Vector2) * minf(5.0, float(sage_house.depth) * 0.5))


## The European Central Bank's doorman, on the pavement outside the front wall. Added after Mr. Nobody.
func _add_doorman(w: World) -> void:
	if ecb.is_empty():
		return
	var out: Vector2 = ecb.out
	var at: Vector2 = (ecb.door as Vector2) + out * 2.6
	var faces: Vector2 = at + out * 20.0
	if not ecb_stop.is_empty():  # at the gate, across the road from the tram's stop
		at = ecb_stop.doorman
		faces = ecb_stop.doorman_faces
	if not ecb_gate.is_empty():  # in front of the guard's booth, facing the road
		at = ecb_gate.guard
		faces = at - (ecb_gate.into as Vector2) * 20.0
	var d := w.cast.add_doorman(w,at)
	d.face_to = faces
	_own["doorman"] = d


## The shuttle, waiting inside the gate, and the receptionist at the bank's door.
func _add_shuttle_and_reception(w: World) -> void:
	if ecb_gate.is_empty():
		return
	# The golf cart's line, laid out by hand (SecurityGate.plan): from its pad inside the gate, round the market hall and along
	# the plaza, to the bank's door; and back.
	var way := PackedVector2Array([ecb_gate.pad])
	way.append_array(PackedVector2Array(ecb_gate.route))
	way.append(ecb_gate.entrance)
	var line := Line.through(way, [{"at": ecb_gate.pad, "name": "the gate"}, {"at": ecb_gate.entrance, "name": "the main entrance"}], "", 1.0, 20.0, 10.0)
	var cart := w.transit.add_on("shuttle", "cart", line) if line != null else null
	if cart == null:
		cart = w.transit.add("shuttle", "cart", ecb_gate.pad, ecb_gate.pad_heading)
	cart.heading = ecb_gate.pad_heading
	cart.prev_heading = cart.heading
	var r := w.cast.add_receptionist(w,ecb_gate.reception)
	r.face_to = (ecb_gate.reception as Vector2) + (ecb.out as Vector2) * 20.0
	_own["receptionist"] = r


## The lift in the plaza beside the receptionist's desk, and the room it goes up to: a stage-set room of its own, in a zone of its
## own, where the instrument technician waits at his bench. A pair of doorways (see Portals) carries the hero between.
func _add_lift(w: World) -> void:
	if ecb_gate.is_empty():
		return
	var out: Vector2 = ecb.out
	var along: Vector2 = ecb.along
	var below := LIFT_ROOM_CENTRE + Vector2(0.0, LIFT_ROOM_HALF.y - 2.6)  # by the room's back wall, facing into it
	var door_up := Portal.new((ecb_gate.reception as Vector2) + along * 6.0, out, "Lift")
	var door_down := Portal.new(below, Vector2(0.0, -1.0), "Lift down")
	door_up.kind = "lift"
	door_down.kind = "lift"
	door_up.zone = ECB_ZONE
	door_down.zone = LIFT_ZONE
	w.portals.add_pair(door_up, door_down)
	w.cast.lift = door_up
	var c := LIFT_ROOM_CENTRE
	var h := LIFT_ROOM_HALF
	w.heating.add_building(PackedVector2Array([c - h, c + Vector2(h.x, -h.y), c + h, c + Vector2(-h.x, h.y)]))  # (warm upstairs)
	w.heating.add_building(ecb.poly)  # and the bank itself
	lift = {"up": door_up, "down": door_down, "centre": LIFT_ROOM_CENTRE, "half": LIFT_ROOM_HALF}
	w.zones.regions[LIFT_ZONE] = Rect2(LIFT_ROOM_CENTRE - LIFT_ROOM_HALF - Vector2(12, 12), (LIFT_ROOM_HALF + Vector2(12, 12)) * 2.0)
	w.build_zone = LIFT_ZONE
	var t := w.cast.add_technician(w,LIFT_ROOM_CENTRE + Vector2(-2.0, -LIFT_ROOM_HALF.y + 3.2))
	t.face_to = t.pos + Vector2(0.0, 20.0)
	_own["technician"] = t
	w.build_zone = Zones.HOME
	w.zones.asleep.append(LIFT_ZONE)  # the room waits, as the bank's market does, until the hero is in it


## The market the hero finds on getting off the tram for the bank, in a zone of its own: an atom (Atom) grown through all its
## founders at once, its stands wrecked as the first market's are, on the open ground beside the gate (a site of the story's

## The towns away from the station, as found like any: a tent city and its keeper, bins and a fire, in a zone of its own, asleep
## until the hero gets there. Who lives in them is the hero's to choose. The bank's keeps a place for its scrap camp beside the
## shuttle's pad.
func _add_towns(w: World) -> void:
	if ecb_region.has_area():
		ecb_market = _add_town(w, ECB_ZONE, BANK_SITE)
		ecb_market.residence.slots["scrap_camp"] = {"at": BANK_CAMP, "front": BANK_CAMP_FRONT}
	if farm_region.has_area():
		farm_market = _add_town(w, FARM_ZONE, FARM_SITE)
	if harbour_region.has_area():
		harbour_market = _add_town(w, HARBOUR_ZONE, HARBOUR_SITE)
		harbour_market.residence.tents_cap = HARBOUR_ROOM


func _add_town(w: World, zone: String, site: Dictionary) -> Machine:
	var city := Atom.seed(w, zone, site.point, site)
	w.build_zone = Zones.HOME
	w.zones.asleep.append(zone)  # its people wait, fresh, until the hero gets there
	return city


## The way from the bank's gate out to the farm town, along the streets.
func farm_way() -> PackedVector2Array:
	if ecb_gate.is_empty() or not farm_region.has_area():
		return PackedVector2Array()
	var way := PackedVector2Array([ECB_GATE])  # (out of the grounds by the gate, to the road)
	way.append_array(roads.route(ECB_GATE, _town_places(FARM_SITE)[0]))
	return way


## The way from the bank's gate out to the harbour town, along the streets.
func harbour_way() -> PackedVector2Array:
	if ecb_gate.is_empty() or not harbour_region.has_area():
		return PackedVector2Array()
	var way := PackedVector2Array([ECB_GATE])
	way.append_array(roads.route(ECB_GATE, _town_places(HARBOUR_SITE)[0]))
	return way


## The walk from the tram's stop above the harbour down to its town: from whichever of its two platforms is the shorter way.
func harbour_stop_way() -> PackedVector2Array:
	var best := PackedVector2Array()
	if not harbour_region.has_area():
		return best
	for r in district.get("routes", []):
		for s in r.stops:
			if str(r.ref) == TRAM and str(s.name) == HARBOUR_STOP:
				var at := Vector2(s.at[0], s.at[1])
				var way := PackedVector2Array([at])
				way.append_array(roads.route(at, _town_places(HARBOUR_SITE)[0]))
				if best.is_empty() or _length(way) < _length(best):
					best = way
	return best


func _length(way: PackedVector2Array) -> float:
	var total := 0.0
	for k in way.size() - 1:
		total += way[k].distance_to(way[k + 1])
	return total


## The taxi's stands on this map, the bank's first (where the taxi waits to begin with).
func _taxi_rows() -> Array:
	return [TAXI_BANK, TAXI_FARM] + ([TAXI_HARBOUR] if harbour_region.has_area() else [])


## The taxi between the bank's gate and the towns further out (once the story opens the service).
func _add_taxi(w: World) -> void:
	if not ecb_region.has_area() or not farm_region.has_area():
		return
	for row in _taxi_rows():
		var stand := _kerbside(row.near, row.side)
		w.taxis.add_stand(row.name, stand.at, stand.sign)
		if w.taxis.cab() == null:
			w.transit.add(Taxis.CAB, "taxi", stand.at, (stand.along as Vector2).angle())


## The kerb of the carriageway nearest `near`, on its side toward `side`: {at (where a car stands, in its outer lane), sign (on
## the pavement beside it), along (the way the street runs)}.
func _kerbside(near: Vector2, side: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for r in district.roads:
		if str(r.get("class", "")) == "pedestrian":
			continue
		var pts := MapSites.pts(r.pts)
		for k in pts.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(near, pts[k], pts[k + 1])
			if near.distance_to(on) < best_d:
				best_d = near.distance_to(on)
				best = {"on": on, "along": (pts[k + 1] - pts[k]).normalized(), "half": float(r.w) * 0.5}
	var out: Vector2 = (best.along as Vector2).orthogonal()
	if out.dot(side - (best.on as Vector2)) < 0.0:
		out = -out
	# (In its outer lane; on a narrow street out onto the verge, far enough from the middle that turning round from there ends on
	# the road again: Transit.u_turn.)
	var half := float(best.half)
	var off := maxf(half - 2.5, float(Vehicle.SPECS.taxi.uturn) - half - 2.0)
	return {"at": best.on + out * off, "sign": best.on + out * (maxf(half, off + 1.8) + 1.0), "along": best.along}


## Barrel fires along the ways to the farms and the harbour, and from the tram's stop down to the harbour town,
## ROUTE_FIRE_GAP apart at most: it is a long way in the cold.
func _add_route_fires(w: World) -> void:
	w.build_zone = ROUTE_ZONE
	for way in [farm_way(), harbour_way(), harbour_stop_way()]:
		_add_fires_along(w, way)
	w.build_zone = Zones.HOME


func _add_fires_along(w: World, way: PackedVector2Array) -> void:
	var since := 0.0  # metres since the last warm place (the bank town's fire, near the gate)
	for k in way.size() - 1:
		var length := way[k].distance_to(way[k + 1])
		var along := (way[k + 1] - way[k]).normalized()
		var from := 0.0
		while since + (length - from) >= ROUTE_FIRE_GAP * 0.9:
			from += ROUTE_FIRE_GAP * 0.9 - since
			since = 0.0
			var at := _beside_the_road(way[k] + along * from, along.orthogonal())
			if w.fires.all(func(f): return f.zone != ROUTE_ZONE or f.pos.distance_to(at) > ROUTE_FIRE_APART):
				facing[w.add_fire(at)] = 0.0
		since += length - from


## The nearest dry ground off the carriageways and out of the buildings, to one side or the other of `p` on a street.
func _beside_the_road(p: Vector2, across: Vector2) -> Vector2:
	var walls: Array = district.buildings.map(func(b): return MapSites.pts(b.poly))
	for slide in [0.0, 12.0, -12.0, 24.0, -24.0]:  # (further along, where the way runs through a building)
		for by in [4.0, -4.0, 6.0, -6.0, 8.0, -8.0, 10.0, -10.0]:
			var at: Vector2 = p + across * by + across.orthogonal() * slide
			if OsmWater.wet(district.get("water", {}), at) or walls.any(func(poly): return Geometry2D.is_point_in_polygon(at, poly)):
				continue
			if district.roads.all(func(r): return _off_road(at, r)):
				return at
	return p + across * 3.0


func _off_road(at: Vector2, road: Dictionary) -> bool:
	var pts := MapSites.pts(road.pts)
	for k in pts.size() - 1:
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1])) < float(road.w) * 0.5 + 0.6:
			return false
	return true


## A barrel fire on the plaza beside the main entrance, where the shuttle lets the hero off (see Cold). (The bank's town has its
## atom's own.)
func _add_plaza_fire(w: World) -> void:
	if ecb_gate.is_empty():
		return
	w.build_zone = ECB_ZONE
	var out: Vector2 = ((ecb_gate.entrance as Vector2) - (ecb.door as Vector2)).normalized()  # (from the door, onto the plaza)
	var aside := Vector2(-out.y, out.x)
	if aside.x > 0.0:  # (to the west of it: the shuttle comes in from the east)
		aside = -aside
	var at: Vector2 = (ecb_gate.entrance as Vector2) + aside * 5.0
	facing[w.add_fire(at)] = atan2(out.x, out.y)
	w.build_zone = Zones.HOME


func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


func story() -> bool:
	return true


## The golf cart is the story's own, drawn and ridden by it (QuestController).
func own_rides() -> Array:
	return ["shuttle"]


## The tram at the station is the letter quest's until it has taken the hero to the bank: it waits for them there, and where it
## breaks down. After that it is anyone's, like the one the other way.
func held(w: World, called: String) -> bool:
	return called == TRAM_QUEST and not w.quests.done("rode_on")


func title() -> String:
	return "Frankfurt, Bahnhofsviertel to the old town"


func landmarks(w: World) -> Array:
	var marks: Array = []
	marks.append({"pos": market.pos, "label": "tent city", "color": Color(0.45, 0.35, 0.6)})
	if not w.hospitals.is_empty():
		marks.append({"pos": w.hospitals[0].pos, "label": "medical tent", "color": Color(0.9, 0.25, 0.25)})
	var station: Array = w.bins.filter(func(b): return b.kind == "organics" and b.zone == w.bins[0].zone)
	if not station.is_empty():
		marks.append({"pos": station[0].pos, "label": "bins", "color": Color(0.35, 0.7, 0.4)})
	var tram := w.transit.vehicle(TRAM_QUEST)
	if tram != null:
		marks.append({"pos": tram.home, "label": "tram %s" % TRAM, "color": TRAM_COLOUR})
	if not bike_shop.is_empty():
		marks.append({"pos": bike_shop.door, "label": "bike shop", "color": Color(0.3, 0.5, 0.85)})
	if not skate_shop.is_empty():
		marks.append({"pos": skate_shop.door, "label": "skate shop", "color": Color(0.9, 0.5, 0.2)})
	for pair in [[ecb_market, "bank town"], [farm_market, "farm town"], [harbour_market, "harbour town"]]:
		if pair[0] != null:
			marks.append({"pos": pair[0].pos, "label": pair[1], "color": Color(0.45, 0.35, 0.6)})
	for stand in w.taxis.stands:
		marks.append({"pos": stand.sign, "label": "taxi", "color": Color(1.0, 0.8, 0.15)})
	return marks


## A spot `dist` metres in front of a stand (on the customers' side, toward the middle of the street) and
## the yaw that faces the stand from there. Tests and the capture tool stand here instead of guessing
## which way the street runs.
func front_of(m: Machine, dist: float) -> Dictionary:
	var spot: Vector2 = m.pos + m.front * dist
	var to := m.pos - spot
	return {"pos": spot, "yaw": atan2(-to.x, -to.y)}


## `from` moved `along` metres down the forecourt (the way the market runs) and `lateral` metres across it (positive toward the
## station).
func offset_on_street(from: Vector2, along: float, lateral: float) -> Vector2:
	var dir := _forecourt_dir()
	return from + dir * along + _toward_station() * lateral


## The way the market runs along the forecourt (the hero faces it as they begin).
func street_dir() -> Vector2:
	return _forecourt_dir()


func _forecourt_dir() -> Vector2:
	return FORECOURT_DIR.normalized()


## Across the forecourt, toward the station's front.
func _toward_station() -> Vector2:
	var dir := _forecourt_dir()
	return Vector2(-dir.y, dir.x)


## A point on the forecourt: `along` metres from the market's middle the way it runs, `across` metres toward the station.
func _fore(along: float, across: float) -> Vector2:
	return offset_on_street(FORECOURT, along, across)
