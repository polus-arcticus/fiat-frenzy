## CONTROLLER. The hero's phone: C gets it out and puts it away (Esc too), held up in first person with the gun down; what is
## tapped on it is handed to the model (Buggies); and E at a power outlet plugs it in. The rules are Phone's.
class_name PhoneController
extends Node

const REFRESH := 0.25

var world: World
var player: PlayerController
var gun: GunController
var hud: Hud
var screens: ScreenStack
var screen: PhoneScreen
var view: PhoneView

var _was_third_person := false
var _was_suppressed := false
var _refresh_in := 0.0


func setup(w: World, p: PlayerController, g: GunController, h: Hud, stack: ScreenStack, district: Dictionary, interaction: InteractionController) -> PhoneController:
	world = w
	player = p
	gun = g
	hud = h
	screens = stack
	name = "PhoneController"
	view = PhoneView.new()
	p.camera.add_child(view)
	screen = PhoneScreen.new().setup(w, district)
	add_child(screen)
	stack.register(screen)
	screen.opened.connect(_on_opened)
	screen.closed.connect(_on_closed)
	screen.booked.connect(_on_booked)
	screen.cancel_requested.connect(func():
		world.buggies.cancel()
		screen.refresh())
	interaction.add_verb("interact", _outlet_prompt, _use_outlet)
	interaction.add_verb("interact", _pedal_prompt, _use_pedal)
	return self


## May they get it out here?
func can_open() -> bool:
	return screens.depth() == 0 and (player.controls_enabled or player.is_seated()) and world.player.care == "" \
		and not world.skating.mounted and not world.riding.riding()


## C: out, or away.
func toggle() -> void:
	if screen.visible:
		screen.close()
	elif not world.phone.owned():
		hud.notify("You have no phone in your loadout (an electronics bench sells one at level 4).")
	elif can_open():
		screen.open()


func _on_opened() -> void:
	_was_third_person = player.wanted_third_person
	_was_suppressed = gun.suppressed
	player.set_third_person(false)
	gun.set_suppressed(true)
	world.phone.screen_on = true
	hud.show_prompt("")
	view.take_out()
	_fit()


func _on_closed() -> void:
	player.set_third_person(_was_third_person)
	gun.set_suppressed(_was_suppressed)
	world.phone.screen_on = false
	view.put_away()
	if player.is_seated():
		player.controls_enabled = false


func _fit() -> void:
	screen.fit(view.glass(player.camera))


func _process(delta: float) -> void:
	if not screen.visible:
		return
	if not world.phone.owned() or world.player.care != "":
		screen.close()
		return
	_fit()
	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = REFRESH
		screen.refresh()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("phone"):
		toggle()
		get_viewport().set_input_as_handled()


func _on_booked(to: Vector2) -> void:
	var why := world.buggies.book(world.player.pos, to)
	if why == "":
		world.phone.use_for_booking()
		hud.notify("%s is on the way with the buggy." % world.buggies.booked().shown_name())
	else:
		hud.notify(why)
	screen.refresh()


func _outlet_prompt() -> String:
	if not world.phone.owned() or not world.hero.is_on_foot():
		return ""
	if world.phone.plugged:
		return "E   unplug your phone (%d%%)" % roundi(world.phone.charge * 100.0)
	if world.phone.charge < 0.999 and world.phone.outlet_near(world.player.pos).is_finite():
		return "E   plug in your phone (%d%%)" % roundi(world.phone.charge * 100.0)
	return ""


func _pedal_prompt() -> String:
	if not world.phone.owned() or not world.hero.is_on_foot():
		return ""
	if world.phone.pedalling:
		return "E   stop pedalling (%d%%)" % roundi(world.phone.charge * 100.0)
	if world.phone.pedal_near(world.player.pos).is_finite():
		return "E   pedal to charge your phone (%d%%, costs hunger)" % roundi(world.phone.charge * 100.0)
	return ""


func _use_pedal() -> void:
	if world.phone.pedalling:
		world.phone.stop_pedalling()
		hud.notify("Off the pedal machine.")
	else:
		hud.notify(world.phone.start_pedalling().text)


func _use_outlet() -> void:
	if world.phone.plugged:
		world.phone.unplug()
		hud.notify("Unplugged.")
	else:
		hud.notify(world.phone.plug_in().text)
