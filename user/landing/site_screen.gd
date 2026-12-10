## VIEW + CONTROLLER (a menu is both). Where a new tile's market goes: its map (MapPicture) with its foot traffic washed over it
## (MapTraffic, the estimate its passersby will walk), shown once its map is fetched and before the world is built (Launch). Hover
## for the traffic at a spot; click to see where the camp would stand for it (TileLanding.camp_for: it needs room, so it may be a
## little off the click); then found it there. It says the spot chosen (`done`, lat and lon, kept as the tile's), or Vector2.INF for
## back. The same spot on the same tile always gives the same camp.
class_name SiteScreen
extends CanvasLayer

signal done(spot: Vector2)

const PANEL := 420.0
const MARGIN := 24.0
const HEAVY := 0.5    # of MapTraffic's full: from here the traffic is called heavy...
const STEADY := 0.15  # ...and from here steady

var tile := {}                 # {key, lat, lon}: lat and lon are where the globe was clicked, the first choice shown
var spot := Vector2.INF        # the point chosen, in the region's metres
var camp := {}                 # the camp it would give

var _map: Dictionary
var _shape: Landform
var _picture: MapPicture
var _streets: Array = []
var _canvas: Control
var _here: Label
var _chosen: Label
var _go: Button
var _hover := Vector2.INF


func setup(chosen_tile: Dictionary, dir := TileSource.CACHE) -> SiteScreen:
	tile = chosen_tile
	_map = TileSource.district(tile.key, dir)
	_shape = TileSource.landform(tile.key, _map, dir)
	_picture = MapPicture.new(_map)
	_streets = MapTraffic.of(_map, tile.key).streets
	return self


func _ready() -> void:
	layer = 101  # (over the loading picture, which waits)
	var bg := ColorRect.new()
	bg.color = TitleScreen.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.offset_left = PANEL
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_map)
	_canvas.gui_input.connect(_on_map_input)
	add_child(_canvas)
	var col := VBoxContainer.new()
	col.position = Vector2(28, 36)
	col.custom_minimum_size = Vector2(PANEL - 56, 0)
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	col.add_child(_label("FOUND YOUR MARKET", 28, TitleScreen.GOLD))
	col.add_child(_label("Raspberry streets are where people walk: the heavier the wash, the more pass by your stalls. Click where you want the market.", 15, Color(TitleScreen.CREAM, 0.85)))
	_here = _label("", 18, TitleScreen.CREAM)
	col.add_child(_here)
	_chosen = _label("", 18, TitleScreen.PINK)
	col.add_child(_chosen)
	_go = _button(col, "Found it here", confirm, TitleScreen.GOLD)
	_button(col, "Back", func(): done.emit(Vector2.INF), TitleScreen.PINK)
	var region := TileKey.region_of(tile.key)
	choose(TileKey.local(float(tile.lat), float(tile.lon), region))


## Chooses the point `at` (region metres) on the tile.
func choose(at: Vector2) -> void:
	if not TileKey.rect(tile.key).has_point(at):
		return
	spot = at
	camp = TileLanding.camp_for(_map, tile.key, _shape, at)
	var market := TileLanding.market_of(camp)
	_go.disabled = camp.is_empty()
	_chosen.text = "No room for a market near there." if camp.is_empty() else "Your market: " + describe(traffic_at(market))
	_canvas.queue_redraw()


## Founds the market at the point chosen.
func confirm() -> void:
	if camp.is_empty():
		return
	var ll: Array = TileKey.lat_lon(spot, TileKey.region_of(tile.key))
	done.emit(Vector2(ll[0], ll[1]))


## The foot traffic passing `at`, 0..1: what the passersby of a stall there would be off the busiest stretch within their reach.
func traffic_at(at: Vector2) -> float:
	return MapTraffic.at(_streets, at, Passersby.DETOUR)


static func describe(heat: float) -> String:
	var word := "heavy" if heat >= HEAVY else ("steady" if heat >= STEADY else "quiet")
	return "%s foot traffic (%d of 100)" % [word, roundi(heat * 100.0)]


func _scale() -> float:
	var side := TileKey.rect(tile.key).size.x
	return maxf(0.1, (minf(_canvas.size.x, _canvas.size.y) - MARGIN * 2.0) / side)


func to_screen(pos: Vector2) -> Vector2:
	return (pos - TileKey.rect(tile.key).get_center()) * _scale() + _canvas.size * 0.5


func _to_world(at: Vector2) -> Vector2:
	return (at - _canvas.size * 0.5) / _scale() + TileKey.rect(tile.key).get_center()


func _draw_map() -> void:
	var square := TileKey.rect(tile.key)
	_picture.draw(_canvas, _canvas.size, square.get_center(), _scale())
	MapPicture.draw_traffic(_canvas, _streets, to_screen, _scale(), Rect2(Vector2.ZERO, _canvas.size))
	var corner := to_screen(square.position)
	_canvas.draw_rect(Rect2(corner, square.size * _scale()), TitleScreen.INK, false, 3.0)
	if not camp.is_empty():
		var market := to_screen(TileLanding.market_of(camp))
		_canvas.draw_line(to_screen(spot), market, TitleScreen.INK, 2.0)
		_canvas.draw_circle(market, 13.0, TitleScreen.INK)
		_canvas.draw_circle(market, 10.0, TitleScreen.GOLD)


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _to_world((event as InputEventMouseMotion).position)
		_here.text = "Under the pointer: " + describe(traffic_at(_hover)) if TileKey.rect(tile.key).has_point(_hover) else ""
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		choose(_to_world(event.position))


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event is InputEventKey and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()  # (not also the globe's Escape, under this)
		done.emit(Vector2.INF)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PANEL - 56, 0)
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
