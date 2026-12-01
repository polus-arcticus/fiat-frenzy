## VIEW (helpers). The paper-and-ink style of the HUD and the screens, and the small builders every panel uses: a box, a sheet,
## the dimming behind a screen, a label, a bar.
class_name Ui
extends RefCounted

const INK := Look.INK
const PAPER := Color(0.97, 0.94, 0.86, 0.92)  # (the HUD's; a screen's is `paper(its alpha)`)
const STACK_COLOR := Color(0.62, 0.07, 0.09)  # the strip over a bar of several levels
const BAR_COLORS :={"cash": Color(0.32, 0.74, 0.36), "level": Color(0.32, 0.74, 0.36), "hunger": Color(0.85, 0.55, 0.25), "thirst": Color(0.3, 0.6, 0.85), "warmth": Color(0.9, 0.35, 0.25), "rep": Color(0.45, 0.7, 0.4)}


static func paper(alpha := 1.0) -> Color:
	return Color(PAPER, alpha)


## A rounded box of `fill`, with its content `margin` in from the edge (-1: the box's own) and a border `width` wide (0: none).
static func box(fill: Color, radius: int, margin := -1, edge := INK, width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	if margin >= 0:
		s.set_content_margin_all(margin)
	if width > 0:
		s.border_color = edge
		s.set_border_width_all(width)
	return s


## The paper of a screen: inked round the edge.
static func sheet(alpha := 0.97, width := 2, margin := 16) -> StyleBoxFlat:
	return box(paper(alpha), 10, margin, INK, width)


## The dimming behind a screen's panel, `strength` dark, added to `parent`.
static func dim(parent: Node, strength: float) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0.08, 0.07, 0.12, strength)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(d)
	return d


## A panel of `style` in the middle of `parent`, growing from there, with a vertical box in it (`gap` apart), which is what is
## returned.
static func centred(parent: Node, style: StyleBox, gap: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	panel.add_child(v)
	return v


## Takes everything out of `node`, to be filled again.
static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## A paper panel with a vertical box inside it (`panel.get_child(0)`), anchored by `preset` and pushed in by `offset`.
static func panel(parent: Control, preset: int, offset: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(PAPER, 8, 10))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	parent.add_child(p)
	p.set_anchors_preset(preset)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if offset.x < 0 or preset == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_END
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN if offset.y < 0 else Control.GROW_DIRECTION_END
	p.offset_left = offset.x
	p.offset_right = offset.x
	p.offset_top = offset.y
	p.offset_bottom = offset.y
	return p


## A label in ink. Added to `parent` (inside its box, if it is a panel); `parent` may be null to add it yourself.
static func label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		var target: Node = parent.get_child(0) if parent is PanelContainer else parent
		target.add_child(l)
	return l


## A two-layer row: its name and a LevelBar (how many notches, and how far through this one). The "level" row, and money.
static func level_row(parent: Node, title := "level") -> LevelBar:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := label(row, title, 14)
	l.custom_minimum_size.x = 64
	var b := LevelBar.new()
	row.add_child(b)
	return b


## A named bar: a label and a progress bar filled to `value` (0..100).
static func bar(parent: Node, title: String, color: Color, width := 190.0, name_width := 64.0) -> ProgressBar:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := label(row, title, 14)
	l.custom_minimum_size.x = name_width
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(width, 14)
	b.show_percentage = false
	b.max_value = 100.0
	b.add_theme_stylebox_override("background", box(Color(INK, 0.15), 3))
	b.add_theme_stylebox_override("fill", box(color, 3))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(b)
	return b


## A need's bar: an ordinary one, or the two-layer bar for one of several levels (Drone.BARS), its strip a deep red.
static func need_bar(parent: Node, key: String, width := 190.0, name_width := 64.0) -> Control:
	if int(Drone.BARS.get(key, {}).get("levels", 1)) <= 1:
		return bar(parent, key, bar_color(key), width, name_width)
	var b := level_row(parent, key)
	(b.get_parent().get_child(0) as Label).custom_minimum_size.x = name_width
	b.custom_minimum_size.x = width
	b.steps = int(Drone.BARS[key].levels)
	b.dark = STACK_COLOR
	b.light = bar_color(key)
	return b


## Shows a need's `value` on its bar (`need_bar`).
static func show_need(b: Control, value: float) -> void:
	if b is LevelBar:
		(b as LevelBar).level = Drone.full_levels(value) + 1
		(b as LevelBar).value = Drone.level_progress(value) * 100.0
	else:
		(b as ProgressBar).value = value * 100.0


## A row of bars by name: "level" and "money" get the two-layer bar, the rest as `need_bar`. Returns {name: bar}.
static func bars(parent: Node, names: Array) -> Dictionary:
	var out := {}
	for k in names:
		if k == "money":
			var m := level_row(parent, "money")
			m.steps = Wealth.MAX_TIER
			out[k] = m
		else:
			out[k] = level_row(parent) if k == "level" else need_bar(parent, k)
	return out


## A bar's colour (a need with none of its own yet: grey).
static func bar_color(key: String) -> Color:
	return BAR_COLORS.get(key, Color(0.7, 0.7, 0.7))
