## Sim tests: the money gun's guns and upgrade tree (see GunTree): ten times the money a second a gun, earned by money given
## away and fitted at a bench; the other branches unlocked one step at a time, and nodes without behaviour change nothing.
extends TestCase


func test_the_tree_starts_as_todays_gun() -> void:
	var w := World.new()
	var t := w.gun_tree
	check(t.held == "gun_pistol" and t.bill_value() == 1.0 and t.shots_per_second() == 6.0 and t.ammo() == "paper", "a pistol: $1 bills, six a second, paper")
	check(t.invests() and t.guns().size() == 1 and not t.cycle(1), "it writes contracts, and there is nothing to flip to")
	check(GunTree.BRANCHES.all(func(b): return not GunTree.in_branch(b).is_empty() and t.owns(GunTree.in_branch(b)[0].id)), "every branch has its first step owned")


func test_each_gun_prints_ten_times_the_last() -> void:
	var t := World.new().gun_tree
	var each := GunTree.in_branch("guns").map(func(n): return n.bill * n.rate * n.bills)
	var tenfold := range(1, each.size()).all(func(k): return is_equal_approx(each[k], each[k - 1] * 10.0))
	check(each.size() == 8 and each[0] == 6.0 and tenfold, "eight guns, $6 a second and ten times that each: %s" % [each])
	check(GunTree.in_branch("guns").map(func(n): return n.bill) == [1.0, 5.0, 10.0, 20.0, 50.0, 100.0, 500.0, 1000.0], "one to each note")
	check(t.guns().size() == 1, "only what is owned is carried")


func test_giving_money_away_earns_a_gun_and_a_bench_fits_it() -> void:
	var w := World.new()
	w.add_player(Vector2.ZERO)
	var t := w.gun_tree
	var d := w.add_person(Vector2(5, 0), 0.0)
	w.gun.gift(d, 199.0)
	check(t.to_fit() == "" and t.fit() == "" and t.held == "gun_pistol", "$199 given: nothing to fit yet")
	w.gun.gift(d, 1.0)
	check(t.to_fit() == "gun_smg" and not t.owns("gun_smg"), "$200: the submachine gun is earned, not yet in hand")
	check(w.events.filter(func(e): return "bank's bench" in e).size() == 1, "and the hero is told, once")
	check(t.fit() == "gun_smg" and t.held == "gun_smg" and t.money_a_second() == 60.0 and t.to_fit() == "", "the bench fits it: $60 a second")
	w.gun.gift(d, 1800.0)
	check(t.fit() == "gun_shotgun" and t.shot_value() == 400.0 and t.money_a_second() == 600.0, "$2,000 given: the shotgun, $400 a blast")
	w.gun.gift(d, 1e6)
	check(t.to_fit() == "" and t.fit() == "", "the rifle is not built yet, however much is given")
	check(t.cycle(1) and t.held == "gun_pistol" and t.cycle(-1) and t.held == "gun_shotgun", "the wheel goes round the ones owned")


func test_the_gun_in_hand_prints_what_it_says() -> void:
	var w := World.new()
	w.add_player(Vector2.ZERO)
	w.gun_owned = true
	w.gun_tree.unlock("gun_smg")
	w.gun_tree.cycle(1)
	var printed := w.ledger.printed
	var b := w.gun.fire(w.gun_tree.shot_value(), "gift")
	check(b.value == 5.0 and is_equal_approx(w.ledger.printed - printed, 5.0), "a submachine gun's bill is $5")


func test_nodes_without_behaviour_change_nothing() -> void:
	var w := World.new()
	var t := w.gun_tree
	check(not t.unlock("feather") and t.unlock("rolled") and t.ammo() == "paper", "rolled bills can be owned, one step at a time: the gun still fires paper")
	check(t.unlock("credit") and t.owns("credit") and not t.unlock("credit") and not t.unlock("nonsense"), "a line of credit likewise, once, and nothing that isn't in the tree")


func test_the_tree_is_saved() -> void:
	var w := World.new()
	w.add_player(Vector2.ZERO)
	w.gun_tree.unlock("gun_smg")
	w.gun_tree.cycle(1)
	var data = JSON.parse_string(JSON.stringify(Snapshot.new(w).capture()))
	var w2 := World.new()
	w2.add_player(Vector2.ZERO)
	Snapshot.new(w2).apply(data)
	check(w2.gun_tree.owns("gun_smg") and w2.gun_tree.held == "gun_smg" and w2.gun_tree.bill_value() == 5.0, "a save keeps the guns owned and the one in hand")
	data.systems.gun_tree.erase("held")  # (a save from before the guns)
	data.systems.gun_tree.owned = ["bill_1", "rate_6", "paper", "gift", "invest"]
	var w3 := World.new()
	w3.add_player(Vector2.ZERO)
	Snapshot.new(w3).apply(data)
	check(w3.gun_tree.held == "gun_pistol" and w3.gun_tree.owns("gun_pistol") and w3.gun_tree.guns().size() == 1, "an old save has the pistol")
