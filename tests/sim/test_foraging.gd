## Sim tests: the hero's hands among the town's bins, taps and stands (Foraging, Commerce.take_from / put_in / deliver, and
## Deposit.redeem_hero): a bin is a container, the bag holds any item, bottles are handed in for the deposit, and a delivery pays
## the hauler the runner's own fee, with every dollar accounted for.
extends TestCase


# The atom grown and funded, the hero standing beside `where` (a bin, a depot, a stand), as the hero is in the game.
func _town() -> World:
	var w := World.new()
	Fixtures.grown_atom(w)
	w.add_player(Vector2.ZERO, 0.0)
	w.begin_play()
	Fixtures.fund(w, "atom")
	w.player.zone = "atom"
	return w


func _bin(w: World, kind: String) -> WasteBin:
	for b in w.bins:
		if b.kind == kind and b.zone == "atom":
			return b
	return null


func _stand(w: World, kind: String) -> Machine:
	for m in w.machines:
		if m.kind == kind and m.zone == "atom":
			return m
	return null


func _beside(w: World, at: Vector2) -> void:
	w.player.pos = at + Vector2(1.0, 0.0)


func test_a_bin_is_a_container_the_hero_takes_a_handful_from() -> void:
	var w := _town()
	var bin := _bin(w, "garbage")
	_beside(w, bin.pos)
	bin.output.add("scrap", 30 - bin.output.count("scrap"))
	var before := bin.output.count("scrap")
	var r := w.commerce.take_from(bin, "scrap")
	check(r.ok and w.player.carry.count("scrap") == Commerce.HANDFUL and bin.output.count("scrap") == before - Commerce.HANDFUL, "a click takes a stack: %s" % r.text)
	w.player.pos = bin.pos + Vector2(30, 0)
	check(not w.commerce.take_from(bin, "scrap").ok, "from too far, nothing")
	_beside(w, bin.pos)
	bin.output.take("scrap", bin.output.count("scrap"))
	check(not w.commerce.take_from(bin, "scrap").ok, "an empty bin gives none")


func test_the_bag_holds_every_item_a_bin_gives_and_when_it_is_full_the_bin_keeps_it() -> void:
	var w := _town()
	for kind in ["garbage", "recycling", "organics", "fountain"]:
		var bin := _bin(w, kind)
		check(bin != null, "the town has a %s bin" % kind)
		_beside(w, bin.pos)
		bin.output.add(bin.item, 12)
		check(w.commerce.take_from(bin, bin.item).ok, "%s from a %s bin" % [bin.item, kind])
	for item in ["scrap", "recyclables", "leftovers", "water"]:
		check(w.player.carry.count(item) > 0, "and the bag has %s" % item)
	var full := _town()
	var bin := _bin(full, "garbage")
	_beside(full, bin.pos)
	for slot in Commerce.CARRY_SLOTS:  # (every slot a different item: nothing to stack on)
		full.player.carry.add("filler_%d" % slot, 1)
	bin.output.add("scrap", 12)
	var kept := bin.output.count("scrap")
	check(not full.commerce.take_from(bin, "scrap").ok and bin.output.count("scrap") == kept, "a full bag takes nothing, and the bin keeps it")


func test_a_bin_takes_back_only_what_it_keeps() -> void:
	var w := _town()
	var recycling := _bin(w, "recycling")
	_beside(w, recycling.pos)
	w.player.carry.add("recyclables", 5)
	w.player.carry.add("scrap", 5)
	check(w.commerce.put_in(recycling, "recyclables").ok and w.player.carry.count("recyclables") == 0, "bottles go back in a recycling bin")
	check(not w.commerce.put_in(recycling, "scrap").ok and w.player.carry.count("scrap") == 5, "scrap does not")
	var tap := _bin(w, "fountain")
	_beside(w, tap.pos)
	w.player.carry.add("water", 3)
	check(not w.commerce.put_in(tap, "water").ok, "nor does anyone pour water back in a tap")


func test_bottles_handed_in_pay_the_deposit_into_the_hero_s_pocket_and_no_money_is_made_or_lost() -> void:
	var w := _town()
	var depot: BottleDepot = w.bottle_depots[0]
	check(w.foraging.depot_near() == null, "far from the depot there is nothing to hand them to")
	_beside(w, depot.pos)
	check(w.foraging.depot_near() == depot, "beside it there is")
	check(not w.foraging.hand_in(depot).ok, "no bottles, nothing")
	w.player.carry.add("recyclables", 7)
	var cash := w.ledger.player_cash
	var r := w.foraging.hand_in(depot)
	check(r.ok and is_equal_approx(w.ledger.player_cash, cash + 7.0 * Deposit.DEPOSIT) and w.player.carry.count("recyclables") == 0, "seven bottles, seven deposits: %s" % r.text)
	check(Fixtures.accounted(w), "and the fund and the mint account for it")


func test_the_tap_is_a_drink_for_nothing() -> void:
	var w := _town()
	var tap := _bin(w, "fountain")
	_beside(w, tap.pos)
	check(w.foraging.tap_near() == tap and not w.foraging.drink(tap).ok, "at the tap, not thirsty, not drunk")
	w.player.bars.thirst = 0.2
	check(w.foraging.drink(tap).ok and w.player.bars.thirst == 1.0, "thirsty, the bar is full")
	check(_bin(w, "garbage") == null or w.foraging.tap_near() == tap, "and only a tap is a tap")


func test_hauling_a_stand_its_input_pays_the_runner_s_fee_out_of_its_owner_s_wallet() -> void:
	var w := _town()
	var stand := _stand(w, "water_stand")
	stand.working = true
	var owner := w.drone(stand.owner)
	var fund := w.deposit.fund("atom")
	_beside(w, stand.pos)
	w.player.carry.add("water", 16)
	var owner_had := owner.wallet
	var fund_had := fund.wallet
	var had := stand.input.count("water")
	var r := w.commerce.deliver(stand, "water")
	var n := stand.input.count("water") - had
	var worth := Catalog.base_price("water")
	var fee := Hauling.fee_for(worth, n)
	check(r.ok and n > 0 and w.player.carry.count("water") == 16 - n, "water goes in: %d units (%s)" % [n, r.text])
	check(is_equal_approx(w.ledger.player_cash, fee) and fee > 0.0, "the hauler is paid the fee, $%.3f" % fee)
	check(is_equal_approx(owner.wallet, owner_had - worth * n - fee) and is_equal_approx(fund.wallet, fund_had + worth * n), "the owner paid the goods into the fund, and the fee")
	check(int(w.commerce.hauled.get("water", 0)) == n and Fixtures.accounted(w), "it is counted, and no dollar was made or lost")


func test_what_cannot_be_delivered_is_refused_and_says_why() -> void:
	var w := _town()
	var stand := _stand(w, "water_stand")
	_beside(w, stand.pos)
	w.player.carry.add("water", 4)
	w.player.carry.add("scrap", 4)
	stand.working = false
	check(not w.commerce.deliver(stand, "water").ok, "a wrecked stand takes nothing")
	stand.working = true
	check(not w.commerce.deliver(stand, "scrap").ok, "nor what it has no use for")
	w.player.carry.take("water", 4)
	check(not w.commerce.deliver(stand, "water").ok, "nor what you have not got")
	w.player.carry.add("water", 4)
	w.player.pos = stand.pos + Vector2(40, 0)
	check(not w.commerce.deliver(stand, "water").ok, "nor from across the street")
	_beside(w, stand.pos)
	var owner := w.drone(stand.owner)
	owner.wallet = 0.0
	var r := w.commerce.deliver(stand, "water")
	check(not r.ok and w.player.carry.count("water") == 4, "an owner with nothing to pay with takes none: %s" % r.text)


func test_only_the_bin_the_hero_faces_is_the_one_at_hand() -> void:
	var w := _town()
	var bin := _bin(w, "fountain")
	w.player.pos = bin.pos + Vector2(1.5, 0.0)
	check(w.foraging.bin_near() == bin, "with no word of where they look, the bin in reach is at hand")
	w.foraging.look = Vector2(-1.0, 0.0)  # (toward it)
	check(w.foraging.bin_near() == bin, "facing it, it is at hand")
	w.foraging.look = Vector2(1.0, 0.0)  # (away from it)
	check(w.foraging.bin_near() != bin, "facing away from it, it is not")
	w.foraging.look = Vector2(0.0, 1.0)  # (sideways: 90 degrees off)
	check(w.foraging.bin_near() != bin, "nor is it at hand when it is off to the side")
