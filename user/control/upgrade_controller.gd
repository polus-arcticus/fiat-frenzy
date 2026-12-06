## CONTROLLER. A business whose new level waits on the player's choice (Levels) glows, and so does its owner (Attention): Q at
## the owner opens the upgrade screen. The world holds still while it is up.
class_name UpgradeController
extends Node

var screen: UpgradeScreen

var _w: World
var _hud: Hud
var _ic: InteractionController


func setup(world: World, interaction: InteractionController, screens: ScreenStack, hud: Hud, sim: SimLoop) -> UpgradeController:
	_w = world
	_ic = interaction
	_hud = hud
	screen = UpgradeScreen.new()
	add_child(screen)
	screens.register(screen)
	screen.opened.connect(func():
		sim.hold("upgrade")
		_hud.show_prompt(""))
	screen.closed.connect(func(): sim.hold("upgrade", false))
	screen.chosen.connect(_on_chosen)
	_ic.add_verb("chat", _prompt, func(): talk(_ic.aim.person()))
	return self


## Hears `owner` out, if their business waits on a choice.
func talk(owner: Drone) -> void:
	if not _waiting(owner):
		return
	if owner.runner != null:
		screen.open_courier(_w, owner)
	else:
		screen.open(_w, _w.machine_of(owner))


# Does `d`'s business wait on a choice, and are they fit to talk about it?
func _waiting(d: Drone) -> bool:
	return d != null and d.care == "" and _w.levels.awaits_choice(d)


func _prompt() -> String:
	var d := _ic.aim.person()
	if not _waiting(d):
		return ""
	var what: String = "bike" if d.runner != null else _w.machine_of(d).display_name().to_lower()
	return "Q   talk to %s about the %s's upgrade" % [d.shown_name(), what]


func _on_chosen(kind: String, product: String) -> void:
	if screen.courier != null:
		var d := screen.courier
		var refused := _w.levels.choose_rig(d, kind)
		screen.done()
		_hud.notify(refused if refused != "" else ("%s drives a buggy now: call it from the phone." if kind == Runner.BUGGY else "%s's trailer is faster now.") % d.shown_name())
		return
	var m := screen.machine
	var why := _w.levels.choose(m, kind, product)
	screen.done()
	if why != "":
		_hud.notify(why)
		return
	var named := product.replace("_", " ")
	_hud.notify({"open": "The %s can make %s now.", "faster": "The %s makes %s faster now.", "leaner": "The %s makes %s on less now."}[kind] % [m.display_name().to_lower(), named])
