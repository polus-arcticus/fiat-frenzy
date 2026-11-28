## VIEW. Where a business stands on its way to its next level, in words: what the shop screen and the target card say about it
## (the rule is Levels').
class_name LevelText
extends RefCounted


## The next level of the business `d` runs, and what it still takes, or "" if there is no next level.
static func next_step(w: World, d: Drone) -> String:
	var b := w.levels.business_of(d)
	var next: LevelDef = null if b.is_empty() else b.ladder.next(b.rank.level)
	if next == null:
		return ""
	var m: Machine = b.machine
	var called := "Level %d%s" % [b.rank.level + 1, ", %s" % next.name if next.name != "" else ""]
	var parts: Array = next.materials.keys().map(func(item):
		var wanted := int(next.materials[item])
		if not b.rank.ordered():
			return "%d %s" % [wanted, _named(item)]
		var held: int = m.materials_in(item) if m != null else d.runner.parts.count(item)
		return "%d of %d %s" % [mini(held, wanted), wanted, _named(item)])
	if b.rank.ordered():
		return "%s: paid for, waiting on %s%s." % [called, ", ".join(parts), "" if m != null else " (they fetch it themselves)"]
	var missing := w.levels.missing_source(d)
	var need := w.levels.savings_needed(d)
	var asks := " and %s" % ", ".join(parts) if not parts.is_empty() else ""
	var text := "%s: $%.0f%s.\nSaved $%.0f of the $%.0f it takes to start." % [called, Ladder.price(b.rank.level + 1), asks, minf(d.wallet, need), need]
	if missing != "":
		text += "\nNot to be had near here yet: %s." % _named(missing)
	return text


static func _named(item: String) -> String:
	return item.replace("_", " ")
