## Sim tests: the money scale (Wealth): marks at $50, $500, $5,000 and on, how far to the next, and how money is written.
extends TestCase


func test_the_money_scale_dings_at_50_500_5000_and_on() -> void:
	check(Wealth.mark(1) == 50.0 and Wealth.mark(2) == 500.0 and Wealth.mark(3) == 5000.0 and Wealth.mark(4) == 50000.0, "the marks: $50, $500, $5,000, $50,000")
	check(Wealth.tiers(49.9) == 0 and is_equal_approx(Wealth.progress(25.0), 0.5), "below $50: no notch, $25 half way")
	check(Wealth.tiers(50.0) == 1 and is_equal_approx(Wealth.progress(50.0), 0.0), "at $50 it dings: a notch, and the bar starts again")
	check(Wealth.tiers(500.0) == 2 and is_equal_approx(Wealth.progress(275.0), 0.5), "again at $500, half way to which is $275")
	check(Wealth.tiers(5.0e15) == 15 and Wealth.mark(Wealth.MAX_TIER) >= 5.0e16 and Wealth.progress(1.0e18) == 1.0, "with room for quadrillions")
	var last := -1.0
	var rising := true
	for dollars in [0.0, 1.0, 49.0, 50.0, 400.0, 499.0, 500.0, 5000.0, 1.0e9, 1.0e15]:
		var level := float(Wealth.tiers(dollars)) + Wealth.progress(dollars)
		rising = rising and level >= last
		last = level
	check(rising, "(more money never reads as less)")


func test_money_is_written_short() -> void:
	check(Wealth.text(12.5) == "$12.50" and Wealth.text(50.0) == "$50" and Wealth.text(850.0) == "$850", "small sums as they are: %s %s %s" % [Wealth.text(12.5), Wealth.text(50.0), Wealth.text(850.0)])
	check(Wealth.text(52500.0) == "$52.5K" and Wealth.text(5.0e7) == "$50M" and Wealth.text(2.5e9) == "$2.5B", "then thousands, millions, billions")
	check(Wealth.text(5.0e12) == "$5T" and Wealth.text(1.2e15) == "$1.2Qa", "trillions and quadrillions: %s %s" % [Wealth.text(5.0e12), Wealth.text(1.2e15)])


func test_someone_with_no_business_has_a_money_bar_and_no_level() -> void:
	var w := World.new()
	var d := w.add_person(Vector2.ZERO)
	w.gun.gift(d, 55.0)
	check(w.levels.shown(d) == 0 and w.levels.share_of(d) < 0.0 and w.levels.money_bar(d).tier == 1, "no level, nothing to own: a notch of money")
