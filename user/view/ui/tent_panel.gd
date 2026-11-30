## VIEW. A tent city's third panel on the trading screen: every tent it may have at its level as a slot, all in sight at once.
##   lived in   their picture, trade's badge, name and trade; click for their ID card and story (IdCard)
##   awaited    greyed, "waiting for arrival", with the trade that is on its way (and how long, for the next)
##   empty      a tent nobody is coming to
##   open       a tent not put up yet: click it for the table of workers (WorkerPicker)
## And the one other thing to do there: sit by the barrels. It only displays and asks; the rules are Lodging's, Workers' and
## Commerce's.
class_name TentPanel
extends PanelContainer

signal add_requested(role: String)
signal warm_requested

const COLUMNS := 4
const SLOT := Vector2(128, 134)
const FACE := 76.0
const STATUS := {"home": "at home", "out": "out", "care": "in care"}

var grid: GridContainer
var picker: WorkerPicker
var selected := ""  # the resident whose card is shown ("" none)

var _portraits: HeadPortraits
var _count: Label
var _news: Label
var _detail: VBoxContainer
var _warm: Button
var _countdown: Label = null
var _shown := ""
var _w: World
var _city: Machine


## `paper` and `ink` dress it as the screen's other panels.
func setup(paper: Color, ink: Color) -> TentPanel:
	var box := StyleBoxFlat.new()
	box.bg_color = paper
	box.set_corner_radius_all(10)
	box.set_content_margin_all(16)
	box.border_color = ink
	box.set_border_width_all(2)
	add_theme_stylebox_override("panel", box)
	_portraits = HeadPortraits.new()
	add_child(_portraits)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	Ui.label(v, "Who lives here", 24)
	_count = Ui.label(v, "", 15)
	_news = Ui.label(v, "", 14)
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news.custom_minimum_size.x = COLUMNS * (SLOT.x + 6.0)
	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	_detail = VBoxContainer.new()
	v.add_child(_detail)
	_warm = Button.new()
	_warm.text = "Sit by the barrels"
	_warm.focus_mode = Control.FOCUS_NONE
	_warm.add_theme_font_size_override("font_size", 15)
	_warm.pressed.connect(func(): warm_requested.emit())
	v.add_child(_warm)
	picker = WorkerPicker.new().setup(_portraits)  # (laid over the whole screen by whoever builds it)
	picker.chosen.connect(func(role: String): add_requested.emit(role))
	return self


## Starts afresh (the screen opening).
func reset() -> void:
	selected = ""
	_shown = ""
	picker.close()


func refresh(w: World, city: Machine) -> void:
	_w = w
	_city = city
	var lodging := w.lodging
	var people := lodging.housed(city)
	var queue: Array = city.residence.queue
	var free := lodging.free_tents(city)
	var room := lodging.room_for(city)
	_count.text = "%d lived in  ·  %d on the way  ·  %d open slot%s" % [people.size(), queue.size(), room, "" if room == 1 else "s"]
	var missing := lodging.missing(city)
	if not city.working:
		_news.text = "Wrecked: nobody is kept warm and nobody new will come."
	elif not missing.is_empty():
		_news.text = "Nobody brings: %s." % ", ".join(missing)
	elif room > 0:
		_news.text = "The town has what it can't do without. Click an open slot for more."
	else:
		_news.text = "Full for its level."
	var statuses := people.map(func(d): return "care" if d.care != "" else ("home" if d.sheltered_in == city.shelter else "out"))
	var price := lodging.next_tent_cost(city)
	var shown := "%s|%s|%s|%d|%d|%s|%s" % [people.map(func(d): return d.uid), statuses, queue, free, room, selected, w.ledger.player_cash < price]
	if shown != _shown:
		_shown = shown
		_fill(people, statuses, queue, free, room, price)
	if _countdown != null:
		_countdown.text = "in about %d s" % ceili(Lodging.ARRIVE_EVERY - float(lodging.waiting.get(city.uid, 0.0))) if city.working else "when it is mended"
	_warm.disabled = not city.working
	picker.refresh(w, city)


func _fill(people: Array, statuses: Array, queue: Array, free: int, room: int, price: float) -> void:
	for list in [grid, _detail]:
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
	_countdown = null
	for i in people.size():
		var d: Drone = people[i]
		var role := _w.lodging.role_of(d)
		var slot := _slot(slot_name(d.uid), RoleIcon.colour(role), selected == d.uid)
		slot.tooltip_text = "Click for their story"
		slot.pressed.connect(_select.bind(d.uid))
		var outfit := Outfits.of(d, _w)
		_face(slot, outfit if outfit != "" else "builder", d.uid, role, false)
		_line(slot, d.label if d.label != "" else d.kind, 14, 84.0)
		_line(slot, _w.profession_of(d), 12, 102.0, 0.75)
		_line(slot, STATUS.get(statuses[i], "out"), 11, 117.0, 0.55)
	for k in queue.size():
		var role: String = queue[k]
		var slot := _slot("Slot_waiting_%d" % k, Color(Ui.INK, 0.3), false, Color(0.85, 0.83, 0.79))
		slot.disabled = true
		slot.tooltip_text = "%s: on the way" % Workers.row(role).title
		_face(slot, Outfits.BY_ROLE.get(role, "builder"), "", role, true)
		_line(slot, str(Workers.row(role).title), 14, 84.0, 0.7)
		_line(slot, "waiting for arrival", 12, 102.0, 0.7)
		if k == 0:
			_countdown = _line(slot, "", 11, 117.0, 0.55)
	for k in maxi(0, free - queue.size()):
		var slot := _slot("Slot_empty_%d" % k, Color(Ui.INK, 0.2), false, Color(0.9, 0.88, 0.83))
		slot.disabled = true
		_line(slot, "empty tent", 13, 56.0, 0.55)
	for k in room:
		var short := _w.ledger.player_cash < price
		var slot := _slot("Slot_open_%d" % k, Color(0.2, 0.5, 0.25, 0.45 if short else 1.0), false, Color(0.93, 0.95, 0.86))
		slot.tooltip_text = "Put up a tent ($%.0f) and choose who comes" % price
		slot.pressed.connect(func():
			picker.open(_w, _city))
		_line(slot, "+", 46, 22.0, 0.4 if short else 0.9)
		_line(slot, "open slot", 14, 84.0, 0.8)
		_line(slot, "tent $%.0f" % price, 12, 102.0, 0.65)
	for d in people:
		if d.uid == selected:
			var card := IdCard.new().setup(d, _w, people.find(d) + 1, statuses[people.find(d)], true)
			card.toggled.connect(_select)
			_detail.add_child(card)
	if _detail.get_child_count() == 0:
		var hint := Ui.label(_detail, "Click someone for their story.", 13)
		hint.modulate.a = 0.6


## What the slot of the resident `uid` is called (a node's name can't hold every character a uid can).
static func slot_name(uid: String) -> String:
	return ("Slot_%s" % uid).validate_node_name()


func _select(uid: String) -> void:
	selected = "" if selected == uid else uid
	refresh(_w, _city)


func _slot(called: String, edge: Color, lit: bool, fill := Color(1, 0.99, 0.95)) -> Button:
	var b := Button.new()
	b.name = called
	b.custom_minimum_size = SLOT
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = fill if state != "hover" else fill.lightened(0.35)
		s.border_color = edge
		s.set_border_width_all(5 if lit or state in ["hover", "pressed"] else 2)
		s.set_corner_radius_all(8)
		b.add_theme_stylebox_override(state, s)
	grid.add_child(b)
	return b


func _face(slot: Button, outfit: String, uid: String, role: String, waiting: bool) -> void:
	var picture := _portraits.picture(outfit, uid, FACE, waiting)
	picture.position = Vector2((SLOT.x - FACE) * 0.5 - 8.0, 5.0)
	slot.add_child(picture)
	var badge := RoleIcon.new(role, 38.0)
	badge.position = Vector2(SLOT.x - 44.0, 44.0)
	badge.modulate.a = 0.5 if waiting else 1.0
	slot.add_child(badge)


func _line(slot: Button, text: String, size_px: int, top: float, strength := 1.0) -> Label:
	var l := Ui.label(slot, text, size_px)
	l.position = Vector2(3.0, top)
	l.size = Vector2(SLOT.x - 6.0, size_px + 6.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_color_override("font_color", Color(Ui.INK, strength))
	return l
