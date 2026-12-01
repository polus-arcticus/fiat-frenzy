## VIEW + CONTROLLER (a menu is both). The map a world is made on: the planet, a globe you turn and zoom (or, toggled, a flat
## map over the north pole), with the game's tile grid over it (TileKey: everyone who picks a place in the same tile gets the
## same streets and the same market, so their saves fit together).
## - **A new world:** click tiles to choose them and again to take them off (up to WorldStore.MAX_PICK, in one region), or
##   type "lat, lon"; or **Start the story**, which shows the story's own tiles. Name it, create it.
## - **Adding to a world** (`world` set): its tiles are shown, and the ones chosen join it.
## It says which world (`chosen`, a WorldStore record) and the title screen starts it. The planet's pictures are
## OpenStreetMap's (MapTiles, fetched by MapTileFetchController and kept); the projection is PlanetProjection, drawn by
## planet.gdshader.
class_name LandingScreen
extends Control

signal chosen(world: Dictionary)
signal back

const STORY_TILES := "res://data/story_tiles/tiles.json"  # (the keys of the story's tiles: tools/story_tiles.gd)
const PICK_FROM_PX := 12.0  # a click with tiles drawn smaller than this flies closer instead of choosing one

const PANEL := 420.0
const STORY := Vector2(50.1086307, 8.6687641)  # the story's Frankfurt (the middle of its station: tools/story_tiles.gd's origin)
const STORY_TILE_PX := 40.0  # how big the story's tiles are drawn when it is chosen (15 of them across)
const PICK_TILE_PX := 140.0  # how big a game tile is drawn when a typed place is flown to
const CLICK_SLOP := 5.0  # pixels a press may move and still be a click
const SHADER := preload("res://assets/shaders/planet.gdshader")
const INK := TitleScreen.INK
const CREAM := TitleScreen.CREAM
const GOLD := TitleScreen.GOLD
const PINK := TitleScreen.PINK
const GREEN := TitleScreen.GREEN

var proj := PlanetProjection.new()
var fetcher := MapTileFetchController.new()
var world := {}              # the world being added to ({}: a new one is being made). Set before it enters the tree.
var story := false           # the new world is to be the story
var picks: Array = []        # the tiles chosen, in order: [{key, lat, lon}]
var hover := Vector2.INF     # the place under the pointer

var _planet: ColorRect
var _overlay: Control
var _mat := ShaderMaterial.new()
var _atlas := MapTiles.blank(8, MapTiles.SEA)
var _atlas_tex: ImageTexture
var _patch := MapTiles.blank(MapTiles.PATCH)
var _patch_tex: ImageTexture
var _patch_at := Vector3i(-1, 0, 0)  # (zoom, x, y) of the patch's north-west tile
var _dirty := {}                       # "atlas" / "patch" -> true: a picture to send to the shader
var _since_look := 0.0
var _goal := {}                        # {at, k}: where the view is flying
var _press := Vector2.INF              # where the left button went down
var _dragged := false
var _mapped: Array[String] = []
var _story_keys: Array = []

var _name: LineEdit
var _story_b: Button
var _where: LineEdit
var _info: Label
var _view_b: Button
var _go: Button
var _error: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # (anchors alone don't resize a control already in the tree)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fetcher)
	fetcher.arrived.connect(_on_arrived)
	_mapped = TileSource.mapped()
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_TILES))
	_story_keys = listed if listed is Array else []
	_planet = ColorRect.new()
	_planet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_planet.offset_left = PANEL
	_planet.material = _mat
	_mat.shader = SHADER
	_planet.gui_input.connect(_on_planet_input)
	_planet.mouse_exited.connect(func(): hover = Vector2.INF)
	add_child(_planet)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.offset_left = PANEL
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_build_panel()
	_load_atlas()
	proj.size = Vector2(maxf(size.x - PANEL, 400.0), maxf(size.y, 300.0))
	proj.k = proj.whole()
	proj.look_at(Vector2(STORY.x - 15.0, STORY.y))  # the whole planet, Europe facing
	_refresh()
	if not world.is_empty() and not world.tiles.is_empty():  # (there, at its tiles)
		var at := Vector2(float(world.tiles[0].lat), float(world.tiles[0].lon))
		_fly(at, _k_for_tile_px(PICK_TILE_PX * 0.5, at.x))


## The title screen couldn't start the landing: say why, and let them pick again.
func failed(why: String) -> void:
	_error.text = why
	_error.show()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			back.emit()
			accept_event()


# ---------------------------------------------------------------- the panel

func _build_panel() -> void:
	var bg := ColorRect.new()
	bg.color = Color(INK, 0.94)
	bg.position = Vector2.ZERO
	bg.size = Vector2(PANEL, 4000)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var col := VBoxContainer.new()
	col.position = Vector2(28, 36)
	col.custom_minimum_size = Vector2(PANEL - 56, 0)
	col.size = Vector2(PANEL - 56, 0)
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	var adding := not world.is_empty()
	col.add_child(_label("ADD TILES" if adding else "NEW WORLD", 30, GOLD))
	_name = LineEdit.new()
	_name.custom_minimum_size = Vector2(0, 42)
	_name.add_theme_font_size_override("font_size", 18)
	_name.visible = not adding
	col.add_child(_name)
	_story_b = _button(col, "Start the story", toggle_story, GOLD)
	_story_b.toggle_mode = true
	_story_b.visible = not adding
	var says := _label("Frankfurt: the bank, the station, and a gun that prints money.", 15, Color(CREAM, 0.8))
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.custom_minimum_size = Vector2(PANEL - 56, 0)
	says.visible = not adding
	col.add_child(says)
	_where = LineEdit.new()
	_where.placeholder_text = "lat, lon   (or click the map)"
	_where.custom_minimum_size = Vector2(0, 42)
	_where.add_theme_font_size_override("font_size", 18)
	_where.text_submitted.connect(_on_typed)
	col.add_child(_where)
	_info = _label("", 16, CREAM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(PANEL - 56, 150)
	col.add_child(_info)
	_view_b = _button(col, "Flat map (north pole)", _toggle_view, CREAM)
	_go = _button(col, "Create world", _on_go, GOLD)
	_button(col, "Back", func(): back.emit(), PINK)
	_error = _label("", 16, PINK)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.hide()
	col.add_child(_error)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(parent: Control, text: String, action: Callable, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 20)
	TitleScreen.style(b, accent)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## The new world is to be the story (and its tiles are shown), or not after all.
func toggle_story() -> void:
	story = not story
	_error.hide()
	_refresh()
	if story and not _story_keys.is_empty():  # (all of its tiles in sight)
		var mid := Vector2.ZERO
		for k in _story_keys:
			var ll: Array = TileKey.middle(k)
			mid += Vector2(ll[0], ll[1]) / _story_keys.size()
		_fly(mid, _k_for_tile_px(STORY_TILE_PX, mid.x))


## Chooses the tile at `at` (lat, lon), or takes it off if it is chosen already.
func choose(at: Vector2) -> void:
	var p := Vector2(clampf(at.x, -85.0, 85.0), wrapf(at.y, -180.0, 180.0))
	var key := TileKey.of(p.x, p.y)
	story = false
	_where.text = "%.5f, %.5f" % [p.x, p.y]
	_error.hide()
	var had := picks.filter(func(t): return t.key == key)
	if not had.is_empty():
		picks.erase(had[0])
	else:
		var why := WorldStore.why_not(world.get("tiles", []), picks, key)
		if why != "":
			failed(why)
		else:
			picks.append({"key": key, "lat": p.x, "lon": p.y})
	_refresh()


## The world creating (or adding) now would play: a WorldStore record, not yet written.
func record() -> Dictionary:
	if not world.is_empty():
		return WorldStore.with_tiles(world, picks)
	return WorldStore.fresh(_name.text, story, picks)


func _refresh() -> void:
	var adding := not world.is_empty()
	_story_b.set_pressed_no_signal(story)
	_name.placeholder_text = "name it (%s)" % ("The story" if story else "World")
	if story:
		_info.text = "The story's %d tiles: Frankfurt am Main, from the station past the bank to the harbour. Their maps are in the game.\n\nClick the map to choose tiles of your own instead." % _story_keys.size()
		_go.text = "Create the story"
		_go.disabled = false
		return
	var more := "Add %d and play" % picks.size() if not picks.is_empty() else "Add tiles and play"
	_go.text = more if adding else "Create world"
	_go.disabled = picks.is_empty()
	var lines: Array = []
	if adding:
		lines.append("%s has %d tile%s (green)." % [world.name, world.tiles.size(), "" if world.tiles.size() == 1 else "s"])
	if picks.is_empty():
		lines.append("Click the map to choose tiles, or type a latitude and longitude. Drag to turn the planet; scroll to zoom until the tile grid shows.")
	else:
		var lacking := picks.filter(func(t): return not TileSource.ready(t.key)).size()
		lines.append("%d of %d tiles chosen, about %d m across each. Click one again to take it off." % [picks.size(), WorldStore.MAX_PICK, roundi(TileKey.size_m(TileKey.region_of(picks[0].key)))])
		lines.append("Their maps are here already." if lacking == 0 else "%d to fetch: streets and water from OpenStreetMap, hills from the public elevation tiles." % lacking)
		if not adding:
			lines.append("You land on the last one chosen.")
	_info.text = "\n\n".join(lines)


func _on_typed(text: String) -> void:
	var at := parse_lat_lon(text)
	if at == Vector2.INF:
		failed("That isn't a place: type a latitude and a longitude, like 50.1109, 8.6821.")
		return
	var key := TileKey.of(at.x, at.y)
	if not picks.any(func(t): return t.key == key):
		choose(at)
	_fly(at, _k_for_tile_px(PICK_TILE_PX, at.x))


## "50.11, 8.68", "50.11 8.68" or "50.11;8.68" as Vector2(lat, lon); Vector2.INF if it isn't one.
static func parse_lat_lon(text: String) -> Vector2:
	var parts := text.replace(";", " ").replace(",", " ").split(" ", false)
	if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float():
		return Vector2.INF
	var la := parts[0].to_float()
	var lo := parts[1].to_float()
	if absf(la) > 85.0 or absf(lo) > 180.0:
		return Vector2.INF
	return Vector2(la, lo)


func _toggle_view() -> void:
	_goal = {}
	proj.toggle()
	_view_b.text = "Globe" if proj.mode == PlanetProjection.Mode.FLAT else "Flat map (north pole)"


func _on_go() -> void:
	_error.hide()
	chosen.emit(record())


# ---------------------------------------------------------------- the planet

func _on_planet_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_goal = {}
			proj.zoom_at(mb.position, 1.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_goal = {}
			proj.zoom_at(mb.position, 1.0 / 1.2)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press = mb.position
				_dragged = false
			else:
				if not _dragged and _press != Vector2.INF:
					var at := proj.lat_lon_at(mb.position)
					if at != Vector2.INF:
						if proj.tile_px(TileKey.ZOOM) < PICK_FROM_PX:  # (tiles too small to mean one: go closer first)
							_fly(at, _k_for_tile_px(PICK_TILE_PX, at.x))
						else:
							choose(at)
				_press = Vector2.INF
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		hover = proj.lat_lon_at(mm.position)
		if _press != Vector2.INF and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT):
			if _dragged or mm.position.distance_to(_press) > CLICK_SLOP:
				if not _dragged:
					_goal = {}
				_dragged = true
				proj.drag(mm.relative)


func _fly(at: Vector2, to_k: float) -> void:
	_goal = {"at": at, "k": clampf(to_k, proj.whole() * 0.8, proj.max_k())}


func _k_for_tile_px(px: float, at_lat: float) -> float:
	return px * float(1 << TileKey.ZOOM) / (TAU * cos(deg_to_rad(at_lat)))


func _process(delta: float) -> void:
	proj.size = _planet.size if _planet.size.x > 10.0 else proj.size
	if not _goal.is_empty():
		var f := 1.0 - exp(-delta * 4.0)
		var from := proj.middle()
		var to: Vector2 = _goal.at
		var d := Vector2(to.x - from.x, wrapf(to.y - from.y, -180.0, 180.0))
		proj.look_at(from + d * f if d.length() > 0.00001 else to)
		proj.k = exp(lerpf(log(proj.k), log(float(_goal.k)), f))
		if d.length() < 0.00001 and absf(log(proj.k / float(_goal.k))) < 0.002:
			_goal = {}
	_since_look += delta
	if _since_look > 0.2:
		_since_look = 0.0
		_look_for_tiles()
		_send_pictures()
	_feed_shader()
	_overlay.queue_redraw()


func _feed_shader() -> void:
	var mid := proj.middle()
	_mat.set_shader_parameter("view_size", proj.size)
	_mat.set_shader_parameter("k", proj.k)
	_mat.set_shader_parameter("flat_map", 1.0 if proj.mode == PlanetProjection.Mode.FLAT else 0.0)
	_mat.set_shader_parameter("middle", Vector2(deg_to_rad(proj.lat), deg_to_rad(proj.lon)))
	_mat.set_shader_parameter("pan", proj.pan)
	var t := MapTiles.tile_xy(mid.x, mid.y, TileKey.ZOOM)
	var anchor := Vector2i(floori(t[0]), floori(t[1]))
	_mat.set_shader_parameter("grid_anchor", MapTiles.anchor(TileKey.ZOOM, anchor.x, anchor.y))
	_mat.set_shader_parameter("chosen", Vector2(1e9, 1e9))  # (the chosen tiles are drawn over it: _draw_tile)
	_mat.set_shader_parameter("hovered", _offset(hover, anchor))
	var on := _patch_at.x > MapTiles.ATLAS_ZOOM
	_mat.set_shader_parameter("patch_tiles", float(MapTiles.PATCH) if on else 0.0)
	if on:
		_mat.set_shader_parameter("patch_anchor", MapTiles.anchor(_patch_at.x, _patch_at.y, _patch_at.z))


# A place's game tile, in tiles from the anchor tile (far off when there's no place).
func _offset(at: Vector2, anchor: Vector2i) -> Vector2:
	if at == Vector2.INF:
		return Vector2(1e9, 1e9)
	var t := MapTiles.tile_xy(at.x, at.y, TileKey.ZOOM)
	return Vector2(floori(t[0]) - anchor.x, floori(t[1]) - anchor.y)


func _load_atlas() -> void:
	var z := MapTiles.ATLAS_ZOOM
	for y in 1 << z:
		for x in 1 << z:
			var img := MapTiles.picture(z, x, y, fetcher.dir)
			if img != null:
				MapTiles.lay(_atlas, img, x, y)
	_atlas.generate_mipmaps()
	_atlas_tex = ImageTexture.create_from_image(_atlas)
	_patch_tex = ImageTexture.create_from_image(_patch)
	_mat.set_shader_parameter("atlas", _atlas_tex)
	_mat.set_shader_parameter("atlas_px", float(_atlas.get_width()))
	_mat.set_shader_parameter("patch", _patch_tex)


## Every so often: the closer pictures the view wants (a patch round its middle at the zoom that shows streets), those in
## sight fetched first, nearest the middle first.
func _look_for_tiles() -> void:
	var z := proj.detail_zoom()
	if z <= MapTiles.ATLAS_ZOOM:
		_patch_at = Vector3i(-1, 0, 0)
		fetcher.want(_atlas_tiles())
		return
	var mid := proj.middle()
	var t := MapTiles.tile_xy(mid.x, mid.y, z)
	var origin := MapTiles.patch_origin(z, t[0], t[1])
	var at := Vector3i(z, origin.x, origin.y)
	if at != _patch_at:
		_patch_at = at
		_patch.fill(Color(0, 0, 0, 0))
		for y in MapTiles.PATCH:
			for x in MapTiles.PATCH:
				var img := MapTiles.picture(z, origin.x + x, origin.y + y, fetcher.dir)
				if img != null:
					MapTiles.lay(_patch, img, x, y)
		_dirty["patch"] = true
	fetcher.want(_in_sight(z, origin) + _atlas_tiles())


# Every tile of the atlas (the fetcher skips those it has).
func _atlas_tiles() -> Array[Vector3i]:
	var z := MapTiles.ATLAS_ZOOM
	var out: Array[Vector3i] = []
	for y in 1 << z:
		for x in 1 << z:
			out.append(Vector3i(z, x, y))
	return out


# The patch's tiles in sight, nearest the middle first.
func _in_sight(z: int, origin: Vector2i) -> Array[Vector3i]:
	var seen := {}
	var step := 48.0
	var y := 0.0
	while y <= proj.size.y:
		var x := 0.0
		while x <= proj.size.x:
			var px := Vector2(x, y)
			var at := proj.lat_lon_at(px)
			if at != Vector2.INF:
				var t := MapTiles.tile_xy(at.x, at.y, z)
				var c := Vector2i(floori(t[0]), floori(t[1])) - origin
				if c.x >= 0 and c.y >= 0 and c.x < MapTiles.PATCH and c.y < MapTiles.PATCH:
					var key := Vector3i(z, origin.x + c.x, origin.y + c.y)
					var d := px.distance_squared_to(proj.size * 0.5)
					seen[key] = minf(seen.get(key, INF), d)
			x += step
		y += step
	var out: Array[Vector3i] = []
	out.assign(seen.keys())
	out.sort_custom(func(a, b): return seen[a] < seen[b])
	return out


func _on_arrived(z: int, x: int, y: int) -> void:
	var img := MapTiles.picture(z, x, y, fetcher.dir)
	if img == null:
		return
	if z == MapTiles.ATLAS_ZOOM:
		MapTiles.lay(_atlas, img, x, y)
		_dirty["atlas"] = true
	elif z == _patch_at.x:
		var c := Vector2i(x - _patch_at.y, y - _patch_at.z)
		if c.x >= 0 and c.y >= 0 and c.x < MapTiles.PATCH and c.y < MapTiles.PATCH:
			MapTiles.lay(_patch, img, c.x, c.y)
			_dirty["patch"] = true


func _send_pictures() -> void:
	if _dirty.has("atlas"):
		_atlas.clear_mipmaps()
		_atlas.generate_mipmaps()
		_atlas_tex.update(_atlas)
	if _dirty.has("patch"):
		_patch_tex.update(_patch)
	_dirty.clear()


# ---------------------------------------------------------------- what's drawn over the planet

func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	for key in _mapped:  # tiles someone has landed in on this machine
		var m: Array = TileKey.middle(key)
		var p := proj.screen_of(m[0], m[1])
		if p != Vector2.INF:
			_overlay.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), GREEN)
			_overlay.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), INK, false, 1.5)
	for t in world.get("tiles", []):
		_draw_tile(t.key, GREEN)
	if story:
		for k in _story_keys:
			_draw_tile(k, GOLD)
	else:
		for t in picks:
			_draw_tile(t.key, PINK)
	var s := proj.screen_of(STORY.x, STORY.y)
	if s != Vector2.INF and world.is_empty():
		_pin(s, GOLD, "THE STORY: FRANKFURT", story)
	if not story and not picks.is_empty():
		var last: Dictionary = picks.back()
		var p := proj.screen_of(float(last.lat), float(last.lon))
		if p != Vector2.INF:
			_pin(p, PINK, "NEW" if not world.is_empty() else "YOU LAND HERE", true)
	if hover != Vector2.INF:
		var line := "%.4f, %.4f" % [hover.x, hover.y]
		if proj.tile_px(TileKey.ZOOM) > 6.0:
			line += "   ·   tile " + TileKey.of(hover.x, hover.y)
		_overlay.draw_string_outline(font, Vector2(16, 30), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, INK)
		_overlay.draw_string(font, Vector2(16, 30), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)
	var hint := "drag to turn  ·  scroll to zoom  ·  click to choose"
	if proj.tile_px(TileKey.ZOOM) <= 6.0:
		hint += "  ·  zoom in to see the tiles"
	var h := proj.size.y - 14.0
	_overlay.draw_string_outline(font, Vector2(16, h), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, INK)
	_overlay.draw_string(font, Vector2(16, h), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(CREAM, 0.85))
	var credit := MapTiles.ATTRIBUTION
	var w := font.get_string_size(credit, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_overlay.draw_rect(Rect2(proj.size.x - w - 16, proj.size.y - 26, w + 16, 26), Color(1, 1, 1, 0.75))
	_overlay.draw_string(font, Vector2(proj.size.x - w - 8, proj.size.y - 8), credit, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)


# A tile's square on the planet, washed and edged in `color` (nothing where it is round the back, or too small to see).
func _draw_tile(key: String, color: Color) -> void:
	if proj.tile_px(TileKey.ZOOM) < 2.0:
		return
	var region := TileKey.region_of(key)
	var r := TileKey.rect(key)
	var corners := PackedVector2Array()
	for m in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var ll: Array = TileKey.lat_lon(m, region)
		var p := proj.screen_of(ll[0], ll[1])
		if p == Vector2.INF:
			return
		corners.append(p)
	_overlay.draw_colored_polygon(corners, Color(color, 0.35))
	corners.append(corners[0])
	_overlay.draw_polyline(corners, color, 2.0)


func _pin(at: Vector2, color: Color, text: String, loud: bool) -> void:
	var font := ThemeDB.fallback_font
	var head := at - Vector2(0, 26)
	_overlay.draw_line(at, head, INK, 4.0)
	_overlay.draw_line(at, head, color, 2.0)
	_overlay.draw_circle(head, 9.0, INK)
	_overlay.draw_circle(head, 7.0, color)
	if loud:
		_overlay.draw_string_outline(font, head + Vector2(14, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, INK)
		_overlay.draw_string(font, head + Vector2(14, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
