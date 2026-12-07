## The hero on foot among the town's bins, taps and depot: which bin is within reach, a drink at a tap, and handing bottles in at
## the bottle depot. (What moves between a bin and the bag is Commerce.take_from, as any trade is; this is what finds and
## answers for them.) The controller asks; this decides. Everything answers {ok, text}.
class_name Foraging
extends RefCounted

const REACH := 2.8        # how close to a bin, a tap or the depot
const BOTTLE := "recyclables"

var drinks := 0  # times the hero has drunk from a tap (chapter 1's lessons count them; not saved: a lesson done stays done)
var banked := 0  # bottles the hero has handed in at the depot
var _w: World


func _init(world: World) -> void:
	_w = world


## Where the hero is looking, flat (zero: not known, so only distance counts), set by the controller each frame. With it, a bin
## or the depot is only the one the hero is facing: Planet Crafter's pointer, close and focused on it.
var look := Vector2.ZERO
const FOCUS := 0.75  # the cosine of how far off the line of sight something may be and still be the one looked at


# Is `at` in front of the hero, as far as `look` says? (Anything right at their feet counts: there is no line to take.)
func _focused(at: Vector2, slack := 0.0) -> bool:
	var to := at - _w.player.pos
	if look == Vector2.ZERO or to.length() < 0.8:
		return true
	return to.normalized().dot(look) >= FOCUS - slack


## The bin within reach the hero is facing, of any kind (a tap is one), or null: the most squarely faced if there are two (and
## the nearest when `look` is not known).
func bin_near() -> WasteBin:
	var best: WasteBin = null
	var best_score := -1e9
	for b in _w.zones.bins_in(_w.player.zone):
		var gap: float = b.pos.distance_to(_w.player.pos)
		if gap > REACH or not _focused(b.pos):
			continue
		var score := -gap
		if look != Vector2.ZERO and gap > 0.01:
			score = (b.pos - _w.player.pos).normalized().dot(look) - gap * 0.05
		if score > best_score:
			best = b
			best_score = score
	return best


## A tap within reach: a fountain.
func tap_near() -> WasteBin:
	var b := bin_near()
	return b if b != null and b.kind == "fountain" else null


## The bottle depot within reach, or null: any of them (a street may have one besides the town's).
func depot_near() -> BottleDepot:
	for depot in _w.bottle_depots:
		if depot.pos.distance_to(_w.player.pos) <= REACH + 1.5 and _focused(depot.pos, 0.25):
			return depot
	return null


## A drink at the tap: the thirst bar full, for nothing. (The water in the bin is for the stands; a drink is a mouthful.)
func drink(tap: WasteBin) -> Dictionary:
	if tap.kind != "fountain":
		return _no("There is no tap here.")
	if _w.player.bars.thirst >= 1.0:
		return _no("You are not thirsty.")
	_w.player.bars.thirst = 1.0
	drinks += 1
	return _yes("You drink from the tap.")


## All the bottles in the bag go in at the depot, for the deposit on each. Returns {ok, text, paid}.
func hand_in(depot: BottleDepot) -> Dictionary:
	var n := _w.player.carry.count(BOTTLE)
	if n <= 0:
		return _no("You have no bottles.")
	_w.player.carry.take(BOTTLE, n)
	var paid := _w.deposit.redeem_hero(depot, n)
	banked += n
	return {"ok": true, "text": "You hand in %d bottle%s and are paid $%.2f." % [n, "" if n == 1 else "s", paid], "paid": paid}


func _yes(text: String) -> Dictionary:
	return {"ok": true, "text": text}


func _no(text: String) -> Dictionary:
	return {"ok": false, "text": text}
