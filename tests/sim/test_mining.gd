## Sim tests: mining (2026-12-09). The map's mining ground (OsmFarms: quarries, mapped shafts, adits and oil wells), and the miner: a
## pit of each resource (Catalog.MINES) that a worker, chosen on the tent screen, digs on mining ground only, as a hobbyist and then
## in a small mine and a mine. A made-up Overpass answer in the tile's own coordinates stands in for the server.
extends TestCase


func _way(id: int, tags: Dictionary, pts: Array) -> Dictionary:
	var geom := pts.map(func(p):
		var at := Fixtures.tile_point(p[0], p[1])
		var ll: Array = TileKey.lat_lon(at, TileKey.region_of(Fixtures.tile_key()))
		return {"lat": ll[0], "lon": ll[1]})
	geom.append(geom[0])
	return {"type": "way", "id": id, "tags": tags, "geometry": geom}


func _node(id: int, tags: Dictionary, x: float, y: float) -> Dictionary:
	var at := Fixtures.tile_point(x, y)
	var ll: Array = TileKey.lat_lon(at, TileKey.region_of(Fixtures.tile_key()))
	return {"type": "node", "id": id, "tags": tags, "lat": ll[0], "lon": ll[1]}


func _answer() -> Dictionary:
	return {"elements": [
		_way(1, {"landuse": "quarry", "resource": "sand"}, [[0.1, 0.1], [0.3, 0.1], [0.3, 0.3], [0.1, 0.3]]),
		_way(2, {"landuse": "quarry"}, [[0.6, 0.6], [0.8, 0.6], [0.8, 0.8], [0.6, 0.8]]),
		_way(3, {"landuse": "quarry"}, [[0.9, 0.9], [0.91, 0.9], [0.91, 0.91], [0.9, 0.91]]),
		_node(4, {"man_made": "mineshaft", "resource": "iron_ore"}, 0.5, 0.5),
		_node(5, {"man_made": "petroleum_well"}, 0.4, 0.8),
		_node(6, {"man_made": "water_tower"}, 0.2, 0.6),
		_way(7, {"landuse": "farmland"}, [[0.0, 0.0], [0.4, 0.0], [0.4, 0.05], [0.0, 0.05]]),
	]}


func _district() -> Dictionary:
	var s := Fixtures.tile_point(0.0, 0.42)
	var e := Fixtures.tile_point(1.0, 0.42)
	return {"buildings": [], "roads": [{"w": 8.0, "pts": [s.x, s.y, e.x, e.y]}]}


func _ground() -> Array:
	return OsmFarms.tile(_answer(), Fixtures.tile_key(), _district())


func test_the_map_has_mining_ground_quarries_and_mapped_shafts_and_wells() -> void:
	check(OsmFarms.kind_of({"landuse": "quarry"}) == "quarry" and OsmFarms.kind_of({"man_made": "mineshaft"}) == "mine" and OsmFarms.kind_of({"man_made": "adit"}) == "mine" and OsmFarms.kind_of({"man_made": "petroleum_well"}) == "mine", "quarries, shafts, adits and wells")
	check(OsmFarms.kind_of({"man_made": "water_tower"}) == "" and OsmFarms.crop_of("quarry", {"crop": "wheat"}) == "", "not a tower, and nothing grows there")
	check(OsmFarms.POINTS.size() == 1 and OsmFarms.FILTERS.any(func(f): return f.contains("quarry")), "the quarries and the points are asked for")
	var found := _ground()
	var mining := found.filter(func(f): return f.mining)
	check(mining.size() == 4 and found.size() == 5, "four of the five pieces are mining ground, a patch too small and a tower are left: %d" % found.size())
	check(mining.filter(func(f): return f.kind == "quarry").size() == 2 and mining.filter(func(f): return f.kind == "mine").size() == 2, "two quarries and two mines (a shaft and a well) on small squares of ground")
	check(mining.all(func(f): return (f.post as Vector2).is_finite() and f.crop == ""), "each has a post, and no crop")
	check(OsmFarms.sign_of(mining.filter(func(f): return f.id == 1)[0]).begins_with("Quarry (sand)\n"), "a quarry's sign says what the map says it holds: %s" % OsmFarms.sign_of(mining.filter(func(f): return f.id == 1)[0]).replace("\n", ", "))
	check(OsmFarms.sign_of(mining.filter(func(f): return f.id == 5)[0]).begins_with("Mine\n"), "a well with nothing said just says mine")
	check(not found.filter(func(f): return not f.mining).is_empty(), "and the farm land is still farm land")


func test_every_resource_has_a_pit_a_miner_and_a_price() -> void:
	check(Catalog.MINES.keys() == ["iron_ore", "copper_ore", "coal", "crude_oil", "rare_earth", "potash", "phosphate"], "iron, copper, coal, crude, rare earth, potash and phosphate")
	for ore in Catalog.MINES:
		var pit := Catalog.machine(ore + "_pit")
		check(pit.mine and pit.item == ore and pit.inputs.is_empty() and pit.flat_price and Catalog.base_price(ore) == float(Catalog.MINES[ore].price), "%s: a pit that digs it from nothing, at its price" % ore)
		check(pit.ladder.top() == 3 and pit.ladder.at(2, "name") == "Small mine" and pit.ladder.at(3, "name") == "Mine", "%s: a hobbyist's pit, a small mine, a mine" % ore)
		check(Workers.row(ore + "_miner").get("mine", false) and Workers.row(ore + "_miner").group == "mining" and not (ore + "_miner") in Workers.default_roles(), "%s: a miner is chosen, under Mining, and in no atom grown unchosen" % ore)
	var hobby := Catalog.machine("coal_pit")
	var w := World.new()
	var m := w.machine_of(w.add_vendor("coal_pit", Vector2.ZERO, 20.0))
	check(is_equal_approx(m.rate_per_min, 0.2) and Workers.trade_of("coal_pit") == "miner" and Catalog.keeper_of("coal_pit") == "Hobby miner", "a hobbyist digs a fifth of a unit a minute, as a gardener grows")
	Fixtures.raise(m, 3)
	check(is_equal_approx(m.rate_per_min, 0.2 * 1.25 * 1.25) and m.display_name() == "Mine" and hobby.mine, "and a mine digs more: a quarter more a level")


func _atom() -> Array:
	var w := World.new(false)
	var city := Atom.seed(w, "atom", Vector2.ZERO)
	return [w, city]


func _ground_at(at: Vector2, kind := "quarry", mining := true) -> Dictionary:
	return {"crop": "", "kind": kind, "post": at, "front": Vector2(0, 1), "plots": 1, "area": 5000.0, "mining": mining}


func test_a_miner_sets_up_on_mining_ground_only_and_may_dig_anything_there() -> void:
	var s := _atom()
	var w: World = s[0]
	var city: Machine = s[1]
	check(w.lodging.why_not(city, "coal_miner").contains("mining ground"), "with no quarry, shaft or well near, nobody can be chosen to dig")
	w.farms = [_ground_at(Vector2(Lodging.FARM_REACH + 20.0, 0))]
	check(w.lodging.why_not(city, "coal_miner") != "", "ground too far to walk to doesn't count")
	w.farms = [_ground_at(Vector2(60, 40), "allotment", false)]
	check(w.lodging.why_not(city, "coal_miner") != "" and w.lodging.why_not(city, "grain_gardener") == "", "an allotment is no pit, though a garden may go on it")
	w.farms = [_ground_at(Vector2(60, 40), "quarry")]
	check(w.lodging.why_not(city, "coal_miner") == "" and w.lodging.why_not(city, "rare_earth_miner") == "" and w.lodging.why_not(city, "crude_oil_miner") == "", "a sand quarry takes a miner of any resource, rare earth and oil too")
	check(w.lodging.why_not(city, "grain_gardener") != "", "and is not ground for a garden")
	w.lodging.add_tent(city, "crude_oil_miner")
	check(w.lodging.why_not(city, "coal_miner") != "", "one pit on one piece of ground")
	Fixtures.run(w, int(Lodging.ARRIVE_EVERY) + 1, true)
	var d: Drone = w.drones[w.drones.size() - 1]
	var m := w.machine_of(d)
	check(m != null and m.kind == "crude_oil_pit" and m.pos == Vector2(60, 40) and w.lodging.role_of(d) == "crude_oil_miner", "they dig an oil well at the quarry's post")
	check(d.bed == city.uid and d.wallet == 0.0 and not m.working, "housed, broke, and the pit wrecked until the hero's money gets it going")
	check(w.lodging.why_not(city, "coal_miner") != "", "the ground is theirs")
