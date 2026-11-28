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


func _read_requests(w: World, d: Drone, zone: String) -> void:
	var coming := _on_the_way(w, d, zone)
	for dest in w.zones.machines_in(zone):
		if not dest.working or dest.owner == "":
			continue
		var def := Catalog.machine(dest.kind)
		var wanted: Dictionary = dest.materials_wanted()
		for item in dest.input.caps:
			if dest.fetched_by(item) != "runner":
				continue
			var short: int = dest.input.room(item) - int(coming.get(dest, {}).get(item, 0))
			var least := mini(Hauling.MIN_LOAD, int(dest.input.caps[item]))
			if wanted.has(item):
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
	return out


func _read_offers(w: World, d: Drone, zone: String) -> void:
	var reach := float(d.runner.rig().reach)
	for bin in w.zones.bins_in(zone):
		if requests.has(bin.item) and bin.far <= reach and bin.offers(bin.item):
			offers.append([bin, bin.item, 0.0])
	for s in w.zones.machines_in(zone):
		if not s.working or s.owner == "":
			continue
		for item in s.for_sale():
			if requests.has(item) and s.offers(item):
				offers.append([s, item, s.price_of(item)])
