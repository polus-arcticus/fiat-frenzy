## Sim tests: a tile's farm land (OsmFarms, World.farms). A made-up Overpass answer in the tile's own coordinates stands in
## for the server.
extends TestCase


func _way(id: int, tags: Dictionary, pts: Array) -> Dictionary:
	var geom := pts.map(func(p):
		var at := Fixtures.tile_point(p[0], p[1])
		var ll: Array = TileKey.lat_lon(at, TileKey.region_of(Fixtures.tile_key()))
		return {"lat": ll[0], "lon": ll[1]})
	geom.append(geom[0])
	return {"type": "way", "id": id, "tags": tags, "geometry": geom}


func _box(id: int, tags: Dictionary, x0: float, y0: float, x1: float, y1: float) -> Dictionary:
	return _way(id, tags, [[x0, y0], [x1, y0], [x1, y1], [x0, y1]])


# A field running off the west edge, an allotment society with a plot mapped inside it, a glasshouse, a patch too small to
# farm, and a park.
func _answer() -> Dictionary:
	return {"elements": [
		_box(1, {"landuse": "farmland", "crop": "wheat"}, -0.5, 0.1, 0.4, 0.3),
		_box(2, {"landuse": "allotments"}, 0.5, 0.5, 0.8, 0.8),
		_box(3, {"landuse": "allotments"}, 0.55, 0.55, 0.65, 0.65),
		_box(4, {"landuse": "greenhouse_horticulture"}, 0.1, 0.6, 0.2, 0.7),
		_box(5, {"landuse": "farmland"}, 0.9, 0.9, 0.93, 0.93),
		_box(6, {"leisure": "park"}, 0.6, 0.1, 0.9, 0.3),
		_box(7, {"leisure": "garden", "garden:type": "community"}, 0.3, 0.8, 0.4, 0.9),
	]}


func _district() -> Dictionary:
	var s := Fixtures.tile_point(0.0, 0.42)
	var e := Fixtures.tile_point(1.0, 0.42)
	return {"buildings": [], "roads": [{"w": 8.0, "pts": [s.x, s.y, e.x, e.y]}]}


func _farms() -> Array:
	return OsmFarms.tile(_answer(), Fixtures.tile_key(), _district())


func _farm(farms: Array, id: int) -> Dictionary:
	var found := farms.filter(func(f): return f.id == id)
	return found[0] if not found.is_empty() else {}


func test_what_is_farm_land() -> void:
	check(OsmFarms.kind_of({"landuse": "farmland"}) == "field" and OsmFarms.kind_of({"landuse": "greenhouse_horticulture"}) == "glasshouse", "fields and glasshouses")
	check(OsmFarms.kind_of({"landuse": "allotments"}) == "allotment" and OsmFarms.kind_of({"leisure": "garden", "garden:type": "community"}) == "allotment", "allotments and community gardens")
	check(OsmFarms.kind_of({"leisure": "garden"}) == "" and OsmFarms.kind_of({"landuse": "meadow"}) == "", "not a garden of no particular kind, nor a meadow")
	check(OsmDressing.kind_of({"leisure": "garden", "garden:type": "community"}) == "", "and farm land isn't park too")


func test_the_tile_s_farms() -> void:
	var farms := _farms()
	var ids: Array = farms.map(func(f): return f.id)
	ids.sort()
	check(ids == [1, 2, 4, 7], "the field, the society, the glasshouse and the garden: not the plot inside the society, the scrap of a field or the park (%s)" % [ids])
	var size := TileKey.rect(Fixtures.tile_key()).size
	var field := _farm(farms, 1)
	check(absf(field.area - size.x * 0.4 * size.y * 0.2) < size.x, "the field is cut to the tile: %.0f m² of it is this tile's" % field.area)
	check(farms[0].area >= farms[-1].area, "the largest first")
	check(field.crop == "grain" and _farm(farms, 2).crop == "grain", "wheat is grain, and allotments grow grain")
	check(OsmFarms.crop_of("field", {"crop": "cotton"}) == "cotton", "cotton in a field where the map says so")
	check(OsmFarms.crop_of("field", {}) == "grain" and OsmFarms.crop_of("glasshouse", {}) == "fruit", "otherwise wheat in the open, and strawberries under glass")
	check(OsmFarms.crop_of("glasshouse", {"crop": "strawberry"}) == "fruit" and OsmFarms.crop_of("allotment", {}) == "grain", "strawberries where the map says so, and allotments grow grain")


func test_a_post_stands_in_the_field_by_the_street() -> void:
	var field := _farm(_farms(), 1)
	check(field.post.is_finite() and Geometry2D.is_point_in_polygon(field.post, field.poly), "inside its field")
	var street := Fixtures.tile_point(0.0, 0.42).y
	var edge := Fixtures.tile_point(0.0, 0.3).y
	check(absf(field.post.y - (edge - OsmFarms.POST_IN)) < 0.1 and street > field.post.y, "just in from the edge nearest the street")
	check(field.front.dot(Vector2(0, 1)) > 0.99, "facing it")
	check(OsmFarms.sign_of(field).begins_with("Grain field\n") and OsmFarms.sign_of(field).ends_with(" ha"), "its sign: %s" % OsmFarms.sign_of(field).replace("\n", ", "))


func test_the_land_query_asks_for_farms_whole() -> void:
	var q := TileSource.land_query("1,2,3,4")
	var cut := q.find("out geom(1,2,3,4)")
	check(cut > 0 and q.find("farmland") > cut, "farm land is asked for after the areas cut to the box, so it comes whole")
	var whole := q.substr(cut).get_slice(";", 1)
	var union := q.substr(cut + q.substr(cut).find(";") + 1)
	check(union.begins_with("(way[\"waterway\"") and union.ends_with(");out geom;") and whole != "", "and the whole shapes are one union: rivers, rails and farms all in the answer")
	check(TileSource.path("16/1/2", "x", "land").ends_with(".land7.json"), "and tiles cached before ask again")


func test_a_farmer_works_land_by_the_plot() -> void:
	var plots := func(area: float): return OsmFarms.plots_of({"area": area})
	check(plots.call(400.0) == 1 and plots.call(2500.0) == 2 and plots.call(50000.0) == OsmFarms.TILE_PLOTS, "a plot per %.0f m², at least one and %d at most" % [OsmFarms.PLOT, OsmFarms.TILE_PLOTS])
	check(_farms().all(func(f): return f.plots == OsmFarms.plots_of(f)), "and every farm off the map says how many")


func test_greenhouses_together_are_a_glasshouse() -> void:
	var house := func(id: int, x: float, y: float):
		var a := Fixtures.tile_point(0.0, 0.0) + Vector2(x, y)
		return {"id": id, "kind": "greenhouse", "poly": [a.x, a.y, a.x + 10.0, a.y, a.x + 10.0, a.y + 15.0, a.x, a.y + 15.0]}
	var d := _district()
	d["buildings"] = [house.call(12, 50.0, 50.0), house.call(11, 66.0, 50.0), house.call(13, 200.0, 50.0)]
	var found := OsmFarms.tile({"elements": []}, Fixtures.tile_key(), d)
	check(found.size() == 1 and found[0].kind == "glasshouse" and found[0].id == 11 and found[0].built, "two side by side are one glasshouse; one alone too small for any")
	check(is_equal_approx(found[0].area, 300.0), "of their floors' area (%.0f m²)" % found[0].area)
	var post: Vector2 = found[0].post
	check(post.is_finite() and d.buildings.all(func(b): return not Geometry2D.is_point_in_polygon(post, MapSites.pts(b.poly))), "its stand outside them")
	var tags := {"building": "greenhouse"}
	var raw := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 15), Vector2(0, 15)])
	var low: Dictionary = OsmImport._building({"id": 1}, tags, raw)
	check(low.h < 4.0 and low.colour == OsmImport.GLASS, "and a greenhouse is low and glazed")


## A farm of `plots` and a depot, nobody else about.
func _farm_world(plots := 1) -> Array:
	var w := World.new()
	w.add_bottle_depot(Vector2(30, 0))
	var farmer := w.add_farm("grain", Vector2.ZERO, Vector2(0, 1), plots)
	w.begin_play()
	return [w, farmer, w.machine_of(farmer)]


func test_a_farm_grows_by_the_plot() -> void:
	var one: Machine = _farm_world(1)[2]
	var six: Machine = _farm_world(6)[2]
	check(is_equal_approx(six.rate_per_min, one.rate_per_min * 6.0) and six.capacity() == one.capacity() * 6, "six plots grow six times as much, on six times the shelf")
	check(six.crop.yield_of(six) == one.crop.yield_of(one) * 6 and six.crop.work_needed(six) == one.crop.work_needed(one) * 6.0, "and take six times the work")
	var farmer: Drone = _farm_world()[1]
	check(not farmer.needless and not farmer.aloof and farmer.wallet == 0.0, "its farmer is someone of the town, broke to start with")


func test_a_farm_s_takings_are_the_farmer_s_less_the_hero_s_share() -> void:
	var s := _farm_world()
	var w: World = s[0]
	var farmer: Drone = s[1]
	var m: Machine = s[2]
	check(w.gun.invest(farmer, 40.0) > 0.0, "the hero can invest in a farmer")
	var share := m.equity.share(w.ledger.local)
	var held := farmer.wallet
	w.logistics.pay_supplier(m, 8.0)
	check(is_equal_approx(w.ledger.stake_income, 8.0 * share), "and takes their share of what it sells")
	check(is_equal_approx(farmer.wallet - held, 8.0 * (1.0 - share)), "the farmer keeps the rest, like any keeper")


func test_compost_comes_only_when_there_is_plenty_and_nothing_else_wants_a_runner() -> void:
	var s := _farm_world()
	var w: World = s[0]
	var m: Machine = s[2]
	w.drone(m.owner).wallet = 20.0  # (the delivery fee, over the reserve a keeper holds back)
	var bin := w.add_bin("organics", Vector2(5, 0), 10)
	var runner := w.add_runner(Vector2(2, 0))
	runner.bars = Fixtures.bars(1.0, 1.0, 1.0)
	check(w.logistics.hauling.haul_job(runner).is_empty(), "not from a bin that is nearly empty")
	bin.output.add("leftovers", 40)
	bin.refresh()
	var job := w.logistics.hauling.haul_job(runner)
	check(not job.is_empty() and job.dest == m and job.item == "leftovers", "from a full one, yes")
	var baker := w.add_vendor("bakery", Vector2(10, 0), 20.0)
	w.machine_of(baker).input.take("leftovers", 100)
	job = w.logistics.hauling.haul_job(runner)
	check(not job.is_empty() and job.dest == w.machine_of(baker), "but a stall that is short comes first")


func test_a_grain_loaf_wants_a_farm_s_grain() -> void:
	var w := World.new()
	var baker := w.add_vendor("bakery", Vector2.ZERO, 60.0)  # (grain is $2.00 a unit raw, and the runner's 30% on it)
	var m := w.machine_of(baker)
	Fixtures.raise(m)
	check(w.levels.switch_to(m, "grain_bread") != "" and m.item == "bread", "with no farm about, a bake shop goes on with bread")
	var far := w.machine_of(w.add_farm("grain", Vector2(Runner.LADDER.stat(2, "shelf") - 50.0, 0), Vector2(0, 1), 3))
	check(w.levels.short_supply(m, "grain_bread") == "grain", "nor with one too far for a cart")
	var courier := w.add_runner(Vector2(2, 20))
	courier.runner.rank.level = 2
	check(w.levels.why_not_make(m, "grain_bread") == "", "a bike courier brings that one in reach")
	courier.runner.rank.level = 1
	far.working = false
	var garden := w.machine_of(w.add_garden("grain", Vector2(20, 20)))
	garden.working = false
	check(w.levels.short_supply(m, "grain_bread") == "grain", "a garden that isn't working doesn't count")
	garden.working = true
	check(w.levels.short_supply(m, "grain_bread") == "", "a victory garden near is enough, if only just: a few loaves a day")
	garden.working = false
	var farm := w.machine_of(w.add_farm("grain", Vector2(8, 0), Vector2(0, 1), 3))
	w.begin_play()
	check(w.levels.switch_to(m, "grain_bread") == "" and m.item == "grain_bread", "with three plots of grain near, it bakes grain loaves")
	baker.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var runner := w.add_runner(Vector2(2, 0))
	runner.bars = Fixtures.bars(1.0, 1.0, 1.0)
	var job := w.logistics.hauling.haul_job(runner)
	check(not job.is_empty() and job.target == farm and job.dest == m and job.item == "grain", "and the runners fetch it off the farm's shelf")
	var had := farm.stock()
	var money := w.total_money()
	w.logistics.complete(runner, job)
	w.logistics.complete(runner, runner.job)
	check(farm.stock() < had and m.input.count("grain") > 0 and farm.sold_total > 0, "bought, wheeled over and paid for")
	check(is_equal_approx(w.total_money(), money), "with no money made or lost")


func test_strawberries_are_food_and_their_gardener_eats_them() -> void:
	note("a fruit garden's berries are the top food: people buy them at its stand, and its gardener eats off their own shelf")
	var w := World.new()
	var gardener := w.add_garden("fruit", Vector2.ZERO)
	var g := w.machine_of(gardener)
	g.working = true
	g.output.add("fruit", 10)
	g.refresh()
	check(Catalog.item("fruit").cls == "food" and Catalog.item("fruit").tier == 3 and g.offers("fruit"), "fruit is food of the top tier, and the garden's stand offers it")
	var eater := w.add_person(Vector2(3, 0), 20.0)
	eater.bars = Fixtures.bars(0.4, 1.0, 1.0)
	check(w.logistics.supply.best_supply(eater, "food") == g, "a hungry person finds it, there being no other food")
	eater.bars = Fixtures.bars(2.0, 1.0, 1.0)
	check(w.needs.wants(eater, "fruit") and not w.needs.wants(eater, "grain_bread"), "and the satiated, who pass loaves by, still want it")
	gardener.bars = Fixtures.bars(0.3, 1.0, 1.0)
	gardener.wallet = 5.0
	var shelf := g.stock()
	w.needs.decay(gardener, 1.0)
	check(g.stock() == shelf - 1 and gardener.bars.hunger > 1.0 and is_equal_approx(gardener.wallet, 5.0), "the gardener eats one off their own shelf, free of charge")
	var grain := w.machine_of(w.add_garden("grain", Vector2(20, 0)))
	check(Catalog.item("grain").cls == "material" and grain.rate_per_min == 0.2, "grain stays a raw input")


func test_a_garden_is_one_bed_and_has_no_levels() -> void:
	var w := World.new()
	var g := w.machine_of(w.add_garden("grain", Vector2.ZERO))
	var farm := w.machine_of(w.add_farm("grain", Vector2(30, 0)))
	check(g.def().garden and g.plots == 1 and g.def().ladder.top() == 1 and w.levels.choice_due(g) == 0, "a victory garden is one bed, and has no levels to climb")
	check(not farm.def().garden and farm.def().ladder.top() == 2, "a farm is not one: it counts its ground, and has its tractor")


func test_a_landing_has_its_farms() -> void:
	var d := Fixtures.tile_district()
	d["farms"] = OsmFarms.tile(_answer(), Fixtures.tile_key(), d)
	var landing := TileLanding.new(Fixtures.tile_key(), d, Fixtures.TILE_LAT, Fixtures.TILE_LON)
	var w := landing.build()
	check(w.farms.size() == 4, "the world knows its farms")
	check(not w.machines.any(func(m): return m.def().by_area), "and nobody works it until a farmer is chosen for a tent")
	var marks := landing.landmarks(w).filter(func(m): return "field" in m.label or "glasshouse" in m.label or "allotments" in m.label)
	check(not marks.is_empty(), "and the map names them (%d)" % marks.size())
	var layers: Dictionary = CityBuilder.bake(d).layers
	var plain: Dictionary = CityBuilder.bake(Fixtures.tile_district()).layers
	check((layers.Ground as CityBuilder.Buf).i.size() > (plain.Ground as CityBuilder.Buf).i.size(), "and their rows are drawn")
