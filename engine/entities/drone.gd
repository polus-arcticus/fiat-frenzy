## An NPC. Every NPC is a drone: it carries items between supplies and its own demands, and what it
## demands changes with Maslow's order (see Needs.demands): survival first, then its vocation.
##
## A vendor is a drone with its own machine (1:1). A runner wheels a shopping cart of the town's base inputs from its bins
## (WasteBin) to the storefronts that are short, for a fee: its cart business is a component of its own (`runner`). Money is a
## number on the drone, not an item.
##
## A drone holds what every agent has. What only some have is a component, null on the rest: `runner` (Runner). What people
## last said is the chatter's (Chatter), not theirs: nothing a save needs.
class_name Drone
extends RefCounted

## The survival bars, in one table (Maslow's lowest rung), most basic first: bar -> {cls: the class of goods or errand that answers
## it (ItemDef.cls, Needs.demands), seconds: how long a full bar lasts (0: its own rule, as the cold's: Needs.decay), eaten: a
## bought item of its class is used up to refill it (Needs.eat), levels: how many full bars it stacks to, each lasting
## `seconds`}. Hunger's three are famished, satiated and nourished: its value runs 0 to 3, and a food only fills it as far as
## its tier (ItemDef.tier). A new need is a row here; what drains, demands, eats, and shows the bar reads it.
const BARS := {
	"hunger": {"cls": "food", "seconds": 600.0, "eaten": true, "levels": 3},
	"thirst": {"cls": "drink", "seconds": 420.0, "eaten": true, "levels": 1},
	"warmth": {"cls": "warmth", "seconds": 0.0, "eaten": false, "levels": 1},  # (fires and tent beds, by the clock and the clothes: Needs)
}
const NEEDS := ["hunger", "thirst", "warmth"]  # (BARS' keys, in order: a constant, so anything may name it)
const RESERVE := 10.0  # dollars an agent keeps back for groceries before it spends on stock, repairs or a level
const MAX_INSULATION := 0.9  # however many coats: the cold still gets in (a tenth as fast)

var uid := ""      # who this is, for good: unique across saves, so two saves can be combined (see World.mint)
var label := ""        # their name (World.add_person gives everyone a real one: Names)
var profession := ""   # what the story calls them, if it is not what they do (else World.profession_of works it out)
var kind := "person"  # person, vendor, runner, attendant, medic, passerby, player, or a story's own
var look := ""         # which model to wear, if not the one for its kind (e.g. "banker")
var wallet := 0.0
var carry := Inventory.new()
var hauled := {}   # item -> units this one has delivered to a stand by hand (the hero: Commerce.deliver); a runner's are its Runner's
var bought := {}   # item -> units this one has bought at a stand (the hero: Commerce.buy)
var supplied := {}  # a stand's kind -> units this one has delivered to it by hand (the hero)
var gear := Inventory.new()  # what they have on and ride: the hero's loadout (see Loadout); nobody else's yet
## Seconds a full warmth bar lasts in the open without clothes, for this one: x by day, y at night. Zero: the street's usual
## (Needs.DAY_COOLING, NIGHT_COOLING). The hero's is much shorter (Cold).
var cold_spans := Vector2.ZERO
var bars := Drone.full_bars()
var pleased := false   # a passer-by who has gone by a prettified street and carries more for it (Areas, Passersby)

var zone := "district"  # which patch of the map it belongs to (see World.build_zone); only that zone ticks it, once zones are fenced
var pos := Vector2.ZERO
var heading := 0.0
var route := PackedVector2Array()  # waypoints still to walk
var route_goal := Vector2(INF, INF)
var route_nav := -1                 # the navigation version its current leg was planned under (see Walking)
var job := {}          # {for: demand class, target, item}
var stand := ""        # the uid of the machine this drone owns, or ""
var runner: Runner = null      # a cart runner's business: its cart, deliveries, fees and the heroes' stakes (null: not one)
var home := Vector2(INF, INF)  # where they wait between jobs (a runner, the medic)
var sheltered_in: Shelter = null
var arrived_at := -1.0  # when they came to live in the tent city (World.clock.time), or below zero: they were here from the start
var bed := ""          # the uid of the tent city this one has their tent in (their home: see Lodging), or ""
var starved_ticks := 0
var speed := 1.5       # metres a second
var busy := 0.0        # seconds the errands done for them in summary (TileSummary) still take to walk: they start no more until it is paid
var face_to := Vector2(INF, INF)  # a point to face while standing still (Mr. Nobody turning to the hero)
var aloof := false     # takes no part in the town's errands: never fetches money, buys or hauls (Mr. Nobody)
var needless := false  # has no needs: bars stay full (the rich shop owner)
var care_rate := 1.0   # how fast the medical tent mends them, compared with an ordinary patient
var wake_at := -1.0    # how well they are when the tent lets them go (below zero: the tent's usual)
var aura := false      # shows a gold glow: they need the player's help (see Attention)
var care := ""       # "" fit; "down" collapsed; "carried" in the ambulance; "patient" in a hospital bed


## How much the clothes they have on keep the cold out (ItemDef.insulation, added up), at most MAX_INSULATION.
func insulation() -> float:
	var total := 0.0
	for item in gear.counts:
		total += Catalog.item(item).insulation * gear.count(item)
	return minf(total, MAX_INSULATION)


func _init(at := Vector2.ZERO, start_wallet := 0.0) -> void:
	pos = at
	wallet = start_wallet  # (World.add_person desyncs the bars, with the world's dice)


## Every survival bar full.
static func full_bars() -> Dictionary:
	var out := {}
	for n in NEEDS:
		out[n] = 1.0
	return out


## How a bar's value shows when it stacks: the levels full behind the one it is in, and how far through that one it is (0..1).
## It moves up only past the top of a level, so a food that tops out there leaves the bar full.
static func full_levels(value: float) -> int:
	return maxi(0, ceili(value) - 1)


static func level_progress(value: float) -> float:
	return value - full_levels(value)


## The class of goods (or errand) that answers each bar: {"food": "hunger", ...} (Needs.NEED_OF).
static func need_of() -> Dictionary:
	var out := {}
	for n in BARS:
		out[BARS[n].cls] = n
	return out


## The classes of goods that are bought and used up to refill a bar: food and drink (ItemDef.use).
static func eaten_classes() -> Array:
	return NEEDS.filter(func(n): return BARS[n].eaten).map(func(n): return BARS[n].cls)


## The lowest of the survival bars.
func neediest() -> float:
	var low := 1.0
	for n in NEEDS:
		low = minf(low, bars[n])
	return low


## Collapsed, being carried or in a bed: out of action until they are well again.
func make_needless() -> void:
	needless = true
	for n in NEEDS:
		bars[n] = 1.0


## What to call them: their name, or what they are for one without.
func shown_name() -> String:
	return label if label != "" else kind


func unconscious() -> bool:
	return care != ""
