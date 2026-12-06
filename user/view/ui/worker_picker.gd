## VIEW. The table a tent slot opens: every kind of worker (Workers) with a picture, their trade's badge, what they bring, and
## whether there is only one a town; those who can't be had now are greyed and say why (Lodging.why_not). They are listed a
## group at a time (Workers.GROUPS), a tab each, and a tab says what the town still can't do without from it (Lodging.missing),
## so nothing wanted is out of sight. A click on one asks for a tent for them (`chosen`). It only displays and asks.
class_name WorkerPicker
extends Control

signal chosen(role: String)

const COLUMNS := 4
const CARD := Vector2(230, 264)

var _portraits: HeadPortraits
var _heading: Label
var _tabs := {}   # group id -> its tab
var _grids := {}  # group id -> its cards
var _group: String = Workers.GROUPS[0].id  # the one looked at
var _shown := ""


func setup(portraits: HeadPortraits) -> WorkerPicker:
	_portraits = portraits
	name = "WorkerPicker"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Ui.dim(self, 0.6).gui_input.connect(func(e: InputEvent):  # (a click beside the table puts it away)
		if e is InputEventMouseButton and e.pressed:
			close())
	var v := Ui.centred(self, Ui.box(Ui.paper(), 12, 18, Ui.INK, 3), 12)
	var top := HBoxContainer.new()
	v.add_child(top)
	_heading = Ui.label(top, "", 24)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = "  Close  "
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.add_theme_font_size_override("font_size", 17)
	cancel.pressed.connect(close)
	top.add_child(cancel)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for group in Workers.GROUPS:
		var tab := Button.new()
		tab.name = "Group_%s" % group.id
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 18)
		tab.pressed.connect(show_group.bind(group.id))
		tabs.add_child(tab)
		_tabs[group.id] = tab
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.custom_minimum_size.x = CARD.x * COLUMNS + 12 * (COLUMNS - 1)  # (as wide whichever group is shown)
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		v.add_child(grid)
		_grids[group.id] = grid
	return self


## Opened on the group of the first thing the town is missing, else on the one last looked at.
func open(w: World, city: Machine) -> void:
	visible = true
	_shown = ""
	var missing := w.lodging.missing(city)
	if not missing.is_empty():
		_group = Workers.TABLE.filter(func(row): return row.get("covers", "") == missing[0])[0].group
	refresh(w, city)
	show_group(_group)


func show_group(id: String) -> void:
	_group = id
	for group in _grids:
		_grids[group].visible = group == id
		var on: bool = group == id
		var tab: Button = _tabs[group]
		for state in ["normal", "hover", "pressed"]:
			tab.add_theme_stylebox_override(state, Ui.box(Ui.INK if on else Color(1, 0.99, 0.95), 8, 8, Ui.INK, 2))
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			tab.add_theme_color_override(state, Color(1, 0.99, 0.95) if on else Ui.INK)


func close() -> void:
	visible = false


## Redrawn only when what it says changes, so a click isn't lost to the screen's refreshing.
func refresh(w: World, city: Machine) -> void:
	if not visible:
		return
	var price := w.lodging.next_tent_cost(city)
	var short := not w.commerce.can_afford_tent(city)
	_heading.text = "Who is the new tent for?  ($%.0f)" % price if not short else "A tent is $%.0f; you have $%.2f." % [price, w.ledger.player_cash]
	var reasons := Workers.TABLE.map(func(row): return w.lodging.why_not(city, row.role))
	var missing := w.lodging.missing(city)
	var shown := "%s|%s|%s" % [reasons, short, missing]
	if shown == _shown:
		return
	_shown = shown
	for group in Workers.GROUPS:
		var wanting: Array = Workers.TABLE.filter(func(row): return row.group == group.id and row.get("covers", "") in missing) \
			.map(func(row): return row.covers)
		_tabs[group.id].text = group.title if wanting.is_empty() else "%s  ·  needs %s" % [group.title, ", ".join(wanting)]
		Ui.clear(_grids[group.id])
	for i in Workers.TABLE.size():
		_grids[Workers.TABLE[i].group].add_child(_card(Workers.TABLE[i], reasons[i], short))


func _card(row: Dictionary, why: String, short: bool) -> Button:
	var role: String = row.role
	var off := why != "" or short
	var b := Button.new()
	b.name = "Worker_%s" % role
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = off
	b.tooltip_text = why
	var edge := RoleIcon.colour(role)
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 0.99, 0.95), 10, -1, edge, 2))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1), 10, -1, edge, 5))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(0.93, 0.9, 0.82), 10, -1, edge, 5))
	b.add_theme_stylebox_override("disabled", Ui.box(Color(0.86, 0.84, 0.8), 10, -1, Color(Ui.INK, 0.25), 2))
	b.pressed.connect(func():
		close()
		chosen.emit(role))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)
	var face := Control.new()
	face.custom_minimum_size = Vector2(0, 100)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(face)
	var picture := _portraits.picture(RoleLooks.outfit(role), "", 104.0, off)
	picture.position = Vector2((CARD.x - 16.0 - 104.0) * 0.5 - 14.0, -2.0)
	face.add_child(picture)
	var badge := RoleIcon.new(role, 52.0)
	badge.position = Vector2(CARD.x - 16.0 - 62.0, 44.0)
	badge.modulate.a = 0.45 if off else 1.0
	face.add_child(badge)
	_line(v, str(row.title), 19, Ui.INK)
	_line(v, str(row.brings), 13, Color(Ui.INK, 0.75))
	if why != "":
		_line(v, "One per town: already here" if row.get("unique", false) and why == "Already here." else why, 13, Color(0.7, 0.15, 0.1))
	elif row.get("unique", false):
		_line(v, "One per town", 13, Color(0.2, 0.38, 0.6))
	return b


func _line(parent: Node, text: String, size_px: int, ink: Color) -> void:
	var l := Ui.label(parent, text, size_px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", ink)
