## The town's base inputs, salvaged from its bins: what it throws away is what it runs on. Three bins, as a German street has
## them, and a fountain:
##   garbage    scrap         (as the scrap piles always were: bike frames, sheet metal: tents, camps, coats are made of it)
##   recycling  recyclables   (bottles: worth a deposit at the bottle depot, the town's one source of new money)
##   organics   leftovers     (the food stalls' one input: bread and lemonade are made of it)
##   fountain   water         (the lemonade stand's: runners fill up; nobody drinks from it)
## Each gathers its item slowly (`rate` a minute, up to `cap`), costs nothing, and the cart runners salvage it and pool it into
## whatever wants it (Hauling). The recycling fills with what the people round it drink: its rate is a head's, times the zone's
## residents (`heads`). Every kind's numbers are in KINDS, the one place they are set: it is the table of the town's raw sources.
## A new raw good is a row here (and its item in the Catalog).
class_name WasteBin
extends RefCounted

## kind -> {item, rate (a minute; a resident's, `per_head`), cap, start, label (what its heap is called over it), map (the kind
## of street thing that is one on the map, StreetThings; "" if the map never has them), on_foot (people walk to it themselves,
## so it must be nearer: Collecting), station (one of the atom's own, where the map has none near: World.add_bin_station),
## far (the street things further out that give it to a runner whose rig reaches them: World.open_round)}.
## point (one of the three that stand together at a litter point, one at least in every block of a tile: MapLitter), every
## (metres a side of the squares each of which has at least one of a kind on its own), share (what a littered one gives)}.
## A bin **littered** over a tile (`source` "litter") is supply on top of the town's own, and light: its `share` of its
## kind's rate (`litter`), so a tile with more of them has more to grow into. The bottles are where new money comes from, so
## a tile's littered ones give their `share` of a head's worth **between them**, for each resident, however many there are.
static var KINDS := {
	"garbage": {"item": "scrap", "rate": 1.0, "cap": 30, "start": 10, "label": "scrap", "map": "bin", "station": true, "far": ["bin"], "point": true, "share": 0.1},
	# (the town's income: what its residents spend at the stalls comes back through the depot as deposits, about $7 a resident
	# a day, so about 7 bottles each at Deposit.DEPOSIT. A fixed trickle didn't do: too little left an atom's fund full and its
	# people broke, and what kept an atom going left a block of 13 collapsing daily, its fund piling up. Cut further, people
	# starve however hard they collect: at 60% of this rate an atom had 148 collapses in 60 days. It opens with enough for
	# everyone short at the start: a broke medic lost the first day's race for 15.)
	"recycling": {"item": "recyclables", "rate": 0.83, "per_head": true, "cap": 50, "start": 30, "label": "bottles", "map": "recycling", "on_foot": true, "station": true, "point": true, "share": 0.5},
	# (as much as the food bank gave of what leftovers stand for, flour 3.6 + sugar 3.0 + protein 0.8, and of bottled water)
	# (further out, a public waste basket has food thrown in it too: few places map an organics bin)
	"organics": {"item": "leftovers", "rate": 7.4, "cap": 60, "start": 20, "label": "leftovers", "map": "organics", "station": true, "far": ["organics", "bin"], "point": true, "share": 0.1},
	"fountain": {"item": "water", "rate": 3.0, "cap": 30, "start": 10, "label": "water", "map": "fountain", "far": ["fountain"], "every": 130.0, "share": 0.25},
}
## A bin out on a round is more of the town's supply, on top of its own: this share of its kind's rate each, and so many of
## a kind at most.
const FAR_SHARE := 0.6
const FAR_MOST := 3
const BLOCK := 80.0        # metres a side of a block of a tile: each has a litter point at least
## The most all of a tile's littered bins of a kind give together, in towns' worth (an ordinary town's own supply is one).
const LITTER_MOST := 4.0
const LITTER_CAP := 16     # and the least it holds: a cart's load


## What littered bins there are, of which kinds and how (MapLitter.of).
static func litter_kinds() -> Dictionary:
	var out := {}
	for k in KINDS:
		var row: Dictionary = KINDS[k]
		if row.get("point", false) or row.has("every"):
			out[k] = {"point": row.map, "together": row.get("point", false), "every": row.get("every", BLOCK)}
	return out


## The share of its kind's rate each of a tile's `count` littered bins of `kind` gives (a head's worth, of the bottles).
static func litter_share(kind: String, count: int) -> float:
	var k: Dictionary = KINDS[kind]
	return float(k.share) / count if k.get("per_head", false) else minf(float(k.share), LITTER_MOST / count)


## Sets the rates and room of `bins`, a tile's littered bins of one kind, between them.
static func litter(bins: Array) -> void:
	for b: WasteBin in bins:
		var k: Dictionary = KINDS[b.kind]
		var share := litter_share(b.kind, bins.size())
		b.rate = float(k.rate) * share
		b.output.caps[b.item] = maxi(LITTER_CAP, ceili(float(k.cap) * share))
		b.refresh()


## What a littered bin of `kind` opens with, one of `count`: a share of a town's opening heap.
static func litter_start(kind: String, count: int) -> int:
	return ceili(float(KINDS[kind].start) * litter_share(kind, count))


## Does any kind of bin give `item` (so it is salvaged: ItemDef.scavenged)?
static func yields(item: String) -> bool:
	for kind in KINDS:
		if KINDS[kind].item == item:
			return true
	return false


## A new raw source: `kind` with its row (as KINDS'). Its item must be in the Catalog already.
static func add_kind(kind: String, row: Dictionary) -> void:
	KINDS[kind] = row


## Takes a source out again (a test's own).
static func remove_kind(kind: String) -> void:
	KINDS.erase(kind)


## The kinds in an atom's own bin station, in the order they stand.
static func station_kinds() -> Array:
	return KINDS.keys().filter(func(k): return KINDS[k].get("station", false))


## What a round may take in, as SiteFinder.rounds looks for it: kind -> [StreetThings kinds], the scarcest first.
static func far_kinds() -> Dictionary:
	var out := {}
	for k in ["organics", "fountain", "garbage"]:
		if KINDS.has(k):
			out[k] = KINDS[k].get("far", [])
	return out


## The kinds the map may have, as SiteFinder.bins looks for them: kind -> {point (StreetThings kind), on_foot}.
static func map_kinds() -> Dictionary:
	var out := {}
	for k in KINDS:
		if str(KINDS[k].get("map", "")) != "":
			out[k] = {"point": KINDS[k].map, "on_foot": KINDS[k].get("on_foot", false)}
	return out


## What a heap of `kind` is called over it.
static func label_of(kind: String) -> String:
	return str(KINDS.get(kind, {}).get("label", kind))

var uid := ""  # see World.mint
var zone := "district"
var kind := "garbage"
var item := "scrap"
var pos := Vector2.ZERO
var front := Vector2(0, 1)  # (where a runner stands to gather from it: see Logistics.stand_point)
var output := Inventory.new()
var rate := 1.0    # its item a minute here, or a resident's (KINDS per_head) (a tile's bins of a kind share the one bin's)
var source := ""   # "map" (a real bin there), "litter" (one of a tile's, all over it: MapLitter) or "" (laid out by an atom)
var far := 0.0     # metres from the market, for one out on a round (only a rig that reaches it fetches there); 0: the town's own
var _progress := 0.0


func _init(bin_kind := "garbage", at := Vector2.ZERO, start := -1) -> void:
	kind = bin_kind
	var k: Dictionary = KINDS[kind]
	item = k.item
	rate = k.rate
	pos = at
	output.caps[item] = k.cap
	output.add(item, k.start if start < 0 else start)
	refresh()


## Does it fill with what the people round it throw away (its rate a resident's)?
func per_head() -> bool:
	return KINDS[kind].get("per_head", false)


## Its item a minute just now, with `heads` residents round it.
func per_minute(heads := 1) -> float:
	return rate * (heads if per_head() else 1)


func offers(what: String) -> bool:
	return what == item and output.count(item) >= 1


func price_of(_what: String) -> float:
	return 0.0  # (it is free: the runner's fee is what the salvaging is paid)


func refresh() -> void:
	output.offer = {item: output.count(item)}


## `heads`: the zone's residents (Zones.heads_in), for a kind that fills with what they throw away.
func step(dt: float, heads := 1) -> void:
	_progress += rate * (heads if per_head() else 1) * dt / 60.0
	while _progress >= 1.0:
		_progress -= 1.0
		output.add(item, 1)
	refresh()
