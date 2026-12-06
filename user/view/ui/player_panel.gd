## VIEW (HUD part). The top-left panel: the clock and money, the gun's mode, and the hero's own bars.
class_name PlayerPanel
extends RefCounted

var bars := {}  # "money", "hunger", "thirst", "warmth" -> bar

var _status: Label
var _mode: Label


func build(root: Control) -> void:
	var panel := Ui.panel(root, Control.PRESET_TOP_LEFT, Vector2(16, 16))
	_status = Ui.label(panel, "", 18)
	_mode = Ui.label(panel, "", 20)
	var box: VBoxContainer = panel.get_child(0)
	Ui.label(box, "You", 15)
	bars = Ui.bars(box, ["money"] + Drone.NEEDS)
	bars["phone"] = Ui.bar(box, "phone", Ui.bar_color("phone"))
	(bars["phone"].get_parent() as Control).visible = false


## The phone's charge, a yellow bar under the hero's own, while they have one (`charge` below zero: they have none).
func show_phone(charge: float, plugged: bool) -> void:
	var row := bars["phone"].get_parent() as Control
	row.visible = charge >= 0.0
	bars["phone"].value = charge * 100.0
	(row.get_child(0) as Label).text = "charging" if plugged else "phone"


func show_world(w: World, time_scale: float) -> void:
	var moon := "  (night)" if w.clock.is_night() else ""
	_status.text = "Day %d  %s%s   ×%d\nyour cash  %s\nfrom your stakes  %s\nmoney printed  %s" % [w.clock.day() + 1, w.clock.text(), moon, int(time_scale), Wealth.text(w.ledger.player_cash), Wealth.text(w.ledger.stake_income), Wealth.text(w.ledger.printed)]
	if not w.passersby.gates.is_empty():  # passersby today: who was sold something, and the sales missed
		var p := w.passersby
		_status.text += "\npassersby today  %d served\nlost sales  %d thirsty · %d hungry" % [int(p.served.food) + int(p.served.drink), int(p.lost.drink), int(p.lost.food)]


func show_player(p: Drone, cash: float) -> void:
	(bars["money"] as LevelBar).level = Wealth.tiers(cash) + 1
	bars["money"].value = Wealth.progress(cash) * 100.0
	for k in Drone.NEEDS:
		Ui.show_need(bars[k], p.bars[k])


func show_gun(gun_name: String, a_second: float) -> void:
	_mode.text = "%s · %s a second" % [gun_name.to_upper(), Wealth.text(a_second)]
	_mode.add_theme_color_override("font_color", Color(0.2, 0.5, 0.25))
