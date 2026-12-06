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
		var held: int = m.materials_held(item) if m != null else d.runner.parts.count(item)
		return "%d of %d %s" % [mini(held, wanted), wanted, _named(item)])
	if m != null and next.materials.has("scrap") and m.def().level_scrap != "":
		parts.append("(a %s counts as %d scrap)" % [_named(m.def().level_scrap), MachineDef.SCRAP_WORTH])
	var need := w.levels.savings_needed(d)
	var asks := " and %s" % ", ".join(parts) if not parts.is_empty() else ""
	var text := "%s: %s%s.\nHolds %s of the %s." % [called, Wealth.text(need), asks, Wealth.text(floorf(minf(d.wallet, need))), Wealth.text(need)]
	var schooling := w.levels.lacks_education(d)
	if schooling > 0:
		text += "\nAsks an %s education: %d of %d points, by reading." % [Shelf.NAMES[schooling - 1], d.education, Shelf.LEVELS[schooling - 1]]
	if b.rank.ordered():
		if w.levels.waiting_on(d).is_empty():
			return text  # (all in: only the money is short)
		text += " Waiting on the materials%s." % ("" if m != null else " (they fetch them themselves)")
	var missing := w.levels.missing_source(d)
	if missing != "":
		text += "\nNot to be had near here yet: %s." % _named(missing)
	return text


static func _named(item: String) -> String:
	return item.replace("_", " ")
