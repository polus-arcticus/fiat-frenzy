## VIEW (HUD part). The card for whoever the crosshair is on: their money and survival bars, their reputation (with you) in points, and what they run
## (a stand's price, stock, worth and your stake; a runner's cart; the food bank's shelves).
class_name TargetCard
extends RefCounted

var title: Label
var info: Label
var bars := {}

var _panel: PanelContainer


func build(root: Control) -> void:
	_panel = Ui.panel(root, Control.PRESET_CENTER_BOTTOM, Vector2(0, -120))
	title = Ui.label(_panel, "", 20)
	bars = Ui.bars(_panel.get_child(0), ["money"] + Drone.NEEDS)
	info = Ui.label(_panel, "", 15)
	_panel.visible = false


func show_target(d: Drone, w: World) -> void:
	if d == null:
		_panel.visible = false
		return
	_panel.visible = true
	title.text = "%s  ·  level %d" % [d.label if d.label != "" else d.kind, w.levels.shown(d)]
	for k in Drone.NEEDS:
		bars[k].value = d.bars[k] * 100.0
	(bars["money"] as LevelBar).level = Wealth.tiers(d.wallet) + 1  # a notch for every order of magnitude: $10, $100, $1,000...
	bars["money"].value = Wealth.progress(d.wallet) * 100.0
	info.text = _describe(d, w)


## The lines under the bars.
func _describe(d: Drone, w: World) -> String:
	var job := w.profession_of(d)
	var text := ("%s  ·  " % job if job != "" else "") + "reputation %d points" % roundi(d.rep * 100.0)
	var r := d.runner
	if r != null:
		var load_text := ", ".join(r.cart.counts.keys().filter(func(k): return r.cart.count(k) > 0).map(func(k): return "%d %s" % [r.cart.count(k), k.replace("_", " ")]))
		text += "\n%s (holds %d): %s" % [r.rig().name, r.rig().load, load_text if load_text != "" else "empty"]
		text += "\n%d trips, %d units, $%.2f in fees" % [r.deliveries, r.delivered_total, r.fees_earned]
		text += "\nbusiness worth $%.0f  ·  you own %d%% of its fees" % [Equity.value(r.rank.level), Equity.percent(r.equity.share(w.ledger.local))]
		text += "\n" + _room(r.equity.room(r.rank.level), r.rank.level)
		var step := LevelText.next_step(w, d)
		if step != "":
			text += "\n" + step
	var m := w.machine_of(d)
	if m != null:
		if m.working and m.residence != null:
			text += "\n%s: %d tents, %d lived in" % [m.display_name(), m.residence.tents, w.lodging.housed(m).size()]
			text += "\nworth $%.0f  ·  you own %d%%" % [m.value(), Equity.percent(m.equity.share(w.ledger.local))]
		elif m.working:
			if m.for_sale().size() <= 1:
				text += "\n%s: $%.2f, %d in stock" % [m.display_name(), m.price, m.stock()]
			else:
				text += "\n%s: %s" % [m.display_name(), ", ".join(m.for_sale().map(func(thing): return "%s $%.2f (%d)" % [thing.replace("_", " "), m.price_of(thing), m.output.count(thing)]))]
			text += "\nworth $%.0f  ·  you own %d%%" % [m.value(), Equity.percent(m.equity.share(w.ledger.local))]
			text += "\n" + _room(m.investable(), m.level)
			var step := LevelText.next_step(w, d)
			if step != "":
				text += "\n" + step
		else:
			text += "\n%s is wrecked: needs $%d" % [m.display_name(), int(m.repair_cost + Needs.RESERVE)]
	return text


# What can still be bought of a business of `level` with `room` dollars left in it.
func _room(room: float, level: int) -> String:
	if room > 0.0:
		return "$%.0f more can be invested (the most at this level is $%.0f)" % [room, Equity.most(level)]
	return "you own the most you can at this level"
