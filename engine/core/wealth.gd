## How much money someone has, on a scale you can read at a glance from across the street: the money bar and the strip over it.
## The marks are $50, $500, $5,000, $50,000 and so on, ten times each (the price curve of the levels: Ladder). The bar fills to
## the next mark; reaching one, it "dings": the bar starts again and the strip above gains a notch. A business owner's bar is
## to their business's next level instead (Levels.money_bar), since their wallet is its account. And how money is written.
class_name Wealth
extends RefCounted

const FIRST := 50.0
const MAX_TIER := 16   # marks the strip has room for: $50 up to $50 quadrillion
const SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi"]


## The money at mark `tier` (from 1): $50, $500, ...
static func mark(tier: int) -> float:
	return FIRST * pow(10.0, tier - 1)


## How many marks `money` has passed.
static func tiers(money: float) -> int:
	var n := 0
	while n < MAX_TIER and money >= mark(n + 1) - 0.000001:
		n += 1
	return n


## How far from the last mark to the next, 0 to 1.
static func progress(money: float) -> float:
	var t := tiers(money)
	if t >= MAX_TIER:
		return 1.0
	var low := 0.0 if t == 0 else mark(t)
	return clampf((money - low) / (mark(t + 1) - low), 0.0, 1.0)


## "$12.50", "$50", "$850", "$5.25K", "$50M", "$1.2Qa": cents under $100 (unless there are none), whole dollars under
## $10,000, then three figures and a letter.
static func text(money: float) -> String:
	var sign_of := "-" if money < 0.0 else ""
	var v := absf(money)
	if v < 100.0 and absf(v - roundf(v)) >= 0.005:
		return "%s$%.2f" % [sign_of, v]
	if v < 10000.0:
		return "%s$%d" % [sign_of, floori(v + 0.005)]
	var k := 0
	while v >= 1000.0 and k < SUFFIXES.size() - 1:
		v /= 1000.0
		k += 1
	var shown := "%.2f" % v if v < 10.0 else ("%.1f" % v if v < 100.0 else "%d" % floori(v))
	if shown.contains("."):
		shown = shown.rstrip("0").rstrip(".")
	return "%s$%s%s" % [sign_of, shown, SUFFIXES[k]]
