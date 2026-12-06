## VIEW (HUD part). The card for whoever the crosshair is on: their money and survival bars, how much of their business is yours,
## and what they run (a stand's price, stock, worth and your stake; a runner's cart).
class_name TargetCard
extends RefCounted

var title: Label
var info: Label
var bars := {}

var _panel: PanelContainer
var _collage := BookCollage.new()  # what they have read, or at a bookstall, what its town has to read


func build(root: Control) -> void:
	_panel = Ui.panel(root, Control.PRESET_CENTER_BOTTOM, Vector2(0, -120))
	title = Ui.label(_panel, "", 20)
	bars = Ui.bars(_panel.get_child(0), ["money", "yours"] + Drone.NEEDS)
	info = Ui.label(_panel, "", 15)
	_panel.get_child(0).add_child(_collage)
	_panel.visible = false


func show_target(d: Drone, w: World) -> void:
	if d == null:
		_panel.visible = false
		return
	_panel.visible = true
	var level := w.levels.shown(d)
	title.text = d.shown_name() + ("  ·  level %d" % level if level > 0 else "")
	for k in Drone.NEEDS:
		Ui.show_need(bars[k], d.bars[k])
	var money := w.levels.money_bar(d)  # toward the next mark, or their business's next level; a notch for each behind
	(bars["money"] as LevelBar).level = int(money.tier) + 1
	bars["money"].value = float(money.progress) * 100.0
	var share := w.levels.share_of(d)
	bars["yours"].get_parent().visible = share >= 0.0
	bars["yours"].value = maxf(0.0, share) * 100.0
	info.text = _describe(d, w)
	var m := w.machine_of(d)
	var stall := m != null and m.working and BookBuyErrand.ITEM in m.for_sale()
	_collage.visible = stall or not d.books_read.is_empty()
	if _collage.visible:
		_collage.show_books(Shelf.library(w, d.zone).keys() if stall else d.books_read)


## The lines under the bars.
func _describe(d: Drone, w: World) -> String:
	var job := w.profession_of(d)
	var text := (job + "  ·  " if job != "" else "") + "holds %s" % Wealth.text(d.wallet)
	if not d.needless and d.kind != "passerby":
		var level := Shelf.level(d.education)
		text += "  ·  %s (%d of %d points)" % [Shelf.NAMES[level - 1] if level > 0 else "no schooling", d.education, Shelf.LEVELS[mini(level, Shelf.LEVELS.size() - 1)]]
		if d.book != "":
			text += "\n%s %s" % ["has finished" if d.book in d.books_read else "is reading", Shelf.shown(d.book)]
		var m_ := w.machine_of(d)
		if m_ != null and m_.working and BookBuyErrand.ITEM in m_.for_sale():
			text += "\nthe town's library: %d of %d titles" % [Shelf.library(w, d.zone).size(), Shelf.size()]
	var r := d.runner
	if r != null:
		var load_text := ", ".join(r.cart.counts.keys().filter(func(k): return r.cart.count(k) > 0).map(func(k): return "%d %s" % [r.cart.count(k), k.replace("_", " ")]))
		text += "\n%s (holds %d): %s" % [r.rig().name, r.rig().load, load_text if load_text != "" else "empty"]
		text += "\n%d trips, %d units, $%.2f in fees" % [r.deliveries, r.delivered_total, r.fees_earned]
		text += "\nbusiness worth %s  ·  you own %d%% of its fees" % [Wealth.text(Equity.value(r.rank.level)), Equity.percent(r.equity.share(w.ledger.local))]
		text += "\n" + _room(r.equity.room(r.rank.level), r.rank.level)
		var step := LevelText.next_step(w, d)
		if step != "":
			text += "\n" + step
	var m := w.machine_of(d)
	if m != null:
		if m.working and m.residence != null:
			text += "\n%s: %d tents, %d lived in" % [m.display_name(), m.residence.tents, w.lodging.housed(m).size()]
			text += "\nworth %s  ·  you own %d%%" % [Wealth.text(m.value()), Equity.percent(m.equity.share(w.ledger.local))]
		elif m.working:
			if m.for_sale().size() <= 1:
				text += "\n%s: $%.2f, %d in stock" % [m.display_name(), m.price, m.stock()]
			else:
				text += "\n%s: %s" % [m.display_name(), ", ".join(m.for_sale().map(func(thing): return "%s $%.2f (%d)" % [thing.replace("_", " "), m.price_of(thing), m.output.count(thing)]))]
			text += "\nworth %s  ·  you own %d%%" % [Wealth.text(m.value()), Equity.percent(m.equity.share(w.ledger.local))]
			text += "\n" + _room(m.investable(), m.level)
			var step := LevelText.next_step(w, d)
			if step != "":
				text += "\n" + step
		else:
			text += "\n%s is wrecked: needs $%d" % [m.display_name(), int(m.repair_needs())]
	return text


# What can still be bought of a business of `level` with `room` dollars left in it.
func _room(room: float, level: int) -> String:
	if room > 0.0:
		return "%s more can be invested (the most at this level is %s)" % [Wealth.text(room), Wealth.text(Equity.most(level))]
	return "you own the most you can at this level"
