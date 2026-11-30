## VIEW. A farm stand's third panel: the crop's year (Crops), stage by stage with when each really happens, where this one is
## now, what it is waiting for and how long to harvest, and a fact about the stage. It only reads the model.
class_name CropPanel
extends PanelContainer

var _title: Label
var _note: Label
var _stages: VBoxContainer
var _now: Label
var _fact: Label
var _ink: Color


## `look`: the screen's paper and ink.
func setup(paper: Color, ink: Color) -> CropPanel:
	_ink = ink
	var sb := StyleBoxFlat.new()
	sb.bg_color = paper
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	sb.border_color = ink
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(380, 480)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	_title = _label(v, 24)
	_note = _label(v, 13)
	_note.modulate.a = 0.75
	_stages = VBoxContainer.new()
	_stages.add_theme_constant_override("separation", 2)
	v.add_child(_stages)
	_now = _label(v, 15)
	_fact = _label(v, 14)
	return self


func refresh(m: Machine) -> void:
	var crop := m.crop
	var row := Crops.of(m.item)
	_title.text = row.name
	_note.text = row.note
	var stages: Array = row.stages
	while _stages.get_child_count() < stages.size():
		_label(_stages, 13)
	for i in _stages.get_child_count():
		var l: Label = _stages.get_child(i)
		l.visible = i < stages.size()
		if not l.visible:
			continue
		var s: Dictionary = stages[i]
		l.text = "%s %s  ·  %s%s" % ["▶" if i == crop.stage else "    ", s.name, s.when, "  (work)" if s.has("work") else ""]
		l.add_theme_color_override("font_color", Color(0.12, 0.45, 0.16) if i == crop.stage else _ink)
		l.modulate.a = 1.0 if i == crop.stage else 0.7
	var stage := crop.now(m)
	var waiting := ""
	if not m.working:
		waiting = "Nothing grows while the stand is wrecked."
	elif crop.wants_work(m):
		waiting = "Waiting on the farmer to %s: %d%% done." % [stage.job, roundi(100.0 * crop.work / maxf(crop.work_needed(m), 0.001))]
	else:
		waiting = "Growing."
	var next := "Harvest in about %s: %d %s." % [_span(crop.until_harvest(m)), crop.yield_of(m) + crop.extra, m.item]
	if m.working and (crop.held(m) or crop.standing > 0):
		waiting = "Fully grown."
		next = "It stands in the field until the stall has room."
	_now.text = "%s\n%s" % [waiting, next]
	_fact.text = stage.fact


# Seconds as the player waits them.
func _span(seconds: float) -> String:
	return "%d min" % ceili(seconds / 60.0) if seconds >= 60.0 else "%d s" % ceili(seconds)


func _label(parent: Node, size_px: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", _ink)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 345
	parent.add_child(l)
	return l
