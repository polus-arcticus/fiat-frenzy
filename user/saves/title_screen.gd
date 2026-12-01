## VIEW + CONTROLLER (a menu is both). The welcome screen: the game's name over a drifting shower of bills, and the player's
## worlds (WorldStore), the one played last first: play one from its newest save, load another of its saves, add tiles to it
## or delete it; or create a new one (LandingScreen). It never touches the game: it only says which world and save to start
## (see Launch), and the loading cinematic does the rest.
class_name TitleScreen
extends Control

const INK := Color("#120d1f")
const CREAM := Color("#fff2cf")
const GOLD := Color("#ffcf3a")
const PINK := Color("#ff4f81")
const GREEN := Color("#58c26a")

const PAGE := 5  # worlds, or saves, on one page of the list (nothing is hidden in a scroll)

var _menu: VBoxContainer
var _page := 0
var _doomed := ""  # the world whose Delete has been pressed once: the next press does it
var _bills: Array[Dictionary] = []
var _t := 0.0
var _busy := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 46:
		_bills.append({"x": rng.randf(), "y": rng.randf(), "speed": rng.randf_range(30.0, 90.0), "rot": rng.randf() * TAU,
			"spin": rng.randf_range(-1.2, 1.2), "size": rng.randf_range(0.7, 1.7), "sway": rng.randf() * TAU})
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 10)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_top = 105
	_menu.offset_bottom = 105
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_menu)
	_show_main()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	for i in 20:  # the dusk, in bands
		var f := float(i) / 20.0
		draw_rect(Rect2(0, f * s.y, s.x, s.y / 20.0 + 1.0), Color("#1b1236").lerp(Color("#8e2f5c"), pow(f, 1.8)))
	for b in _bills:
		var y := fposmod(b.y * s.y + _t * b.speed, s.y + 80.0) - 40.0
		var x: float = b.x * s.x + sin(_t * 0.8 + b.sway) * 36.0
		var r: float = b.rot + _t * b.spin
		var k: float = b.size
		draw_set_transform(Vector2(x, y), r, Vector2(k, k * (0.35 + 0.65 * absf(cos(r * 0.9)))))
		draw_rect(Rect2(-22, -11, 44, 22), Color(GREEN, 0.55))
		draw_rect(Rect2(-22, -11, 44, 22), Color(INK, 0.6), false, 2.0)
		draw_circle(Vector2.ZERO, 6.0, Color(INK, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	var cx := s.x * 0.5
	draw_set_transform(Vector2(cx, s.y * 0.2), -0.04, Vector2.ONE)
	draw_string(font, Vector2(-316, 8), "FIAT FRENZY", HORIZONTAL_ALIGNMENT_LEFT, 700, 104, INK)
	draw_string_outline(font, Vector2(-322, 0), "FIAT FRENZY", HORIZONTAL_ALIGNMENT_LEFT, 700, 104, 14, INK)
	draw_string(font, Vector2(-322, 0), "FIAT FRENZY", HORIZONTAL_ALIGNMENT_LEFT, 700, 104, CREAM)
	draw_string(font, Vector2(-250, 50), "A  GAME  ABOUT  MONEY", HORIZONTAL_ALIGNMENT_LEFT, 600, 28, GOLD)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- the menus

func _clear() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()


func _button(text: String, action: Callable, accent := CREAM) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 54)
	b.add_theme_font_size_override("font_size", 24)
	style(b, accent)
	b.pressed.connect(action)
	_menu.add_child(b)
	return b


## The title's look for a button (also the new-game screen's): ink, with an `accent` border and text that fills in on hover.
static func style(b: Button, accent := CREAM) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(INK, 0.85) if state == "normal" else Color(accent, 0.95) if state != "focus" else Color(INK, 0.85)
		sb.set_border_width_all(3)
		sb.border_color = accent
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(8)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", accent)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)


# The worlds: a row each (play, its saves, add tiles, delete), the one played last first.
func _show_main() -> void:
	_clear()
	var worlds := WorldStore.list()
	_page = clampi(_page, 0, maxi(0, (worlds.size() - 1) / PAGE))
	var first: Button = null
	for entry in worlds.slice(_page * PAGE, (_page + 1) * PAGE):
		var world: Dictionary = entry.world
		var row := _row()
		var play := _in_row(row, "%s   ·   %s" % [world.name, _of_world(entry)], 500, func(): _play(entry), GOLD)
		if first == null:
			first = play
		_in_row(row, "Saves", 90, func():
			_page = 0
			_show_saves(world)).disabled = entry.saves.is_empty()
		var tiles := _in_row(row, "Tiles", 90, func(): _show_landing(world))
		tiles.disabled = world.story
		tiles.tooltip_text = "The story's tiles are its own" if world.story else "Add tiles to this world"
		_in_row(row, "Sure?" if _doomed == world.id else "Delete", 90, func():
			if _doomed == world.id:
				WorldStore.delete(world.id)
				_doomed = ""
			else:
				_doomed = world.id
			_show_main(), PINK)
	_pager(worlds.size(), _show_main)
	var fresh := _button("Create new world", func(): _show_landing())
	_button("Quit", func(): get_tree().quit(), PINK)
	(first if first != null else fresh).grab_focus()


# A world's saves: load one, or delete it.
func _show_saves(world: Dictionary) -> void:
	_clear()
	_doomed = ""
	var dir := WorldStore.saves_dir(world.id)
	var saves := SaveStore.list(dir)
	_page = clampi(_page, 0, maxi(0, (saves.size() - 1) / PAGE))
	for entry in saves.slice(_page * PAGE, (_page + 1) * PAGE):
		var slot: String = entry.slot
		var row := _row()
		_in_row(row, "%s   ·   %s" % [_slot_name(entry), _describe(entry)], 600, func(): _start(world, slot), GOLD)
		_in_row(row, "Delete", 90, func():
			SaveStore.delete(slot, dir)
			_show_saves(world), PINK)
	_pager(saves.size(), func(): _show_saves(world))
	_button("Back", func():
		_page = 0
		_show_main(), PINK).grab_focus()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_child(row)
	return row


func _in_row(row: HBoxContainer, text: String, width: int, action: Callable, accent := CREAM) -> Button:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.custom_minimum_size = Vector2(width, 48)
	b.add_theme_font_size_override("font_size", 20)
	style(b, accent)
	b.pressed.connect(action)
	row.add_child(b)
	return b


# Buttons to turn the page of a list of `count`, where one page doesn't hold it.
func _pager(count: int, again: Callable) -> void:
	if count <= PAGE:
		return
	var row := _row()
	_in_row(row, "‹  Newer", 150, func():
		_page -= 1
		again.call()).disabled = _page == 0
	_in_row(row, "Older  ›", 150, func():
		_page += 1
		again.call()).disabled = (_page + 1) * PAGE >= count


## "Day 3  ·  $42.50  ·  2 min ago" for the world's newest save.
func _of_world(entry: Dictionary) -> String:
	var tiles: int = entry.world.tiles.size()
	var parts := PackedStringArray()
	if not entry.world.story:
		parts.append("%d tile%s" % [tiles, "" if tiles == 1 else "s"])
	elif not str(entry.world.name).to_lower().contains("story"):  # (its name doesn't say what it is)
		parts.append("the story")
	parts.append("not saved yet" if entry.saves.is_empty() else _describe(entry.saves[0]))
	return "  ·  ".join(parts)


# Plays a world from its newest save, or from the start where it has none.
func _play(entry: Dictionary) -> void:
	_start(entry.world, "" if entry.saves.is_empty() else entry.saves[0].slot)


## "Day 3  ·  $42.50  ·  saved 2 minutes ago"
func _describe(entry: Dictionary) -> String:
	var sm: Dictionary = entry.summary
	return "Day %d  ·  $%.2f  ·  %s" % [int(sm.get("day", 1)), float(sm.get("cash", 0.0)), _ago(float(entry.saved_at))]


## What a save is called: its own name (a chapter's checkpoint has one), else its slot's.
func _slot_name(entry: Dictionary) -> String:
	if entry.title != "":
		return entry.title
	return {"autosave": "Autosave", "quicksave": "Quicksave", "manual": "Saved game"}.get(entry.slot, entry.slot)


func _ago(then: float) -> String:
	var secs := int(Time.get_unix_time_from_system() - then)
	if secs < 90:
		return "just now"
	if secs < 5400:
		return "%d min ago" % (secs / 60)
	if secs < 129600:
		return "%d h ago" % (secs / 3600)
	return "%d days ago" % (secs / 86400)


## The map (LandingScreen), over the title: for a new world, or, for `world`, to add tiles to it (then it is played from its
## newest save, with the new tiles joining it).
func _show_landing(world := {}) -> void:
	_doomed = ""
	var picker := LandingScreen.new()
	picker.world = world
	add_child(picker)
	_menu.hide()
	picker.back.connect(func():
		picker.queue_free()
		_menu.show()
		_show_main())
	picker.chosen.connect(func(record: Dictionary):
		var saves := SaveStore.list(WorldStore.saves_dir(record.id))
		_start(record, "" if saves.is_empty() else saves[0].slot, picker))


## Starts `world` from its save `slot`, or anew (Launch). If its map can't be fetched, whoever asked says why and stays.
func _start(world: Dictionary, slot: String, picker: LandingScreen = null) -> void:
	if _busy:
		return
	_busy = true
	Launch.skip_intro = false
	var error: String = await Launch.begin(get_tree(), world.duplicate(true), slot)
	_busy = false
	if error == "":
		return
	if picker != null:
		picker.failed(error)
	else:
		var l := Label.new()
		l.text = error
		l.add_theme_color_override("font_color", PINK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu.add_child(l)
