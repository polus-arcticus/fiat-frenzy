## VIEW. What is on the phone's screen, laid over the phone held up in view (PhoneView says where): the home screen with its
## apps, and the taxi app: a map of the district you click a place on, with what the ride there costs, or why nobody will
## take you, and a button to call the buggy. It displays and asks (`booked`, `cancel_requested`); the rules are Buggies'.
class_name PhoneScreen
extends CanvasLayer

signal opened
signal closed
signal booked(to: Vector2)
signal cancel_requested

const START_SCALE := 0.55  # pixels a metre
const MIN_SCALE := 0.2
const MAX_SCALE := 3.0
const SCREEN := Color(0.1, 0.11, 0.16)
const CHARGE := Color(0.98, 0.8, 0.12)
const DRAG_PIXELS := 6.0   # a press that moves further than this drags the map, and doesn't pick a place

var world: World
var app := ""  # "": the home screen; "taxi"
## A place picked on the taxi's map, or Vector2(INF, INF).
var picked := Vector2(INF, INF)

var _district: Dictionary
var _picture: MapPicture
var _root: Control
var _status: Label
var _home: VBoxContainer
var _taxi: VBoxContainer
var _map: Control
var _words: Label
var _call: Button
var _dead: Label
var _centre := Vector2.ZERO
var _scale := START_SCALE
var _pressed_at := Vector2.INF
var _dragged := false


func setup(w: World, district: Dictionary) -> PhoneScreen:
	world = w
	_district = district
	return self


func _ready() -> void:
	layer = 21
	visible = false
	_root = PanelContainer.new()
	_root.add_theme_stylebox_override("panel", Ui.box(SCREEN, 14, 8))
	_root.clip_contents = true
	add_child(_root)
	var v := VBoxContainer.new()
	_root.add_child(v)
	_status = _white(v, "", 15)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_home = VBoxContainer.new()
	_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_home)
	var apps := HBoxContainer.new()
	apps.alignment = BoxContainer.ALIGNMENT_CENTER
	_home.add_child(apps)
	var taxi := _button(apps, "TAXI", CHARGE, 24)
	taxi.name = "TaxiApp"
	taxi.custom_minimum_size = Vector2(104, 104)
	taxi.pressed.connect(open_taxi)
	_taxi = VBoxContainer.new()
	_taxi.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_taxi)
	var top := HBoxContainer.new()
	_taxi.add_child(top)
	var back := _button(top, "< back", Color(0.8, 0.82, 0.88), 15)
	back.pressed.connect(show_home)
	_white(top, "  Taxi", 20)
	_map = Control.new()
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_map_input)
	_taxi.add_child(_map)
	_words = _white(_taxi, "", 15)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.y = 62
	_call = _button(_taxi, "Call", CHARGE, 18)
	_call.name = "Call"
	_call.pressed.connect(_on_call)
	_dead = _white(v, "Battery flat.\nFind a yellow socket: on a lamppost,\na gas station, or the electronics bench.", 17)
	_dead.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _white(parent: Node, text: String, size: int) -> Label:
	var l := Ui.label(parent, text, size)
	l.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	return l


func _button(parent: Node, text: String, fill: Color, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	for state in [["normal", fill], ["hover", fill.lightened(0.25)], ["pressed", fill.darkened(0.2)], ["disabled", Color(0.35, 0.36, 0.42)]]:
		b.add_theme_stylebox_override(state[0], Ui.box(state[1], 10, 8))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Ui.INK)
	b.add_theme_font_size_override("font_size", size)
	parent.add_child(b)
	return b


## Where on the window the phone's screen is.
func fit(rect: Rect2) -> void:
	_root.position = rect.position
	_root.size = rect.size


func open() -> void:
	if visible:
		return
	show_home()
	visible = true
	opened.emit()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func show_home() -> void:
	app = ""
	refresh()


func open_taxi() -> void:
	app = "taxi"
	if _picture == null:
		_picture = MapPicture.new(_district)
	_centre = world.player.pos
	_scale = START_SCALE
	picked = Vector2(INF, INF)
	refresh()


## Picks `to` on the taxi's map.
func pick(to: Vector2) -> void:
	picked = to
	refresh()


func refresh() -> void:
	var dead := world.phone.dead()
	_status.text = "%s   %d%%%s" % [world.clock.text(), roundi(world.phone.charge * 100.0), "  charging" if world.phone.charging() else ""]
	_dead.visible = dead
	_home.visible = not dead and app == ""
	_taxi.visible = not dead and app == "taxi"
	if not _taxi.visible:
		return
	var b := world.buggies
	if b.driver != "":
		var d := b.booked()
		_words.text = "%s is on the way." % d.shown_name() if b.phase == "coming" else "%s is waiting: put the phone away and press E at the buggy ($%.2f)." % [d.shown_name(), b.booked_fare()]
		_call.text = "Cancel"
		_call.disabled = not b.phase in ["coming", "waiting"]
	else:
		_call.text = "Call"
		_call.disabled = true
		if not picked.is_finite():
			_words.text = "Click where you want to go."
			var why: Dictionary = b.quote(world.player.pos, world.player.pos)
			if why.get("why", "") != "That's right here: walk.":
				_words.text = why.get("why", _words.text)
		else:
			var q: Dictionary = b.quote(world.player.pos, picked)
			if q.has("why"):
				_words.text = q.why
			else:
				_words.text = "%d m: $%.2f, with %s." % [roundi(world.player.pos.distance_to(picked)), q.fare, q.driver.shown_name()]
				_call.disabled = false
	_map.queue_redraw()


func _on_call() -> void:
	if world.buggies.driver != "":
		cancel_requested.emit()
	elif picked.is_finite():
		booked.emit(picked)


# ---------------------------------------------------------------- the map

func _to_map(at: Vector2) -> Vector2:
	return (at - _centre) * _scale + _map.size * 0.5


func _draw_map() -> void:
	_picture.draw(_map, _map.size, _centre, _scale)
	var b := world.buggies
	for d in b.drivers():  # (each driver's range, round their home, and where they are)
		var home := _to_map(b.home_of(d))
		var r: float = b.range_of(d) * _scale
		_map.draw_circle(home, r, Color(CHARGE, 0.14))
		_map.draw_arc(home, r, 0.0, TAU, 64, Color(0.75, 0.55, 0.05), 2.0)
		_map.draw_circle(_to_map(d.pos), 6.0, Ui.INK)
		_map.draw_circle(_to_map(d.pos), 4.5, CHARGE)
	var goal := b.dest if b.driver != "" else picked
	if goal.is_finite():
		var at := _to_map(goal)
		_map.draw_line(at, at + Vector2(0, -18), Ui.INK, 2.5)
		_map.draw_circle(at + Vector2(0, -20), 7.0, Color(0.82, 0.16, 0.14))
		_map.draw_circle(at, 2.5, Ui.INK)
	var you := _to_map(world.player.pos)
	_map.draw_circle(you, 8.0, Color(1, 1, 1))
	_map.draw_circle(you, 5.5, Color(0.2, 0.45, 0.9))


func _on_map_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			_scale = clampf(_scale * (1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), MIN_SCALE, MAX_SCALE)
			_map.queue_redraw()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_pressed_at = e.position
				_dragged = false
			elif _pressed_at.is_finite():
				if not _dragged and world.buggies.driver == "":
					pick((e.position - _map.size * 0.5) / _scale + _centre)
				_pressed_at = Vector2.INF
	elif e is InputEventMouseMotion and _pressed_at.is_finite():
		_dragged = _dragged or e.position.distance_to(_pressed_at) > DRAG_PIXELS
		if _dragged:
			_centre -= e.relative / _scale
			_map.queue_redraw()
