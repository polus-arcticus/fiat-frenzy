## CONTROLLER. The story's world: its tiles (StoryGround: the same maps and the same builder as any world's, TileLanding), and
## what is the story's on top. Its first market is an atom on the station forecourt (Atom), found as any is: a tent city and its
## keeper, its bins and a fire. The town comes as the hero puts up tents, choosing who comes to each (Workers), every stand
## wrecked and every owner broke: nothing runs until the player funds it (the tutorial walks them through it). Three more towns
## stand further out, and the story's own: the medical tent and its ambulance, the bike and skate shops, Mr. Nobody, tram 11 to
## the bank, the bank's gate, golf cart and lift. Every other tile has its streets and its littered bins. It only builds the
## model; the game controller makes views for what it finds.
class_name Scenario
extends TileLanding

const STREET := "Kaiserstraße"

## The building the bike shop is in: a four-cornered block 15 m back from the street, just past the start.
const BIKE_SHOP_BUILDING := 174326357
## Mr. Nobody's house: a building on Battonnstraße, a little way along from the museum (which is left alone).
const SAGE_STREET := "Battonnstraße"
const SAGE_BUILDING := 249389854
## The story begins on the station forecourt (Emilie-und-Oskar-Schindler-Platz): a point on it (StoryPlaces.FORECOURT),
## and the way it runs, in front of the arched train halls, between them and the road. Distances along it (`_fore`) are from
## the middle that way.
const FORECOURT_NAME := "Emilie-und-Oskar-Schindler-Platz"
const FORECOURT_DIR := Vector2(0.8, 0.6)
## The first market is a ring on the square (Atom.ring_middle), its middle here: back toward the trams, where the paving has
## room for it clear of the station's front, the road and the rails. Its way in faces where the hero begins.
const RING_ALONG := -12.0
const RING_ACROSS := 2.0   # (toward the station)
const START_ALONG := -34.0
const HAULER_FIRE_GAP := 70.0  # metres between the fires on chapter 1's walk: the hero's warmth lasts about 50 s in the open
const FIRST_BLOCK_STALL := 16.0  # metres from where chapter 1's hero wakes to its water stall, down the street
const FIRST_BLOCK_FLOAT := 30.0  # what a chapter 1 seller has: enough to pay a hauler for a few loads (Hauling.spendable keeps $10 back)
const SECOND_BLOCK_STALL := 55.0  # and to its baker: over Weserstraße (31 m down), in the next block
const ORGANICS_WAITING := 20   # leftovers in the bin beside them: two lessons' worth
const THIRD_BLOCK_DEPOT := 160.0  # and to the bottle depot: over Elbestraße (137 m down)
const BOTTLES_WAITING := 30    # in the recycling bin beside it: enough for a coat and, later, a board
const FOURTH_BLOCK_STALL := 270.0  # and to the thrift stall: over Moselstraße (248 m down)
const SCRAP_WAITING := 20      # in the garbage bin beside it
# Past Moselstraße the walk to the square turns off; the last three stand straight on down Kaiserstraße, each with a fire.
const CAMP_DOWN := 310.0
const BENCH_DOWN := 345.0   # (short of the road and tram line that cross at 370-410)
const TOILET_DOWN := 440.0  # (over them, on the square)
const STREET_BED := Vector2(-9.0, -7.0)  # from the water stall to the bed kept for the hero: up Weserstraße, north (-y) of it
const HAULER_UP :=90.0  # how far up Kaiserstraße from the bike shop, away from the square, chapter 1's hero wakes (the user's pick)
const WRECK_ALONG := 34.0
const WRECK_OFF := 4.0     # (toward the road)
const HOSPITAL_ALONG := 12.0  # past the ring
const HOSPITAL_OFF := 2.0     # (toward the road)
## The bank's town's site (Atom.seed): its grounds taken as a street this wide, with its far edge this far across it.
const SITE_WIDTH := 8.0
const SITE_LINE := 12.0
const ECB_STREET := "Sonnemannstraße"
const ECB_BUILDING := 156432555  # the European Central Bank
const LIFT_ZONE := QuestBook.LIFT_ZONE    # the room the bank's lift goes up to: a zone of its own, built far off the map
## The towns further out, by zone: the tile each one's tents stand on (the first market's: StoryGround.HOME_TILE).
static var ECB_ZONE := zone_at(StoryPlaces.BANK)
static var FARM_ZONE := zone_at(StoryPlaces.FARM)
static var HARBOUR_ZONE := zone_at(StoryPlaces.HARBOUR)
const LIFT_ROOM_HALF := Vector2(8.0, 7.0)  # half its width (x) and depth (y)
const ECB_GATE_INTO := Vector2(0.26, 0.97)  # the way into the bank's grounds from its gate (StoryPlaces.ECB_GATE)
## The bank's town (Atom.seed): in the grounds just east of the shuttle's pad, a short walk from the tram's stop through the
## gate. The map has no street there, so the story lays one out (a place clear of its buildings, the gate and the shuttle's
## way). Its scrap camp is kept apart from the rest, right beside the pad (StoryPlaces.BANK_CAMP), where the hero steps off the cart.
static var BANK_SITE := {"point": StoryPlaces.BANK, "along": Vector2(-0.5, -0.866), "out": Vector2(0.866, -0.5),
	"width": SITE_WIDTH, "line": SITE_LINE, "street": "the bank's forecourt"}
const BANK_CAMP_FRONT := Vector2(-0.970143, -0.242536)  # (its counter toward the pad)
## The farm town: by the road through the allotments and glasshouses of Im Bärengarten, over the Main from the bank (by the
## Osthafen's bridge), with farm land on every side within a farmer's walk.
static var FARM_SITE := {"point": StoryPlaces.FARM, "along": Vector2(0.99998, -0.006329), "out": Vector2(0.006329, 0.99998),
	"width": 12.0, "line": 12.0, "street": "Im Bärengarten"}
## The harbour town: on Lindleystraße by the city's recycling centre, among the recycling firms and steel traders at the east end
## of the harbour, where the works will be. A works town needs more people than most, so its tent city holds HARBOUR_ROOM tents.
static var HARBOUR_SITE := {"point": StoryPlaces.HARBOUR, "along": Vector2(0.891301, -0.453412), "out": Vector2(0.453412, 0.891301),
	"width": 6.0, "line": 12.0, "street": "Lindleystraße"}
const HARBOUR_ROOM := 12
const HARBOUR_STOP := "Riederhöfe" # the tram's stop nearest it, the line's last on this map
const ROUTE_FIRE_APART := 14.0  # two ways share a stretch: no second fire where one already stands
## Metres between warm places along the way from the bank to the farms: the hero's walk in an old coat before the cold takes
## them (Cold), and less than a camp bike covers in a bare coat-less spell.
const ROUTE_FIRE_GAP := 300.0
## Tram line 11, both ways: a car each way, waiting at the station and at the bank's end. Each goes round: off one edge of the
## map, on at the other. The eastbound one is the letter quest's first (`held`): it takes the hero to TRAM_BREAKS_AT, breaks
## down outside Mr. Nobody's house, and, mended, goes on to TRAM_BANK_AT.
const TRAM := "11"
const TRAM_COLOUR := Color(0.80, 0.14, 0.50)  # (the story's choice: the map gives the line none)
const TRAM_QUEST := "tram_east"
const TRAM_BREAKS_AT := "Börneplatz"
const TRAM_BANK_AT := "Ostbahnhof/Sonnemannstraße"
const TRAM_WAITS := {"tram_east": "Hauptbahnhof", "tram_west": TRAM_BANK_AT}
const TRAM_STOP_REACH := 5.0
const SHOP_CLEAR := 3.0  # metres between the points along the shuttle's way kept clear of litter

## Who is who, by role: the story's own people ("bike_shop", "skate_shop", "sage", "doorman", "receptionist", "technician"), the
## market's tent keeper ("tent"), and whichever workers have come so far (WORKER_CAST: "depot", "medic", "runners" (a
## list), "lemonade", "bakery", "thrift", "camp", "farmer"; the first of each), and the same of the bank's town ("ecb_") and
## the farm town ("farm_").
## Looked up afresh each time: the market grows in play, a tent at a time (Atom, Workers).
var cast: Dictionary:
	get:
		return _cast_now()
## The workers' roles (Workers), by the name the story calls them.
const WORKER_CAST := {"bottle_depot": "depot", "first_aid": "medic", "runner": "runners", "water_stand": "lemonade",
	"bakery": "bakery", "thrift_stall": "thrift", "scrap_camp": "camp", "electronics_bench": "electronics", "grain_gardener": "farmer", "fruit_gardener": "farmer"}
var market_city: Machine # the tent city of the first market (the atom on the station forecourt)...
var ecb_market: Machine  # ...of the town at the bank...
var farm_market: Machine # ...of the farm town...
var harbour_market: Machine # ...and of the harbour town
var hospital: Hospital   # the medical tent, the story's own (its ambulance brings the hero in: Rescue)
var route_fires: Array[BarrelFire] = []  # the fires along the ways to the towns further out (StoryTransit)
var _own := {}           # the story's own people, by role
var _world: World
var wreck_pos := Vector2.ZERO  # where the helicopter ends up, in the street beyond the market
var wreck_yaw := 0.0
var gun_rest := Vector2.ZERO   # where the money gun lands: just ahead of where the player begins
## The chapter the story begins at (StoryChapters; WorldStore records it for a world). From the first, the hero begins from
## nothing (no money, no gun) up Kaiserstraße, with the tent city's stands wrecked and no cart runner among them: they are the
## hauler. From the second, as the story has always begun: by the helicopter's crash, the money gun in hand.
var chapter := StoryChapters.SETTLING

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
var lift := {}  # the lift in the plaza ({pos, facing}) and the room it goes up to ({centre, half}); empty if the map has no bank
var roads: RoadGraph  # the streets (the world's road graph, once built)
var routes: StoryTransit  # the ways about town: the tram, the shuttle, the taxi, the walks to the towns


## `maps`: the story's tiles' maps, by key (StoryGround.load_tiles).
func _init(maps: Dictionary) -> void:
	super()
	routes = StoryTransit.new(self)
	var trams := StoryGround.tram_routes(maps)
	var amended: Array = []  # [key, map], the station's first
	for k in StoryGround.keys():
		amended.append([k, StoryGround.amended(maps[k], k, trams)])
	district = TileLanding.join(amended.map(func(a): return a[1]))
	district["routes"] = trams
	bike_shop = MapSites.plan_door(district, BIKE_SHOP_BUILDING, STREET)
	sage_house = MapSites.plan_door(district, SAGE_BUILDING, SAGE_STREET)
	var next_door := MapSites.neighbour(district, bike_shop, STREET)
	skate_shop = MapSites.plan_door(district, next_door, STREET) if next_door >= 0 else {}
	ecb = MapSites.plan_door(district, ECB_BUILDING, ECB_STREET)
	ecb_stop = _plan_ecb_stop()
	ecb_gate = SecurityGate.plan(ecb_stop, ecb)
	var cuts := StoryGround.cuts([BANK_SITE, FARM_SITE, HARBOUR_SITE], ecb_gate, routes.taxi_rows())
	for a in amended:
		var middle: Array = TileKey.middle(a[0])
		add(a[0], StoryGround.cleared(a[1], cuts), middle[0], middle[1])
	_first()
	district = TileLanding.join(places.map(func(p): return p.district))  # (the story reads its places off all of them together)
	district["routes"] = trams


## The tile that holds `p`: its zone.
static func zone_at(p: Vector2) -> String:
	return TileKey.at(StoryPlaces.REGION, p)


## The story's four towns' sites, by the tile each stands on (the station's first).
func sites() -> Dictionary:
	return {StoryGround.HOME_TILE: market_site(), ECB_ZONE: BANK_SITE, FARM_ZONE: FARM_SITE, HARBOUR_ZONE: HARBOUR_SITE}


# The story's own tiles have no branch doors: its upgrade room is the ECB's.
func _has_branch(place: Dictionary) -> bool:
	return not place.key in StoryGround.keys()


# A camp only where the story has a town; every other tile is streets and bins.
func _site(_map: Dictionary, tile_key: String, _shape: Landform, _chosen: Vector2) -> Dictionary:
	return sites().get(tile_key, {})


## The bank's end of the tram ride: the eastbound line's stop for it (TRAM_BANK_AT), and the doorman at the gate across the road.
func _plan_ecb_stop() -> Dictionary:
	if ecb.is_empty():
		return {}
	for route in district.get("routes", []):
		if not StoryTransit.eastbound(route):
			continue
		for s in route.stops:
			if str(s.name) == TRAM_BANK_AT:
				var into := ECB_GATE_INTO.normalized()
				return {"at": Vector2(s.at[0], s.at[1]), "doorman": StoryPlaces.ECB_GATE, "doorman_faces": StoryPlaces.ECB_GATE - into * 20.0}
	return {}


## The station has its entrance hall open to walkers (StationHall).
func outlines(building: Dictionary) -> Array:
	return StationHall.solid(MapSites.pts(building.poly)) if int(building.id) == StationHall.BUILDING else super(building)


## Which buildings get a door cut into them, for CityBuilder: {building id: {edge, t, width, height}}.
func openings() -> Dictionary:
	var out := {}
	for layout in [bike_shop, skate_shop, sage_house]:
		if not layout.is_empty():
			out[layout.id] = {"edge": layout.edge, "t": layout.t, "width": MapSites.DOOR_WIDTH, "height": MapSites.DOOR_HEIGHT}
	return out


func build() -> World:
	var dir := _forecourt_dir()
	var station := _toward_station()
	start = _fore(START_ALONG, RING_ACROSS)  # outside the ring's way in, the tent city straight across: a real first walk
	start_yaw = atan2(-dir.x, -dir.y)
	if from_nothing() and not bike_shop.is_empty():  # (up Kaiserstraße, whichever way from the shop leads away from the square, facing back down it)
		var spot: Vector2 = bike_shop.door + bike_shop.out * 9.0
		var ring := _fore(RING_ALONG, RING_ACROSS)
		var way: Vector2 = bike_shop.along
		if (spot + way * HAULER_UP).distance_to(ring) < (spot - way * HAULER_UP).distance_to(ring):
			way = -way
		start = spot + way * HAULER_UP
		start_yaw = atan2(way.x, way.y)  # (facing `-way`, down the street toward the square: a heading f is the yaw atan2(-f.x, -f.y))
	wreck_pos = _fore(WRECK_ALONG, -WRECK_OFF)  # on the square, under the arched halls
	wreck_yaw = start_yaw + 0.5
	gun_rest = start + dir * 3.4
	route_fires.clear()
	var w := super()  # (the tiles: their ground, the four towns as found, and the bins all over)
	_world = w
	roads = w.roads
	w.zones.home_town = StoryGround.HOME_TILE
	w.clock.time = 0.033 * Clock.DAY_SECONDS  # 6:47 in the morning, the time the intro names
	w.passersby.near_hero = false
	# The medical tent on the forecourt past the market, its open end to the square:
	# where the hero is brought when they collapse (the story's own: an atom's is a first aid post).
	var clinic := _fore(HOSPITAL_ALONG, -HOSPITAL_OFF)
	w.build_zone = zone_at(clinic)
	hospital = w.add_hospital(clinic, station)
	facing[hospital] = atan2(-station.x, -station.y)
	facing[w.ambulances[0]] = dir.angle() * -1.0 + PI / 2.0
	_add_bike_shop(w)
	_add_sage(w)
	_add_doorman(w)
	_add_skate_shop(w)
	_add_shuttle_and_reception(w)
	_add_lift(w)
	_add_plaza_fire(w)
	routes.add_route_fires(w)
	routes.add_trams(w)
	routes.add_taxi(w)
	for layout in [bike_shop, skate_shop, sage_house]:  # the shops and the sage's house are warm inside
		if not layout.is_empty():
			w.heating.add_building(layout.poly)
	for room in StationHall.rooms():
		w.heating.add_building(room)
	for prop in LandmarkStyles.PROPS:  # nobody walks through a fountain
		var ground := Landmarks.footprint(prop)
		if not ground.is_empty():
			w.nav.add_static(zone_at(prop.at), ground)
	for gate in StoryPlaces.STATION_GATES:  # the station's traffic: through its doors, across the square, to and from the tram's stops
		w.passersby.gates.append({"zone": StoryGround.HOME_TILE, "at": gate, "kind": "station"})
	for at in routes.station_stops():
		w.passersby.gates.append({"zone": StoryGround.HOME_TILE, "at": at, "kind": "stop"})
	for city in [ecb_market, farm_market, harbour_market]:
		w.zones.asleep.append(city.zone)  # their people wait, fresh, until the hero gets there
	if from_nothing():  # (the tent city's workers are all here, wrecked and broke as ever, but no cart runner: the hero is the hauler)
		Atom.grow(w, market_city, -1, ["runner", "water_stand", "bakery", "thrift_stall", "scrap_camp", "electronics_bench"])
		for d in w.lodging.housed(market_city):  # (each vendor has what mending their stand costs: they do it themselves, as they do)
			var stand := w.machine_of(d)
			if stand != null and stand != market_city and not stand.working:
				w.levels.give(d, stand.repair_needs())
	if from_nothing() and not bike_shop.is_empty():  # (the hero wakes by their own barrel fire: the cold would have them down in under a minute)
		w.build_zone = zone_at(start)
		facing[w.add_fire(start + (bike_shop.along as Vector2).orthogonal().normalized() * 2.0)] = start_yaw
		routes.add_fires_along(w, roads.route(start, market_city.pos), HAULER_FIRE_GAP)  # (and a fire every so often down the street to the square)
		_first_block(w, roads.route(start, market_city.pos))  # (and the first block: a water stall and its tap, for the first lesson)
		_second_block(w, roads.route(start, market_city.pos))
		_third_block(w, roads.route(start, market_city.pos))
		_fourth_block(w, roads.route(start, market_city.pos))
		_last_blocks(w, roads.route(start, market_city.pos))
	w.build_zone = zone_at(start)
	# (Nobody of the story's own is housed in the tent city: the shop owners live in their shops, Mr. Nobody in his house, the
	# bank's people at the bank, and the bankers come later, by helicopter. Its tents are the town's workers'.)
	return w


# Chapter 1's first block, a few steps from where the hero wakes along `way` (the street down to the square): a water stall, its
# seller floated enough to pay a hauler's fee, and a tap beside it. The first lesson is to carry water from the one to the
# other. (The ring has no water seller in this chapter: this one is the cast's "lemonade".)
func _first_block(w: World, way: PackedVector2Array) -> void:
	var down: Vector2 = (way[1] - way[0]).normalized() if way.size() > 1 else -(bike_shop.along as Vector2)
	var pavement: Vector2 = -(bike_shop.out as Vector2)  # (the building side of the street)
	var at := start + down * FIRST_BLOCK_STALL + pavement * 3.0
	w.build_zone = zone_at(at)
	var seller := w.add_stall("water_stand", at, bike_shop.out, FIRST_BLOCK_FLOAT, true, false)  # (working, and empty: nothing to pour yet)
	seller.make_needless()  # (they stay at their counter: with nobody to buy from until the hero hauls, they collapsed in the street)
	_own["lemonade"] = seller
	var dry := w.machine_of(seller)
	dry.input.take("water", dry.input.count("water"))  # (its still stands cold until the hero hauls water in: WaterWorks)
	w.add_bin("fountain", at + down * 4.5)
	var medic := w.add_first_aid(at + STREET_BED, bike_shop.out)  # (a bed close to the lessons, so passing out does not carry the hero off to the square)
	medic.make_needless()
	w.hospitals.back().for_hero = true


# One of chapter 1's stalls down the street: `along` metres from where the hero wakes, its owner floated as the water seller is and
# staying at the counter, nothing to work with but a bin of `bin` beside it, and `shelf` of its goods already made (for what is
# slow to make). The cast's `role`. A stall of this chapter is the only one of its kind: the ring has none.
func _street_stall(w: World, way: PackedVector2Array, along: float, kind: String, role: String, bin: String, waiting: int, shelf := 0) -> Vector2:
	var down := _down_street(way)
	var at := start + down * along - (bike_shop.out as Vector2) * 3.0
	w.build_zone = zone_at(at)
	var owner := w.add_stall(kind, at, bike_shop.out, FIRST_BLOCK_FLOAT, true, false)
	owner.make_needless()
	_own[role] = owner
	var m := w.machine_of(owner)
	for raw in m.recipe:
		m.input.take(raw, m.input.count(raw))
	m.output.take(m.item, m.stock())
	m.output.add(m.item, shelf)
	w.add_bin(bin, at + down * 4.5, waiting)
	return at


# The baker, over the first cross street: leftovers go in, and the first loaf is bought.
func _second_block(w: World, way: PackedVector2Array) -> void:
	_street_stall(w, way, SECOND_BLOCK_STALL, "bakery", "bakery", "organics", ORGANICS_WAITING)


# And the block after: a bottle depot with a recycling bin beside it, where the hero earns their first real money. (The tent
# city keeps its own depot, which its people live by: this one comes after it, so the town's fund and its collectors are the
# ring's as before. The cast's "street_depot".)
func _third_block(w: World, way: PackedVector2Array) -> void:
	var down := _down_street(way)
	var at := start + down * THIRD_BLOCK_DEPOT - (bike_shop.out as Vector2) * 3.0
	w.build_zone = zone_at(at)
	var attendant := w.add_bottle_depot(at, bike_shop.out)
	_own["street_depot"] = attendant
	w.add_bin("recycling", at + down * 4.5, BOTTLES_WAITING)


# And after that the tailor, with one coat already on the shelf (a coat is two minutes' work, and the lesson is to wear one).
func _fourth_block(w: World, way: PackedVector2Array) -> void:
	_street_stall(w, way, FOURTH_BLOCK_STALL, "thrift_stall", "thrift", "garbage", SCRAP_WAITING, 1)


# The scrap mechanic, the electronics repairer and the wasteman, on down Kaiserstraße to the station: a board and a battery
# ready on their shelves, and a fire by each, off the lit walk as they are.
func _last_blocks(w: World, way: PackedVector2Array) -> void:
	var down := _down_street(way)
	for stall in [[CAMP_DOWN, "scrap_camp", "camp", "garbage", SCRAP_WAITING, 1], [BENCH_DOWN, "electronics_bench", "electronics", "garbage", SCRAP_WAITING, 1],
			[TOILET_DOWN, "compost_toilet", "wasteman", "organics", ORGANICS_WAITING, 0]]:
		var at := _street_stall(w, way, stall[0], stall[1], stall[2], stall[3], stall[4], stall[5])
		facing[w.add_fire(at - down * 5.5 + (bike_shop.out as Vector2) * 1.5)] = start_yaw


# The street from where chapter 1's hero wakes, the way `way` (the walk to the square) sets off.
func _down_street(way: PackedVector2Array) -> Vector2:
	var along: Vector2 = bike_shop.along
	return along if way.size() < 2 or along.dot(way[1] - way[0]) > 0.0 else -along


# A tile of the story's: its town, where it has one, and its littered bins, kept clear of the story's own places.
func _seed(w: World, place: Dictionary) -> void:
	var taken := _story_spots()
	if not place.site.is_empty():
		var city := Atom.seed(w, place.key, place.site.point, place.site)
		if place.key == StoryGround.HOME_TILE:
			market_city = city
		elif place.key == ECB_ZONE:
			ecb_market = city
			city.residence.slots["scrap_camp"] = {"at": StoryPlaces.BANK_CAMP, "front": BANK_CAMP_FRONT}
		elif place.key == FARM_ZONE:
			farm_market = city
		else:
			harbour_market = city
			city.residence.tents_cap = HARBOUR_ROOM
		taken.append_array(_around(w, city))
	_litter(w, place, taken)


# Where the story's own things will stand, which no bin may.
func _story_spots() -> Array:
	var out: Array = [start, gun_rest, wreck_pos, _fore(HOSPITAL_ALONG, -HOSPITAL_OFF)]
	for layout in [bike_shop, skate_shop, sage_house]:
		if not layout.is_empty():
			out.append(layout.door)
	for stand in routes.taxi_rows():
		out.append(stand.near)
	if not ecb_gate.is_empty():
		out.append_array([ecb_gate.guard, ecb_gate.entrance, ecb_gate.reception])
		var way := PackedVector2Array([ecb_gate.pad]) + (ecb_gate.route as PackedVector2Array) + PackedVector2Array([ecb_gate.entrance])
		for k in way.size() - 1:
			for i in ceili(way[k].distance_to(way[k + 1]) / SHOP_CLEAR) + 1:
				out.append(way[k].move_toward(way[k + 1], i * SHOP_CLEAR))
	return out


# (The story's passersby are the station's: `build` says where they come and go.)
func _crowd(_w: World, _place: Dictionary) -> void:
	pass


# (The story runs its own lines: `build`.)
func _run_lines(_w: World) -> void:
	pass


# (The hero begins on the forecourt: `build`.)
func _quests(w: World) -> void:
	QuestBook.shelve(w)  # (the letter and what follows it; the tutorial is added once it is known how the game begins: StoryBoot)


func _start() -> void:
	pass


## The first market's site (Atom.seed): a ring on the forecourt. Not found on the map by SiteFinder, so it is the story's to
## say (StoryPlaces.FORECOURT, RING_ALONG, RING_ACROSS).
func market_site() -> Dictionary:
	var site := StreetFrame.ring_site(_fore(RING_ALONG, RING_ACROSS), -_forecourt_dir())
	site["street"] = FORECOURT_NAME
	return site


## Who is who now: the story's own, the tent keepers, and the founders who have come (`cast`).
func _cast_now() -> Dictionary:
	var out := _own.duplicate()
	if _world == null:
		return out
	for pair in [["", market_city], ["ecb_", ecb_market], ["farm_", farm_market], ["harbour_", harbour_market]]:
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


## The bike shop: its owner behind a counter inside the building, facing the door.
func _add_bike_shop(w: World) -> void:
	if bike_shop.is_empty():
		return
	var inward: Vector2 = bike_shop.inward
	var counter: Vector2 = (bike_shop.door as Vector2) + inward * minf(bike_shop.depth * 0.55, 9.0)
	_add_shop(w, "bike_shop", "Bike shop owner", counter, inward, 800.0)


## The skate shop, next to the bike shop: its owner behind a counter, like the bike shop's.
func _add_skate_shop(w: World) -> void:
	if skate_shop.is_empty():
		return
	var inward: Vector2 = skate_shop.inward
	var counter: Vector2 = (skate_shop.door as Vector2) + inward * minf(skate_shop.depth * 0.55, 9.0)
	_add_shop(w, "skate_shop", "Skate shop owner", counter, inward, 600.0)


# A shop of the story's own, its owner behind a counter `inward` of the door: the customers are on the door side.
func _add_shop(w: World, kind: String, called: String, counter: Vector2, inward: Vector2, wallet: float) -> void:
	w.build_zone = zone_at(counter)
	var owner := w.add_stall(kind, counter, -inward, wallet)
	owner.profession = called
	facing[w.machine_of(owner)] = atan2(inward.x, inward.y)  # the yaw that faces its front
	_own[kind] = owner


## Mr. Nobody, standing on the pavement outside his door, looking along the street.
func _add_sage(w: World) -> void:
	if sage_house.is_empty():
		return
	var out: Vector2 = sage_house.out
	var at: Vector2 = (sage_house.door as Vector2) + out * 2.6
	w.build_zone = zone_at(at)
	var sage := w.cast.add_sage(w, at)
	sage.face_to = sage.pos + out * 20.0
	_own["sage"] = sage
	# He waits for a guest in the middle of his room, on the line in from his door (so the way there is straight).
	w.sage.set_house(sage_house.poly, (sage_house.door as Vector2) + (sage_house.inward as Vector2) * minf(5.0, float(sage_house.depth) * 0.5))


## The European Central Bank's doorman, on the pavement outside the front wall.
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
	w.build_zone = zone_at(at)
	var d := w.cast.add_doorman(w, at)
	d.face_to = faces
	_own["doorman"] = d


## The shuttle, waiting inside the gate, and the receptionist at the bank's door.
func _add_shuttle_and_reception(w: World) -> void:
	if ecb_gate.is_empty():
		return
	w.build_zone = zone_at(ecb_gate.pad)
	routes.add_shuttle(w)
	w.build_zone = zone_at(ecb_gate.reception)
	var r := w.cast.add_receptionist(w, ecb_gate.reception)
	r.face_to = (ecb_gate.reception as Vector2) + (ecb.out as Vector2) * 20.0
	_own["receptionist"] = r


## The lift in the plaza beside the receptionist's desk, and the room it goes up to: a stage-set room of its own, in a zone of its
## own, where the instrument technician waits at his bench. A pair of doorways (see Portals) carries the hero between.
func _add_lift(w: World) -> void:
	if ecb_gate.is_empty():
		return
	var out: Vector2 = ecb.out
	var along: Vector2 = ecb.along
	var c := StoryPlaces.LIFT_ROOM
	var h := LIFT_ROOM_HALF
	var below := c + Vector2(0.0, h.y - 2.6)  # by the room's back wall, facing into it
	var door_up := Portal.new((ecb_gate.reception as Vector2) + along * 6.0, out, "Lift")
	var door_down := Portal.new(below, Vector2(0.0, -1.0), "Lift down")
	door_up.zone = zone_at(door_up.pos)
	door_down.zone = LIFT_ZONE
	w.portals.add_pair(door_up, door_down)
	w.cast.lift = door_up
	w.heating.add_building(PackedVector2Array([c - h, c + Vector2(h.x, -h.y), c + h, c + Vector2(-h.x, h.y)]))  # (warm upstairs)
	w.heating.add_building(ecb.poly)  # and the bank itself
	lift = {"up": door_up, "down": door_down, "centre": c, "half": h}
	w.banks.benches.append(Banks.bench_in(c, h))  # (the story's gun bench)
	w.zones.regions[LIFT_ZONE] = Rect2(c - h - Vector2(12, 12), (h + Vector2(12, 12)) * 2.0)
	w.build_zone = LIFT_ZONE
	var t := w.cast.add_technician(w, c + Vector2(-2.0, -h.y + 3.2))
	t.face_to = t.pos + Vector2(0.0, 20.0)
	_own["technician"] = t
	w.zones.asleep.append(LIFT_ZONE)  # the room waits, as the towns do, until the hero is in it


## A barrel fire on the plaza beside the main entrance, where the shuttle lets the hero off (see Cold). (The bank's town has its
## atom's own.)
func _add_plaza_fire(w: World) -> void:
	if ecb_gate.is_empty():
		return
	var out: Vector2 = ((ecb_gate.entrance as Vector2) - (ecb.door as Vector2)).normalized()  # (from the door, onto the plaza)
	var aside := Vector2(-out.y, out.x)
	if aside.x > 0.0:  # (to the west of it: the shuttle comes in from the east)
		aside = -aside
	var at: Vector2 = (ecb_gate.entrance as Vector2) + aside * 5.0
	w.build_zone = zone_at(at)
	facing[w.add_fire(at)] = atan2(out.x, out.y)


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


func spec() -> Dictionary:
	return {"kind": "story", "chapter": chapter}


## Does the hero begin this chapter from nothing (StoryChapters.from_nothing)?
func from_nothing() -> bool:
	return StoryChapters.from_nothing(chapter)


func map_district() -> Dictionary:
	return district


func landmarks(w: World) -> Array:
	var marks: Array = []
	marks.append({"pos": market_city.pos, "label": "tent city", "kind": "tents"})
	if not w.hospitals.is_empty():
		marks.append({"pos": w.hospitals[0].pos, "label": "medical tent", "kind": "aid"})
	var station: Array = w.zones.bins_in(market_city.zone).filter(func(b): return b.kind == "organics" and b.source != "litter")
	if not station.is_empty():
		marks.append({"pos": station[0].pos, "label": "bins", "kind": "bins"})
	var tram := w.transit.vehicle(TRAM_QUEST)
	if tram != null:
		marks.append({"pos": tram.home, "label": "tram %s" % TRAM, "kind": "stop", "color": TRAM_COLOUR})
	if not bike_shop.is_empty():
		marks.append({"pos": bike_shop.door, "label": "bike shop", "kind": "bike_shop"})
	if not skate_shop.is_empty():
		marks.append({"pos": skate_shop.door, "label": "skate shop", "kind": "skate_shop"})
	for pair in [[ecb_market, "bank town"], [farm_market, "farm town"], [harbour_market, "harbour town"]]:
		if pair[0] != null:
			marks.append({"pos": pair[0].pos, "label": pair[1], "kind": "tents"})
	for stand in w.taxis.stands:
		marks.append({"pos": stand.sign, "label": "taxi", "kind": "taxi"})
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
	return offset_on_street(StoryPlaces.FORECOURT, along, across)
