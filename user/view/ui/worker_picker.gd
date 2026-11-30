## VIEW. The table a tent slot opens: every kind of worker (Workers) with a picture, their trade's badge, what they bring, and
## whether there is only one a town; those who can't be had now are greyed and say why (Lodging.why_not). A click on one asks
## for a tent for them (`chosen`). It only displays and asks.
class_name WorkerPicker
extends Control

signal chosen(role: String)

const COLUMNS := 4
const CARD := Vector2(230, 238)

var _portraits: HeadPortraits
var _heading: Label
var _grid: GridContainer
var _shown := ""


func setup(portraits: HeadPortraits) -> WorkerPicker:
	_portraits = portraits
	name = "WorkerPicker"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):  # (a click beside the table puts it away)
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.97, 0.94, 0.86)
	box.border_color = Ui.INK
	box.set_border_width_all(3)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", box)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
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
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	v.add_child(_grid)
	return self


func open(w: World, city: Machine) -> void:
	visible = true
	_shown = ""
	refresh(w, city)


func close() -> void:
	visible = false


## Redrawn only when what it says changes, so a click isn't lost to the screen's refreshing.
func refresh(w: World, city: Machine) -> void:
	if not visible:
		return
	var price := w.lodging.next_tent_cost(city)
	var short := w.ledger.player_cash < price
	_heading.text = "Who is the new tent for?  ($%.0f)" % price if not short else "A tent is $%.0f; you have $%.2f." % [price, w.ledger.player_cash]
	var reasons := Workers.TABLE.map(func(row): return w.lodging.why_not(city, row.role))
	var shown := "%s|%s" % [reasons, short]
	if shown == _shown:
		return
	_shown = shown
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for i in Workers.TABLE.size():
		_grid.add_child(_card(Workers.TABLE[i], reasons[i], short))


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
	b.add_theme_stylebox_override("normal", _style(Color(1, 0.99, 0.95), edge, 2))
	b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1), edge, 5))
	b.add_theme_stylebox_override("pressed", _style(Color(0.93, 0.9, 0.82), edge, 5))
	b.add_theme_stylebox_override("disabled", _style(Color(0.86, 0.84, 0.8), Color(Ui.INK, 0.25), 2))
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
	var picture := _portraits.picture(Outfits.BY_ROLE.get(role, "builder"), "", 104.0, off)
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


func _style(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(10)
	return s
