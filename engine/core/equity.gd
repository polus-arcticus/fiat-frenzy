## Who owns a share of one business (a stand, a hauler's cart). What it is worth to buy into goes by its **level** alone:
## $50 as it starts out, and ten times that at each level after ($500, $5,000...: Ladder's curve). Together the heroes can own
## the most whole dollars of it that are **under half**: $24 of $50, $249 of $500, $2,499 of $5,000; never a majority. A share stays
## the dollars put in over what it is worth, so when the business reaches a level it falls to a tenth (`revalue`), and can be
## bought back up. Every sale then pays each stake its share of the takings, with no end. (Gifts don't change what it is
## worth: they are what pays for its levels, Levels.)
##
## Stakes are per hero (a world can hold more than one).
class_name Equity
extends RefCounted

const START_VALUE := 50.0  # what a business of level 1 is worth
const MERGE := {"stakes": "sum"}  # each save's heroes keep what they bought (see Merge, which also enforces the cap after)

var stakes := {}  # hero uid -> their share of the takings

## Everything the heroes own of it together.
var stake: float:
	get:
		var s := 0.0
		for h in stakes:
			s += stakes[h]
		return s


## One hero's share.
func share(hero: String) -> float:
	return stakes.get(hero, 0.0)


## What a business of `level` is worth.
static func value(level: int) -> float:
	return START_VALUE * pow(Ladder.FACTOR, maxi(level, 1) - 1)


## The most dollars the heroes together can have in one of `level`: the last whole dollar under half its worth.
static func most(level: int) -> float:
	return ceilf(value(level) * 0.5) - 1.0


## The most of it they can own, as a share, at `level`.
static func most_share(level: int) -> float:
	return most(level) / value(level)


## A share as a percentage to show: whole, and never rounded up (so no stake reads as half).
static func percent(share_of_it: float) -> int:
	return floori(share_of_it * 100.0 + 0.000001)


## The dollars that can still be invested in it at `level`: whole ones.
func room(level: int) -> float:
	return maxf(0.0, floorf(most(level) - stake * value(level) + 0.000001))


## `hero` buys up to `amount` worth, as much as fits. Returns the dollars actually accepted.
func buy(amount: float, level: int, hero := "") -> float:
	var accepted := minf(amount, room(level))
	if accepted <= 0.0:
		return 0.0
	stakes[hero] = share(hero) + accepted / value(level)
	return accepted


## The business has gone from `from` to `to`: every stake is the same dollars of what it is worth now.
func revalue(from: int, to: int) -> void:
	for h in stakes:
		stakes[h] *= value(from) / value(to)


## Each hero's cut of a sale: hero uid -> dollars.
func cuts(price: float) -> Dictionary:
	var out := {}
	for h in stakes:
		out[h] = stakes[h] * price
	return out


## All the heroes' cut of a sale together.
func cut_of(price: float) -> float:
	return stake * price
