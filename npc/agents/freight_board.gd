## The freight board: what a zone wants carried and what it has to give, listed once, for a runner to match (Hauling). A
## **request** is a business short of an input the runners bring it (what is already on its way counted off); an **offer** is
## somewhere that input can be had: a bin, or another business's shelf. Offers are only listed for goods somebody is asking
## for, and a runner weighs each offer against the requests for that good alone, so what a search costs grows with what is
## wanted, not with every source times every business times every runner. It is read afresh for each search: nothing on it
## can be out of date.
class_name FreightBoard
extends RefCounted

var requests := {}  # item -> [{dest, owner, short (units it has room for, less what is coming), least (worth a trip), spare}]
var offers: Array = []  # [source, item, price a unit]: the bins first, then the shelves


## The board as runner `d` sees it: sources in zone `from`, businesses in zone `to`.
static func read(w: World, d: Drone, from: String, to: String) -> FreightBoard:
	var board := FreightBoard.new()
	board._read_requests(w, d, to)
	board._read_offers(w, d, from)
	return board


## What `zone` is asking for, nobody in particular looking (Freight).
static func requests_of(w: World, zone: String) -> Dictionary:
	var board := FreightBoard.new()
	board._read_requests(w, null, zone)
	return board.requests


func _read_requests(w: World, d: Drone, zone: String) -> void:
	var coming := _on_the_way(w, d, zone)
	var lines := w.levels.sorting_lines(zone)  # (raw scrap goes to these, hardcoded, wherever there is one: Levels.takes_raw_scrap)
	var reach := w.levels.runner_reach(zone)
	for dest in w.zones.machines_in(zone):
		if not dest.working or dest.owner == "":
			continue
		var def := Catalog.machine(dest.kind)
		var kind: String = def.level_scrap if dest.materials_wanted().has("scrap") else ""
		var raw := lines.is_empty() or w.levels.takes_raw_scrap(dest, lines, reach)
		for item in dest.input.caps:
			if item == "scrap" and not raw:
				continue
			var on_way: Dictionary = coming.get(dest, {})
			var short: int = dest.input.room(item) - int(on_way.get(item, 0))
			if kind != "" and item == "scrap":  # (sorted scrap on its way stands in for it, and the other way about)
				short -= int(on_way.get(kind, 0)) * MachineDef.SCRAP_WORTH
			elif kind != "" and item == kind:
				short -= ceili(float(on_way.get("scrap", 0)) / MachineDef.SCRAP_WORTH)
			var least := mini(Hauling.MIN_LOAD, int(dest.input.caps[item]))
			if dest.ordering(item):
				least = mini(Hauling.MIN_LOAD, dest.input.room(item))  # (the last few are worth it: a level waits on them)
			if short < maxi(least, 1):
				continue
			if not requests.has(item):
				requests[item] = []
			requests[item].append({"dest": dest, "owner": w.drone(dest.owner), "short": short, "least": maxi(least, 1), "spare": def.boost.has(item)})


## Units other runners are already bringing to each business of `zone`: business -> {item: units}.
func _on_the_way(w: World, except: Drone, zone: String) -> Dictionary:
	var out := {}
	for o in w.zones.runners_in(zone):
		if o == except or o.job.is_empty() or o.job["for"] != "haul":
			continue
		var to = o.job.dest if o.job.stage == "pickup" else o.job.target
		if not out.has(to):
			out[to] = {}
		out[to][o.job.item] = int(out[to].get(o.job.item, 0)) + int(o.job.qty)
	for s in w.freight.shipments:  # (and what is on its way from further off)
		var far = w.thing(s.dest)
		if far == null:
			continue
		if not out.has(far):
			out[far] = {}
		out[far][s.item] = int(out[far].get(s.item, 0)) + int(s.qty)
	return out


func _read_offers(w: World, d: Drone, zone: String) -> void:
	var rig: Dictionary = d.runner.rig()
	var tent := w.thing(d.bed) as Machine
	var home: Vector2 = tent.pos if tent != null else (d.home if d.home.is_finite() else d.pos)
	var far: float = float(rig.litter) * float(rig.litter)
	var bins: Array = w.zones.bins_in(zone).duplicate()
	if zone == d.zone:
		for next in w.zones.around(zone):  # (and over the border: the next tile's littered bins, as far as home reaches)
			bins.append_array(w.zones.bins_in(next).filter(func(b): return b.source == "litter"))
	for bin in bins:
		if not requests.has(bin.item) or not bin.offers(bin.item):
			continue
		# (a littered bin of their own zone is a runner's only if it is within their rig's reach of home)
		if bin.source != "litter" or zone != d.zone or home.distance_squared_to(bin.pos) <= far:
			offers.append([bin, bin.item, 0.0])
	for s in w.zones.machines_in(zone):
		if not s.working or s.owner == "":
			continue
		for item in s.for_sale():
			if requests.has(item) and s.offers(item):
				offers.append([s, item, s.price_of(item)])
